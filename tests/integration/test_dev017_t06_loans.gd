extends RefCounted
## DEV-017 T06 — empréstimo na carreira: contratação, parcelas no dia 1, baixa da
## vencida pela quitação, quitação antecipada, dezembro e desembolso que quita
## vencidas (§4.5, B3, B5, C3; A06, A08, A09).

const Result := preload("res://core/contracts/result.gd")
const Loans := preload("res://core/domain/economy/loans.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")
const Text := preload("res://ui/screens/app_text.gd")

const P := 60000000  # 30% da transmissão da Bronze
const FIXED := 5330927  # 12 meses


func _entry(s: RefCounted, number: int) -> Dictionary:
	return F.state(s)["finance"]["ledger"][number - 1]


func _items(s: RefCounted, index: int = 0) -> Array:
	return Loans.schedule_of(K.loans(s)[index], E.slice()["credit"])


func test_taking_a_loan(t) -> void:
	var s := K.opened(1000)
	var r := K.take(s, P)
	var loan: Dictionary = K.loans(s)[0]
	t.eq(loan, {"id": loan["id"], "principalCents": P, "termMonths": 12, "takenAt": D.at(1, 1, 1), "payments": [null, null, null, null,
			null, null, null, null, null, null, null, null], "status": "active", "repaidEntry": null}, "guardado sem cronograma")
	t.eq([E.balance(s)["cashCents"], _entry(s, F.state(s)["finance"]["ledger"].size())["kind"]], [P + 1000, "loan_disbursement"], "principal na hora")
	t.eq(E.log_of(s).filter(func(e: Array) -> bool: return e[0] == "loan_taken"),
			[["loan_taken", {"loanId": loan["id"], "principalCents": P, "termMonths": 12, "installmentCents": FIXED}]], "evento")
	t.is_true(r.value["events"].any(func(e: Dictionary) -> bool: return e["type"] == "economy.loan_taken"), "publicado")
	var owed: Array = K.ask(s, "obligations").value
	t.eq(owed.map(func(o: Dictionary) -> Array: return [o["key"], o["installment"], o["dueAt"], o["phase"], o["requester"], o["voluntary"], o["stopsTurn"]]),
			range(11).map(func(i: int) -> Array: return [loan["id"], i, D.at(i + 2, 1), "installment", "economy", false, false]),
			"11 parcelas até 31/12; a de janeiro espera a virada (PEND-016-02)")
	t.eq(E.cap(s)["reservedCents"], 0, "fora do teto")


func test_installments_on_day_one(t) -> void:
	var s := K.opened(1000)
	K.take(s, P)
	C.go_to(s, D.at(1, 31, 23))
	t.eq(K.loans(s)[0]["payments"][0], null, "nada antes do dia 1")
	C.go_to(s, D.at(3, 1, 1))
	var paid: Array = K.loans(s)[0]["payments"]
	t.eq([paid.slice(2).count(null), _entry(s, paid[0])["amountCents"], _entry(s, paid[0])["month"], _entry(s, paid[1])["month"]], [10, -FIXED, 2, 3], "duas pagas, com o lançamento de cada")
	var got: Dictionary = K.ask(s, "loans").value[0]
	var items := _items(s)
	t.eq([got["balanceCents"], got["paidInstallments"], got["installmentCents"], got["interestPaidCents"], got["futureInterestCents"], got["nextInstallments"]],
			[items[1]["balanceCents"], 2, FIXED, items[0]["interestCents"] + items[1]["interestCents"], 3971127 - items[0]["interestCents"] - items[1]["interestCents"], items.slice(2)],
			"consulta: saldo, pagas, juros pagos e futuros")
	t.eq(K.ask(s, "debt_limit").value["debtCents"], items[1]["balanceCents"], "dívida pelo saldo")


## O 21.º é recusado sem mudar nada, também depois de reabrir; quitar um libera a vaga.
func test_active_loan_limit(t) -> void:
	var s := K.opened(1000)
	for n in 20:
		t.ok(K.take(s, K.MIN, 36), "%d.º" % (n + 1))
	var before: Dictionary = M.fingerprint(s)
	t.eq(K.why(K.take(s, K.MIN, 36)), [Result.INVALID_STATE, "loan_limit_reached"], "21.º")
	t.eq(M.fingerprint(s), before, "nada muda")
	t.eq(K.ask(s, "loan_quote", {"amountCents": K.MIN, "termMonths": 36}).value["reason"], "loan_limit_reached", "a cotação avisa")
	var again: Result = M.restore(s.capture_snapshot().value, K.registry())
	t.ok(again, "reabre com 20")
	t.eq(K.why(K.take(again.value, K.MIN)), [Result.INVALID_STATE, "loan_limit_reached"], "e continua recusando")
	t.ok(K.repay(s, K.loans(s)[3]["id"]), "quita um")
	t.ok(K.take(s, K.MIN), "a vaga volta")
	t.eq([K.loans(s).size(), K.why(K.take(s, K.MIN))[1]], [21, "loan_limit_reached"], "20 ativos de novo, 21 na lista")


## O Início lê a visão geral: os lançamentos de empréstimo não a derrubam e têm
## texto próprio nos dois idiomas (PEND-015-03).
func test_overview_shows_the_loan_entries(t) -> void:
	var s := K.opened(1000)
	K.take(s, P)
	C.go_to(s, D.at(2, 2))
	E.emit(s, [["income_requested", E.charge("sponsor_income", P, "cota")]])
	t.ok(K.repay(s, K.loans(s)[0]["id"]), "quitação antecipada")
	var r: Result = s.query(F.qry(H.QRY_GET_OVERVIEW))
	t.ok(r, "visão geral")
	if not r.is_ok:
		return
	var shown: Array = r.value["finance"]["ledger"].filter(func(e: Dictionary) -> bool: return e["kind"].begins_with("loan_"))
	t.eq(shown.map(func(e: Dictionary) -> Array: return [e["kind"], e["referenceNamePtBr"], e["referenceNameEn"]]),
			[["loan_disbursement", "", ""], ["loan_installment", "", ""], ["loan_prepayment", "", ""]], "sem nome de catálogo: a tela usa o tipo")
	for language: Array in [["pt_BR", "Empréstimo recebido", "Parcela de empréstimo", "Quitação antecipada de empréstimo"],
			["en", "Loan received", "Loan installment", "Early loan repayment"]]:
		Locale.set_language(language[0])
		t.eq(shown.map(func(e: Dictionary) -> String: return Text.t("economy.ledger." + e["kind"])), language.slice(1), language[0])
	Locale.set_language("pt_BR")


## Sem caixa, a parcela fica vencida e a baixa vem quando a receita a quita (B5).
func test_late_installment_is_marked_when_settled(t) -> void:
	var s := K.opened(0)
	K.take(s, P)
	K.owe(s, "gasto", P, D.at(1, 20))
	C.go_to(s, D.at(2, 5))
	t.eq([E.open(s, "overdue"), K.loans(s)[0]["payments"][0], E.balance(s)["cashCents"]], [[K.loans(s)[0]["id"] + "#0"], null, 0], "vencida, sem baixa")
	var saved: Dictionary = s.capture_snapshot().value
	t.ok(M.restore(saved, K.registry()), "save com parcela vencida")
	E.emit(s, [["income_requested", E.charge("sponsor_income", FIXED + 10, "cota")]])
	var entry := _entry(s, K.loans(s)[0]["payments"][0])
	t.eq([entry["kind"], entry["amountCents"], entry["day"], E.open(s, "overdue"), E.section(s)["nextMilestoneAt"]], ["loan_installment", -FIXED, 5, [], null], "quitada em 5/2")
	t.ok(M.restore(s.capture_snapshot().value, K.registry()), "save depois da baixa")


## Paga só o saldo; as parcelas canceladas liberam o caixa que reservavam (B3).
func test_early_repayment(t) -> void:
	var s := K.opened(0)
	K.take(s, P)
	var id: String = K.loans(s)[0]["id"]
	t.is_true(E.balance(s)["freeCashCents"] < P, "o caixa livre sozinho não alcança o saldo")
	K.owe(s, "folha", 1, D.at(5, 1))
	var before := M.fingerprint(s)
	t.eq(K.why(K.repay(s, id)), [Result.INVALID_STATE, "insufficient_free_cash"], "um centavo de folha à frente impede")
	t.eq(M.fingerprint(s), before, "sem efeito")
	E.emit(s, [["income_requested", E.charge("sponsor_income", 1, "cota")]])
	t.ok(K.repay(s, id), "caixa livre + canceladas = saldo")
	var loan: Dictionary = K.loans(s)[0]
	var entry := _entry(s, loan["repaidEntry"])
	t.eq([loan["status"], entry["kind"], entry["amountCents"], entry["referenceId"], E.balance(s)["cashCents"], E.open(s)],
			["repaid", "loan_prepayment", -P, id, 1, ["folha#0"]], "sem juros; parcelas canceladas")
	t.eq([K.ask(s, "debt_limit").value["debtCents"], K.ask(s, "loans").value[0]["futureInterestCents"], K.ask(s, "loans").value[0]["nextInstallments"]], [0, 0, []], "sem dívida")
	t.eq(K.why(K.repay(s, id)), [Result.INVALID_STATE, "loan_already_repaid"], "uma vez só")
	t.ok(M.restore(s.capture_snapshot().value, K.registry()), "save quitado")


func test_repayment_after_some_installments(t) -> void:
	var s := K.opened(10000000)
	K.take(s, P)
	C.go_to(s, D.at(4, 10))
	var balance: int = _items(s)[2]["balanceCents"]
	var cash: int = E.balance(s)["cashCents"]
	K.with_cash(s, cash + 90000000)
	t.ok(K.repay(s, K.loans(s)[0]["id"]), "no meio do mês")
	t.eq(E.balance(s)["cashCents"], cash + 90000000 - balance, "exatamente o saldo, sem juros do mês nem futuros (M10)")
	t.eq(K.loans(s)[0]["payments"].count(null), 9, "as três pagas continuam")


func test_overdue_installment_blocks_repayment(t) -> void:
	var s := K.opened(0)
	K.take(s, P)
	K.owe(s, "gasto", P, D.at(1, 20))
	C.go_to(s, D.at(2, 5))
	t.eq(K.why(K.repay(s, K.loans(s)[0]["id"])), [Result.INVALID_STATE, "overdue_installments"], "vencidas primeiro")


## Os outros pedidos não alcançam as parcelas do empréstimo.
func test_installments_cannot_be_replaced_or_cancelled(t) -> void:
	var s := K.opened(0)
	K.take(s, P)
	var id: String = K.loans(s)[0]["id"]
	var before := E.open(s)
	E.emit(s, [["obligation_cancelled", {"key": id}]])
	E.emit(s, [["obligation_replaced", E.commitment(id, [E.due(1, D.at(2, 1))])]])
	t.eq(E.open(s).filter(func(k: String) -> bool: return before.has(k)).size() >= 11, true, "as 11 seguem")
	t.eq(K.ask(s, "obligations").value.filter(func(o: Dictionary) -> bool: return o["requester"] == "economy").size(), 11, "do economy")


## Dezembro: nenhuma parcela na temporada; o cronograma começa em 1/1 (E5).
func test_december(t) -> void:
	var s := K.opened(0)
	C.go_to(s, D.at(12, 1, 1))
	t.ok(K.take(s, K.MIN, 36), "contratado")
	t.eq([E.open(s), K.loans(s)[0]["payments"].size()], [[], 36], "sem obrigação registrada")
	t.eq(_items(s)[0]["dueAt"], D.at(1, 1, 0, 2), "primeira em 1/1 seguinte")
	var again: RefCounted = M.restore(s.capture_snapshot().value, K.registry()).value
	t.eq(E.section(again), E.section(s), "save aceito")
	t.ok(K.repay(s, K.loans(s)[0]["id"]), "e pode ser quitado")


## O desembolso quita vencidas, como toda entrada (C3).
func test_disbursement_settles_overdue(t) -> void:
	var s := K.opened(100)
	K.owe(s, "folha", 500, D.at(1, 3))
	C.go_to(s, D.at(1, 4))
	t.eq(E.open(s, "overdue"), ["folha#0"], "vencida")
	var events: Array = K.take(s, K.MIN).value["events"].map(func(e: Dictionary) -> String: return e["type"])
	t.eq(events, ["economy.loan_taken", "economy.overdue_settled", "economy.recovered"], "contrata e quita")
	t.eq([E.open(s, "overdue"), E.balance(s)["cashCents"], E.section(s)["nextMilestoneAt"]], [[], K.MIN - 400, null], "caixa e marco")


## A última parcela, na temporada seguinte, encerra o empréstimo (regra pura).
func test_last_installment_closes(t) -> void:
	var rules: Dictionary = E.slice()["credit"]
	var loans := [Loans.create("loan:7", P, 12, D.at(1, 5)), Loans.create("loan:9", P, 12, D.at(1, 5))]
	for i in 11:
		loans = Loans.mark_paid(loans, "loan:7", i, 50 + i)
	t.eq([loans[0]["status"], Loans.balance(loans[0], rules)], ["active", Loans.schedule_of(loans[0], rules)[11]["principalCents"]], "falta uma")
	loans = Loans.mark_paid(loans, "loan:7", 11, 61)
	t.eq([loans[0]["status"], Loans.balance(loans[0], rules), Loans.debt(loans, rules)], ["repaid", 0, P], "quitado pelas parcelas")


func test_draft_refuses(t) -> void:
	var s := M.session(K.registry())
	for r: Result in [K.take(s, K.MIN), K.repay(s, "loan:1"), K.ask(s, "loans"), K.ask(s, "debt_limit"), K.ask(s, "delinquency"),
			K.ask(s, "loan_quote", {"amountCents": K.MIN, "termMonths": 12}), K.ask(s, "monthly_report", {"season": 1, "month": 1})]:
		t.eq(r.code, Result.INVALID_STATE, "antes da equipe")
