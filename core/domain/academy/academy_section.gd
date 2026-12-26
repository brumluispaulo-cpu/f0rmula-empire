extends RefCounted
## Seção `academy` do save (DEV-023+024 §4.1): forma, limites e coerência. Pura.
##
## {fundings: [{id, personId, since: data, priorities: até 3 IDs de atributo,
##   pendingEntryBp}], em ordem do ID; lastEvolutionAt, nextEvolutionAt: data|null;
##  filter: {minimums: [{attributeId, minEstimate}]}; watchlist: [personId]}
## Os atributos do jovem ficam na seção `people`, as mensalidades nas obrigações do
## `economy`; aqui só o vínculo. `pendingEntryBp` é a parte já paga do mês de
## entrada que ainda não virou treino, em pontos-base.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const Capacity := preload("res://core/domain/facilities/facility_capacity.gd")

const FUNDING := "academy_funding"
const PERSON := "person"
const PHASE := "notice"
const EVOLUTION_KEY := "academy_evolution"
const FULL_MONTH_BP := 10000
const NEXT := "nextEvolutionAt"
const LAST := "lastEvolutionAt"
const TOO_MANY := "too_many_priorities"
const UNKNOWN := "priority_unknown"
const REPEATED := "priority_repeated"
## Limites do save (rev. 1.3, D2): só crescem. Os do catálogo valem para os
## comandos; se um dia baixarem, o save que já tem mais continua abrindo.
const SAVE_MAX_WATCHED := 24
const SAVE_MAX_FILTER_MINIMUMS := 3
const FILTER_TOO_MANY := "filter_too_many"
const FILTER_UNKNOWN := "filter_attribute_unknown"
const FILTER_REPEATED := "filter_attribute_repeated"
const FILTER_RANGE := "filter_value_out_of_range"
const _KEYS := {"fundings": TYPE_ARRAY, "filter": TYPE_DICTIONARY, "watchlist": TYPE_ARRAY}
const _FUNDING_KEYS := {"id": TYPE_STRING, "personId": TYPE_STRING, "since": TYPE_DICTIONARY, "priorities": TYPE_ARRAY, "pendingEntryBp": TYPE_INT}
const _MINIMUM_KEYS := {"attributeId": TYPE_STRING, "minEstimate": TYPE_INT}


## Carreira sem equipe: a evolução do próprio dia, se for dia 1, ainda vai ocorrer.
static func empty(today: Dictionary) -> Dictionary:
	return _with_next(today if today["day"] == 1 else next_first_day(today))


## Carreira que já existia: não se sabe se a fase do dia já passou, então a
## primeira evolução é a do dia 1 seguinte (R3).
static func for_existing(today: Dictionary) -> Dictionary:
	return _with_next(next_first_day(today))


static func _with_next(next: Variant) -> Dictionary:
	return {"fundings": [], LAST: null, NEXT: SimInstant.date_of(next) if next != null else null, "filter": {"minimums": []}, "watchlist": []}


## Primeiro dia 1 estritamente depois de `today`, na mesma temporada; null em
## dezembro.
static func next_first_day(today: Dictionary) -> Variant:
	return null if today["month"] == SimDate.MONTHS else {"season": today["season"], "month": today["month"] + 1, "day": 1}


## Contrato de `<módulo>:next_due` (DEV-013).
static func next_due(section: Dictionary) -> Variant:
	if section[NEXT] == null:
		return null
	return {"at": SimInstant.at_hour(section[NEXT], 0), "phase": PHASE, "items": [{"key": EVOLUTION_KEY, "mandatory": false}]}


static func funding_of(section: Dictionary, person_id: String) -> Dictionary:
	for f: Dictionary in section["fundings"]:
		if f["personId"] == person_id:
			return f
	return {}


## Vagas de jovens financiados: as do nível do centro de treinamento.
static func vacancies(facilities: Array, slice: Dictionary) -> int:
	return facilities.reduce(func(sum: int, f: Dictionary) -> int:
		return sum + Capacity.of(slice["capacity"], f["facilityId"], f["level"])["fundedYouths"], 0)


## Motivo da recusa dos prioritários, "" se valem. Aceita qualquer valor vindo de fora.
static func priorities_problem(priorities: Array, slice: Dictionary) -> String:
	if priorities.size() > slice["maxPriorities"]:
		return TOO_MANY
	if not priorities.all(func(p: Variant) -> bool: return _is_attribute(p, slice)):
		return UNKNOWN
	return "" if _all_different(priorities) else REPEATED


## Motivo da recusa dos mínimos, até `limit`; "" se valem. Aceita qualquer valor vindo de fora.
static func minimums_problem(minimums: Array, limit: int, slice: Dictionary) -> String:
	if minimums.size() > limit:
		return FILTER_TOO_MANY
	for m: Variant in minimums:
		if not _has_types(m, _MINIMUM_KEYS):
			return "filter_shape"
		if not _is_attribute(m["attributeId"], slice):
			return FILTER_UNKNOWN
		if m["minEstimate"] < slice["minEstimate"] or m["minEstimate"] > slice["maxEstimate"]:
			return FILTER_RANGE
	return "" if _all_different(minimums.map(func(m: Dictionary) -> String: return m["attributeId"])) else FILTER_REPEATED


## `career` é o estado-base, com a equipe criada. Quem é jovem e o que falta pagar
## só se confere na abertura (`validateRestored`).
static func check(data: Dictionary, career: Dictionary, slice: Dictionary) -> Result:
	if data.size() != _KEYS.size() + 2 or not data.has(LAST) or not data.has(NEXT) \
			or not _KEYS.keys().all(func(k: String) -> bool: return data.has(k) and typeof(data[k]) == _KEYS[k]):
		return _bad("academy_section_shape")
	var today: Dictionary = SimDate.of(career).value
	var reason := _dates_problem(data, today)
	if reason.is_empty():
		reason = _fundings_problem(data["fundings"], career, today, slice)
	if reason.is_empty():
		reason = _watching_problem(data, career, slice)
	return Result.success(null) if reason.is_empty() else _bad(reason)


## A próxima evolução é a do dia 1 seguinte, ou a de hoje, se for dia 1; a última,
## a do dia 1 anterior a ela. Outra data pularia ou repetiria um mês.
static func _dates_problem(data: Dictionary, today: Dictionary) -> String:
	for key: String in [LAST, NEXT]:
		if data[key] != null and not SimDate.validate(data[key]).is_ok:
			return "academy_dates_invalid"
	var next: Variant = data[NEXT]
	if next != next_first_day(today) and not (today["day"] == 1 and next == today):
		return "academy_dates_invalid"
	var month: int = (SimDate.MONTHS + 1 if next == null else next["month"]) - 1
	if data[LAST] != null and data[LAST] != {"season": today["season"], "month": month, "day": 1}:
		return "academy_dates_invalid"
	return ""


static func _fundings_problem(fundings: Array, career: Dictionary, today: Dictionary, slice: Dictionary) -> String:
	if fundings.size() > vacancies(career["facilities"], slice):
		return "fundings_above_capacity"
	var last := 0
	var funded := {}
	for f: Variant in fundings:
		if not _has_types(f, _FUNDING_KEYS):
			return "academy_funding_shape"
		var number := Allocator.entity_number(f["id"], FUNDING)
		if number <= last or number >= career["nextEntitySequence"]:
			return "academy_funding_id_invalid"
		last = number
		if not _is_person(f["personId"], career) or funded.has(f["personId"]):
			return "academy_person_invalid"
		funded[f["personId"]] = true
		var since := SimDate.validate(f["since"])
		if not since.is_ok or SimDate.is_before(today, since.value) or since.value["season"] != today["season"]:
			return "academy_funding_date_invalid"
		if not priorities_problem(f["priorities"], slice).is_empty():
			return "academy_priorities_invalid"
		if f["pendingEntryBp"] < 0 or f["pendingEntryBp"] > FULL_MONTH_BP:
			return "academy_entry_invalid"
	return ""


static func _watching_problem(data: Dictionary, career: Dictionary, slice: Dictionary) -> String:
	if data["filter"].keys() != ["minimums"] or typeof(data["filter"]["minimums"]) != TYPE_ARRAY \
			or not minimums_problem(data["filter"]["minimums"], SAVE_MAX_FILTER_MINIMUMS, slice).is_empty():
		return "academy_filter_invalid"
	var watchlist: Array = data["watchlist"]
	if watchlist.size() > SAVE_MAX_WATCHED or not watchlist.all(func(id: Variant) -> bool: return _is_person(id, career)) \
			or not _all_different(watchlist):
		return "academy_watchlist_invalid"
	return ""


static func _is_person(id: Variant, career: Dictionary) -> bool:
	var number := Allocator.entity_number(id, PERSON)
	return number > 0 and number < career["nextEntitySequence"]


static func _is_attribute(id: Variant, slice: Dictionary) -> bool:
	return typeof(id) == TYPE_STRING and slice["attributeIds"].has(id)


static func _all_different(items: Array) -> bool:
	var seen := {}
	for item: Variant in items:
		seen[item] = true
	return seen.size() == items.size()


static func _has_types(value: Variant, keys: Dictionary) -> bool:
	return typeof(value) == TYPE_DICTIONARY and value.size() == keys.size() \
			and keys.keys().all(func(k: String) -> bool: return value.has(k) and typeof(value[k]) == keys[k])


static func _bad(reason: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": "academy"})
