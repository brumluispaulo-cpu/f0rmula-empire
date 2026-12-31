extends RefCounted
## Registro de módulos da carreira (DEV-011 §5.1). Construído de uma vez a
## partir da lista ordenada de descritores e imutável depois: não há registro
## tardio, singleton nem estado global; duas sessões podem ter registros
## diferentes. Falha em qualquer descritor: nenhum registro parcial.
##
## Ordem canônica = ordem da lista, que tem de ser topológica em `dependsOn`;
## é a ordem de entrega dos eventos e de carga das seções.
##
## `base_owners` associa cada grupo de campos do estado-base ao módulo que
## pode pedir sua alteração (CareerState.BASE_OWNERS na produção).

const Result := preload("res://core/contracts/result.gd")
const ModuleDescriptor := preload("res://core/contracts/module_descriptor.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const CareerHandlers := preload("res://core/application/career/career_handlers.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")

var _descriptors: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _command_owner: Dictionary = {}
var _subscribers: Dictionary = {}  # tipo -> ids na ordem canônica
var _base_owners: Dictionary = {}


static func build(descriptors: Array, base_owners: Dictionary = CareerState.BASE_OWNERS) -> Result:
	var owners := _check_owners(base_owners)
	if not owners.is_ok:
		return owners
	var valid: Array[Dictionary] = []
	for raw: Variant in descriptors:
		var conflict := _core_conflict(raw)
		if not conflict.is_ok:
			return conflict
		var checked := ModuleDescriptor.validate(raw)
		if not checked.is_ok:
			return checked
		valid.append(checked.value)
	for check: Result in [_check_unique(valid), _check_dependencies(valid), _check_publishers(valid)]:
		if not check.is_ok:
			return check
	var registry := new()
	registry._index(valid, base_owners)
	return Result.success(registry)


## Sem módulos: o caso da produção no DEV-011.
static func empty() -> RefCounted:
	return build([]).value


func ids() -> Array[String]:
	var out: Array[String] = []
	for d in _descriptors:
		out.append(d["moduleId"])
	return out


## Cópia do descritor; {} se o módulo não está registrado.
func descriptor(module_id: String) -> Dictionary:
	return (_by_id.get(module_id, {}) as Dictionary).duplicate(true)


## Módulo dono do comando; "" para os comandos da carreira.
func command_owner(command_type: String) -> String:
	return _command_owner.get(command_type, "")


## Assinantes do tipo, na ordem canônica.
func subscribers(event_type: String) -> Array[String]:
	return (_subscribers.get(event_type, [] as Array[String]) as Array[String]).duplicate()


func subscription(module_id: String, event_type: String) -> Callable:
	return _by_id[module_id]["subscribes"][event_type]


func query_handler(query_type: String, module_id: String) -> Callable:
	return (_by_id[module_id]["queries"] as Dictionary).get(query_type, Callable())


func depends_on(module_id: String, other_id: String) -> bool:
	return (_by_id[module_id]["dependsOn"] as Array).has(other_id)


func publishes(module_id: String) -> Array:
	return (_by_id[module_id]["publishes"] as Array).duplicate()


func allocates_ids(module_id: String) -> bool:
	return _by_id[module_id]["allocatesIds"]


## Responsável pelo grupo de campos do estado-base; "" se ninguém.
func base_owner(group: String) -> String:
	return _base_owners.get(group, "")


## O que o domínio precisa para validar e restaurar (ver CareerSnapshot).
func restore_context() -> Dictionary:
	return {"descriptors": _descriptors.duplicate(true), "baseOwners": _base_owners.duplicate()}


## Registra comandos e consultas ao lado dos de `career`. As consultas em `internal`
## ficam só para os módulos: de fora, é como se não existissem.
func register_into(dispatcher: CommandDispatcher, internal: Array[String] = []) -> Result:
	for d in _descriptors:
		for type: String in d["commands"]:
			var r := dispatcher.register_command(type, d["commands"][type])
			if not r.is_ok:
				return r
		for type: String in d["queries"]:
			if internal.has(type):
				continue
			var r := dispatcher.register_query(type, d["queries"][type])
			if not r.is_ok:
				return r
	return Result.success(null)


func _index(valid: Array[Dictionary], base_owners: Dictionary) -> void:
	_descriptors = valid
	_base_owners = base_owners.duplicate()
	for d in valid:
		_by_id[d["moduleId"]] = d
		for type: String in d["commands"]:
			_command_owner[type] = d["moduleId"]
		for type: String in d["subscribes"]:
			if not _subscribers.has(type):
				_subscribers[type] = [] as Array[String]
			(_subscribers[type] as Array[String]).append(d["moduleId"])


static func _check_owners(base_owners: Dictionary) -> Result:
	for group: Variant in base_owners:
		if not CareerState.BASE_OWNERS.has(group):
			return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unknown_base_group", "field": "baseOwners"})
		var owner: Variant = base_owners[group]
		if typeof(owner) != TYPE_STRING or not (owner == "" or ModuleDescriptor.is_valid_id(owner)):
			return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_module_id", "field": "baseOwners"})
	return Result.success(null)


## Tipo já existente em `career`: CONFLICT, antes da regra de namespace.
static func _core_conflict(raw: Variant) -> Result:
	if typeof(raw) != TYPE_DICTIONARY:
		return Result.success(null)
	for pair in [["commands", CareerHandlers.COMMAND_TYPES], ["queries", CareerHandlers.QUERY_TYPES],
			["publishes", CareerHandlers.EVENT_TYPES]]:
		var declared: Variant = raw.get(pair[0])
		if not typeof(declared) in [TYPE_DICTIONARY, TYPE_ARRAY]:
			continue
		for type: String in pair[1]:
			if declared.has(type):
				return Result.failure(Result.CONFLICT, {"reason": "already_registered", "field": "descriptor." + pair[0]})
	return Result.success(null)


## O namespace de tipos é o próprio id: id repetido é a única forma de dois
## módulos repetirem comando, consulta ou evento.
static func _check_unique(valid: Array[Dictionary]) -> Result:
	var seen := {}
	for d in valid:
		if seen.has(d["moduleId"]):
			return Result.failure(Result.CONFLICT, {"reason": "duplicate_module_id", "field": "descriptor.moduleId"})
		seen[d["moduleId"]] = true
	return Result.success(null)


## Dependência ausente, ciclo e, por fim, lista fora da ordem topológica.
static func _check_dependencies(valid: Array[Dictionary]) -> Result:
	var depends := {}
	for d in valid:
		depends[d["moduleId"]] = d["dependsOn"]
	for d in valid:
		for id: String in d["dependsOn"]:
			if not depends.has(id):
				return Result.failure(Result.NOT_FOUND, {"reason": "unknown_dependency", "field": "descriptor.dependsOn"})
	if _has_cycle(depends):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "dependency_cycle", "field": "descriptor.dependsOn"})
	var placed := {}
	for d in valid:
		for id: String in d["dependsOn"]:
			if not placed.has(id):
				return Result.failure(Result.INVALID_ARGUMENT, {"reason": "order_not_topological", "field": "descriptors"})
		placed[d["moduleId"]] = true
	return Result.success(null)


## Retira, a cada volta, quem só depende de quem já saiu; sobra = ciclo.
static func _has_cycle(depends: Dictionary) -> bool:
	var pending := depends.duplicate()
	while not pending.is_empty():
		var ready := pending.keys().filter(func(id: String) -> bool:
			return not (pending[id] as Array).any(func(other: String) -> bool: return pending.has(other)))
		if ready.is_empty():
			return true
		for id: String in ready:
			pending.erase(id)
	return false


static func _check_publishers(valid: Array[Dictionary]) -> Result:
	var published: Array = CareerHandlers.EVENT_TYPES.duplicate()
	for d in valid:
		published.append_array(d["publishes"])
	for d in valid:
		for type: String in d["subscribes"]:
			if not published.has(type):
				return Result.failure(Result.NOT_FOUND, {"reason": "event_without_publisher", "field": "descriptor.subscribes"})
	return Result.success(null)
