extends RefCounted
## DEV-019+020 T05 — proposta, resposta, contratação e folha na carreira (§4.5).
## Alvos das M3, M4, M5, M11 e M12.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")
const Production := preload("res://ui/composition/production_modules.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


## H5: resposta às 0h do dia seguinte, sem parar o turno (M4).
func test_answer_comes_the_next_day(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 10, 15))
	var person: Dictionary = P.available(s, P.MECHANIC, 3)[0]
	var sent := P.offer(s, person["personId"], 600000, 2)
	t.ok(sent, "enviada")
	var event: Dictionary = sent.value["events"][0]
	t.eq([event["type"], event["payload"]["personId"], event["payload"]["respondsAt"]], ["market.offer_sent", person["personId"], D.at(1, 11)], "evento do envio")
	var pending: Array = P.ask(s, "market:offers").value["pending"]
	t.eq([pending.size(), pending[0]["sentAt"], pending[0]["respondsAt"]], [1, D.at(1, 10, 15), D.at(1, 11)], "pendente até as 0h")
	t.is_true(P.available(s, P.MECHANIC, 3)[0]["offerPending"], "a lista mostra a proposta")
	t.eq(P.ask(s, "market:next_due").value, {"at": D.at(1, 11), "phase": "notice", "items": [{"key": pending[0]["id"], "mandatory": false}]}, "aviso, sem parar")
	C.go_to(s, D.at(1, 10, 23))
	t.eq([P.staff_count(s), P.answer(s, person["personId"])], [0, []], "no mesmo dia, nada")
	var turn := D.turn(s)
	t.eq([turn.value["stoppedBy"], D.now(s)], ["limit", D.at(1, 13, 23)], "o turno não para")
	t.eq([P.answer(s, person["personId"]), P.staff_count(s), P.ask(s, "market:offers").value["pending"]], [[true, null], 1, []], "aceita")
	var row: Dictionary = P.ask(s, "people:staff").value[2]["staff"][0]
	t.eq([row["personId"], row["monthlyCents"], row["startDate"], row["endSeason"], row["band"], row["attributes"]],
			[person["personId"], 600000, {"season": 1, "month": 1, "day": 11}, 2, 3, {"status": "blocked", "blockedBy": ["V2-B09"]}], "funcionário")
	var history: Dictionary = P.people(s)["persons"].filter(func(p: Dictionary) -> bool: return p["id"] == person["personId"])[0]["history"][0]
	t.eq([history["at"], history["kind"], history["data"]["contractId"]], [D.at(1, 11), "hired", row["contractId"]], "histórico")
	t.eq(P.available(s, P.MECHANIC).size(), 14, "saiu da lista de livres")


## E1: dias que restam do mês no ato e folha do próprio mês no dia 1 (M5).
func test_payroll_of_the_year(t) -> void:
	# [envio, custo imediato de 600.000 por mês, primeiro mês de folha]
	for case: Array in [[D.at(1, 10, 15), 406452, 2], [D.at(1, 31, 5), 600000, 3], [D.at(2, 27), 21429, 3], [D.at(6, 14, 9), 320000, 7], [D.at(11, 30), 600000, 13],
			[D.at(12, 30), 19355, 13]]:
		var s := P.career()
		C.go_to(s, case[0])
		var row := P.propose(s, P.MECHANIC, 3)
		C.go_to(s, D.at(case[0]["month"], case[0]["day"], 23) if case[0]["day"] == 31 else case[0])
		var before := C.ledger(s, "salary_capped").size()
		D.turn(s, 24)
		var contract: String = P.people(s)["contracts"][0]["id"]
		t.eq([before, L.entries(s, "salary_capped").slice(0, 1)], [0, [[-case[1], contract]]], "%s: parte imediata" % case[0])
		t.eq(P.payroll(s, contract), L.months(case[2], 600000), "%s: folha até dezembro" % case[0])
		C.go_to(s, D.at(12, 31, 23))
		t.eq(C.total(C.ledger(s, "salary_capped")), -(case[1] + 600000 * (13 - case[2])), "%s: total do ano" % case[0])
		t.eq(E.open(s).filter(func(k: String) -> bool: return k.begins_with("staff_contract")), [], "tudo pago")
		t.eq(row["askingMonthlyCents"], 600000, "controle")


func test_december_hire_has_no_commitment(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(12, 9, 8))
	P.propose(s, P.ADMINISTRATIVE)
	C.go_to(s, D.at(12, 10, 1))
	t.eq([P.staff_count(s), P.payroll(s, P.people(s)["contracts"][0]["id"]), C.total(C.ledger(s, "salary_other"))], [1, [], -141935], "22 de 31 dias, sem compromisso")


## Um pedido por contratação, com o tipo certo e sem `ifAffordable`.
func test_requests_to_the_economy(t) -> void:
	var s := P.career()
	var got := {}
	for function_id: String in [P.TECHNICIAN, P.COMMERCIAL]:
		P.propose(s, function_id, 2)
	var events: Array = []
	for i in 12:
		if P.staff_count(s) == 2:
			break
		events = D.step(s, D.at(1, 2)).value["events"]
	for e: Dictionary in events:
		if (e["type"] as String).begins_with("people."):
			got[e["type"]] = got.get(e["type"], []) + [e["payload"]]
	t.eq(got["people.charge_requested"].map(func(p: Dictionary) -> Array: return [p["kind"], p["amountCents"], p["referenceId"] == p["key"]]),
			[["salary_capped", 411290, true], ["salary_other", 483871, true]], "imediatas: 30 de 31 dias")
	t.eq(got["people.obligation_requested"].map(func(p: Dictionary) -> Array: return [p["kind"], p["voluntary"], p["installments"].size(), p.has("ifAffordable")]),
			[["salary_capped", false, 11, false], ["salary_other", false, 11, false]], "folhas obrigatórias")


func test_asking_salary(t) -> void:
	var s := P.career()
	var free := P.available(s, P.RACE_ENGINEER, 4)
	P.offer(s, free[0]["personId"], 2099999)
	P.offer(s, free[1]["personId"], 2100000)
	P.offer(s, free[2]["personId"], 9000000, 5)
	C.go_to(s, D.at(1, 2, 1))
	t.eq(range(3).map(func(i: int) -> Array: return P.answer(s, free[i]["personId"])), [[false, "below_asking"], [true, null], [true, null]], "um centavo abaixo é recusado (M3)")
	var paid: Array = P.people(s)["contracts"].map(func(c: Dictionary) -> Array: return [c["monthlyCents"], c["endSeason"]])
	t.eq(paid, [[2100000, 1], [9000000, 5]], "vale o oferecido")
	t.ok(P.offer(s, free[0]["personId"], 2100000), "quem recusou aceita nova proposta")
	C.go_to(s, D.at(1, 3, 1))
	t.eq([P.answer(s, free[0]["personId"]), P.ask(s, "market:offers").value["answers"].size()], [[true, null], 3], "a resposta nova substitui a anterior")


## Recusas do comando: nada muda.
func test_command_refusals(t) -> void:
	var s := P.career()
	P.hire(s, P.MECHANIC)
	var hired: String = P.people(s)["contracts"][0]["personId"]
	var free: String = P.available(s, P.MECHANIC)[0]["personId"]
	var waiting: String = P.propose(s, P.MECHANIC, 5)["personId"]
	var before := M.fingerprint(s)
	for case: Array in [[["person:1", 1, 1], "person_not_found"], [["x", 1, 1], "person_not_found"], [[hired, 250000, 1], "person_unavailable"],
			[[waiting, 1200000, 1], "offer_already_pending"], [[free, 250000, 0], "invalid_duration"], [[free, 250000, 6], "invalid_duration"],
			[[free, 0, 1], "amount_not_positive"], [[free, -5, 1], "amount_not_positive"], [[free, Int64.MAX, 1], "salary_out_of_range"],
			[[free, Int64.MAX / 11, 1], "salary_out_of_range"], [[P.available(s, P.ENGINEER)[0]["personId"], 400000, 1], "capacity_exceeded"],
			[[P.available(s, P.DRIVERS)[0]["personId"], 300000, 1], "capacity_exceeded"]]:
		t.eq(P.offer(s, case[0][0], case[0][1], case[0][2]).context.get("reason"), case[1], str(case))
	for payload: Dictionary in [{}, {"personId": free, "monthlyCents": 250000}, {"personId": free, "monthlyCents": 250000.0, "durationSeasons": 1},
			{"personId": free, "monthlyCents": 250000, "durationSeasons": 1, "x": 1}, {"personId": free, "monthlyCents": 250000, "duration": 1}]:
		t.eq(s.execute(F.cmd("market:offer", payload)).context.get("reason"), "invalid_payload", str(payload))
	t.eq(M.fingerprint(s), before, "nada mudou")
	var draft := M.session(P.registry())
	t.eq(L.why(P.offer(draft, free, 250000)), [Result.INVALID_STATE, "career_not_created"], "rascunho")


## Conferência única: a parte imediata e a folha até 31/12 (M12), no limite exato.
func test_cash_covers_the_whole_cost(t) -> void:
	# 2/1: 30/31 de 250.000 mais onze folhas.
	for case: Array in [[2991935, [true, null]], [2991934, [false, "insufficient_free_cash"]], [241935, [false, "insufficient_free_cash"]]]:
		var s := P.career()
		C.go_to(s, D.at(1, 1, 1))
		P.leave_cash(s, case[0])
		var person: String = P.propose(s, P.MECHANIC)["personId"]
		var ledger := C.ledger(s, "salary_capped").size()
		C.go_to(s, D.at(1, 2, 1))
		t.eq(P.answer(s, person), case[1], "caixa livre de %d" % case[0])
		t.eq([C.ledger(s, "salary_capped").size() - ledger, P.staff_count(s)], [1, 1] if case[1][0] else [0, 0], "recusada inteira ou contratada inteira")
	for case: Array in [[2991935, [true, null]], [2991934, [false, "cap_margin_exceeded"]]]:
		var s := P.career()
		C.go_to(s, D.at(1, 1, 1))
		P.leave_margin(s, case[0])
		var capped: String = P.propose(s, P.MECHANIC)["personId"]
		var other: String = P.propose(s, P.COMMERCIAL, 5)["personId"]
		C.go_to(s, D.at(1, 2, 1))
		t.eq([P.answer(s, capped), P.answer(s, other)], [case[1], [true, null]], "margem de %d; administração e comercial ficam fora do teto" % case[0])


## Duas respostas no mesmo instante com recursos para uma (M11).
func test_two_answers_and_resources_for_one(t) -> void:
	for cash: Array in [[2991935 * 2, [true, null]], [2991935 * 2 - 1, [false, "insufficient_free_cash"]]]:
		var s := P.career()
		C.go_to(s, D.at(1, 1, 1))
		P.leave_cash(s, cash[0])
		var one: String = P.propose(s, P.MECHANIC)["personId"]
		var two: String = P.propose(s, P.MECHANIC)["personId"]
		t.ok(D.turn(s), "o turno segue")
		t.eq([P.answer(s, one), P.answer(s, two)], [[true, null], cash[1]], "caixa para %s" % ("duas" if cash[1][0] else "uma"))
	var s := P.career()
	P.hire(s, P.TECHNICIAN, 2)
	var last: String = P.propose(s, P.TECHNICIAN, 2)["personId"]
	var late: String = P.propose(s, P.TECHNICIAN, 2)["personId"]
	t.ok(D.turn(s), "o turno segue")
	t.eq([P.answer(s, last), P.answer(s, late), P.staff_count(s)], [[true, null], [false, "capacity_exceeded"], 3], "uma vaga para duas")
	t.eq(P.propose(s, P.TECHNICIAN), {"refused": "capacity_exceeded"}, "sem vaga, o envio já é recusado")


## E8: a crise trava gastos, não salários.
func test_crisis_does_not_block_salaries(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 1, 1))
	var free: int = P.ask(s, "economy:can_charge", {"kind": "marketing", "amountCents": 1}).value["freeCashCents"]
	E.emit(s, [["obligation_requested", E.commitment("enorme", [E.due(free * 2, D.at(1, 5))])]])
	C.go_to(s, D.at(5, 1))
	t.eq(P.ask(s, "economy:can_charge", {"kind": "marketing", "amountCents": 1}).value["reason"], "financial_crisis", "em crise")
	var person: String = P.propose(s, P.MECHANIC)["personId"]
	C.go_to(s, D.at(5, 2, 1))
	t.eq(P.answer(s, person), [false, "insufficient_free_cash"], "a vencida pesa no caixa livre, não a crise")
	t.eq(P.ask(s, "economy:can_charge", {"kind": "salary_capped", "amountCents": 1}).value["reason"], "insufficient_free_cash", "o tipo de salário não cita a crise")


## Proposta em 31/12: a resposta fica para 1/1 e o turno para antes (C5).
func test_offer_on_the_last_day(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(12, 31, 3))
	var person: String = P.propose(s, P.MECHANIC)["personId"]
	t.eq(P.ask(s, "market:next_due").value["at"], D.at(1, 1, 0, 2), "0h de 1/1 da temporada seguinte")
	t.eq([D.turn(s).value["stoppedBy"], P.answer(s, person)], ["season_end", []], "o turno para em 31/12")
	t.ok(M.restore(s.capture_snapshot().value, P.registry()), "e o save abre")


## Falha de consulta ou de sorteio na resposta recusa a proposta; o turno segue (B5).
func test_failures_never_stop_the_turn(t) -> void:
	var calls := {"n": 0}
	var flaky := func(state: Dictionary) -> Result:
		calls["n"] += 1
		return Production.random_source(state) if calls["n"] == 1 else Result.failure(Result.INTERNAL_ERROR, {"reason": "x"})
	var s := M.created(P.registry([], true, flaky))
	var person: String = P.propose(s, P.MECHANIC)["personId"]
	t.ok(D.turn(s), "o turno segue")
	t.eq([P.answer(s, person), P.staff_count(s), P.market(s)["offers"]], [[false, "calculation_failed"], 0, []], "recusada com motivo")


func test_quote_and_queries(t) -> void:
	var s := P.career()
	P.hire(s, P.COMMERCIAL)
	var free: Dictionary = P.available(s, P.MECHANIC, 2)[0]
	var quote: Dictionary = P.ask(s, "market:quote", {"personId": free["personId"]}).value
	t.eq([quote["askingMonthlyCents"], quote["freeVacancies"], quote["startsAt"], quote["immediateCents"], quote["untilSeasonEndCents"]],
			[425000, 6, D.at(1, 3), 397581, 397581 + 425000 * 11], "custo de quem começa amanhã")
	t.eq([quote["payrollMonthlyCents"], quote["payrollMonthlyAfterCents"], quote["insideCap"], quote["blockedBy"]], [300000, 725000, true, null], "folha e teto")
	var engineer: Dictionary = P.available(s, P.ENGINEER)[0]
	t.eq(P.ask(s, "market:quote", {"personId": engineer["personId"]}).value["blockedBy"], "capacity_exceeded", "sem centro de pesquisa")
	t.eq(P.ask(s, "market:quote", {"personId": P.people(s)["contracts"][0]["personId"]}).value["blockedBy"], "person_unavailable", "já contratado")
	var payroll: Dictionary = P.ask(s, "people:payroll").value
	t.eq([payroll["monthlyCents"], payroll["byKind"], payroll["departments"][4]], [300000, {"salary_capped": 0, "salary_other": 300000, "salary_driver": 0},
			{"departmentId": "department:commercial", "kind": "salary_other", "monthlyCents": 300000}], "folha por departamento e classe")
	for bad: Array in [["market:list", {"x": 1}], ["market:list", {"functionId": "staff_function:x"}], ["market:list", {"functionId": 3}], ["market:offers", {"x": 1}],
			["market:quote", {}], ["market:quote", {"personId": 3}], ["market:quote", {"personId": "person:1"}], ["people:staff", {"x": 1}],
			["people:capacity", {"x": 1}], ["people:payroll", {"x": 1}], ["people:hiring", {}]]:
		t.eq(P.ask(s, bad[0], bad[1]).code, Result.INVALID_ARGUMENT, str(bad))
	var draft := M.session(P.registry())
	for type: String in ["market:list", "market:offers", "people:staff", "people:capacity", "people:payroll"]:
		t.eq(L.why(P.ask(draft, type)), [Result.INVALID_STATE, "career_not_created"], type)
	t.eq(P.ask(draft, "market:next_due").value, null, "rascunho sem vencimento (R4)")


## Toda recusa e todo rótulo novo têm texto nos dois idiomas.
func test_texts(t) -> void:
	var reasons := Resolution.REASONS + ["person_not_found", "offer_already_pending", "invalid_duration", "amount_not_positive", "salary_out_of_range"]
	var keys := range(1, 6).map(func(b: int) -> String: return "people.staff.band_%d" % b) + ["people.staff.attributes_blocked", "people.staff.history_hired"]
	for table: Dictionary in LocalizationSetup.tables().values():
		for reason: String in reasons:
			t.is_true(not (table["REASONS"].get(reason, "") as String).is_empty(), reason)
		for key: String in keys:
			t.is_true(not (table["MODULES"].get(key, "") as String).is_empty(), key)
