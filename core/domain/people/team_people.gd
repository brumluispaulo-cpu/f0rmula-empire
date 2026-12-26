extends RefCounted
## Regras das pessoas de uma carreira (DEV-019+020 §4.1, §4.3 e §4.5; DEV-021+022
## §4.3 e §4.4): receber as geradas pelo mercado, contratar, rescindir e conferir
## vagas e elenco. Puras: as mesmas valem para o jogador e para a IA.
##
## `team` = {teamId, categoryId, facilities, nextEntityId, section}. Sucesso:
## {section, newIds: namespaces a alocar, events: [{name, payload}]}.

const Result := preload("res://core/contracts/result.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Section := preload("res://core/domain/people/people_section.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const StaffVacancies := preload("res://core/domain/people/staff_vacancies.gd")
const PayrollSchedule := preload("res://core/domain/people/payroll_schedule.gd")
const Termination := preload("res://core/domain/people/termination.gd")

const CHARGE := "charge_requested"
const OBLIGATION := "obligation_requested"
const CANCELLATION := "obligation_cancelled"
const EVENTS: Array[String] = [CHARGE, OBLIGATION, CANCELLATION]


## `staff` = [{name, bornDay, countryId, functionId, band}] de market_generation.gd
## e `drivers` = [{name, bornDay, countryId, band, values, potentials,
## valueOffsets, potentialOffsets}] de driver_generation.gd. Cada grupo entra uma
## vez só por carreira (M13), os funcionários antes.
static func receive(team: Dictionary, slice: Dictionary, staff: Array, drivers: Array) -> Result:
	var section: Dictionary = team["section"]
	if (not staff.is_empty() and not section["persons"].is_empty()) or (not drivers.is_empty() and not section["drivers"].is_empty()):
		return _refuse("people_already_generated", "people")
	var everyone := staff + drivers
	var ids := Allocator.allocate_many(team["nextEntityId"], _namespaces(Section.PERSON, everyone.size()))
	if not ids.is_ok:
		return ids
	var persons: Array = []
	var new_staff: Array = []
	var new_drivers: Array = []
	for i in everyone.size():
		var p: Dictionary = everyone[i]
		var id: String = ids.value["ids"][i]
		persons.append({"id": id, "name": p["name"], "bornDay": p["bornDay"], "countryId": p["countryId"], "history": []})
		if i < staff.size():
			new_staff.append({"personId": id, "functionId": p["functionId"], "departmentId": slice["functions"][p["functionId"]]["departmentId"],
					"band": p["band"], "attributes": Section.BLOCKED_ATTRIBUTES.duplicate(true)})
		else:
			new_drivers.append({"personId": id, "band": p["band"], "values": p["values"], "potentials": p["potentials"], "valueOffsets": p["valueOffsets"],
					"potentialOffsets": p["potentialOffsets"], "reserved": Section.RESERVED.duplicate(true)})
	return Result.success({"section": section.merged({"persons": section["persons"] + persons, "staff": section["staff"] + new_staff,
			"drivers": section["drivers"] + new_drivers}, true), "newIds": _namespaces(Section.PERSON, everyone.size()), "events": []})


## `request` = {personId, role: papel do piloto ou "", monthlyCents,
## durationSeasons}, a partir de `at`. Os pedidos ao `economy` vão sem
## `ifAffordable`: quem aceitou a proposta já conferiu caixa, teto e vaga, e uma
## recusa aqui é defeito visível.
static func hire(team: Dictionary, slice: Dictionary, at: Dictionary, request: Dictionary) -> Result:
	var section: Dictionary = team["section"]
	var id_of: String = request["personId"]
	var staff := Section.find(section["staff"], "personId", id_of)
	var is_driver := staff.is_empty() and not Section.find(section["drivers"], "personId", id_of).is_empty()
	if (staff.is_empty() and not is_driver) or not Section.find(section["contracts"], "personId", id_of).is_empty():
		return _refuse("person_unavailable", "personId")
	if is_driver != Roster.is_role(request["role"]):
		return _refuse("invalid_role", "role")
	var id := Allocator.allocate(team["nextEntityId"], Section.CONTRACT)
	if not id.is_ok:
		return id
	var contract := {"id": id.value["id"], "personId": id_of, "functionId": staff.get("functionId", ""), "role": request["role"],
			"monthlyCents": request["monthlyCents"], "startDate": SimInstant.date_of(at), "endSeason": at["season"] + request["durationSeasons"] - 1}
	var kind := PeopleSlice.kind_of(slice, contract)
	var schedule := PayrollSchedule.of(kind, request["monthlyCents"], at)
	if not schedule.is_ok:
		return schedule
	var next := with_entry(section, id_of, Section.hired_entry(at, team["teamId"], contract))
	next["contracts"] = section["contracts"] + [contract]
	if not Roster.fits(slice, team["categoryId"], next["contracts"]):
		return _refuse(Roster.FULL, "people")
	var room := check_vacancies(team["facilities"], next, slice, "capacity_exceeded")
	if not room.is_ok:
		return room
	return Result.success({"section": next, "newIds": [Section.CONTRACT], "events": _requests(contract["id"], kind, schedule.value)})


## Rescinde: a pessoa fica livre. A folha pendente é cancelada antes da cobrança
## da multa, para o caixa preso nela poder pagá-la (B3); o salário vencido
## continua devido (C4).
static func terminate(team: Dictionary, slice: Dictionary, at: Dictionary, contract_id: String) -> Result:
	var section: Dictionary = team["section"]
	var contract := Section.find(section["contracts"], "id", contract_id)
	if contract.is_empty():
		return contract_not_found("payload.contractId")
	var penalty := Termination.penalty(contract, at, slice["terminationPenaltyBp"])
	if not penalty.is_ok:
		return penalty
	var next := with_entry(section, contract["personId"], Section.terminated_entry(at, team["teamId"], contract_id, penalty.value))
	next["contracts"] = section["contracts"].filter(func(c: Dictionary) -> bool: return c["id"] != contract_id)
	var events := [{"name": CANCELLATION, "payload": {"key": contract_id}}]
	if penalty.value > 0:
		events.append(charge_event(LedgerKinds.CONTRACT_TERMINATION, penalty.value, contract_id))
	return Result.success({"section": next, "newIds": [], "events": events})


## Os funcionários cabem nas vagas de `facilities`? `reason` é o da recusa.
static func check_vacancies(facilities: Array, section: Dictionary, slice: Dictionary, reason: String) -> Result:
	return Result.success(null) if StaffVacancies.fits(StaffVacancies.summary(slice, facilities, Section.employed(section))) \
			else _refuse(reason, "people")


## Cópia rasa da seção com `entry` no fim do histórico da pessoa.
static func with_entry(section: Dictionary, person_id: String, entry: Dictionary) -> Dictionary:
	return section.merged({"persons": section["persons"].map(func(p: Dictionary) -> Dictionary: return p if p["id"] != person_id \
			else p.merged({"history": p["history"] + [entry]}, true))}, true)


static func charge_event(kind: String, cents: int, contract_id: String) -> Dictionary:
	return {"name": CHARGE, "payload": {"kind": kind, "amountCents": cents, "referenceId": contract_id, "key": contract_id}}


static func contract_not_found(field: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": "contract_not_found", "field": field})


## A parte imediata e a folha até 31/12. Em dezembro não sobra parcela e nenhum
## compromisso é pedido.
static func _requests(contract_id: String, kind: String, schedule: Dictionary) -> Array:
	var out: Array = []
	if schedule["immediateCents"] > 0:
		out.append(charge_event(kind, schedule["immediateCents"], contract_id))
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
