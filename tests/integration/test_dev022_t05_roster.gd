extends RefCounted
## DEV-022 T05 — proposta a piloto, elenco 2 + 2 (B1), salário por papel (A05) e
## escore entre papéis (C10). Alvos das M4 e M5.

const Result := preload("res://core/contracts/result.gd")
const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


func test_hire_and_payroll(t) -> void:
	var s := P.career()
	var one := P.propose_driver(s, P.TITULAR, P.ROOKIE, 2)
	var two := P.propose_driver(s, P.RESERVE)
	t.eq(P.ask(s, "market:offers").value["pending"].map(func(o: Dictionary) -> Array: return [o["role"], o["monthlyCents"]]), [["titular", 1000000], ["reserve", 400000]],
			"papel nas propostas")
	C.go_to(s, D.at(1, 2, 1))
	t.eq([P.answer(s, one["personId"]), P.answer(s, two["personId"])], [[true, null], [true, null]], "aceitas pelo pedido do papel")
	var squad: Array = P.ask(s, "people:drivers").value
	t.eq(squad.map(func(d: Dictionary) -> Array: return [d["personId"], d["role"], d["band"], d["monthlyCents"], d["endSeason"], d["attributes"].size()]),
			[[one["personId"], "titular", P.ROOKIE, 1000000, 2, 16], [two["personId"], "reserve", P.ROOKIE, 400000, 1, 16]], "elenco")
	t.eq(L.entries(s, "salary_driver").map(func(e: Array) -> int: return e[0]), [-967742, -387097], "30 de 31 dias de janeiro")
	t.eq(P.payroll(s, squad[0]["contractId"]), L.months(2, 1000000), "folha até dezembro")
	var payroll: Dictionary = P.ask(s, "people:payroll").value
	t.eq([payroll["monthlyCents"], payroll["byKind"], payroll["departments"].all(func(d: Dictionary) -> bool: return d["monthlyCents"] == 0)],
			[1400000, {"salary_capped": 0, "salary_other": 0, "salary_driver": 1400000}, true], "linha dos pilotos, sem departamento")
	t.eq(P.ask(s, "people:staff").value.all(func(d: Dictionary) -> bool: return d["staff"].is_empty()), true, "piloto não é funcionário")
	t.eq(P.ask(s, "economy:cap").value["usedCents"] if P.ask(s, "economy:cap").value.has("usedCents") else 0, 0, "fora do teto")
	var history: Dictionary = P.people(s)["persons"].filter(func(p: Dictionary) -> bool: return p["id"] == one["personId"])[0]["history"][0]
	t.eq([history["kind"], history["data"].get("role"), history["data"].has("functionId")], ["hired", "titular", false], "histórico com o papel")


## Terceiro titular e terceiro reserva: no envio e na resposta (A04).
func test_roster_is_full(t) -> void:
	for role: String in Roster.ROLES:
		var s := P.career()
		P.hire_driver(s, role)
		var last: String = P.propose_driver(s, role)["personId"]
		var late: String = P.propose_driver(s, role)["personId"]
		t.ok(D.turn(s), "o turno segue")
		t.eq([P.answer(s, last), P.answer(s, late)], [[true, null], [false, "roster_full"]], "%s: um lugar para dois" % role)
		t.eq(P.propose_driver(s, role), {"refused": "roster_full"}, "%s: o terceiro é recusado no envio" % role)
		var other: String = P.RESERVE if role == P.TITULAR else P.TITULAR
		P.hire_driver(s, other, 2)
		t.eq([P.staff_count(s), P.propose_driver(s, other)], [4, {"refused": "roster_full"}], "2 + 2")
	var slice := P.people_slice()
	t.eq(Roster.summary(slice, "category:f3000", []).map(func(r: Dictionary) -> int: return r["capacity"]), [2, 2], "limites da categoria")


func test_command_refusals(t) -> void:
	var s := P.career()
	P.hire_driver(s, P.TITULAR)
	var hired: String = P.people(s)["contracts"][0]["personId"]
	var free: String = P.drivers(s, P.ELITE)[0]["personId"]
	var clerk: String = P.available(s, P.MECHANIC)[0]["personId"]
	var before := M.fingerprint(s)
	for case: Array in [[{"personId": free}, "invalid_role"], [{"personId": free, "role": ""}, "invalid_role"], [{"personId": free, "role": "Titular"}, "invalid_role"],
			[{"personId": free, "role": 1}, "invalid_role"], [{"personId": clerk, "role": "reserve"}, "invalid_role"], [{"personId": clerk, "role": ""}, "invalid_role"],
			[{"personId": hired, "role": "reserve"}, "person_unavailable"], [{"personId": free, "role": "titular", "durationSeasons": 6}, "invalid_duration"],
			[{"personId": free, "role": "titular", "x": 1}, "invalid_payload"]]:
		t.eq(s.execute(F.cmd("market:offer", {"monthlyCents": 250000, "durationSeasons": 1}.merged(case[0], true))).context.get("reason"), case[1], str(case[0]))
	t.eq(M.fingerprint(s), before, "nada mudou")
	P.offer_driver(s, free, P.RESERVE, 5999999)
	C.go_to(s, D.at(1, 4))
	t.eq(P.answer(s, free), [false, "below_asking"], "um centavo abaixo do pedido de reserva")


func test_quote(t) -> void:
	var s := P.career()
	var free: String = P.drivers(s, P.ELITE)[0]["personId"]
	var got: Dictionary = P.ask(s, "market:quote", {"personId": free, "role": P.RESERVE}).value
	t.eq([got["role"], got["askingMonthlyCents"], got["freeVacancies"], got["insideCap"], got["blockedBy"]], ["reserve", 6000000, 2, false, null], "reserva de elite")
	P.leave_cash(s, 71000000)
	t.eq(P.ask(s, "market:quote", {"personId": free, "role": P.RESERVE}).value["blockedBy"], "insufficient_free_cash", "não cabe até 31/12")
	t.eq(P.ask(s, "market:quote", {"personId": P.drivers(s)[0]["personId"], "role": P.TITULAR}).value["blockedBy"], null, "titular iniciante cabe")
	for bad: Dictionary in [{"personId": free}, {"personId": free, "role": "x"}, {"personId": P.available(s, P.MECHANIC)[0]["personId"], "role": "titular"}]:
		t.eq(P.ask(s, "market:quote", bad).code, Result.INVALID_ARGUMENT, str(bad))
	for bad: Array in [["market:list", {"kind": "staff"}], ["market:list", {"kind": "driver", "functionId": P.MECHANIC}], ["people:drivers", {"x": 1}]]:
		t.eq(P.ask(s, bad[0], bad[1]).code, Result.INVALID_ARGUMENT, str(bad))
	t.eq(L.why(P.ask(M.session(P.registry()), "people:drivers")), [Result.INVALID_STATE, "career_not_created"], "rascunho")


## C10: a referência do escore é o pedido de titular, então quem oferece a reserva
## não empata com quem oferece a titularidade pagando 2,5 vezes mais.
func test_score_across_roles(t) -> void:
	var s := P.career()
	var id: String = P.drivers(s, P.ROOKIE)[0]["personId"]
	var people := {id: P.candidate(s, id)}
	var seats := {"vacancies": {Roster.group_id("titular"): 2, Roster.group_id("reserve"): 2}}
	var settle := func(first: Dictionary, second: Dictionary, teams: Dictionary, draws: Array) -> Array:
		var got := Resolution.resolve([first, second], P.context(D.at(3, 5), people, teams), P.market_slice(), C.ScriptedDraws.new(draws))
		return [got["market_offer:1"], got["market_offer:2"]]
	var teams := {"team:1": seats.merged({"reputationTenths": 600}), "team:2": seats}
	t.eq(settle.call(P.bid(1, "team:1", id, 400000, 1, "reserve"), P.bid(2, "team:2", id, 1000000, 1, "titular"), teams, [1000, 1000]), ["outbid", ""],
			"titular vence, mesmo contra reputação 60 (a razão pelo papel inverteria)")
	t.eq(settle.call(P.bid(1, "team:1", id, 1000000, 1, "reserve"), P.bid(2, "team:2", id, 1000000, 1, "titular"), {"team:1": seats, "team:2": seats}, [1001, 1000]),
			["", "outbid"], "mesmo salário: pesa só o que pesa para todos")
	t.eq(settle.call(P.bid(1, "team:1", id, 999999, 1, "titular"), P.bid(2, "team:2", id, 400000, 1, "reserve"), teams, []), ["below_asking", ""], "cada um cobre o pedido do seu papel")
	var full := {"vacancies": {Roster.group_id("titular"): 0, Roster.group_id("reserve"): 2}}
	t.eq(settle.call(P.bid(1, "team:1", id, 2000000, 1, "titular"), P.bid(2, "team:2", id, 1000000, 1, "titular"), {"team:1": full, "team:2": seats}, [1000, 1000]),
			["roster_full", ""], "sem lugar no elenco, a próxima é avaliada")


func test_texts(t) -> void:
	for table: Dictionary in LocalizationSetup.tables().values():
		for key: String in ["people.reason.roster_full", "people.reason.invalid_role", "people.reason.contract_not_found", "people.reason.contract_expired", "people.driver.role_titular", "people.driver.role_reserve",
				"people.staff.history_terminated", "people.staff.history_transferred", "economy.ledger.contract_termination", "economy.ledger.transfer_fee", "economy.ledger.transfer_income"]:
			t.is_true(not (table["MODULES"].get(key, "") as String).is_empty(), key)
