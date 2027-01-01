extends RefCounted
## DEV-027B T02 — `economy:movements`: um ano com todos os tipos do razão, soma igual à
## variação do caixa, agrupamento por dia e tipo e a ordem. M15, M16 e M38.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Queries := preload("res://modules/economy/cashflow/cashflow_queries.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


static func _month(s: RefCounted, month: int) -> Result:
	return K.ask(s, "movements", {"season": 1, "month": month})


## Refaz o mês direto do razão, por outra conta: o último índice de cada grupo dá a ordem.
static func _expected(ledger: Array, month: int) -> Array:
	var rows: Array = []
	for day in range(31, 0, -1):
		var mine: Array = range(ledger.size()).filter(func(i: int) -> bool: return ledger[i]["month"] == month and ledger[i]["day"] == day)
		var kinds := {}
		for i: int in mine:
			kinds[ledger[i]["kind"]] = i  # fica o maior
		var ordered := kinds.keys()
		ordered.sort_custom(func(a: String, b: String) -> bool: return kinds[a] > kinds[b])
		for kind: String in ordered:
			var of_kind: Array = mine.filter(func(i: int) -> bool: return ledger[i]["kind"] == kind)
			rows.append({"day": day, "kind": kind, "count": of_kind.size(),
					"amountCents": of_kind.reduce(func(sum: int, i: int) -> int: return sum + ledger[i]["amountCents"], 0)})
	return rows


func test_a_year_with_every_kind(t) -> void:
	var s := K.career()
	C.go_to(s, D.at(1, 1, 1))
	E.emit(s, [["income_requested", E.charge("sponsor_income", 100000000, "aporte")]])
	for slot in [0, 1, 2]:
		C.accept(s, C.offer(s, C.SLOTS[slot])["id"])
	K.take(s, 30000000)
	K.take(s, K.MIN)
	var kinds: Array = LedgerKinds.KINDS.keys().filter(func(k: String) -> bool: return not LedgerKinds.INTERNAL.has(k))
	for month in range(2, 13):
		C.go_to(s, D.at(month, 7, 5))
		for kind: String in kinds:
			var income: bool = LedgerKinds.KINDS[kind]["sign"] == LedgerKinds.INCOME
			for times in 1 + month % 3:
				t.ok(E.emit(s, [["income_requested" if income else "charge_requested", E.charge(kind, 1000 + month, "%s:%d:%d" % [kind, month, times])]]), "%s em %d" % [kind, month])
		if month == 6:
			t.ok(K.repay(s, K.loans(s)[1]["id"]), "quitação")
	C.go_to(s, D.at(12, 30))
	var ledger: Array = F.state(s)["finance"]["ledger"]
	var seen := {}
	for e: Dictionary in ledger:
		seen[e["kind"]] = true
	t.eq(LedgerKinds.KINDS.keys().filter(func(k: String) -> bool: return not seen.has(k)), LedgerKinds.RIVAL_ONLY, "todos os tipos no razão, menos o que só uma rival tem (DEV-025B)")
	var before := M.fingerprint(s)
	for month in range(1, 13):
		var rows: Array = _month(s, month).value
		var report: Dictionary = K.ask(s, "monthly_report", {"season": 1, "month": month}).value
		t.eq(rows, _expected(ledger, month), "mês %d" % month)
		t.eq(C.total(rows), report["closingCashCents"] - report["openingCashCents"], "variação do caixa, mês %d" % month)
		t.eq(rows.reduce(func(sum: int, r: Dictionary) -> int: return sum + r["count"], 0), ledger.filter(func(e: Dictionary) -> bool: return e["month"] == month).size(), "nenhum de fora, mês %d" % month)
	t.eq(M.fingerprint(s), before, "a consulta não muda o estado")


## A, B, A: o grupo de A tem o lançamento mais novo do dia.
func test_interleaved_kinds(t) -> void:
	var s := K.opened(100000)
	C.go_to(s, D.at(3, 4))
	for kind: String in ["marketing", "development", "marketing"]:
		E.emit(s, [["charge_requested", E.charge(kind, 10, kind)]])
	C.go_to(s, D.at(3, 6))
	E.emit(s, [["charge_requested", E.charge("development", 7, "x")]])
	t.eq(_month(s, 3).value, [{"day": 6, "kind": "development", "count": 1, "amountCents": -7}, {"day": 4, "kind": "marketing", "count": 2, "amountCents": -20},
			{"day": 4, "kind": "development", "count": 1, "amountCents": -10}], "o mais novo primeiro")
	t.eq(_month(s, 2).value, [], "mês vazio")


func test_only_available_months(t) -> void:
	var s := K.opened(100)
	C.go_to(s, D.at(2, 4))
	for params: Dictionary in [{"season": 1, "month": 3}, {"season": 2, "month": 1}, {"season": 0, "month": 1}, {"season": 1, "month": 13}, {"season": 1, "month": 1.0}, {"season": 1}, {}]:
		t.eq(K.why(K.ask(s, "movements", params)), K.why(K.ask(s, "monthly_report", params)), "%s: como o relatório" % params)
	t.eq(K.why(_month(s, 3)), [Result.INVALID_ARGUMENT, "month_not_available"], "futuro")
	t.eq(K.why(M.session(K.registry()).query(F.qry("economy:movements", {"season": 1, "month": 1}))), [Result.INVALID_STATE, "career_not_created"], "antes da equipe")
	# Aberta em 10 de junho: o razão começa lá.
	var team := K.team({"ledger": [{"entry": 1, "season": 1, "month": 6, "day": 10, "kind": "investor_capital", "amountCents": 5}]})
	var view := {"career": D.at(8, 2)}
	t.eq(Queries.movements(view, team, {"season": 1, "month": 6}).value, [{"day": 10, "kind": "investor_capital", "count": 1, "amountCents": 5}], "mês da criação")
	t.eq(Queries.movements(view, team, {"season": 1, "month": 7}).value, [], "sem movimento")
	t.eq(K.why(Queries.movements(view, team, {"season": 1, "month": 5})), [Result.INVALID_ARGUMENT, "month_not_available"], "antes da criação")
