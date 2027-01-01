extends RefCounted
## Consultas do módulo `people` (DEV-019 §4.7, DEV-021+022 §4.7). `available`
## (people:free) e `hiring` servem ao `market`, `youths`, à `academy`; as demais, às telas. Nenhuma mostra
## indicador geral nem valor interno de piloto: só as estimativas de
## driver_estimate.gd. As públicas falam da equipe do jogador e dos livres; contrato e
## multa de quem trabalha numa rival só saem de `team_rosters`, `bidding` e
## `contracted`, que não respondem a quem está fora da sessão.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const DriverBand := preload("res://core/domain/people/driver_band.gd")
const DriverEstimate := preload("res://core/domain/people/driver_estimate.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const Termination := preload("res://core/domain/people/termination.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Section := preload("res://core/domain/people/people_section.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const StaffVacancies := preload("res://core/domain/people/staff_vacancies.gd")
const TransferLedger := preload("res://core/domain/people/transfer_ledger.gd")

const QRY_CAN_CHARGE := "economy:can_charge"
const QRY_OBLIGATIONS := "economy:obligations"
const REQUESTER := "people"
const DRIVER := "driver"
const STAFF := "staff"
const PENDING := "pending"
const NO_CASH := "insufficient_free_cash"


## Funcionários contratados: [{departmentId, staff: [...]}], todos os departamentos.
static func staff(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query.params().is_empty())
	if not ready.is_ok:
		return ready
	var rows := {}
	for department: String in slice["departmentIds"]:
		rows[department] = []
	for c: Dictionary in _contracts(view, false):
		var row := _person_row(view, c["personId"])
		rows[row["departmentId"]].append(row.merged({"contractId": c["id"], "monthlyCents": c["monthlyCents"],
				"startDate": c["startDate"].duplicate(), "endSeason": c["endSeason"], "attributes": Section.BLOCKED_ATTRIBUTES.duplicate(true)}))
	return Result.success(rows.keys().map(func(id: String) -> Dictionary: return {"departmentId": id, "staff": rows[id]}))


## Pilotos contratados, titulares antes: a pessoa, papel, faixa, salário, fim do
## contrato e as estimativas dos atributos, com os pontos ganhos na temporada.
static func drivers(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query.params().is_empty())
	if not ready.is_ok:
		return ready
	var out: Array = []
	for role in Roster.ROLES:
		for c: Dictionary in _contracts(view, true):
			if c["role"] == role:
				out.append(_driver_row(Section.find(view["section"]["persons"], "id", c["personId"]),
						Section.find(view["section"]["drivers"], "personId", c["personId"]), view, slice).merged({"role": role, "contractId": c["id"],
						"monthlyCents": c["monthlyCents"], "startDate": c["startDate"].duplicate(), "endSeason": c["endSeason"]}))
	return Result.success(out)


static func capacity(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query.params().is_empty())
	return ready if not ready.is_ok else Result.success(_vacancies(view, slice))


## Vagas de piloto da equipe do jogador: [{role, capacity, occupied, free}], titulares
## antes (DEV-028B §4.8). `capacity` só traz as vagas que vêm de instalação.
static func roster(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query.params().is_empty())
	return ready if not ready.is_ok else Result.success(Roster.summary(slice, view["career"]["categoryId"], _own(view)))


## As faixas salariais de piloto, na ordem do catálogo: [{bandId, order}]. Não depende
## da carreira nem diz quantos livres há em cada uma.
static func driver_bands(_view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	if not query.params().is_empty():
		return _unexpected()
	var ids: Array = slice["drivers"]["bandIds"]
	return Result.success(range(ids.size()).map(func(i: int) -> Dictionary: return {"bandId": ids[i], "order": i + 1}))


## {monthlyCents, staffMonthlyCents: sem os pilotos, departments: [{departmentId, kind,
## monthlyCents}], byKind: {tipo: centavos}}. O tipo diz a classe do teto do lançamento.
## Piloto não tem departamento: a linha deles é a `salary_driver` de `byKind`.
static func payroll(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query.params().is_empty())
	if not ready.is_ok:
		return ready
	var totals := {}
	var kinds := {}
	for f: Dictionary in slice["functions"].values():
		totals[f["departmentId"]] = 0
		kinds[f["departmentId"]] = f["kind"]
	var by_kind := {PeopleSlice.KIND_CAPPED: 0, PeopleSlice.KIND_OTHER: 0, PeopleSlice.KIND_DRIVER: 0}
	var all := {"all": 0, STAFF: 0}
	for c: Dictionary in _own(view):
		var slots := [[by_kind, PeopleSlice.kind_of(slice, c)], [all, "all"]]
		if c["role"] == "":
			slots.append_array([[totals, slice["functions"][c["functionId"]]["departmentId"]], [all, STAFF]])
		for slot: Array in slots:
			var sum := Int64.add(slot[0][slot[1]], c["monthlyCents"])
			if not sum.is_ok:
				return sum
			slot[0][slot[1]] = sum.value
	return Result.success({"monthlyCents": all["all"], "staffMonthlyCents": all[STAFF], "byKind": by_kind, "departments": slice["departmentIds"].map(func(id: String) -> Dictionary:
		return {"departmentId": id, "kind": kinds[id], "monthlyCents": totals[id]})})


## {functionId?} -> funcionários livres, em ordem de ID: linha da pessoa e o
## salário de referência da faixa. {kind: "driver"} -> pilotos livres.
static func available(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	var ready := _ready(view, params.is_empty() or params.keys() == ["functionId"] or params == {"kind": DRIVER})
	if not ready.is_ok:
		return ready
	if params.has("kind"):
		return Result.success(_free_drivers(view, slice))
	if params.has("functionId") and (typeof(params["functionId"]) != TYPE_STRING or not slice["functions"].has(params["functionId"])):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unknown_staff_function", "field": "params.functionId"})
	var section: Dictionary = view["section"]
	var hired := _hired(section)
	var person_of := _persons_by_id(section)
	var out: Array = []
	for role: Dictionary in section["staff"]:
		if not hired.has(role["personId"]) and params.get("functionId", role["functionId"]) == role["functionId"]:
			out.append(_row(person_of[role["personId"]], role, view).merged(
					{"referenceMonthlyCents": PeopleSlice.reference_cents(slice, role["functionId"], role["band"])}))
	return Result.success(out)


## {personIds} -> o que o `market` precisa para responder a propostas:
## {people: {personId: {free, functionId, askingCents, kind, groupId}}, vacancies:
## {groupId: livres}}. Piloto traz, no lugar de `groupId`, `roles: {papel:
## {askingCents, groupId}}`, e `askingCents` é o de titular, a referência do escore
## (C10). Jovem é como piloto, com `band`, a faixa de hoje, e `underage`: antes dos
## 18 não há faixa nem papel (§4.5). Pessoa que não existe fica de fora, e a contratada
## por uma rival também: função e pedido dizem a faixa e o salário dela (DEV-025A §4.9).
static func hiring(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	var ready := _ready(view, params.keys() == ["personIds"] and typeof(params["personIds"]) == TYPE_ARRAY)
	if not ready.is_ok:
		return ready
	var people := {}
	for id: Variant in params["personIds"]:
		if _works_for_a_rival(view, str(id)):
			continue
		var found := _candidate(view, str(id), slice)
		if not found.is_empty():
			people[id] = found
	return Result.success({"people": people, "vacancies": _free_seats(view, slice)})


## {personIds, at?: instante da assinatura, hoje sem ele} -> o mesmo que `hiring`, com
## quem trabalha em qualquer equipe (DEV-025B §4.6). Cada pessoa traz também
## `rivalFunderId` e `contract`: null se livre, ou {contractId, teamId, monthlyCents,
## seasonsLeft: contando a corrente, feeCents: a multa em `at`}. Consulta interna.
static func bidding(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	var at: Variant = params.get("at", view["career"])
	var ready := _ready(view, params.size() == (2 if params.has("at") else 1) and typeof(params.get("personIds")) == TYPE_ARRAY and typeof(at) == TYPE_DICTIONARY)
	if not ready.is_ok:
		return ready
	var people := {}
	for id: Variant in params["personIds"]:
		var found := _candidate(view, str(id), slice)
		if found.is_empty():
			continue
		var contract := Section.find(view["section"]["contracts"], "personId", str(id))
		people[id] = found.merged({"contract": null if contract.is_empty() else _terms(contract, at, slice),
				Section.FUNDER: Section.find(view["section"]["youths"], "personId", str(id)).get(Section.FUNDER)})
	return Result.success({"people": people, "vacancies": _free_seats(view, slice)})


## {at: instante da assinatura, teamIds?} -> quem tem contrato nas equipes pedidas, ou
## em qualquer uma, em ordem de ID (DEV-025B §4.7): a linha da pessoa, `teamId`, `role`,
## `feeCents` e o que ela pede (`referenceMonthlyCents`, ou o de cada papel do piloto).
## Do piloto, só o valor estimado dos atributos: nunca o potencial (A2). Consulta
## interna: serve às rivais e a `market:targets`.
static func contracted(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	var ready := _ready(view, typeof(params.get("at")) == TYPE_DICTIONARY and params.size() == (2 if params.has("teamIds") else 1)
			and typeof(params.get("teamIds", [])) == TYPE_ARRAY)
	if not ready.is_ok:
		return ready
	var section: Dictionary = view["section"]
	var contract_of := {}
	for c: Dictionary in section["contracts"]:
		if not params.has("teamIds") or params["teamIds"].has(c["teamId"]):
			contract_of[c["personId"]] = c
	var person_of := _persons_by_id(section)
	var out: Array = []
	for s: Dictionary in section["staff"]:
		if contract_of.has(s["personId"]):
			out.append(_row(person_of[s["personId"]], s, view).merged(
					{"role": "", "referenceMonthlyCents": PeopleSlice.reference_cents(slice, s["functionId"], s["band"])}))
	for d: Dictionary in section["drivers"]:
		if contract_of.has(d["personId"]):
			var asking: Dictionary = slice["drivers"]["asking"][d["band"]]
			out.append(_identity(person_of[d["personId"]], view).merged({"role": contract_of[d["personId"]]["role"], "band": d["band"],
					"attributes": _values_only(DriverEstimate.of(d, slice["drivers"]["attributeIds"])),
					"titularMonthlyCents": asking[Roster.TITULAR], "reserveMonthlyCents": asking[Roster.RESERVE]}))
	for row: Dictionary in out:
		var contract: Dictionary = contract_of[row["personId"]]
		row.merge({"teamId": contract["teamId"], "feeCents": _terms(contract, params["at"], slice)["feeCents"]})
	return Result.success(out)


## Contrato que já terá acabado em `at` não tem multa.
static func _terms(contract: Dictionary, at: Dictionary, slice: Dictionary) -> Dictionary:
	var fee := Termination.penalty(contract, at, slice["terminationPenaltyBp"])
	return {"contractId": contract["id"], "teamId": contract["teamId"], "monthlyCents": contract["monthlyCents"],
			"seasonsLeft": maxi(contract["endSeason"] - at["season"] + 1, 0), "feeCents": fee.value if fee.is_ok else 0}


static func _values_only(attributes: Array) -> Array:
	return attributes.map(func(a: Dictionary) -> Dictionary: return {"attributeId": a["attributeId"], "value": a["value"]})


## Uma pessoa como a resposta a propostas a lê; {} se não existe.
static func _candidate(view: Dictionary, id: String, slice: Dictionary) -> Dictionary:
	var section: Dictionary = view["section"]
	var driver := Section.find(section["drivers"], "personId", id)
	if not driver.is_empty():
		return _driver_candidate(section, driver, slice)
	var youth := Section.find(section["youths"], "personId", id)
	if not youth.is_empty():
		return _youth_candidate(section, youth, view, slice)
	var role := Section.find(section["staff"], "personId", id)
	if role.is_empty():
		return {}
	var rules: Dictionary = slice["functions"][role["functionId"]]
	return {"free": Section.find(section["contracts"], "personId", id).is_empty(), "functionId": role["functionId"],
			"askingCents": PeopleSlice.reference_cents(slice, role["functionId"], role["band"]), "kind": rules["kind"], "groupId": rules["groupId"]}


## {groupId: lugares livres} da equipe do jogador: as vagas das instalações e o elenco.
static func _free_seats(view: Dictionary, slice: Dictionary) -> Dictionary:
	var seats := {}
	for group: Dictionary in _vacancies(view, slice):
		seats[group["groupId"]] = group["free"]
	for row: Dictionary in Roster.summary(slice, view["career"]["categoryId"], _own(view)):
		seats[Roster.group_id(row["role"])] = row["free"]
	return seats


## {contractId} -> quanto custa rescindir agora, na ordem do comando: a folha
## pendente volta ao caixa livre antes da multa (B3). `blockedBy` null = cabe.
## O que a rescisão custaria hoje. `dueAt`: null = multa à vista; com conta vencida,
## o vencimento dela (DEV-021C §4.5). `freeCashAfterCents` é o caixa livre de depois,
## que só conta o que vence até 31/12: a multa de janeiro fica de fora.
static func terminate_quote(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	var ready := _ready(view, params.keys() == ["contractId"] and typeof(params["contractId"]) == TYPE_STRING)
	if not ready.is_ok:
		return ready
	var contract := Section.find(_own(view), "id", params["contractId"])
	if contract.is_empty():
		return TeamPeople.contract_not_found("params.contractId")
	var penalty := Termination.penalty(contract, view["career"], slice["terminationPenaltyBp"])
	if not penalty.is_ok:
		return penalty
	var charge: Result = view["ask"].call(QRY_CAN_CHARGE, {"kind": LedgerKinds.CONTRACT_TERMINATION, "amountCents": penalty.value})
	var open: Result = view["ask"].call(QRY_OBLIGATIONS, {})
	for r: Result in [charge, open]:
		if not r.is_ok:
			return r
	var released := 0
	var overdue := 0
	for o: Dictionary in open.value:
		if o["requester"] == REQUESTER and o["key"] == contract["id"]:
			released += o["amountCents"] if o["status"] == PENDING else 0
			overdue += o["amountCents"] if o["status"] != PENDING else 0
	var due: Variant = charge.value["deferredUntil"]
	var counted: int = 0 if due != null and due["season"] > view["career"]["season"] else penalty.value
	var free := Int64.subtract(charge.value["freeCashCents"] + released, counted)
	if not free.is_ok:
		return free
	var after: int = free.value
	var reason: Variant = charge.value["reason"]
	if due == null and reason in [null, NO_CASH]:
		reason = NO_CASH if after < 0 else null
	return Result.success({"contractId": contract["id"], "personId": contract["personId"], "penaltyCents": penalty.value,
			"cancelledPayrollCents": released, "overdueCents": overdue, "freeCashCents": charge.value["freeCashCents"],
			"freeCashAfterCents": after, "blockedBy": reason, "dueAt": due})


## {personIds} -> quem são, para as telas que só têm o código (DEV-030A §4.4):
## [{personId, name, functionId}], na ordem pedida; `functionId` vazio para piloto e
## jovem. Responde por qualquer pessoa, de qualquer equipe, sem dizer de qual (DEV-025B
## §4.7). Código desconhecido fica de fora.
static func identify(view: Dictionary, query: RefCounted) -> Result:
	var params: Dictionary = query.params()
	var ready := _ready(view, params.keys() == ["personIds"] and typeof(params["personIds"]) == TYPE_ARRAY
			and params["personIds"].all(func(id: Variant) -> bool: return typeof(id) == TYPE_STRING))
	if not ready.is_ok:
		return ready
	var out: Array = []
	for id: String in params["personIds"]:
		var person := Section.find(view["section"]["persons"], "id", id)
		if not person.is_empty():
			out.append({"personId": id, "name": person["name"].duplicate(),
					"functionId": Section.find(view["section"]["staff"], "personId", id).get("functionId", "")})
	return Result.success(out)


## {personId} ou {kind: "staff" | "driver"} -> contratações e rescisões da equipe do
## jogador, da mais nova para a mais antiga, inclusive de quem saiu (DEV-028A §4.8):
## [{at, kind, personId, name, functionId, role, contractId, monthlyCents, endSeason,
## penaltyCents: a da rescisão ou, na transferência, a multa recebida da outra equipe;
## null na contratação}]. No mesmo instante, o contrato mais novo antes e, no mesmo
## contrato, a saída antes. Pessoa desconhecida: lista vazia.
static func history(view: Dictionary, query: RefCounted) -> Result:
	var params: Dictionary = query.params()
	var ready := _ready(view, (params.keys() == ["personId"] and typeof(params["personId"]) == TYPE_STRING)
			or params == {"kind": STAFF} or params == {"kind": DRIVER})
	if not ready.is_ok:
		return ready
	var team: String = view["career"]["team"]["id"]
	var rows: Array = []
	for person: Dictionary in view["section"]["persons"]:
		if params.get("personId", person["id"]) != person["id"]:
			continue
		var hire := {}
		for entry: Dictionary in person["history"]:
			var data: Dictionary = entry["data"]
			if data["teamId"] != team or not entry["kind"] in [Section.HIRED, Section.TERMINATED, Section.TRANSFERRED]:
				continue
			if entry["kind"] == Section.HIRED:
				hire = data
			if params.has("kind") and (params["kind"] == DRIVER) != hire.has("role"):
				continue
			rows.append({"at": entry["at"].duplicate(), "kind": entry["kind"], "personId": person["id"], "name": person["name"].duplicate(),
					"functionId": hire.get("functionId", ""), "role": hire.get("role", ""), "contractId": data["contractId"],
					"monthlyCents": hire["monthlyCents"], "endSeason": hire["endSeason"], "penaltyCents": data.get("penaltyCents", data.get("feeCents"))})
	rows.sort_custom(_is_newer)
	return Result.success(rows)


static func _is_newer(a: Dictionary, b: Dictionary) -> bool:
	if not SimInstant.equals(a["at"], b["at"]):
		return SimInstant.is_before(b["at"], a["at"])
	var number_a := Allocator.entity_number(a["contractId"], Section.CONTRACT)
	var number_b := Allocator.entity_number(b["contractId"], Section.CONTRACT)
	return number_a > number_b if number_a != number_b else a["kind"] != Section.HIRED and b["kind"] == Section.HIRED


## Jovens, financiados ou não, em ordem de ID: a pessoa e as estimativas. A partir
## dos 18 anos, também a faixa e o que ele pede em cada papel; antes, null.
static func youths(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query.params().is_empty())
	if not ready.is_ok:
		return ready
	var person_of := _persons_by_id(view["section"])
	return Result.success(view["section"]["youths"].map(func(y: Dictionary) -> Dictionary:
		var row := _identity(person_of[y["personId"]], view)
		var band := _youth_band(row["age"], y, slice)
		var asking: Dictionary = slice["drivers"]["asking"].get(band, {})
		return row.merged({"attributes": DriverEstimate.of(y, slice["drivers"]["attributeIds"]), "band": null if band.is_empty() else band,
				"titularMonthlyCents": asking.get(Roster.TITULAR), "reserveMonthlyCents": asking.get(Roster.RESERVE)})))


## {teamIds} -> {teamId: {contracts: [{functionId, role, kind, monthlyCents, startDate,
## endSeason}], drivers: [{personId, name, age, role, attributes: estimativas}], titulares
## antes, transfers: {temporada: {incomeCents, feeCents}}}}, com todas as pedidas que têm
## contrato ou transferência (DEV-025A §4.9, DEV-025B §4.13). Consulta interna: serve ao
## `rivals`. Nenhum valor interno nem faixa.
static func team_rosters(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	var ready := _ready(view, params.keys() == ["teamIds"] and typeof(params["teamIds"]) == TYPE_ARRAY)
	if not ready.is_ok:
		return ready
	var section: Dictionary = view["section"]
	var out := {}
	var wanted := {}
	for id: Variant in params["teamIds"]:
		if slice["rivalCategories"].has(id):
			wanted[id] = true
	var driver_of := {}
	for d: Dictionary in section["drivers"]:
		driver_of[d["personId"]] = d
	var person_of := _persons_by_id(section)
	for c: Dictionary in section["contracts"]:
		if not wanted.has(c["teamId"]):
			continue
		var team: Dictionary = out.get_or_add(c["teamId"], {"contracts": [], "drivers": [], "transfers": {}})
		team["contracts"].append({"functionId": c["functionId"], "role": c["role"], "kind": PeopleSlice.kind_of(slice, c),
				"monthlyCents": c["monthlyCents"], "startDate": c["startDate"], "endSeason": c["endSeason"]})
		if c["role"] != "":
			var person: Dictionary = person_of[c["personId"]]
			team["drivers"].append({"personId": c["personId"], "name": person["name"], "age": Section.age(person, view["career"]), "role": c["role"],
					"attributes": DriverEstimate.of(driver_of[c["personId"]], slice["drivers"]["attributeIds"])})
	var transfers := TransferLedger.by_team(section)
	for id: String in transfers:
		if wanted.has(id):
			out.get_or_add(id, {"contracts": [], "drivers": [], "transfers": {}})["transfers"] = transfers[id]
	for id: String in out:
		var drivers: Array = out[id]["drivers"]
		out[id]["drivers"] = Roster.ROLES.reduce(func(all: Array, role: String) -> Array:
			return all + drivers.filter(func(d: Dictionary) -> bool: return d["role"] == role), [])
	return Result.success(out)


## "" para quem ainda não pode ser profissional.
static func _youth_band(age: int, youth: Dictionary, slice: Dictionary) -> String:
	return "" if age < slice["drivers"]["minAge"] else DriverBand.of(youth["values"], slice["drivers"]["centres"])


static func _youth_candidate(section: Dictionary, youth: Dictionary, view: Dictionary, slice: Dictionary) -> Dictionary:
	var band := _youth_band(Section.age(Section.find(section["persons"], "id", youth["personId"]), view["career"]), youth, slice)
	if band.is_empty():
		return {"free": true, "functionId": "", "askingCents": 0, "kind": PeopleSlice.KIND_DRIVER, "roles": {}, "band": null, "underage": true}
	return _driver_candidate(section, youth.merged({"band": band}), slice).merged({"band": band, "underage": false})


static func _driver_candidate(section: Dictionary, driver: Dictionary, slice: Dictionary) -> Dictionary:
	var asking: Dictionary = slice["drivers"]["asking"][driver["band"]]
	var roles := {}
	for role in Roster.ROLES:
		roles[role] = {"askingCents": asking[role], "groupId": Roster.group_id(role)}
	return {"free": Section.find(section["contracts"], "personId", driver["personId"]).is_empty(), "functionId": "",
			"askingCents": asking[Roster.TITULAR], "kind": PeopleSlice.KIND_DRIVER, "roles": roles}


static func _free_drivers(view: Dictionary, slice: Dictionary) -> Array:
	var section: Dictionary = view["section"]
	var hired := _hired(section)
	var person_of := _persons_by_id(section)
	return section["drivers"].filter(func(d: Dictionary) -> bool: return not hired.has(d["personId"])).map(func(d: Dictionary) -> Dictionary:
		var asking: Dictionary = slice["drivers"]["asking"][d["band"]]
		return _driver_row(person_of[d["personId"]], d, view, slice).merged(
				{"titularMonthlyCents": asking[Roster.TITULAR], "reserveMonthlyCents": asking[Roster.RESERVE]}))


static func _works_for_a_rival(view: Dictionary, person_id: String) -> bool:
	var contract := Section.find(view["section"]["contracts"], "personId", person_id)
	return not contract.is_empty() and contract["teamId"] != view["career"]["team"]["id"]


static func _hired(section: Dictionary) -> Dictionary:
	var out := {}
	for c: Dictionary in section["contracts"]:
		out[c["personId"]] = true
	return out


static func _persons_by_id(section: Dictionary) -> Dictionary:
	var out := {}
	for p: Dictionary in section["persons"]:
		out[p["id"]] = p
	return out


## Os contratos da equipe do jogador.
static func _own(view: Dictionary) -> Array:
	return Section.contracts_of(view["section"], view["career"]["team"]["id"])


## Os contratos dos pilotos dela ou os dos funcionários.
static func _contracts(view: Dictionary, of_drivers: bool) -> Array:
	return _own(view).filter(func(c: Dictionary) -> bool: return (c["role"] != "") == of_drivers)


static func _vacancies(view: Dictionary, slice: Dictionary) -> Array:
	return StaffVacancies.summary(slice, view["career"]["facilities"], Section.employed(_own(view)))


static func _person_row(view: Dictionary, person_id: String) -> Dictionary:
	return _row(Section.find(view["section"]["persons"], "id", person_id), Section.find(view["section"]["staff"], "personId", person_id), view)


static func _row(person: Dictionary, role: Dictionary, view: Dictionary) -> Dictionary:
	return _identity(person, view).merged({"functionId": role["functionId"], "departmentId": role["departmentId"], "band": role["band"]})


## Só estimativas: nenhum campo interno do piloto (A03). `gain` é a variação da
## estimativa na temporada.
static func _driver_row(person: Dictionary, driver: Dictionary, view: Dictionary, slice: Dictionary) -> Dictionary:
	var attributes := DriverEstimate.of(driver, slice["drivers"]["attributeIds"])
	var gains := DriverEstimate.gains(driver)
	for i in attributes.size():
		attributes[i]["gain"] = gains[i]
	return _identity(person, view).merged({"band": driver["band"], "attributes": attributes})


static func _identity(person: Dictionary, view: Dictionary) -> Dictionary:
	return {"personId": person["id"], "name": person["name"].duplicate(), "countryId": person["countryId"], "age": Section.age(person, view["career"])}


static func _ready(view: Dictionary, params_ok: bool) -> Result:
	if not params_ok:
		return _unexpected()
	return Result.success(null) if view["career"]["team"] != null else not_created()


static func _unexpected() -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unexpected_params", "field": "params"})


static func not_created() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "career_not_created", "field": "state.phase"})
