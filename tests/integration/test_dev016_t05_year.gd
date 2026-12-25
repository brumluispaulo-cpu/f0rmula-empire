extends RefCounted
## DEV-016 T05 — uma temporada pelo TurnService com folha, manutenção,
## patrocínio, transmissão e empréstimo: o relatório de cada mês fecha com o
## razão, e a projeção mostra só o garantido (A02, A04, A05).

const Result := preload("res://core/contracts/result.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Loans := preload("res://core/domain/economy/loans.gd")
const Recurring := preload("res://core/domain/economy/recurring.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const PAYROLL := 1500000
const DEC_31 := {"season": 1, "month": 12, "day": 31}


func _hire(s: RefCounted, kind: String, amount: int) -> void:
	var plan: Dictionary = Recurring.monthly_schedule({"amountCents": amount, "startAt": D.now(s), "kind": kind}).value
	var requests := [["obligation_requested", E.commitment(kind, plan["installments"], {"kind": kind})]]
	if plan["immediateCents"] > 0:
		requests.append(["charge_requested", E.charge(kind, plan["immediateCents"], kind)])
	E.emit(s, requests)


func _month(s: RefCounted, month: int) -> Dictionary:
	return K.ask(s, "monthly_report", {"season": 1, "month": month}).value


func _until(s: RefCounted, month: int, day: int) -> void:
	while SimDate.is_before(D.now(s), {"season": 1, "month": month, "day": day}):
		if not D.turn(s, 24).is_ok:
			return


## Refaz o mês direto do razão, por outra conta.
func _expected(s: RefCounted, month: int) -> Dictionary:
	var out := {"opening": 0, "closing": 0, "in": 0, "out": 0, "net": 0, "cap": 0}
	for e: Dictionary in F.state(s)["finance"]["ledger"]:
		if e["month"] > month:
			continue
		out["closing"] += e["amountCents"]
		if LedgerKinds.KINDS[e["kind"]]["capClass"] in ["cost_cap_class:development_manufacturing_engineering", "cost_cap_class:capped_department_salaries"]:
			out["cap"] -= e["amountCents"]
		if e["month"] < month:
			out["opening"] += e["amountCents"]
			continue
		if (e["kind"] as String).begins_with("loan_"):
			out["net"] += e["amountCents"]
		elif e["amountCents"] > 0:
			out["in"] += e["amountCents"]
		else:
			out["out"] -= e["amountCents"]
	return out


func test_every_month_closes_with_the_ledger(t) -> void:
	var s := K.career()
	C.accept(s, C.offer(s, C.SLOTS[0])["id"])
	_hire(s, "salary_capped", PAYROLL)
	K.take(s, 30000000, 24)
	_until(s, 3, 10)
	_hire(s, "salary_driver", 700000)
	_hire(s, "facility_maintenance", 250000)
	E.emit(s, [["charge_requested", E.charge("development", 4000000, "peça")]])
	K.take(s, 10000000)
	_until(s, 6, 5)
	K.repay(s, K.loans(s)[1]["id"])
	_until(s, 12, 31)
	var loans := K.loans(s)
	var ledger: Array = F.state(s)["finance"]["ledger"]
	for month in range(1, 13):
		var got := _month(s, month)
		var want := _expected(s, month)
		var interest := 0
		for loan: Dictionary in loans:
			for i: Dictionary in Loans.schedule_of(loan, E.slice()["credit"]):
				var paid: Variant = loan["payments"][i["installment"]]
				if paid != null and ledger[paid - 1]["month"] == month:
					interest += i["interestCents"]
		t.eq([got["openingCashCents"], got["closingCashCents"], got["incomeCents"], got["expensesCents"], got["financing"]["netCents"], got["capSpentCents"]],
				[want["opening"], want["closing"], want["in"], want["out"] + interest, want["net"] + interest, want["cap"]], "mês %d" % month)
		t.eq(got["incomeCents"] - got["expensesCents"] + got["financing"]["netCents"], got["closingCashCents"] - got["openingCashCents"], "identidade de caixa, mês %d" % month)
		for part: Array in [["income", "incomeCents"], ["expenses", "expensesCents"]]:
			t.eq(C.total(got[part[0]]), got[part[1]], "%s somam o total, mês %d" % [part[0], month])
		t.eq(C.total(got["capClasses"]) + interest, got["expensesCents"], "classes do teto, mês %d" % month)
		t.eq([got["stage"], got["debtCents"] == null, got["pendingCents"] == null, got["capMarginCents"] == null], [null, month != 12, month != 12, month != 12],
				"dívida e reserva só no mês atual, mês %d" % month)
	t.eq(_month(s, 12)["closingCashCents"], E.balance(s)["cashCents"], "dezembro termina no caixa")
	t.eq(C.ledger(s, "salary_capped").size(), 12, "folha: 12 pagamentos na temporada")
	t.eq(C.ledger(s, "salary_capped").map(func(e: Dictionary) -> int: return e["month"]), range(1, 13), "um por mês, a de cada mês no dia 1")
	t.eq(C.ledger(s, "salary_driver")[0]["amountCents"], -roundi(700000 * 22 / 31.0), "contratação em 10/3: 22 de 31 dias")
	t.eq(C.ledger(s, "facility_maintenance").map(func(e: Dictionary) -> int: return e["month"]), range(4, 13), "manutenção a partir de abril")
	t.eq(E.open(s), [], "nada vence em 1/1 da temporada seguinte")
	var march := _month(s, 3)
	t.eq([march["financing"]["disbursedCents"], march["income"].any(func(l: Dictionary) -> bool: return (l["kind"] as String).begins_with("loan"))], [10000000, false], "empréstimo não é receita")
	t.is_true(_month(s, 4)["expenses"].any(func(l: Dictionary) -> bool: return l["kind"] == "loan_interest"), "juros nas despesas")
	t.is_true(_month(s, 6)["financing"]["prepaidCents"] > 0, "quitação no financiamento")


func test_report_of_today(t) -> void:
	var s := K.opened(100)
	K.owe(s, "a", 2 * K.MIN, D.at(1, 3))
	K.owe(s, "b", 70, D.at(6, 3))
	K.take(s, K.MIN)
	C.go_to(s, D.at(1, 4))
	var got := _month(s, 1)
	t.eq([got["pendingCents"], got["overdueCents"], got["debtCents"], got["stage"], got["capReservedCents"], got["capMarginCents"]],
			[E.balance(s)["pendingCents"], 2 * K.MIN, K.MIN, "alert", E.cap(s)["reservedCents"], E.cap(s)["marginCents"]], "situação de hoje")
	for bad: Dictionary in [{"season": 1, "month": 2}, {"season": 2, "month": 1}, {"season": 0, "month": 1}, {"season": 1, "month": 13},
			{"season": 1, "month": 1.0}, {"season": 1}, {}]:
		t.fails(K.ask(s, "monthly_report", bad), Result.INVALID_ARGUMENT, "relatório de %s" % bad)


## Só transmissão, contratos assinados e obrigações registradas (E3, M15).
func test_projection_shows_only_what_is_guaranteed(t) -> void:
	var s := K.career()
	var path := func() -> Dictionary: return K.ask(s, "projection", {"until": DEC_31}).value
	var last := func() -> int: return path.call()["days"][-1]["balanceCents"]
	var cash: int = E.balance(s)["cashCents"]
	t.is_true(C.section(s)["offers"].size() > 0, "há ofertas em aberto")
	t.eq([path.call()["guaranteedOnly"], path.call()["days"].size(), path.call()["days"][0]],
			[true, 365, {"date": {"season": 1, "month": 1, "day": 1}, "balanceCents": cash + K.BROADCAST}], "transmissão de hoje, nenhuma oferta")
	t.eq(last.call(), cash + K.BROADCAST, "nada mais até 31/12")
	C.accept(s, C.offer(s, C.SLOTS[0])["id"])
	cash = E.balance(s)["cashCents"]
	t.eq(last.call(), cash + K.BROADCAST + 88000000, "11 mensalidades; a parte final e prêmios ficam fora")
	K.owe(s, "folha", 5000, D.at(2, 1))
	K.take(s, 30000000)
	var owed: int = E.balance(s)["pendingCents"]
	t.eq(last.call(), cash + K.BROADCAST + 88000000 + 30000000 - owed, "parcelas e folha registradas")
	var before := M.fingerprint(s)
	path.call()
	t.eq(M.fingerprint(s), before, "pura")
	# O que se projeta é o que acontece, sem ação do jogador.
	var projected: Array = path.call()["days"]
	for day: Dictionary in projected.filter(func(d: Dictionary) -> bool: return d["date"]["day"] == 28 and d["date"]["month"] <= 4):
		C.go_to(s, day["date"].merged({"hour": 23}))
		t.eq(E.balance(s)["cashCents"], day["balanceCents"], "saldo em %s" % day["date"])


## A vencida sai no primeiro dia, e o limite é o dia 31/12 desta temporada (C5).
func test_projection_edges(t) -> void:
	var s := K.opened(100)
	K.owe(s, "a", 500, D.at(12, 20))
	C.go_to(s, D.at(12, 31, 5))
	t.eq(K.ask(s, "projection", {"until": DEC_31}).value["days"].map(func(d: Dictionary) -> int: return d["balanceCents"]), [-400], "vencida descontada hoje")
	t.fails(K.ask(s, "projection", {"until": {"season": 2, "month": 1, "day": 1}}), Result.INVALID_ARGUMENT, "próxima temporada")
	t.fails(K.ask(s, "projection", {"until": {"season": 1, "month": 12, "day": 30}}), Result.INVALID_ARGUMENT, "ontem")
