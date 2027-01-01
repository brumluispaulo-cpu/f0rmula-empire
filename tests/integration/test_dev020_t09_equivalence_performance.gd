extends RefCounted
## DEV-019+020 T09 — a mesma sequência aleatória (semente fixa) de propostas na
## carreira e nas regras puras de uma equipe sintética (§4.9), e o desempenho do
## §4.10: o cenário da DEV-018 com 105 livres e 40 funcionários, mais
## os 30 pilotos livres e 4 contratados da DEV-021+022 §4.9. Meta de 1.000 ms
## headless.

const Result := preload("res://core/contracts/result.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const TeamMarket := preload("res://core/domain/market/team_market.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")
const Vacancies := preload("res://core/domain/people/staff_vacancies.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const Production := preload("res://ui/composition/production_modules.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const SEEDS: Array[int] = [5, 20261225]
const DAYS := 25
const LEDGER := 5000
const OBLIGATIONS := 500
const DUE := 420
const STEPS := 9
const LOANS := 20
const STAFF := 40
const DRIVERS := 4
const GENERATED := 147
const FUNDED := 4
const MEASURES := 3
const TARGET_MS := 1000.0

static var _snapshot: Dictionary = {}  # o cenário pronto, montado uma vez


func test_player_and_synthetic_team(t) -> void:
	var seen := {}
	for seed_value in SEEDS:
		var random := RandomNumberGenerator.new()
		random.seed = seed_value
		var s := P.career([L.AERO])
		C.go_to(s, D.at(1, 1, 1))
		P.leave_cash(s, 60000000)
		var state := F.state(s)
		var team := {"teamId": state["team"]["id"], "categoryId": state["categoryId"], "facilities": state["facilities"], "nextEntityId": 0, "section": P.people(s)}
		var market := P.market(s)
		for day in DAYS:
			for _n in random.randi_range(1, 4):
				var role: Dictionary = team["section"]["staff"][random.randi_range(0, 104)]
				if not market["offers"].is_empty() and random.randi_range(0, 5) == 0:
					role = PeopleSection.find(team["section"]["staff"], "personId", market["offers"][0]["personId"])
				var asking := PeopleSlice.reference_cents(P.people_slice(), role["functionId"], role["band"])
				var request := {"personId": role["personId"], "role": "", "monthlyCents": asking + random.randi_range(-1, 3) * 10000, "durationSeasons": random.randi_range(1, 6)}
				var candidate := _candidate(team["section"], role)
				var pure := TeamMarket.send({"teamId": team["teamId"], "nextEntityId": F.state(s)["nextEntitySequence"], "section": market}, P.market_slice(),
						D.now(s), request, candidate, _seats(team))
				var played := P.offer(s, request["personId"], request["monthlyCents"], request["durationSeasons"])
				if L.why(played) != L.why(pure):
					t.eq(L.why(played), L.why(pure), "semente %d, dia %d" % [seed_value, day])
					return
				seen[pure.context.get("reason") if not pure.is_ok else "enviada"] = true
				market = pure.value["section"] if pure.is_ok else market
			_next_day(s, team, market, seen)
			market = _answered
			if [P.people(s), P.market(s)] != [team["section"], market]:
				t.eq([P.people(s)["contracts"], P.market(s)], [team["section"]["contracts"], market], "semente %d, dia %d" % [seed_value, day])
				return
	for name: String in ["enviada", "person_unavailable", "offer_already_pending", "invalid_duration", "capacity_exceeded", "aceita", "below_asking", "insufficient_free_cash"]:
		t.is_true(seen.has(name), "a sequência passa por: %s" % name)


var _answered: Dictionary = {}


## Passa as duas para o dia seguinte. Caixa, margem e os IDs dos contratos são
## dados da carreira; a decisão e as seções, das regras puras.
func _next_day(s: RefCounted, team: Dictionary, market: Dictionary, seen: Dictionary) -> void:
	var at := SimInstant.add_hours(SimInstant.at_hour(D.now(s), 0), 24)
	var money: Dictionary = P.ask(s, "economy:can_charge", {"kind": "salary_other", "amountCents": 1}).value
	var known: int = P.staff_count(s)
	var offers := TeamMarket.due_offers(market, at)
	var people := {}
	for role: Dictionary in team["section"]["staff"]:
		people[role["personId"]] = _candidate(team["section"], role)
	var source: RefCounted = Production.random_source(market["rng"]).value
	var reasons := Resolution.resolve(offers, {"at": at, "people": people, "teams": {team["teamId"]: {"freeCashCents": money["freeCashCents"],
			"freeMarginCents": money["freeMarginCents"], "reputationTenths": F.state(s)["reputation"], "vacancies": _seats(team)}}}, P.market_slice(), source)
	C.go_to(s, SimInstant.add_hours(at, 1))
	var born: Array = P.people(s)["contracts"].slice(known)
	_answered = market
	if offers.is_empty():
		return
	var done := TeamMarket.answer(market, team["teamId"], at, reasons, people, source.capture_state())
	_answered = done.value["section"]
	for i: int in done.value["events"].size():
		team["nextEntityId"] = Allocator.entity_number(born[i]["id"], PeopleSection.CONTRACT) if i < born.size() else 1
		var hired := TeamPeople.hire(team, P.people_slice(), at, done.value["events"][i]["payload"])
		team["section"] = hired.value["section"]
	for reason: String in reasons.values():
		seen["aceita" if reason == "" else reason] = true


func _candidate(section: Dictionary, role: Dictionary) -> Dictionary:
	var rules: Dictionary = P.people_slice()["functions"][role["functionId"]]
	return {"free": PeopleSection.find(section["contracts"], "personId", role["personId"]).is_empty(), "functionId": role["functionId"], "groupId": rules["groupId"],
			"kind": rules["kind"], "askingCents": PeopleSlice.reference_cents(P.people_slice(), role["functionId"], role["band"])}


func _seats(team: Dictionary) -> Dictionary:
	var out := {}
	for g: Dictionary in Vacancies.summary(P.people_slice(), team["facilities"], PeopleSection.employed(team["section"]["contracts"])):
		out[g["groupId"]] = g["free"]
	return out


# --- Desempenho -------------------------------------------------------------

## Turno de 9 passos com as folhas de 40 funcionários em aberto.
func test_turn_with_forty_staff(t) -> void:
	var s := _loaded()
	C.go_to(s, D.at(1, 26))
	_due_soon(s)
	# A melhor de MEASURES, como na DEV-013: o mesmo turno, do mesmo save.
	var before: Dictionary = s.capture_snapshot().value
	print("[dev020] save com 147 livres, 40 funcionários, 4 pilotos e 4 financiados: people %d B, market %d B, total %d B" % [_size(before["payload"]["modules"]["people"]),
			_size(before["payload"]["modules"]["market"]), _size(before)])
	var best := INF
	for _n in MEASURES:
		var again: RefCounted = M.restore(before, _registry()).value
		best = minf(best, _measure(t, again, "limit", STEPS))
	t.is_true(best <= TARGET_MS, "turno %.0f ms (meta %.0f)" % [best, TARGET_MS])


## Caso extremo, só registrado: as 14 obras concluem, 40 folhas vencem em 1/2 e
## uma proposta é respondida, além das 420 obrigações.
func test_turn_with_everything(t) -> void:
	var s := _loaded()
	C.go_to(s, D.at(1, 31))
	_due_soon(s)
	P.propose(s, P.COMMERCIAL)
	_measure(t, s, "limit", 0)
	t.eq(P.staff_count(s), STAFF + DRIVERS + 1, "e a proposta é aceita")
	t.eq(P.people(s)["youths"].filter(func(y: Dictionary) -> bool: return y["progress"].max() > 0).size(), FUNDED, "e os 4 financiados treinam")


func _measure(t, s: RefCounted, stopped_by: String, steps: int) -> float:
	t.eq([F.state(s)["finance"]["ledger"].size() >= LEDGER, E.section(s)["loans"].size(), L.section(s)["works"].size(), P.staff_count(s), P.people(s)["persons"].size()],
			[true, LOANS, 14, STAFF + DRIVERS, GENERATED + STAFF + DRIVERS], "cenário")
	var begin := Time.get_ticks_usec()
	var turn := D.turn(s)
	var spent := (Time.get_ticks_usec() - begin) / 1000.0
	t.eq([turn.value["stoppedBy"], steps in [0, turn.value["steps"].size()]], [stopped_by, true], "turno medido")
	print("[dev020] razão %d, %d obrigações, %d empréstimos, 14 obras, 147 livres, %d financiados, %d contratados, %d passos, %s: turno %.0f ms" % [LEDGER,
			E.section(s)["obligations"].size() + DUE, LOANS, FUNDED, STAFF + DRIVERS, turn.value["steps"].size(), stopped_by, spent])
	return spent


## 16/1: o cenário da DEV-018 (14 instalações em obra, razão com 5.000
## lançamentos, 20 empréstimos) e 40 funcionários e 4 pilotos com a folha até
## dezembro. A geração só cria as 147 pessoas livres: as 44 e os 4 financiamentos entram pelo save, como nas próximas
## entregas em que o mercado se repõe.
func _loaded() -> RefCounted:
	if _snapshot.is_empty():
		_snapshot = _build()
	return M.restore(_snapshot, _registry()).value


func _build() -> Dictionary:
	var s := P.career(L.RESEARCH)
	C.go_to(s, D.at(1, 1, 1))
	E.emit(s, [["income_requested", E.charge("sponsor_income", 100000000000, "x")]])
	for type: String in ["facility:wind_tunnel", "facility:supercomputer", L.TRAINING]:
		L.build(s, type)
	for i in LOANS:
		K.take(s, K.MIN, 36)
	var past: Array = []
	for i in LEDGER:
		past.append(E.due(1, D.at(1, 2)))
	E.emit(s, [["obligation_requested", E.commitment("historico", past)]])
	C.go_to(s, D.at(1, 16))
	for f: Dictionary in F.state(s)["facilities"]:
		L.upgrade(s, f["facilityId"])
	for i in DRIVERS:
		E.emit(s, [["obligation_requested", E.commitment("piloto:%d" % i, _months(), {"kind": "salary_driver"})]])
	for i in FUNDED:
		E.emit(s, [["obligation_requested", E.commitment("jovem:%d" % i, _months(), {"kind": "academy_fee"})]])
	for i in STAFF:
		E.emit(s, [["obligation_requested", E.commitment("folha:%d" % i, _months(), {"kind": "salary_capped" if i < 38 else "salary_other"})]])
	var full: Dictionary = s.capture_snapshot().value.duplicate(true)
	_add_staff(full["payload"]["state"], full["payload"]["modules"]["people"]["data"])
	_add_drivers(full["payload"]["state"], full["payload"]["modules"]["people"]["data"])
	_link_payroll(full["payload"]["modules"])
	_add_fundings(full["payload"]["state"], full["payload"]["modules"])
	return full


## A folha do cliente fictício vira a dos contratos: contrato ativo precisa dela
## (DEV-026A §4.9). Funcionários e pilotos, na ordem em que entraram.
func _link_payroll(modules: Dictionary) -> void:
	var contracts: Array = modules["people"]["data"]["contracts"].map(func(c: Dictionary) -> String: return c["id"])
	for o: Dictionary in modules["economy"]["data"]["obligations"]:
		var parts: PackedStringArray = (o["key"] as String).split(":")
		if parts.size() == 2 and parts[0] in ["folha", "piloto"]:
			o.merge({"requester": "people", "key": contracts[parts[1].to_int() + (STAFF if parts[0] == "piloto" else 0)]}, true)


## O centro de treinamento está no nível 1: a academia recebe as vagas do nível 4,
## para medir com os 4 financiados da DEV-023+024 §7.
func _registry() -> RefCounted:
	var academy: Dictionary = P.academy_slice().duplicate(true)
	academy["capacity"]["byLevel"][0]["youths"] = FUNDED
	return P.registry([], true, P.Production.random_source, academy)


func _add_fundings(state: Dictionary, modules: Dictionary) -> void:
	for i in FUNDED:
		var id := "academy_funding:%d" % state["nextEntitySequence"]
		state["nextEntitySequence"] += 1
		modules["academy"]["data"]["fundings"].append({"id": id, "personId": modules["people"]["data"]["youths"][i]["personId"],
				"since": {"season": 1, "month": 1, "day": 16}, "priorities": P.academy_slice()["attributeIds"].slice(0, 3), "pendingEntryBp": 5161})
		for o: Dictionary in modules["economy"]["data"]["obligations"]:
			if o["key"] == "jovem:%d" % i:
				o.merge({"requester": "academy", "key": id}, true)


func _months() -> Array:
	return range(2, 13).map(func(month: int) -> Dictionary: return E.due(400000, D.at(month, 1)))


## 35 engenheiros, 3 técnicos e 2 administrativos: as vagas do nível 1.
func _add_staff(state: Dictionary, people: Dictionary) -> void:
	var number: int = state["nextEntitySequence"]
	state["nextEntitySequence"] = number + 2 * STAFF
	for i in STAFF:
		var function_id := P.ENGINEER if i < 35 else (P.TECHNICIAN if i < 38 else P.ADMINISTRATIVE)
		var contract := {"id": "staff_contract:%d" % (number + STAFF + i), "teamId": state["team"]["id"], "personId": "person:%d" % (number + i), "functionId": function_id, "role": "", "monthlyCents": 400000,
				"startDate": {"season": 1, "month": 1, "day": 16}, "endSeason": 3}
		people["persons"].append({"id": contract["personId"], "name": {"given": "Ana", "family": "Teste"}, "bornDay": -9000 - i, "countryId": "country:br",
				"history": [PeopleSection.hired_entry(D.at(1, 16), state["team"]["id"], contract)]})
		people["staff"].append({"personId": contract["personId"], "functionId": function_id,
				"departmentId": P.people_slice()["functions"][function_id]["departmentId"], "band": 1, "attributes": PeopleSection.BLOCKED_ATTRIBUTES.duplicate(true)})
		people["contracts"].append(contract)


## Dois titulares e dois reservas, copiados dos primeiros livres.
func _add_drivers(state: Dictionary, people: Dictionary) -> void:
	var number: int = state["nextEntitySequence"]
	state["nextEntitySequence"] = number + 2 * DRIVERS
	for i in DRIVERS:
		var contract := {"id": "staff_contract:%d" % (number + DRIVERS + i), "teamId": state["team"]["id"], "personId": "person:%d" % (number + i), "functionId": "",
				"role": "titular" if i < 2 else "reserve", "monthlyCents": 400000, "startDate": {"season": 1, "month": 1, "day": 16}, "endSeason": 3}
		people["persons"].append({"id": contract["personId"], "name": {"given": "Ana", "family": "Teste"}, "bornDay": -9000 - i, "countryId": "country:br",
				"history": [PeopleSection.hired_entry(D.at(1, 16), state["team"]["id"], contract)]})
		people["drivers"].append(people["drivers"][i].merged({"personId": contract["personId"]}, true))
		people["contracts"].append(contract)


func _due_soon(s: RefCounted) -> void:
	var ahead: Array = []
	for i in OBLIGATIONS:
		ahead.append(E.due(1, SimInstant.add_hours(D.now(s), 24 + i % STEPS) if i < DUE else D.at(6, 1)))
	E.emit(s, [["obligation_requested", E.commitment("folha", ahead, {"kind": "salary_capped"})]])


func _size(value: Dictionary) -> int:
	return Codec.encode(value).value.size()
