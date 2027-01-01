extends RefCounted
## Regras das pessoas de uma carreira (DEV-019+020 §4.1, §4.3 e §4.5; DEV-021+022
## §4.3 e §4.4; DEV-023+024 §4.4 e §4.5): receber as geradas pelo mercado,
## contratar, rescindir, treinar jovem e conferir vagas e elenco. Puras: as mesmas valem para o jogador e para a IA.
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
const DriverBand := preload("res://core/domain/people/driver_band.gd")
const Evolution := preload("res://core/domain/drivers/evolution.gd")

const CHARGE := "charge_requested"
const OBLIGATION := "obligation_requested"
const CANCELLATION := "obligation_cancelled"
const INCOME := "income_requested"
## A mudança de equipe já gravada, para `rivals` (DEV-025B §4.6, E5). Interno.
const MOVE_APPLIED := "move_applied"
const EVENTS: Array[String] = [CHARGE, OBLIGATION, CANCELLATION, INCOME, MOVE_APPLIED]


## `staff` = [{name, bornDay, countryId, functionId, band}] de market_generation.gd
## e `drivers` = [{name, bornDay, countryId, band, values, potentials,
## valueOffsets, potentialOffsets}] de driver_generation.gd; `youths`, o mesmo sem
## `band`. Cada grupo entra uma vez só por carreira (M13), nesta ordem.
static func receive(team: Dictionary, slice: Dictionary, staff: Array, drivers: Array, youths: Array = []) -> Result:
	var section: Dictionary = team["section"]
	if (not staff.is_empty() and not section["persons"].is_empty()) or (not drivers.is_empty() and not section["drivers"].is_empty()) \
			or (not youths.is_empty() and not section["youths"].is_empty()):
		return _refuse("people_already_generated", "people")
	return enroll(team, slice, staff, drivers, youths)


## As pessoas no fim das listas, livres: a geração de `receive` e a reposição mensal
## do mercado, que se repete (DEV-025B §4.6).
static func enroll(team: Dictionary, slice: Dictionary, staff: Array, drivers: Array, youths: Array = []) -> Result:
	var section: Dictionary = team["section"]
	var everyone := staff + drivers + youths
	var ids := Allocator.allocate_many(team["nextEntityId"], _namespaces(Section.PERSON, everyone.size()))
	if not ids.is_ok:
		return ids
	var persons: Array = []
	var new_staff: Array = []
	var new_drivers: Array = []
	var new_youths: Array = []
	for i in everyone.size():
		var p: Dictionary = everyone[i]
		var id: String = ids.value["ids"][i]
		persons.append({"id": id, "name": p["name"], "bornDay": p["bornDay"], "countryId": p["countryId"], "history": []})
		if i < staff.size():
			new_staff.append({"personId": id, "functionId": p["functionId"], "departmentId": slice["functions"][p["functionId"]]["departmentId"],
					"band": p["band"], "attributes": Section.BLOCKED_ATTRIBUTES.duplicate(true)})
			continue
		var youth := {"personId": id, "values": p["values"], "potentials": p["potentials"], "valueOffsets": p["valueOffsets"],
				"potentialOffsets": p["potentialOffsets"]}.merged(Section.no_evolution(p["values"].size()))
		if i < staff.size() + drivers.size():
			new_drivers.append(_as_driver(youth, p["band"]))
		else:
			new_youths.append(youth.merged({Section.FUNDER: null}))
	return Result.success({"section": section.merged({"persons": section["persons"] + persons, "staff": section["staff"] + new_staff,
			"drivers": section["drivers"] + new_drivers, "youths": section["youths"] + new_youths}, true), "newIds": _namespaces(Section.PERSON, everyone.size()), "events": []})


## As pessoas de um mundo de rivais, já contratadas (DEV-025A §4.3): `staff` e
## `drivers` como em `receive`, cada um com {teamId, role, monthlyCents, endSeason}.
## O contrato começa em `at`. O dinheiro é das rivais: nenhum pedido sai daqui.
static func receive_rivals(team: Dictionary, slice: Dictionary, at: Dictionary, staff: Array, drivers: Array) -> Result:
	var section: Dictionary = team["section"]
	if section["contracts"].any(func(c: Dictionary) -> bool: return c["teamId"] != team["teamId"]):
		return _refuse("rivals_already_generated", "people")
	var received := receive({"nextEntityId": team["nextEntityId"], "section": Section.empty()}, slice, staff, drivers)
	if not received.is_ok:
		return received
	var made: Dictionary = received.value["section"]
	var ids := Allocator.allocate_many(team["nextEntityId"] + made["persons"].size(), _namespaces(Section.CONTRACT, made["persons"].size()))
	if not ids.is_ok:
		return ids
	var terms := staff + drivers
	var contracts: Array = []
	for i in terms.size():
		var t: Dictionary = terms[i]
		contracts.append({"id": ids.value["ids"][i], "teamId": t["teamId"], "personId": made["persons"][i]["id"],
				"functionId": t.get("functionId", ""), "role": t["role"], "monthlyCents": t["monthlyCents"],
				"startDate": SimInstant.date_of(at), "endSeason": t["endSeason"]})
		made["persons"][i]["history"].append(Section.hired_entry(at, t["teamId"], contracts[i]))
	return Result.success({"section": section.merged({"persons": section["persons"] + made["persons"], "staff": section["staff"] + made["staff"],
			"drivers": section["drivers"] + made["drivers"], "contracts": section["contracts"] + contracts}, true),
			"newIds": received.value["newIds"] + _namespaces(Section.CONTRACT, contracts.size()), "events": []})


## `request` = {personId, role: papel do piloto ou "", monthlyCents,
## durationSeasons, bandAtSend: faixa do envio, só de jovem}, a partir de `at`. O
## jovem vira piloto aqui mesmo, com a evolução que tinha (B1, C9). Os pedidos ao `economy` vão sem
## `ifAffordable`: quem aceitou a proposta já conferiu caixa, teto e vaga, e uma
## recusa aqui é defeito visível. As vagas são as das instalações da equipe do jogador:
## as de uma rival ficam com `rivals`.
static func hire(team: Dictionary, slice: Dictionary, at: Dictionary, request: Dictionary) -> Result:
	var signed := sign_contract(team, slice, at, request)
	if not signed.is_ok:
		return signed
	var room := check_vacancies(team, signed.value["section"], slice, "capacity_exceeded")
	if not room.is_ok:
		return room
	return Result.success({"section": signed.value["section"], "newIds": [Section.CONTRACT],
			"events": salary_requests(signed.value["contract"]["id"], signed.value["kind"], signed.value["schedule"])})


## Grava o contrato de quem está livre, para qualquer equipe, e confere o elenco dela.
## `request` é o de `hire`; de `team` só lê {teamId, categoryId, nextEntityId, section}.
## Sucesso: {section, contract, kind, schedule}: quem chama aloca um CONTRACT e cobra.
static func sign_contract(team: Dictionary, slice: Dictionary, at: Dictionary, request: Dictionary) -> Result:
	var section: Dictionary = team["section"]
	var id_of: String = request["personId"]
	var staff := Section.find(section["staff"], "personId", id_of)
	var youth := Section.find(section["youths"], "personId", id_of)
	var is_driver := staff.is_empty() and not (youth.is_empty() and Section.find(section["drivers"], "personId", id_of).is_empty())
	if (staff.is_empty() and not is_driver) or not Section.find(section["contracts"], "personId", id_of).is_empty():
		return _refuse("person_unavailable", "personId")
	if is_driver != Roster.is_role(request["role"]):
		return _refuse("invalid_role", "role")
	var id := Allocator.allocate(team["nextEntityId"], Section.CONTRACT)
	if not id.is_ok:
		return id
	var contract := {"id": id.value["id"], "teamId": team["teamId"], "personId": id_of, "functionId": staff.get("functionId", ""), "role": request["role"],
			"monthlyCents": request["monthlyCents"], "startDate": SimInstant.date_of(at), "endSeason": at["season"] + request["durationSeasons"] - 1}
	var kind := PeopleSlice.kind_of(slice, contract)
	var schedule := PayrollSchedule.of(kind, request["monthlyCents"], at)
	if not schedule.is_ok:
		return schedule
	var next := with_entry(section, id_of, Section.hired_entry(at, team["teamId"], contract))
	next["contracts"] = section["contracts"] + [contract]
	if not youth.is_empty():
		next = turn_professional(next, youth, request.get("bandAtSend"), slice)
	if not Roster.fits(slice, team["categoryId"], Section.contracts_of(next, team["teamId"])):
		return _refuse(Roster.FULL, "people")
	return Result.success({"section": next, "contract": contract, "kind": kind, "schedule": schedule.value})


## Um mês de treino de um jovem financiado (§4.4). `request` = {personId,
## priorities: IDs de atributo, monthFractionBp}. Quem já não é jovem, porque
## assinou no mesmo instante, é ignorado: recusar pararia o calendário.
static func train(team: Dictionary, slice: Dictionary, today: Dictionary, request: Dictionary) -> Result:
	var section: Dictionary = team["section"]
	var youth := Section.find(section["youths"], "personId", request["personId"])
	if youth.is_empty():
		return Result.success({"section": section, "newIds": [], "events": []})
	var rules: Dictionary = slice["drivers"]
	var indexes: Array = request["priorities"].map(func(id: String) -> int: return rules["attributeIds"].find(id))
	var trained := Evolution.train(youth, indexes, request["monthFractionBp"],
			Section.age_on_jan_1(Section.find(section["persons"], "id", youth["personId"]), today), rules["development"])
	return Result.success({"section": section.merged({"youths": section["youths"].map(
			func(y: Dictionary) -> Dictionary: return trained if is_same(y, youth) else y)}, true), "newIds": [], "events": []})


## A seção com o jovem trocado por piloto, na ordem das pessoas. `band` null = a
## faixa de hoje.
static func turn_professional(section: Dictionary, youth: Dictionary, band: Variant, slice: Dictionary) -> Dictionary:
	var number := Allocator.entity_number(youth["personId"], Section.PERSON)
	var before := func(d: Dictionary) -> bool: return Allocator.entity_number(d["personId"], Section.PERSON) < number
	var drivers: Array = section["drivers"]
	var place := drivers.filter(before).size()
	var driver := _as_driver(youth, band if band != null else DriverBand.of(youth["values"], slice["drivers"]["centres"]))
	return section.merged({"drivers": drivers.slice(0, place) + [driver] + drivers.slice(place),
			"youths": section["youths"].filter(func(y: Dictionary) -> bool: return not is_same(y, youth))}, true)


static func _as_driver(youth: Dictionary, band: String) -> Dictionary:
	var driver := youth.merged({"band": band, "reserved": Section.RESERVED.duplicate(true)})
	driver.erase(Section.FUNDER)
	return driver


## Rescinde: a pessoa fica livre. A folha pendente é cancelada antes da cobrança
## da multa, para o caixa preso nela poder pagá-la (B3); o salário vencido
## continua devido (C4). Se há conta vencida, o `economy` adia a multa (DEV-021C):
## aqui nada muda, e `penaltyCents` é a multa devida, paga ou não.
static func terminate(team: Dictionary, slice: Dictionary, at: Dictionary, contract_id: String) -> Result:
	var section: Dictionary = team["section"]
	var contract := Section.find(Section.contracts_of(section, team["teamId"]), "id", contract_id)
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


## Os funcionários da equipe, segundo `section`, cabem nas vagas dela? `reason` é o
## da recusa.
static func check_vacancies(team: Dictionary, section: Dictionary, slice: Dictionary, reason: String) -> Result:
	return Result.success(null) if StaffVacancies.fits(StaffVacancies.summary(slice, team["facilities"],
			Section.employed(Section.contracts_of(section, team["teamId"])))) \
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
static func salary_requests(contract_id: String, kind: String, schedule: Dictionary) -> Array:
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
