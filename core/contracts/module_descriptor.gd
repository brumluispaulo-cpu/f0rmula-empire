extends RefCounted
## Descritor de módulo (DEV-011 §5.1): dados simples mais Callables.
##
## Chaves obrigatórias: moduleId, sectionVersion, sectionMigrations,
## validateSection, commands, queries, publishes, subscribes, dependsOn.
## Opcionais: initialSection (ausente ou Callable() = seção ausente é
## incompatível), allocatesIds (ausente = false) e validateRestored (ausente ou
## Callable() = nada a conferir).
##
## Assinaturas (`data` é o conteúdo da seção; a versão é da transação):
##   validateSection(data, view) -> Result          view = {career, approved}
##   validateRestored(view) -> Result               view = {career, section, ask}; ao
##     abrir e ao capturar um save, com todas as seções já válidas: o que depende de
##     outro módulo
##   initialSection(view) -> Result(data)           pura, sem RNG
##   sectionMigrations[k](data) -> Result(data)     passo k -> k+1
##   commands[tipo](ctx, command) -> Result({section, events, baseOps?})
##   subscribes[tipo](ctx, event) -> Result({section, events, baseOps?})
##   queries[tipo](view, query) -> Result(DTO)      view = {career, section, ask}
##
## `validate` devolve uma cópia normalizada. Regras que dependem dos outros
## módulos (duplicata, dependência, publicador) ficam em ModuleRegistry.

const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const DomainEvent := preload("res://core/contracts/domain_event.gd")

const CAREER := "career"
const REQUIRED_KEYS: Array[String] = ["moduleId", "sectionVersion", "sectionMigrations", "validateSection",
		"commands", "queries", "publishes", "subscribes", "dependsOn"]
const OPTIONAL_KEYS: Array[String] = ["initialSection", "allocatesIds", "validateRestored"]

static var _id_pattern: RegEx = RegEx.create_from_string("\\A[a-z0-9][a-z0-9_]*\\z")


static func validate(descriptor: Variant) -> Result:
	var shape := _check_shape(descriptor)
	if not shape.is_ok:
		return shape
	var d: Dictionary = (descriptor as Dictionary).duplicate(true)
	d["initialSection"] = d.get("initialSection", Callable())
	d["allocatesIds"] = d.get("allocatesIds", false)
	d["validateRestored"] = d.get("validateRestored", Callable())
	for check: Result in [_check_identity(d), _check_section(d), _check_table(d, "commands"), _check_table(d, "queries"),
			_check_publishes(d), _check_subscribes(d), _check_depends(d)]:
		if not check.is_ok:
			return check
	return Result.success(d)


static func is_valid_id(v: Variant) -> bool:
	return typeof(v) == TYPE_STRING and StableId.is_valid(v) and _id_pattern.search(v) != null


static func _check_shape(descriptor: Variant) -> Result:
	if typeof(descriptor) != TYPE_DICTIONARY:
		return _bad("descriptor_not_dictionary", "descriptor")
	for k in (descriptor as Dictionary).keys():
		if typeof(k) != TYPE_STRING or not (REQUIRED_KEYS.has(k) or OPTIONAL_KEYS.has(k)):
			return _bad("unexpected_field", "descriptor")
	for k in REQUIRED_KEYS:
		if not descriptor.has(k):
			return _bad("missing_field", "descriptor." + k)
	return Result.success(null)


static func _check_identity(d: Dictionary) -> Result:
	if not is_valid_id(d["moduleId"]):
		return _bad("invalid_module_id", "descriptor.moduleId")
	if d["moduleId"] == CAREER:
		return _bad("reserved_module_id", "descriptor.moduleId")
	if typeof(d["allocatesIds"]) != TYPE_BOOL:
		return _bad("wrong_type", "descriptor.allocatesIds")
	return Result.success(null)


static func _check_section(d: Dictionary) -> Result:
	if typeof(d["sectionVersion"]) != TYPE_INT or d["sectionVersion"] < 1:
		return _bad("invalid_section_version", "descriptor.sectionVersion")
	if not _is_callable(d["validateSection"]):
		return _bad("invalid_callable", "descriptor.validateSection")
	for key: String in ["initialSection", "validateRestored"]:
		var optional: Variant = d[key]
		if typeof(optional) != TYPE_CALLABLE or not ((optional as Callable).is_null() or (optional as Callable).is_valid()):
			return _bad("invalid_callable", "descriptor." + key)
	if typeof(d["sectionMigrations"]) != TYPE_DICTIONARY:
		return _bad("wrong_type", "descriptor.sectionMigrations")
	var steps: Dictionary = d["sectionMigrations"]
	for k in range(1, d["sectionVersion"]):
		if not steps.has(k):
			return _bad("migration_gap", "descriptor.sectionMigrations")
		if not _is_callable(steps[k]):
			return _bad("invalid_callable", "descriptor.sectionMigrations")
	if steps.size() != d["sectionVersion"] - 1:
		return _bad("unexpected_migration", "descriptor.sectionMigrations")
	return Result.success(null)


## Comandos e consultas: tipo "<moduleId>:<verbo>" -> Callable.
static func _check_table(d: Dictionary, key: String) -> Result:
	var field := "descriptor." + key
	if typeof(d[key]) != TYPE_DICTIONARY:
		return _bad("wrong_type", field)
	for type in (d[key] as Dictionary).keys():
		if typeof(type) != TYPE_STRING or not StableId.is_valid(type) or StableId.namespace_of(type) != d["moduleId"]:
			return _bad("type_outside_namespace", field)
		if not _is_callable(d[key][type]):
			return _bad("invalid_callable", field)
	return Result.success(null)


static func _check_publishes(d: Dictionary) -> Result:
	if typeof(d["publishes"]) != TYPE_ARRAY:
		return _bad("wrong_type", "descriptor.publishes")
	var seen := {}
	for type in d["publishes"]:
		if DomainEvent.source_of(type) != d["moduleId"]:
			return _bad("type_outside_namespace", "descriptor.publishes")
		if seen.has(type):
			return Result.failure(Result.CONFLICT, {"reason": "duplicate_event_type", "field": "descriptor.publishes"})
		seen[type] = true
	return Result.success(null)


static func _check_subscribes(d: Dictionary) -> Result:
	if typeof(d["subscribes"]) != TYPE_DICTIONARY:
		return _bad("wrong_type", "descriptor.subscribes")
	for type in (d["subscribes"] as Dictionary).keys():
		if not DomainEvent.is_valid_type(type):
			return _bad("invalid_event_type", "descriptor.subscribes")
		if DomainEvent.source_of(type) == d["moduleId"]:
			return _bad("own_event_subscription", "descriptor.subscribes")
		if not _is_callable(d["subscribes"][type]):
			return _bad("invalid_callable", "descriptor.subscribes")
	return Result.success(null)


static func _check_depends(d: Dictionary) -> Result:
	if typeof(d["dependsOn"]) != TYPE_ARRAY:
		return _bad("wrong_type", "descriptor.dependsOn")
	var seen := {}
	for id in d["dependsOn"]:
		if not is_valid_id(id):
			return _bad("invalid_module_id", "descriptor.dependsOn")
		if seen.has(id):
			return _bad("duplicate_dependency", "descriptor.dependsOn")
		seen[id] = true
	return Result.success(null)


static func _is_callable(v: Variant) -> bool:
	return typeof(v) == TYPE_CALLABLE and (v as Callable).is_valid()


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason, "field": field})
