extends RefCounted
## DEV-021+022 T09 — a mesma sequência aleatória (semente fixa) de propostas a
## pilotos, rescisões e dias na carreira e nas regras puras de uma equipe
## sintética (§4.8, A12). O desempenho está no T09 da DEV-019+020, que passou a
## ter os pilotos.

const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const Replenish := preload("res://core/domain/market/market_replenish.gd")
const TeamMarket := preload("res://core/domain/market/team_market.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const Production := preload("res://ui/composition/production_modules.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const SEEDS: Array[int] = [5, 20261226]
const DAYS := 40


func test_player_and_synthetic_team(t) -> void:
	var seen := {}
	for seed_value in SEEDS:
		var random := RandomNumberGenerator.new()
		random.seed = seed_value
		var s := P.career()
		E.emit(s, [["income_requested", E.charge("sponsor_income", 100000000000, "aporte")]])
		var state := F.state(s)
		var team := {"teamId": state["team"]["id"], "categoryId": state["categoryId"], "facilities": state["facilities"], "nextEntityId": 0, "section": P.people(s)}
		var market := P.market(s)
		for day in DAYS:
			if random.randi_range(0, 2) == 0 and not team["section"]["contracts"].is_empty():
				var id: String = team["section"]["contracts"][random.randi_range(0, team["section"]["contracts"].size() - 1)]["id"]
				var left := TeamPeople.terminate(team, P.people_slice(), D.now(s), id)
				t.eq(P.terminate(s, id).is_ok, left.is_ok, "rescisão")
				team["section"] = left.value["section"]
				seen["rescisão"] = true
			for _n in random.randi_range(1, 3):
				market = _offer(t, s, team, market, random, seen)
			market = _next_day(s, team, market, seen)
			if [P.people(s), P.market(s)] != [team["section"], market]:
				t.eq([P.people(s)["contracts"], P.market(s)], [team["section"]["contracts"], market], "semente %d, dia %d" % [seed_value, day])
				return
	for name: String in ["enviada", "person_unavailable", "offer_already_pending", "invalid_role", "aceita", "below_asking", "roster_full", "roster_full na resposta", "rescisão"]:
		t.is_true(seen.has(name), "a sequência passa por: %s" % name)


func _offer(t, s: RefCounted, team: Dictionary, market: Dictionary, random: RandomNumberGenerator, seen: Dictionary) -> Dictionary:
	var driver: Dictionary = team["section"]["drivers"][random.randi_range(0, 11)]
	var role: String = Roster.ROLES[random.randi_range(0, 1)] if random.randi_range(0, 15) > 0 else ""
	var asking: Dictionary = P.people_slice()["drivers"]["asking"][driver["band"]]
	var request := {"personId": driver["personId"], "role": role, "monthlyCents": asking.get(role, 5000) + random.randi_range(-1, 4) * 1000,
			"durationSeasons": random.randi_range(1, 5)}
	var pure := TeamMarket.send({"teamId": team["teamId"], "nextEntityId": F.state(s)["nextEntitySequence"], "section": market}, P.market_slice(), D.now(s), request,
			_candidate(team["section"], driver), _seats(team))
	var played := P.offer(s, request["personId"], request["monthlyCents"], request["durationSeasons"]) if role == "" \
			else P.offer_driver(s, request["personId"], role, request["monthlyCents"], request["durationSeasons"])
	t.eq(L.why(played), L.why(pure), "envio")
	seen[pure.context.get("reason") if not pure.is_ok else "enviada"] = true
	return pure.value["section"] if pure.is_ok else market


## Passa as duas para o dia seguinte; caixa, margem e IDs são dados da carreira.
func _next_day(s: RefCounted, team: Dictionary, market: Dictionary, seen: Dictionary) -> Dictionary:
	var at := SimInstant.add_hours(SimInstant.at_hour(D.now(s), 0), 24)
	var money: Dictionary = P.ask(s, "economy:can_charge", {"kind": "salary_driver", "amountCents": 1}).value
	var known: int = F.state(s)["nextEntitySequence"]
	var offers := TeamMarket.due_offers(market, at)
	var people := {}
	for d: Dictionary in team["section"]["drivers"]:
		people[d["personId"]] = _candidate(team["section"], d)
	var source: RefCounted = Production.random_source(market["rng"]).value
	var reasons := Resolution.resolve(offers, {"at": at, "people": people, "teams": {team["teamId"]: {"freeCashCents": money["freeCashCents"],
			"freeMarginCents": money["freeMarginCents"], "reputationTenths": F.state(s)["reputation"], "vacancies": _seats(team)}}}, P.market_slice(), source)
	C.go_to(s, SimInstant.add_hours(at, 1))
	if offers.is_empty():
		return _replenished(s, team, market, at)
	var born: Array = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return Allocator.entity_number(c["id"], PeopleSection.CONTRACT) >= known)
	var done := TeamMarket.answer(market, team["teamId"], at, reasons, people, source.capture_state())
	for i: int in done.value["events"].size():
		team["nextEntityId"] = Allocator.entity_number(born[i]["id"], PeopleSection.CONTRACT) if i < born.size() else 1
		team["section"] = TeamPeople.hire(team, P.people_slice(), at, done.value["events"][i]["payload"]).value["section"]
	for reason: String in reasons.values():
		seen["aceita" if reason == "" else (reason + " na resposta" if reason == Roster.FULL else reason)] = true
	return _replenished(s, team, done.value["section"], at)


## A reposição do dia 1 pelas regras puras (DEV-025B), com os IDs da carreira.
func _replenished(s: RefCounted, team: Dictionary, market: Dictionary, at: Dictionary) -> Dictionary:
	if market["nextReplenishAt"] != at:
		return market
	var section: Dictionary = team["section"]
	var free := func(rows: Array) -> Array: return rows.filter(func(r: Dictionary) -> bool:
		return PeopleSection.find(section["contracts"], "personId", r["personId"]).is_empty())
	var done := TeamMarket.replenish(market, P.market_slice(), at, Replenish.count_free(free.call(section["staff"]), free.call(section["drivers"]), {}),
			Production.random_source(market["rng"]).value)
	var born: Array = P.people(s)["persons"].slice(section["persons"].size())
	for e: Dictionary in done.value["events"]:
		team["nextEntityId"] = Allocator.entity_number(born[0]["id"], PeopleSection.PERSON) if not born.is_empty() else 1
		team["section"] = TeamPeople.enroll(team, P.people_slice(), e["payload"]["people"], e["payload"]["drivers"]).value["section"]
	return done.value["section"]


func _candidate(section: Dictionary, driver: Dictionary) -> Dictionary:
	var asking: Dictionary = P.people_slice()["drivers"]["asking"][driver["band"]]
	return {"free": PeopleSection.find(section["contracts"], "personId", driver["personId"]).is_empty(), "functionId": "", "kind": "salary_driver",
			"askingCents": asking["titular"], "roles": {"titular": {"askingCents": asking["titular"], "groupId": Roster.group_id("titular")},
			"reserve": {"askingCents": asking["reserve"], "groupId": Roster.group_id("reserve")}}}


func _seats(team: Dictionary) -> Dictionary:
	var out := {}
	for r: Dictionary in Roster.summary(P.people_slice(), team["categoryId"], team["section"]["contracts"]):
		out[Roster.group_id(r["role"])] = r["free"]
	return out
