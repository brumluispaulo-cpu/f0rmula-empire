extends RefCounted
## Seção `people` do save (DEV-019 §4.1): forma, ordem e coerência. Puro.
##
## {persons: [...], staff: [...], contracts: [...]}. Toda pessoa existe uma vez
## só, livre ou contratada; livre = sem contrato (B2). Listas em ordem crescente
## do número do ID (`staff`, do número da pessoa).
##   person    {id, name: {given, family}, bornDay, countryId, history: [{at, kind, data}]}
##   staff     {personId, functionId, departmentId, band: 1-5, attributes}
##   contract  {id, personId, functionId, monthlyCents, startDate, endSeason}

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const StaffVacancies := preload("res://core/domain/people/staff_vacancies.gd")

const PERSON := "person"
const CONTRACT := "staff_contract"
const HIRED := "hired"
const DAYS_PER_YEAR := 365
## H1: reservados e bloqueados até a 0.3.0. Nenhuma consulta mostra valor.
const BLOCKED_ATTRIBUTES := {"status": "blocked", "blockedBy": ["V2-B09"]}
const PERSON_KEYS := {"id": TYPE_STRING, "name": TYPE_DICTIONARY, "bornDay": TYPE_INT, "countryId": TYPE_STRING, "history": TYPE_ARRAY}
const NAME_KEYS := {"given": TYPE_STRING, "family": TYPE_STRING}
const STAFF_KEYS := {"personId": TYPE_STRING, "functionId": TYPE_STRING, "departmentId": TYPE_STRING, "band": TYPE_INT,
		"attributes": TYPE_DICTIONARY}
const CONTRACT_KEYS := {"id": TYPE_STRING, "personId": TYPE_STRING, "functionId": TYPE_STRING, "monthlyCents": TYPE_INT,
		"startDate": TYPE_DICTIONARY, "endSeason": TYPE_INT}
const KEYS := {"persons": TYPE_ARRAY, "staff": TYPE_ARRAY, "contracts": TYPE_ARRAY}


static func empty() -> Dictionary:
	return {"persons": [], "staff": [], "contracts": []}


## Anos completos em `today`.
static func age(person: Dictionary, today: Dictionary) -> int:
	return (SimDate.days_from_origin(today) - person["bornDay"]) / DAYS_PER_YEAR


## {functionId: quantos contratados}.
static func employed(section: Dictionary) -> Dictionary:
	var out := {}
	for c: Dictionary in section["contracts"]:
		out[c["functionId"]] = out.get(c["functionId"], 0) + 1
	return out


## Item da lista com `id_field` = `id`; {} se não há.
static func find(items: Array, id_field: String, id: String) -> Dictionary:
	for item: Dictionary in items:
		if item[id_field] == id:
			return item
	return {}


## Registro do histórico de uma contratação.
static func hired_entry(at: Dictionary, team_id: String, contract: Dictionary) -> Dictionary:
	return {"at": at.duplicate(), "kind": HIRED, "data": {"teamId": team_id, "contractId": contract["id"], "functionId": contract["functionId"],
			"monthlyCents": contract["monthlyCents"], "endSeason": contract["endSeason"]}}


## `career` é o estado-base, com a equipe criada.
static func check(data: Dictionary, career: Dictionary, slice: Dictionary) -> Result:
	if not _has_types(data, KEYS):
		return _bad("people_section_shape")
	var today: Dictionary = SimDate.of(career).value
	var next: int = career["nextEntitySequence"]
	var reason := _persons_problem(data["persons"], today, next, slice)
	if reason.is_empty():
		reason = _staff_problem(data, slice)
	if reason.is_empty():
		reason = _contracts_problem(data, today, next, slice)
	if reason.is_empty():
		reason = _history_problem(data, career["team"]["id"])
	if reason.is_empty() and not StaffVacancies.fits(StaffVacancies.summary(slice, career["facilities"], employed(data))):
		reason = "staff_above_capacity"
	return Result.success(null) if reason.is_empty() else _bad(reason)


static func _persons_problem(persons: Array, today: Dictionary, next_entity: int, slice: Dictionary) -> String:
	var last := 0
	var now := SimDate.days_from_origin(today)
	for p: Variant in persons:
		if not _has_types(p, PERSON_KEYS) or not _has_types(p["name"], NAME_KEYS):
			return "person_shape"
		var number := Allocator.entity_number(p["id"], PERSON)
		if number <= last or number >= next_entity:
			return "person_id_invalid"  # repetida, fora de ordem ou nunca alocada
		last = number
		if CatalogSchema.check_name(p["name"]["given"]) != "" or CatalogSchema.check_name(p["name"]["family"]) != "":
			return "person_name_invalid"
		if p["bornDay"] > now or p["bornDay"] < now - CatalogSchema.MAX_AGE * DAYS_PER_YEAR:
			return "person_birth_invalid"
		if not slice["countryIds"].has(p["countryId"]):
			return "person_country_unknown"
	return ""


## Um registro por pessoa, na mesma ordem: nesta entrega só há funcionários.
static func _staff_problem(data: Dictionary, slice: Dictionary) -> String:
	var persons: Array = data["persons"]
	var staff: Array = data["staff"]
	if staff.size() != persons.size():
		return "staff_person_mismatch"
	for i in staff.size():
		var s: Variant = staff[i]
		if not _has_types(s, STAFF_KEYS):
			return "staff_shape"
		if s["personId"] != persons[i]["id"]:
			return "staff_person_mismatch"
		if not slice["functions"].has(s["functionId"]) or s["departmentId"] != slice["functions"][s["functionId"]]["departmentId"]:
			return "staff_function_invalid"
		if s["band"] < 1 or s["band"] > PeopleSlice.BANDS:
			return "staff_band_invalid"
		if s["attributes"] != BLOCKED_ATTRIBUTES:
			return "staff_attributes_blocked"
	return ""


static func _contracts_problem(data: Dictionary, today: Dictionary, next_entity: int, slice: Dictionary) -> String:
	var function_of := {}
	for s: Dictionary in data["staff"]:
		function_of[s["personId"]] = s["functionId"]
	var last := 0
	var taken := {}
	for c: Variant in data["contracts"]:
		if not _has_types(c, CONTRACT_KEYS):
			return "staff_contract_shape"
		var number := Allocator.entity_number(c["id"], CONTRACT)
		if number <= last or number >= next_entity:
			return "staff_contract_id_invalid"
		last = number
		if not function_of.has(c["personId"]):
			return "staff_contract_without_person"
		if taken.has(c["personId"]):
			return "person_with_two_contracts"  # GP-04
		taken[c["personId"]] = true
		if c["functionId"] != function_of[c["personId"]]:
			return "staff_contract_function_invalid"
		if c["monthlyCents"] <= 0:
			return "staff_contract_amount_invalid"
		var start := SimDate.validate(c["startDate"])
		if not start.is_ok or SimDate.is_before(today, start.value):
			return "staff_contract_start_invalid"
		var seasons: int = c["endSeason"] - start.value["season"] + 1
		if seasons < slice["minSeasons"] or seasons > slice["maxSeasons"]:
			return "staff_contract_duration_invalid"
	return ""


## Sem rescisão nem renovação nesta entrega: o histórico de quem tem contrato é a
## contratação, e o de quem está livre é vazio.
static func _history_problem(data: Dictionary, team_id: String) -> String:
	var contract_of := {}
	for c: Dictionary in data["contracts"]:
		contract_of[c["personId"]] = c
	for p: Dictionary in data["persons"]:
		var history: Array = p["history"]
		if not contract_of.has(p["id"]):
			if not history.is_empty():
				return "person_history_invalid"
			continue
		var contract: Dictionary = contract_of[p["id"]]
		if history.size() != 1 or typeof(history[0]) != TYPE_DICTIONARY:
			return "person_history_invalid"
		var at := SimInstant.validate(history[0].get("at"))
		if not at.is_ok or not SimDate.equals(at.value, contract["startDate"]) or history[0] != hired_entry(at.value, team_id, contract):
			return "person_history_invalid"
	return ""


static func _has_types(value: Variant, keys: Dictionary) -> bool:
	if typeof(value) != TYPE_DICTIONARY or value.size() != keys.size():
		return false
	for k: String in keys:
		if not value.has(k) or typeof(value[k]) != keys[k]:
			return false
	return true


static func _bad(reason: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": "people"})
