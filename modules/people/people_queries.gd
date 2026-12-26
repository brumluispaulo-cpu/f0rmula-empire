extends RefCounted
## Consultas do módulo `people` (DEV-019 §4.7). `available` (people:free) e `hiring` servem ao
## `market`; as demais, às telas. Nenhuma mostra atributo ou indicador geral.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const Section := preload("res://core/domain/people/people_section.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const StaffVacancies := preload("res://core/domain/people/staff_vacancies.gd")


## Contratados: [{departmentId, staff: [...]}], todos os departamentos.
static func staff(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query.params().is_empty())
	if not ready.is_ok:
		return ready
	var rows := {}
	for department: String in slice["departmentIds"]:
		rows[department] = []
	for c: Dictionary in view["section"]["contracts"]:
		var row := _person_row(view, c["personId"])
		rows[row["departmentId"]].append(row.merged({"contractId": c["id"], "monthlyCents": c["monthlyCents"],
				"startDate": c["startDate"].duplicate(), "endSeason": c["endSeason"], "attributes": Section.BLOCKED_ATTRIBUTES.duplicate(true)}))
	return Result.success(rows.keys().map(func(id: String) -> Dictionary: return {"departmentId": id, "staff": rows[id]}))


static func capacity(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query.params().is_empty())
	return ready if not ready.is_ok else Result.success(_vacancies(view, slice))


## {monthlyCents, departments: [{departmentId, kind, monthlyCents}], byKind: {tipo: centavos}}.
## O tipo diz a classe do teto do lançamento.
static func payroll(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query.params().is_empty())
	if not ready.is_ok:
		return ready
	var totals := {}
	var kinds := {}
	for f: Dictionary in slice["functions"].values():
		totals[f["departmentId"]] = 0
		kinds[f["departmentId"]] = f["kind"]
	var by_kind := {PeopleSlice.KIND_CAPPED: 0, PeopleSlice.KIND_OTHER: 0}
	var all := {"all": 0}
	for c: Dictionary in view["section"]["contracts"]:
		var f: Dictionary = slice["functions"][c["functionId"]]
		for slot: Array in [[totals, f["departmentId"]], [by_kind, f["kind"]], [all, "all"]]:
			var sum := Int64.add(slot[0][slot[1]], c["monthlyCents"])
			if not sum.is_ok:
				return sum
			slot[0][slot[1]] = sum.value
	return Result.success({"monthlyCents": all["all"], "byKind": by_kind, "departments": slice["departmentIds"].map(func(id: String) -> Dictionary:
		return {"departmentId": id, "kind": kinds[id], "monthlyCents": totals[id]})})


## {functionId?} -> livres, em ordem de ID: linha da pessoa e o salário de
## referência da faixa.
static func available(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	var ready := _ready(view, params.is_empty() or params.keys() == ["functionId"])
	if not ready.is_ok:
		return ready
	if params.has("functionId") and (typeof(params["functionId"]) != TYPE_STRING or not slice["functions"].has(params["functionId"])):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unknown_staff_function", "field": "params.functionId"})
	var section: Dictionary = view["section"]
	var hired := {}
	for c: Dictionary in section["contracts"]:
		hired[c["personId"]] = true
	var out: Array = []
	for i: int in section["staff"].size():
		var role: Dictionary = section["staff"][i]
		if not hired.has(role["personId"]) and params.get("functionId", role["functionId"]) == role["functionId"]:
			out.append(_row(section["persons"][i], role, view).merged(
					{"referenceMonthlyCents": PeopleSlice.reference_cents(slice, role["functionId"], role["band"])}))
	return Result.success(out)


## {personIds} -> o que o `market` precisa para responder a propostas:
## {people: {personId: {free, functionId, askingCents, kind, groupId}}, vacancies:
## {groupId: livres}}. Pessoa que não existe fica de fora.
static func hiring(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	var ready := _ready(view, params.keys() == ["personIds"] and typeof(params["personIds"]) == TYPE_ARRAY)
	if not ready.is_ok:
		return ready
	var section: Dictionary = view["section"]
	var people := {}
	for id: Variant in params["personIds"]:
		var role := Section.find(section["staff"], "personId", str(id))
		if role.is_empty():
			continue
		var rules: Dictionary = slice["functions"][role["functionId"]]
		people[id] = {"free": Section.find(section["contracts"], "personId", id).is_empty(), "functionId": role["functionId"],
				"askingCents": PeopleSlice.reference_cents(slice, role["functionId"], role["band"]), "kind": rules["kind"], "groupId": rules["groupId"]}
	var vacancies := {}
	for group: Dictionary in _vacancies(view, slice):
		vacancies[group["groupId"]] = group["free"]
	return Result.success({"people": people, "vacancies": vacancies})


static func _vacancies(view: Dictionary, slice: Dictionary) -> Array:
	return StaffVacancies.summary(slice, view["career"]["facilities"], Section.employed(view["section"]))


static func _person_row(view: Dictionary, person_id: String) -> Dictionary:
	return _row(Section.find(view["section"]["persons"], "id", person_id), Section.find(view["section"]["staff"], "personId", person_id), view)


static func _row(person: Dictionary, role: Dictionary, view: Dictionary) -> Dictionary:
	return {"personId": person["id"], "name": person["name"].duplicate(), "countryId": person["countryId"], "age": Section.age(person, view["career"]),
			"functionId": role["functionId"], "departmentId": role["departmentId"], "band": role["band"]}


static func _ready(view: Dictionary, params_ok: bool) -> Result:
	if not params_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unexpected_params", "field": "params"})
	return Result.success(null) if view["career"]["team"] != null \
			else Result.failure(Result.INVALID_STATE, {"reason": "career_not_created", "field": "state.phase"})
