extends RefCounted
## DEV-021 T06 — rescisão na carreira (§4.4). Alvos das M8 e M12.

const Result := preload("res://core/contracts/result.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


## Um mecânico (ou titular) por US$ 10.000 e o contrato dele.
func _hired(role: String = "", seasons: int = 1) -> Array:
	var s := P.career()
	if role == "":
		P.offer(s, P.available(s, P.MECHANIC)[0]["personId"], 1000000, seasons)
	else:
		P.offer_driver(s, P.drivers(s, P.ROOKIE)[0]["personId"], role, 1000000, seasons)
	C.go_to(s, D.at(1, 2, 1))
	return [s, P.people(s)["contracts"][0]]


func _quote(s: RefCounted, id: String) -> Dictionary:
	return P.ask(s, "people:terminate_quote", {"contractId": id}).value


## B3 e R4: caixa de 65.000 com 60.000 presos na folha paga a multa de 16.333,33 só
## porque a folha é cancelada antes.
func test_frees_the_payroll_before_charging(t) -> void:
	for role: String in ["", "titular"]:
		var made := _hired(role)
		var s: RefCounted = made[0]
		var contract: Dictionary = made[1]
		C.go_to(s, D.at(6, 15, 9))
		P.leave_cash(s, 500000)
		t.eq(P.payroll(s, contract["id"]), L.months(7, 1000000), "60.000 de folha em aberto")
		var quote := _quote(s, contract["id"])
		t.eq(quote, {"contractId": contract["id"], "personId": contract["personId"], "penaltyCents": 1633333, "cancelledPayrollCents": 6000000, "overdueCents": 0,
				"freeCashCents": 500000, "freeCashAfterCents": 4866667, "blockedBy": null}, "cotação")
		var cash: int = E.balance(s)["cashCents"]
		var done := P.terminate(s, contract["id"])
		t.ok(done, "aceita")
		t.eq(done.value["events"].map(func(e: Dictionary) -> String: return e["type"]), ["people.obligation_cancelled", "people.charge_requested", "economy.charged"],
				"cancela antes de cobrar (M12)")
		t.eq([cash - E.balance(s)["cashCents"], P.ask(s, "economy:can_charge", {"kind": "marketing", "amountCents": 1}).value["freeCashCents"]], [1633333, 4866667], "multa e caixa livre, como na cotação")
		t.eq([P.payroll(s, contract["id"]), P.people(s)["contracts"]], [[], []], "sem folha (M8) e sem contrato")
		t.eq(L.entries(s, "contract_termination"), [[-1633333, contract["id"]]], "lançamento")
		var person: Dictionary = P.people(s)["persons"].filter(func(p: Dictionary) -> bool: return p["id"] == contract["personId"])[0]
		t.eq(person["history"][-1], {"at": D.at(6, 15, 9), "kind": "terminated", "data": {"teamId": "team:1", "contractId": contract["id"], "penaltyCents": 1633333}}, "histórico")
		var list: Array = P.available(s, P.MECHANIC) if role == "" else P.drivers(s)
		t.is_true(list.any(func(p: Dictionary) -> bool: return p["personId"] == contract["personId"]), "livre de novo")
		var again: RefCounted = M.restore(s.capture_snapshot().value, P.registry()).value
		for one: RefCounted in [s, again]:
			E.emit(one, [["income_requested", E.charge("sponsor_income", 100000000, "aporte")]])
			t.ok(P.offer(one, contract["personId"], 1000000, 2) if role == "" else P.offer_driver(one, contract["personId"], "reserve", 1000000, 2), "nova proposta")
			C.go_to(one, D.at(6, 16, 1))
			t.eq(P.contract(one, contract["personId"])["endSeason"], 2, "recontratado")
			t.ok(M.restore(one.capture_snapshot().value, P.registry()), "e o save abre com o histórico inteiro")
		t.eq(again.capture_snapshot().value, s.capture_snapshot().value, "mesmo futuro depois de reabrir (A10)")


## Fora do teto para todas as funções (K2, R7).
func test_outside_the_cap(t) -> void:
	var made := _hired()
	var s: RefCounted = made[0]
	var before := P.ask(s, "economy:can_charge", {"kind": "salary_capped", "amountCents": 1}).value["freeMarginCents"] as int
	var pending := 11000000
	t.ok(P.terminate(s, made[1]["id"]), "rescinde")
	t.eq(P.ask(s, "economy:can_charge", {"kind": "salary_capped", "amountCents": 1}).value["freeMarginCents"] - before, pending, "só a folha cancelada volta à margem")


## O `economy` recusa: nada muda (A07).
func test_refused_by_the_economy(t) -> void:
	var made := _hired("", 5)
	var s: RefCounted = made[0]
	P.leave_cash(s, 0)
	var id: String = made[1]["id"]
	var before := M.fingerprint(s)
	var quote := _quote(s, id)
	t.eq([quote["penaltyCents"], quote["cancelledPayrollCents"], quote["blockedBy"]], [14991935, 11000000, "insufficient_free_cash"], "5 temporadas: a multa passa da folha liberada")
	var r := P.terminate(s, id)
	t.eq([r.is_ok, L.deep(r), M.fingerprint(s) == before], [false, "insufficient_free_cash", true], "desfaz tudo")
	E.emit(s, [["income_requested", E.charge("sponsor_income", 14991935 - 11000000 - 1, "quase")]])
	t.eq([_quote(s, id)["blockedBy"], P.terminate(s, id).is_ok], ["insufficient_free_cash", false], "falta um centavo")
	E.emit(s, [["income_requested", E.charge("sponsor_income", 1, "exato")]])
	t.eq([_quote(s, id)["blockedBy"], P.terminate(s, id).is_ok], [null, true], "o exato")


## C4: o salário vencido continua devido depois do contrato, e o save abre.
func test_overdue_salary_stays(t) -> void:
	var made := _hired("titular")
	var s: RefCounted = made[0]
	var id: String = made[1]["id"]
	C.go_to(s, D.at(1, 15))
	E.emit(s, [["obligation_requested", E.commitment("tudo", [E.due(E.balance(s)["cashCents"], D.at(1, 20))])]])
	C.go_to(s, D.at(2, 3))
	t.is_true(E.open(s, "overdue").has(id + "#0"), "a folha de fevereiro venceu")
	t.eq([_quote(s, id)["overdueCents"], _quote(s, id)["blockedBy"]], [1000000, "insufficient_free_cash"], "sem caixa para a multa")
	var before := M.fingerprint(s)
	t.eq([P.terminate(s, id).is_ok, M.fingerprint(s) == before], [false, true], "recusada inteira")
	# O mesmo save com o contrato já encerrado e a folha vencida ainda em aberto.
	var ended := (s.capture_snapshot().value as Dictionary).duplicate(true)
	var people: Dictionary = ended["payload"]["modules"]["people"]["data"]
	people["persons"].filter(func(p: Dictionary) -> bool: return p["id"] == made[1]["personId"])[0]["history"].append(
			{"at": D.at(2, 2), "kind": "terminated", "data": {"teamId": "team:1", "contractId": id, "penaltyCents": 2741935}})
	people["contracts"] = []
	var economy: Dictionary = ended["payload"]["modules"]["economy"]["data"]
	economy["obligations"] = economy["obligations"].filter(func(o: Dictionary) -> bool: return o["key"] != id or o["status"] == "overdue")
	var opened := M.restore(ended, P.registry())
	t.ok(opened, "contrato encerrado com salário vencido é um save válido")
	t.is_true(E.open(opened.value, "overdue").has(id + "#0"), "e continua devido")


## Nas regras puras: cancelar a chave tira só o pendente (C4).
func test_cancellation_keeps_the_overdue(t) -> void:
	var owed := func(number: int, status: String) -> Dictionary: return {"id": "obligation:%d" % number, "key": "staff_contract:9", "installment": number, "requester": "people",
			"kind": "salary_driver", "voluntary": false, "amountCents": 10, "dueAt": D.at(number, 1), "phase": "payroll", "stopsTurn": false, "status": status}
	var team := {"cashCents": 5, "ledger": [], "categoryId": "category:f3000", "nextEntityId": 50, "section": Obligations.empty_section().merged(
			{"obligations": [owed.call(1, "overdue"), owed.call(2, "pending"), owed.call(3, "pending")]}, true)}
	var left: Array = TeamEconomy.cancel(team, "people", {"key": "staff_contract:9"}).value["section"]["obligations"]
	t.eq(left.map(func(o: Dictionary) -> String: return o["id"]), ["obligation:1"], "a vencida fica")


func test_refusals_and_draft(t) -> void:
	var made := _hired()
	var s: RefCounted = made[0]
	var before := M.fingerprint(s)
	for case: Array in [[{}, "invalid_payload"], [{"contractId": 3}, "invalid_payload"], [{"contractId": made[1]["id"], "x": 1}, "invalid_payload"], [{"contractId": "staff_contract:1"}, "contract_not_found"]]:
		t.eq(s.execute(F.cmd("people:terminate", case[0])).context.get("reason"), case[1], str(case[0]))
	for params: Dictionary in [{}, {"contractId": 1}, {"contractId": "staff_contract:1"}]:
		t.eq(P.ask(s, "people:terminate_quote", params).code, Result.INVALID_ARGUMENT, str(params))
	t.eq(M.fingerprint(s), before, "nada mudou")
	t.eq(L.why(P.terminate(M.session(P.registry()), "staff_contract:1")), [Result.INVALID_STATE, "career_not_created"], "rascunho")
	t.ok(P.terminate(s, made[1]["id"]), "rescinde")
	t.eq(P.terminate(s, made[1]["id"]).context.get("reason"), "contract_not_found", "duas vezes, não")


## E8: a crise não trava a rescisão. Mas toda vencida é maior que o caixa, e aí o
## caixa livre não paga a multa nem com a folha liberada (PEND-021-02).
func test_crisis_is_not_the_reason(t) -> void:
	var made := _hired("titular")
	var s: RefCounted = made[0]
	var free: int = P.ask(s, "economy:can_charge", {"kind": "marketing", "amountCents": 1}).value["freeCashCents"]
	E.emit(s, [["obligation_requested", E.commitment("enorme", [E.due(free * 2, D.at(1, 5))])]])
	C.go_to(s, D.at(5, 1))
	t.eq(P.ask(s, "economy:can_charge", {"kind": "marketing", "amountCents": 1}).value["reason"], "financial_crisis", "em crise")
	t.eq([_quote(s, made[1]["id"])["blockedBy"], L.deep(P.terminate(s, made[1]["id"]))], ["insufficient_free_cash", "insufficient_free_cash"], "o motivo é o caixa")


## A multa e as taxas de transferência são só imediatas: não viram parcela.
func test_kinds_are_immediate_only(t) -> void:
	var s := P.career()
	for kind: String in ["contract_termination", "transfer_fee", "transfer_income"]:
		var request := E.commitment(kind, [E.due(100, D.at(2, 1))]).merged({"kind": kind}, true)
		var before := M.fingerprint(s)
		t.eq([E.emit(s, [["obligation_requested", request]]).is_ok, M.fingerprint(s) == before], [false, true], kind)
	for kind: String in ["contract_termination", "transfer_fee"]:
		t.eq(P.ask(s, "economy:can_charge", {"kind": kind, "amountCents": 1}).value["allowed"], true, "%s: à vista, sim" % kind)


## Quem saiu devolve a vaga: na equipe cheia, outro entra.
func test_frees_the_seat(t) -> void:
	var s := P.career()
	P.hire_driver(s, P.RESERVE, 2)
	t.eq(P.propose_driver(s, P.RESERVE), {"refused": "roster_full"}, "cheio")
	t.ok(P.terminate(s, P.people(s)["contracts"][0]["id"]), "rescinde")
	P.hire_driver(s, P.RESERVE)
	t.eq([P.staff_count(s), P.ask(s, "people:drivers").value.size()], [2, 2], "e outro ocupa o lugar")


## Em 31/12 do último ano ainda há um dia a pagar.
func test_last_day(t) -> void:
	var made := _hired()
	C.go_to(made[0], D.at(12, 31, 23))
	t.ok(P.terminate(made[0], made[1]["id"]), "rescinde")
	t.eq(L.entries(made[0], "contract_termination"), [[-8065, made[1]["id"]]], "multa positiva (A06)")
