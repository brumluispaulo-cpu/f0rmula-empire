extends RefCounted
## DEV-021 T07 — transferência pura entre duas equipes sintéticas (J6, B6), com os
## pedidos aplicados pela economia real de cada uma. Alvos das M9 e M10.

const Result := preload("res://core/contracts/result.gd")
const Transfer := preload("res://core/domain/people/transfer.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const Drivers := preload("res://core/domain/market/driver_generation.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const AT := {"season": 1, "month": 7, "day": 1, "hour": 0}


## Duas equipes com as pessoas da mesma geração divididas: a A com as ímpares.
func _teams() -> Array:
	var all := PeopleSection.empty()
	var team := {"teamId": "team:1", "categoryId": "category:f3000", "facilities": L.team({"facility:garage": 1})["facilities"], "nextEntityId": 1, "section": all}
	var staff: Array = []
	var drivers: Array = Drivers.generate(P.market_slice(), D.at(1, 1), P.stream()).value.slice(0, 8)
	for i in 4:
		staff.append({"name": {"given": "Ana", "family": "Teste"}, "bornDay": -9000, "countryId": "country:br", "functionId": P.MECHANIC, "band": 1})
	all = TeamPeople.receive(team, P.people_slice(), staff, drivers).value["section"]
	var out: Array = []
	for side in 2:
		var mine := func(id: String) -> bool: return int(id.get_slice(":", 1)) % 2 != side
		out.append(team.merged({"teamId": "team:%d" % (side + 1), "nextEntityId": 100 + 100 * side, "section": {"persons": all["persons"].filter(
				func(p: Dictionary) -> bool: return mine.call(p["id"])), "staff": all["staff"].filter(func(x: Dictionary) -> bool: return mine.call(x["personId"])),
				"drivers": all["drivers"].filter(func(x: Dictionary) -> bool: return mine.call(x["personId"])), "youths": [], "contracts": []}}, true))
	return out


func _hire(team: Dictionary, person: String, role: String, cents: int, seasons: int = 2) -> Dictionary:
	var done := TeamPeople.hire(team, P.people_slice(), D.at(6, 10), {"personId": person, "role": role, "monthlyCents": cents, "durationSeasons": seasons})
	return team.merged({"section": done.value["section"], "nextEntityId": team["nextEntityId"] + 1}, true)


func _economy(cash: int) -> Dictionary:
	return {"cashCents": cash, "ledger": [], "categoryId": "category:f3000", "nextEntityId": 5000, "section": Obligations.empty_section()}


## Aplica os pedidos na ordem, como o módulo `economy`. Devolve [motivo, economia].
func _settle(economy: Dictionary, events: Array, at: Dictionary = AT) -> Array:
	var now := {"instant": at, "phase": "income"}
	for e: Dictionary in events:
		var done: Result
		match e["name"]:
			"charge_requested":
				done = TeamEconomy.charge(economy, E.slice(), now, "people", e["payload"])
			"income_requested":
				done = TeamEconomy.receive(economy, E.slice(), now, e["payload"])
			"obligation_requested":
				done = TeamEconomy.commit(economy, E.slice(), now, "people", e["payload"], false)
			"obligation_cancelled":
				done = TeamEconomy.cancel(economy, "people", e["payload"])
		if not done.is_ok:
			return [done.context["reason"], economy]
		var cash: int = economy["cashCents"]
		for p: Dictionary in done.value["postings"]:
			cash += p["amountCents"]
		economy = economy.merged({"cashCents": cash, "ledger": economy["ledger"] + done.value["postings"].map(
				func(p: Dictionary) -> Dictionary: return p.merged({"season": at["season"]})), "section": done.value["section"],
				"nextEntityId": economy["nextEntityId"] + done.value["newIds"].size()}, true)
	return ["", economy]


func _due(economy: Dictionary) -> int:
	return Obligations.total(economy["section"]["obligations"]).value


## No instante da folha de 1/7: a de origem recebe a multa e se livra da folha; a
## de destino paga a multa e a folha nova. A pessoa continua com um contrato só.
func test_driver_and_staff(t) -> void:
	for case: Array in [["person:5", "titular", "reserve"], ["person:1", "", ""]]:
		var teams := _teams()
		var from := _hire(teams[0], case[0], case[1], 1000000)
		var contract: Dictionary = from["section"]["contracts"][0]
		var origin: Dictionary = _settle(_economy(100000000), TeamPeople.hire(teams[0], P.people_slice(), D.at(6, 10),
				{"personId": case[0], "role": case[1], "monthlyCents": 1000000, "durationSeasons": 2}).value["events"], D.at(6, 10))[1]
		var before := origin["cashCents"] as int
		t.eq(_due(origin), 6000000, "folha de julho a dezembro em aberto")
		var moved := Transfer.resolve(from, teams[1], contract, {"role": case[2], "monthlyCents": 1200000, "durationSeasons": 1}, AT, P.people_slice())
		t.ok(moved, "resolve")
		var fee := 4500000  # 25% de 18 meses
		var left: Dictionary = _settle(origin, moved.value["from"]["events"])[1]
		var paid: Dictionary = _settle(_economy(100000000), moved.value["to"]["events"])[1]
		t.eq([left["cashCents"] - before, _due(left)], [fee, 0], "origem: multa recebida, folha pendente cancelada")
		t.eq([paid["cashCents"], _due(paid)], [100000000 - fee - 1200000, 6000000], "destino: multa e julho pagos; folha até dezembro")
		t.eq([left["ledger"].back()["kind"], paid["ledger"][0]["kind"]], ["transfer_income", "transfer_fee"], "tipos no razão")
		var gone: Dictionary = moved.value["from"]["section"]
		var here: Dictionary = moved.value["to"]["section"]
		t.eq([gone["contracts"], PeopleSection.find(gone["persons"], "id", case[0]), here["contracts"].size()], [[], {}, 1], "um contrato por pessoa (GP-04)")
		t.eq([here["contracts"][0]["id"], here["contracts"][0]["role"], here["contracts"][0]["endSeason"], moved.value["to"]["newIds"]], ["staff_contract:200", case[2], 1, ["staff_contract"]], "contrato novo")
		var person := PeopleSection.find(here["persons"], "id", case[0])
		t.eq(person["history"].map(func(h: Dictionary) -> String: return h["kind"]), ["hired", "transferred", "hired"], "histórico da pessoa")
		t.eq(person["history"][1]["data"], {"teamId": "team:1", "toTeamId": "team:2", "contractId": contract["id"], "feeCents": fee}, "de quem, para quem e por quanto")
		var numbers: Array = here["persons"].map(func(p: Dictionary) -> int: return int(p["id"].get_slice(":", 1)))
		var ordered := numbers.duplicate()
		ordered.sort()
		t.eq([numbers, here["staff"].size() + here["drivers"].size()], [ordered, here["persons"].size()], "em ordem, com um registro por pessoa")
		t.eq([from["section"]["contracts"].size(), teams[1]["section"]["contracts"].size()], [1, 0], "as entradas não mudam")


func test_refusals(t) -> void:
	var teams := _teams()
	var from := _hire(teams[0], "person:5", "titular", 1000000)
	var contract: Dictionary = from["section"]["contracts"][0]
	var offer := {"role": "titular", "monthlyCents": 1200000, "durationSeasons": 1}
	var full := _hire(_hire(teams[1], "person:6", "titular", 1), "person:8", "titular", 1)
	for case: Array in [[from, from, contract, offer, "same_team"], [teams[0], teams[1], contract, offer, "contract_not_found"],
			[from, teams[1], contract.merged({"monthlyCents": 1}, true), offer, "contract_not_found"], [from, full, contract, offer, "roster_full"],
			[from, teams[1], contract, offer.merged({"role": ""}, true), "invalid_role"], [from, teams[1], contract, offer.merged({"durationSeasons": 6}, true), "invalid_duration"]]:
		t.eq(Transfer.resolve(case[0], case[1], case[2], case[3], AT, P.people_slice()).context.get("reason"), case[4], case[4])
	t.ok(Transfer.resolve(from, full, contract, offer.merged({"role": "reserve"}, true), AT, P.people_slice()), "como reserva cabe")
	var moved := Transfer.resolve(from, teams[1], contract, offer, AT, P.people_slice())
	t.eq(_settle(_economy(4499999), moved.value["to"]["events"])[0], "insufficient_free_cash", "o caixa do destino é conferido pelo economy dele")
