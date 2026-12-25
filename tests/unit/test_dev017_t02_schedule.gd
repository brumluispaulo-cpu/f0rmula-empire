extends RefCounted
## DEV-017 T02 — parcela fixa e cronograma: golden conferido com racionais
## exatos, última parcela de fechamento, positividade, overflow e o cálculo sem
## `pow` (E4, E5, O-01; A06).

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Schedule := preload("res://core/domain/economy/loan_schedule.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")

const BP := 100  # 1% ao mês
## [principal, prazo, parcela, última, juros totais], calculados fora do jogo
## com frações exatas (Python `fractions`).
const GOLDEN := [
	[1000000, 12, 88849, 88847, 66186], [1000000, 24, 47073, 47086, 129765], [1000000, 36, 33214, 33228, 195718],
	[1234567, 12, 109690, 109687, 81710], [1234567, 24, 58115, 58124, 160202], [1234567, 36, 41005, 41018, 241626],
	[60000000, 12, 5330927, 5330930, 3971127], [60000000, 24, 2824408, 2824418, 7785802], [60000000, 36, 1992859, 1992844, 11742909],
	[1500000000, 12, 133273183, 133273182, 99278195], [1500000000, 24, 70610208, 70610219, 194645003],
	[1500000000, 36, 49821465, 49821453, 293572728],
]
## Principais em que `pow(1 + i, −n)` daria um centavo diferente.
const POW_DIFFERS := [[8319658679649, 24, 391635221763], [9221809869444, 24, 434102610737], [5830031297948, 12, 517991218780],
		[1810032488847, 12, 160819194103], [9930145376057, 12, 882281388063]]


func test_golden(t) -> void:
	for g: Array in GOLDEN:
		var plan: Dictionary = Schedule.build(g[0], g[1], D.at(1, 10), BP).value
		var items: Array = plan["items"]
		var sum := func(key: String) -> int: return items.reduce(func(s: int, i: Dictionary) -> int: return s + i[key], 0)
		t.eq([plan["installmentCents"], items[-1]["amountCents"], sum.call("interestCents")], g.slice(2), "%d em %d meses" % [g[0], g[1]])
		t.eq([items.size(), sum.call("principalCents"), sum.call("amountCents"), items[-1]["balanceCents"]],
				[g[1], g[0], g[0] + g[4], 0], "soma = principal + juros; a última fecha")
		t.is_true(items.slice(0, -1).all(func(i: Dictionary) -> bool: return i["amountCents"] == g[2]), "todas iguais, menos a última")
		var balance: int = g[0]
		for i: Dictionary in items:
			var interest := (balance * BP + 5000) / 10000
			balance -= i["principalCents"]
			if i["interestCents"] != interest or i["balanceCents"] != balance or i["amountCents"] <= 0:
				t.eq([i["interestCents"], i["balanceCents"]], [interest, balance], "juros sobre o saldo, parcela %d" % i["installment"])


## A parcela nunca passa por `pow`: o último bit dele varia com a biblioteca (O-01).
func test_no_pow(t) -> void:
	for g: Array in POW_DIFFERS:
		t.ok_value(Schedule.installment_cents(g[0], g[1], BP), g[2], "%d em %d meses" % [g[0], g[1]])
	for file: String in ["loan_schedule.gd", "team_credit.gd", "loans.gd"]:
		var code := FileAccess.get_file_as_string("res://core/domain/economy/" + file)
		t.is_true(RegEx.create_from_string("\\bpow\\s*\\(|\\*\\*").search(code) == null, "%s sem potência" % file)


func test_dates(t) -> void:
	var due := func(when: Dictionary, term: int) -> Array:
		return Schedule.build(K.MIN, term, when, BP).value["items"].map(func(i: Dictionary) -> Dictionary: return i["dueAt"])
	t.eq(due.call(D.at(1, 31, 23), 12), range(2, 13).map(func(m: int) -> Dictionary: return D.at(m, 1)) + [D.at(1, 1, 0, 2)], "janeiro: dia 1 dos 12 meses seguintes")
	t.eq(due.call(D.at(12, 1), 36).slice(0, 13), range(1, 13).map(func(m: int) -> Dictionary: return D.at(m, 1, 0, 2)) + [D.at(1, 1, 0, 3)], "dezembro: só na temporada seguinte")
	t.eq(due.call(D.at(6, 15), 24)[-1], D.at(6, 1, 0, 3), "24 meses")


func test_minimum_is_always_positive(t) -> void:
	for term: int in [12, 24, 36]:
		for amount in range(K.MIN, K.MIN + 400):
			var plan := Schedule.build(amount, term, D.at(3, 3), BP)
			if not plan.is_ok or plan.value["items"].any(func(i: Dictionary) -> bool: return i["amountCents"] <= 0 or i["principalCents"] <= 0):
				t.is_true(false, "%d em %d meses" % [amount, term])
		t.is_true(true, "%d meses: 400 principais a partir do mínimo" % term)


func test_refusals(t) -> void:
	for amount: int in [0, -5]:
		t.fails(Schedule.build(amount, 12, D.at(1, 1), BP), Result.INVALID_ARGUMENT, "principal %d" % amount)
	t.fails(Schedule.build(K.MIN, 0, D.at(1, 1), BP), Result.INVALID_ARGUMENT, "sem prazo")
	t.fails(Schedule.build(1, 36, D.at(1, 1), BP), Result.INVALID_ARGUMENT, "um centavo não rende parcela")
	for amount: int in [Schedule.MAX_PRINCIPAL + 1, Int64.MAX]:
		t.fails(Schedule.build(amount, 12, D.at(1, 1), BP), Result.OVERFLOW, "acima de 2^53")
	var top := Schedule.build(Schedule.MAX_PRINCIPAL, 36, D.at(1, 1), BP)
	t.eq([top.is_ok, top.value["items"][-1]["balanceCents"]], [true, 0], "2^53 ainda fecha")
