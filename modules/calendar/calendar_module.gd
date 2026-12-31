extends RefCounted
## Módulo `calendar` (DEV-013): avança o tempo gerencial de vencimento em
## vencimento. A data fica no estado-base; a seção guarda só o que falta para
## saber a posição atual:
##   {hour: 0-23, phase: última fase processada no instante, "" = nenhuma}
##
## Não há agenda guardada aqui: cada módulo de DEPENDS_ON expõe
## `<moduleId>:next_due` (params {}), que devolve null ou a menor posição ainda
## pendente dele, com todos os itens nela, em ordem de `key`:
##   {at: SimInstant, phase, items: [{key, mandatory}]}
##
## `calendar:step {limit: SimInstant}` processa UM par (instante, fase) por
## transação, para que a cascata de uma fase termine antes da seguinte. Eventos:
##   calendar.due      {at, phase, items: [{module, key, mandatory}]}
##   calendar.stepped  {reached, phase, items, mandatoryHit}; phase null = passo
##                     sem item, que só avança até o limite
## Quem trata `calendar.due` filtra os próprios itens por `module` e os marca
## como processados. Agendar exige SimInstant.check_schedule.
##
## O turno de até 72 h é do TurnService (core/application/time/).

const Result := preload("res://core/contracts/result.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")

const ID := "calendar"
const SECTION_VERSION := 1
const CMD_STEP := "calendar:step"
const QRY_NOW := "calendar:now"
const EVT_DUE := "calendar.due"
const EVT_STEPPED := "calendar.stepped"
const NEXT_DUE := "%s:next_due"
const SECTION_KEYS: Array[String] = ["hour", "phase"]
const DUE_KEYS: Array[String] = ["at", "phase", "items"]
const ITEM_KEYS: Array[String] = ["key", "mandatory"]

## Módulos que têm vencimentos. Cada entrega que agendar algo acrescenta o seu.
const DEPENDS_ON: Array[String] = ["commercial", "economy", "facilities", "market", "academy", "rivals"]


## `depends_on` só é informado por testes.
static func descriptor(depends_on: Array[String] = DEPENDS_ON) -> Dictionary:
	return {
		"moduleId": ID,
		"sectionVersion": SECTION_VERSION,
		"sectionMigrations": {},
		"validateSection": _validate_section,
		"validateRestored": _validate_restored.bind(depends_on),
		"initialSection": _initial_section,
		"commands": {CMD_STEP: _step.bind(depends_on)},
		"queries": {QRY_NOW: _query_now},
		"publishes": [EVT_DUE, EVT_STEPPED],
		"subscribes": {},
		"dependsOn": depends_on.duplicate(),
	}


## 0h da data atual, antes da primeira fase: carreira nova e save anterior.
static func _initial_section(_view: Dictionary) -> Result:
	return Result.success({"hour": 0, "phase": SimInstant.NO_PHASE})


static func _validate_section(data: Dictionary, _view: Dictionary) -> Result:
	if not _has_exactly(data, SECTION_KEYS):
		return _state_error("calendar_section_shape")
	if typeof(data["hour"]) != TYPE_INT or not SimInstant.is_valid_hour(data["hour"]):
		return _state_error("calendar_hour_invalid")
	if not SimInstant.is_processed_phase(data["phase"]):
		return _state_error("calendar_phase_invalid")
	return Result.success(null)


## Um vencimento que já passou da hora atual recusaria todo turno (`due_in_past`).
## Só aqui se sabe a hora e os vencimentos de todos os módulos (PEND-SEC020-05).
## Outro defeito de `next_due` é do módulo, não do save: fica para o turno.
static func _validate_restored(view: Dictionary, depends_on: Array[String]) -> Result:
	var career: Dictionary = view["career"]
	if career["phase"] != CareerState.PHASE_TEAM_CREATED or career["endedAt"] != null:
		return Result.success(null)  # o tempo não anda
	var found := _first_due(view["ask"], _position(view), depends_on)
	return _state_error("due_in_past") if not found.is_ok and found.context["reason"] == "due_in_past" else Result.success(null)


static func _query_now(view: Dictionary, query: RefCounted) -> Result:
	if not query.params().is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "params_not_empty", "field": "params"})
	return Result.success(_position(view))


## `view` ou `ctx`: os dois trazem `career` e `section`.
static func _position(view: Dictionary) -> Dictionary:
	return SimInstant.position(SimInstant.at_hour(view["career"], view["section"]["hour"]), view["section"]["phase"])


static func _step(ctx: Dictionary, command: RefCounted, depends_on: Array[String]) -> Result:
	var current := _position(ctx)
	var checked := _check_limit(ctx["career"], current["instant"], command.payload())
	if not checked.is_ok:
		return checked
	var limit: Dictionary = checked.value
	var found := _first_due(ctx["ask"], current, depends_on)
	if not found.is_ok:
		return found
	var due: Dictionary = found.value
	if due.is_empty() or SimInstant.is_before(limit, due["at"]):
		return _advance_to_limit(ctx["section"], current, limit)
	return _process(ctx["section"], current, due)


static func _check_limit(career: Dictionary, now: Dictionary, payload: Dictionary) -> Result:
	if career["phase"] != CareerState.PHASE_TEAM_CREATED:
		return Result.failure(Result.INVALID_STATE, {"reason": "career_not_created", "field": "state.phase"})
	if payload.size() != 1 or not payload.has("limit"):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unexpected_field", "field": "payload"})
	var limit := SimInstant.validate(payload["limit"])
	if not limit.is_ok:
		return limit
	if SimInstant.is_before(limit.value, now):
		return Result.failure(Result.INVALID_STATE, {"reason": "limit_in_past", "field": "payload.limit"})
	if SimInstant.is_before(SimInstant.season_end(now["season"]), limit.value):
		return Result.failure(Result.INVALID_STATE, {"reason": "season_turn_not_available", "field": "payload.limit"})
	return limit


## Menor posição pendente entre os módulos, com os itens de todos os que a têm;
## {} se não há nada. Defeito de módulo encerra o passo.
static func _first_due(ask: Callable, current: Dictionary, depends_on: Array[String]) -> Result:
	var first := {}
	for module in depends_on:
		var asked: Result = ask.call(NEXT_DUE % module, {})
		if not asked.is_ok:
			return _module_error("next_due_failed", module, str(asked.context.get("reason", asked.code)))
		if asked.value == null:
			continue
		var due := _check_due(module, asked.value)
		if not due.is_ok:
			return due
		if SimInstant.compare_positions(_due_position(due.value), current) <= 0:
			return _module_error("due_in_past", module)
		var order := -1 if first.is_empty() else SimInstant.compare_positions(_due_position(due.value), _due_position(first))
		if order < 0:
			first = due.value
		elif order == 0:
			(first["items"] as Array).append_array(due.value["items"])
	return Result.success(first)


static func _due_position(due: Dictionary) -> Dictionary:
	return SimInstant.position(due["at"], due["phase"])


## Confere a resposta de `next_due` e põe o módulo em cada item.
static func _check_due(module: String, value: Variant) -> Result:
	if typeof(value) != TYPE_DICTIONARY or not _has_exactly(value, DUE_KEYS):
		return _module_error("next_due_invalid", module, "shape")
	var at := SimInstant.validate(value["at"])
	if not at.is_ok:
		return _module_error("next_due_invalid", module, "at")
	var phase: Variant = value["phase"]
	if typeof(phase) == TYPE_STRING and SimInstant.BLOCKED_PHASES.has(phase):
		return _module_error("phase_blocked", module)
	if typeof(phase) != TYPE_STRING or not SimInstant.PHASES.has(phase):
		return _module_error("next_due_invalid", module, "phase")
	if typeof(value["items"]) != TYPE_ARRAY or (value["items"] as Array).is_empty():
		return _module_error("next_due_invalid", module, "items")
	var items: Array = []
	var last_key := ""
	for item: Variant in value["items"]:
		if typeof(item) != TYPE_DICTIONARY or not _has_exactly(item, ITEM_KEYS) \
				or typeof(item["key"]) != TYPE_STRING or typeof(item["mandatory"]) != TYPE_BOOL:
			return _module_error("next_due_invalid", module, "items")
		if item["key"] <= last_key:  # vazia, repetida ou fora de ordem
			return _module_error("next_due_invalid", module, "item_order")
		last_key = item["key"]
		items.append({"module": module, "key": item["key"], "mandatory": item["mandatory"]})
	return Result.success({"at": at.value, "phase": phase, "items": items})


## Nada vence até o limite. No próprio instante, a fase já processada continua valendo.
static func _advance_to_limit(section: Dictionary, current: Dictionary, limit: Dictionary) -> Result:
	var phase: String = current["phase"] if SimInstant.equals(limit, current["instant"]) else SimInstant.NO_PHASE
	return _moved(section, current, SimInstant.position(limit, phase),
			[_event(EVT_STEPPED, {"reached": limit, "phase": null, "items": [], "mandatoryHit": false})])


static func _process(section: Dictionary, current: Dictionary, due: Dictionary) -> Result:
	var items: Array = due["items"]
	var mandatory := items.any(func(item: Dictionary) -> bool: return item["mandatory"])
	return _moved(section, current, _due_position(due), [_event(EVT_DUE, due),
			_event(EVT_STEPPED, {"reached": due["at"], "phase": due["phase"], "items": items, "mandatoryHit": mandatory})])


static func _moved(section: Dictionary, from: Dictionary, to: Dictionary, events: Array) -> Result:
	section["hour"] = to["instant"]["hour"]
	section["phase"] = to["phase"]
	var outcome := {"section": section, "events": events}
	if not SimDate.equals(from["instant"], to["instant"]):
		outcome["baseOps"] = [{"op": "advance_date", "date": SimInstant.date_of(to["instant"])}]
	return Result.success(outcome)


static func _event(type: String, payload: Dictionary) -> Dictionary:
	return {"type": type, "payload": payload.duplicate(true)}


static func _has_exactly(d: Dictionary, keys: Array[String]) -> bool:
	return d.size() == keys.size() and d.has_all(keys)


static func _state_error(reason: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason})


static func _module_error(reason: String, module: String, cause: String = "") -> Result:
	var context := {"reason": reason, "module": module}
	if not cause.is_empty():
		context["cause"] = cause
	return Result.failure(Result.INTERNAL_ERROR, context)
