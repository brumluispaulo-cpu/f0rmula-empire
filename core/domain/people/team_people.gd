extends RefCounted
## Regras das pessoas de uma carreira (DEV-019+020 §4.1, §4.3 e §4.5): receber as
## geradas pelo mercado, contratar e conferir as vagas. Puras: as mesmas valem
## para o jogador e para a IA.
##
## `team` = {teamId, facilities, nextEntityId, section}. Sucesso: {section,
## newIds: namespaces a alocar, events: [{name, payload}]}.

const Result := preload("res://core/contracts/result.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const Section := preload("res://core/domain/people/people_section.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const StaffVacancies := preload("res://core/domain/people/staff_vacancies.gd")
const PayrollSchedule := preload("res://core/domain/people/payroll_schedule.gd")

const CHARGE := "charge_requested"
const OBLIGATION := "obligation_requested"
const EVENTS: Array[String] = [CHARGE, OBLIGATION]


## `people` = [{name, bornDay, countryId, functionId, band}] de
## market_generation.gd. Só uma vez por carreira (M13).
static func receive(team: Dictionary, slice: Dictionary, people: Array) -> Result:
	if team["section"] != Section.empty():
		return _refuse("people_already_generated", "people")
	var ids := Allocator.allocate_many(team["nextEntityId"], _namespaces(Section.PERSON, people.size()))
	if not ids.is_ok:
		return ids
	var next := Section.empty()
	for i in people.size():
		var p: Dictionary = people[i]
		var id: String = ids.value["ids"][i]
		next["persons"].append({"id": id, "name": p["name"], "bornDay": p["bornDay"], "countryId": p["countryId"], "history": []})
		next["staff"].append({"personId": id, "functionId": p["functionId"], "departmentId": slice["functions"][p["functionId"]]["departmentId"],
				"band": p["band"], "attributes": Section.BLOCKED_ATTRIBUTES.duplicate(true)})
	return Result.success({"section": next, "newIds": _namespaces(Section.PERSON, people.size()), "events": []})


## `request` = {personId, monthlyCents, durationSeasons}, a partir de `at`. Os
## pedidos ao `economy` vão sem `ifAffordable`: quem aceitou a proposta já
## conferiu caixa, teto e vaga, e uma recusa aqui é defeito visível.
static func hire(team: Dictionary, slice: Dictionary, at: Dictionary, request: Dictionary) -> Result:
	var section: Dictionary = team["section"]
	var role := Section.find(section["staff"], "personId", request["personId"])
	if role.is_empty() or not Section.find(section["contracts"], "personId", request["personId"]).is_empty():
		return _refuse("person_unavailable", "personId")
	var kind: String = slice["functions"][role["functionId"]]["kind"]
	var schedule := PayrollSchedule.of(kind, request["monthlyCents"], at)
	if not schedule.is_ok:
		return schedule
	var id := Allocator.allocate(team["nextEntityId"], Section.CONTRACT)
	if not id.is_ok:
		return id
	var contract := {"id": id.value["id"], "personId": request["personId"], "functionId": role["functionId"], "monthlyCents": request["monthlyCents"],
			"startDate": SimInstant.date_of(at), "endSeason": at["season"] + request["durationSeasons"] - 1}
	var next := section.duplicate()
	next["contracts"] = section["contracts"] + [contract]
	next["persons"] = section["persons"].map(func(p: Dictionary) -> Dictionary: return p if p["id"] != request["personId"] \
			else p.merged({"history": p["history"] + [Section.hired_entry(at, team["teamId"], contract)]}, true))
	var room := check_vacancies(team["facilities"], next, slice, "capacity_exceeded")
	if not room.is_ok:
		return room
	return Result.success({"section": next, "newIds": [Section.CONTRACT], "events": _requests(contract["id"], kind, schedule.value)})


## Os funcionários cabem nas vagas de `facilities`? `reason` é o da recusa.
static func check_vacancies(facilities: Array, section: Dictionary, slice: Dictionary, reason: String) -> Result:
	return Result.success(null) if StaffVacancies.fits(StaffVacancies.summary(slice, facilities, Section.employed(section))) \
			else _refuse(reason, "people")


## A parte imediata e a folha até 31/12. Em dezembro não sobra parcela e nenhum
## compromisso é pedido.
static func _requests(contract_id: String, kind: String, schedule: Dictionary) -> Array:
	var out: Array = []
	if schedule["immediateCents"] > 0:
		out.append({"name": CHARGE, "payload": {"kind": kind, "amountCents": schedule["immediateCents"], "referenceId": contract_id,
				"key": contract_id}})
	if not schedule["installments"].is_empty():
		out.append({"name": OBLIGATION, "payload": {"kind": kind, "key": contract_id, "voluntary": false,
				"installments": schedule["installments"]}})
	return out


static func _namespaces(id_namespace: String, count: int) -> Array:
	var out: Array = []
	out.resize(count)
	out.fill(id_namespace)
	return out


static func _refuse(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})
