extends RefCounted
## Recorte imutável do catálogo que o módulo `people` recebe no descritor
## (DEV-019+020): só o que as regras leem. Puro.
##
## {functionIds: em `order`, departmentIds: em `order`,
##  functions: {functionId: {departmentId, kind, groupId, bandCents: [5 valores, faixa 1 = índice 0]}},
##  groups: [{groupId, functionIds}], na ordem das funções,
##  capacity: {staffing, byLevel}, do FacilitySlice, countryIds: {countryId: true},
##  minSeasons, maxSeasons}

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const StaffVacancies := preload("res://core/domain/people/staff_vacancies.gd")

const ACTIVE := "active"
const BANDS := 5
const _DEPARTMENT := "department:"
const _ENGINEERING := "department:engineering"
const _MANUFACTURING := "department:manufacturing"
const _SPORTING := "department:sporting_operations"
const _DRIVERS := "department:driver_development"
## Salários dentro do teto (029A.27); os demais departamentos ficam fora.
const CAPPED_DEPARTMENTS: Array[String] = [_ENGINEERING, _MANUFACTURING, _SPORTING]
const KIND_CAPPED := "salary_capped"
const KIND_OTHER := "salary_other"
const _BAND_FIELDS: Array[String] = ["initialMonthlyCents", "band2MonthlyCents", "intermediateMonthlyCents", "band4MonthlyCents",
		"specialistMonthlyCents"]


## Recebe os payloads lógicos dos catálogos, já validados pelo leitor, e o
## recorte das instalações.
static func build(functions: Dictionary, salaries: Dictionary, contracts: Dictionary, capacities: Dictionary, countries: Dictionary,
		facility_slice: Dictionary) -> Result:
	var staffing: Dictionary = (capacities["items"] as Array).filter(func(i: Dictionary) -> bool: return i.has("garageDepartmentId"))[0]
	var terms: Dictionary = contracts["items"][0]
	for rule: Dictionary in [staffing, terms]:
		if rule["status"] != ACTIVE:
			return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "people_rules_unsupported", "field": rule["id"]})
	var group_of := {_ENGINEERING: StaffVacancies.RESEARCH, _MANUFACTURING: StaffVacancies.FACTORY, staffing["garageDepartmentId"]: StaffVacancies.GARAGE,
			_DRIVERS: StaffVacancies.TRAINING_CENTER}
	for department: String in staffing["headquartersSharedBy"]:
		group_of[department] = StaffVacancies.HEADQUARTERS
	var bands := {}
	for s: Dictionary in salaries["items"]:
		bands[s["functionId"]] = _BAND_FIELDS.map(func(field: String) -> int: return s[field])
	var rows := {}
	var groups := {}
	for f: Dictionary in _ordered(functions["items"], false):
		var department: String = f["departmentId"]
		if not group_of.has(department):
			return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "department_without_vacancies", "field": department})
		rows[f["id"]] = {"departmentId": department, "kind": KIND_CAPPED if CAPPED_DEPARTMENTS.has(department) else KIND_OTHER,
				"groupId": group_of[department], "bandCents": bands[f["id"]]}
		if not groups.has(group_of[department]):
			groups[group_of[department]] = []
		groups[group_of[department]].append(f["id"])
	var country_ids := {}
	for c: Dictionary in countries["items"]:
		country_ids[c["id"]] = true
	var slice := {
		"functionIds": rows.keys(),
		"departmentIds": _ordered(functions["items"], true).map(func(d: Dictionary) -> String: return d["id"]),
		"functions": rows,
		"groups": groups.keys().map(func(id: String) -> Dictionary: return {"groupId": id, "functionIds": groups[id]}),
		"capacity": {"staffing": facility_slice["staffing"].duplicate(), "byLevel": facility_slice["byLevel"].duplicate(true)},
		"countryIds": country_ids,
		"minSeasons": terms["minSeasons"],
		"maxSeasons": terms["maxSeasons"],
	}
	PlainData.seal(slice)
	return Result.success(slice)


## Salário de referência da faixa (029B.18 e .19). Na temporada 1, é o pedido (H3).
static func reference_cents(slice: Dictionary, function_id: String, band: int) -> int:
	return slice["functions"][function_id]["bandCents"][band - 1]


static func _ordered(items: Array, departments: bool) -> Array:
	var out := items.filter(func(i: Dictionary) -> bool: return (i["id"] as String).begins_with(_DEPARTMENT) == departments)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	return out
