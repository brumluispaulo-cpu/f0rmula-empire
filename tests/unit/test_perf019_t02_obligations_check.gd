extends RefCounted
## PERF-019 T02 — a conferência das obrigações, mais leve, dá os mesmos
## resultados da cópia congelada da anterior: aceite, código, motivo e campo, com
## dados íntegros, com um defeito e com vários ao mesmo tempo (a ordem em que os
## defeitos são achados também é contrato).

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const Reference := preload("res://tests/fixtures/economy_perf019/obligations_reference.gd")

const TODAY := {"season": 1, "month": 3, "day": 10}
const NEXT_ENTITY := 1000
const SEEDS: Array[int] = [19, 20261225]
const ROUNDS := 1500
const REASONS: Array[String] = ["", "economy_section_shape", "obligation_shape", "obligation_id_invalid", "obligation_identity_invalid",
		"obligation_kind_invalid", "obligation_phase_invalid", "obligation_cannot_be_mandatory", "obligation_amount_invalid",
		"obligation_due_invalid", "obligation_status_invalid", "obligation_duplicated", "obligations_overflow",
		"overdue_since_incoherent", "notice_at_invalid"]


static func _at(month: int, day: int, hour: int = 0) -> Dictionary:
	return {"season": 1, "month": month, "day": day, "hour": hour}


## Valores estranhos para cada campo; o que ninguém prevê vem de ANY.
static func _odd() -> Dictionary:
	return {
		"id": ["obligation:0", "obligation:01", "obligation:+5", "obligation: 5", "obligation:5 ", "obligation:-5", "obligation:", "obligation:999",
				"obligation:1000", "obligation:3", "loan:3", "", "obligation:999999999999999999", "obligation:9999999999999999999",
				"obligation:9223372036854775807", "OBLIGATION:3", "obligation:3.0", "obligationx3"],
		"key": ["", "a|b", "k1", "Chave", "facility_instance:3"],
		"installment": [-1, 0, 1, 2, Int64.MAX],
		"requester": ["", "staff|k1", "economy", "facilities"],
		# Sem a multa de rescisão, que esta cópia não conhece adiada: DEV-021C T09.
		"kind": LedgerKinds.KINDS.keys().filter(func(k: String) -> bool: return k != LedgerKinds.CONTRACT_TERMINATION) + LedgerKinds.BLOCKED + ["", "synthetic"],
		"voluntary": [true, false],
		"amountCents": [0, -1, 1, Int64.MAX, Int64.MAX - 100, Int64.MIN],
		"dueAt": [{}, _at(2, 29), _at(3, 10), _at(3, 9, 23), _at(13, 1), _at(3, 11, 24), _at(12, 31, 23), _at(0, 1), {"season": 1, "month": 3, "day": 11},
				_at(4, 1).merged({"minute": 0}), {"season": 1.0, "month": 4, "day": 1, "hour": 0}, _at(4, 1).merged({"season": 0}, true),
				_at(4, 1).merged({"season": 2}, true), {"hour": 0, "day": 1, "month": 4, "season": 1}, {1: 1, 2: 4, 3: 1, 4: 0}],
		"phase": ["", "payroll", "maintenance", "installment", "construction", "monthly_decision", "notice", "income"],
		"stopsTurn": [true, false],
		"status": ["pending", "overdue", "paid", ""],
	}


const ANY := [null, 1, 1.0, "x", &"payroll", &"obligation:3", true, [], {}]


## Seção íntegra: `count` obrigações de poucos compromissos, algumas vencidas.
func _section(random: RandomNumberGenerator, count: int) -> Dictionary:
	var kinds: Array = LedgerKinds.KINDS.keys().filter(func(k: String) -> bool:
		return LedgerKinds.KINDS[k]["sign"] == LedgerKinds.EXPENSE and LedgerKinds.KINDS[k]["phase"] != "")
	var list: Array = []
	var late := false
	for i in count:
		var kind: String = kinds[random.randi_range(0, kinds.size() - 1)]
		var overdue := random.randi_range(0, 5) == 0
		late = late or overdue
		list.append({"id": "obligation:%d" % (i * 3 + 1), "key": "k%d" % random.randi_range(0, 2), "installment": i, "requester": "staff",
				"kind": kind, "voluntary": random.randi_range(0, 1) == 0 or not LedgerKinds.KINDS[kind]["canBeMandatory"],
				"amountCents": random.randi_range(1, 9999), "dueAt": _at(3, 5, random.randi_range(0, 23)) if overdue else _at(4, random.randi_range(1, 30)),
				"phase": LedgerKinds.KINDS[kind]["phase"], "stopsTurn": random.randi_range(0, 1) == 0, "status": "overdue" if overdue else "pending"})
	return {"obligations": list, "overdueSince": _at(3, 1) if late else null, "noticeAt": _at(3, 12) if random.randi_range(0, 2) == 0 else null,
			"loans": [], "nextMilestoneAt": null}


func _break(random: RandomNumberGenerator, section: Dictionary, odd: Dictionary) -> void:
	var pick := func(options: Array) -> Variant: return options[random.randi_range(0, options.size() - 1)]
	var list: Variant = section.get("obligations")
	var where := random.randi_range(0, 19)
	if where == 0:
		section.erase(pick.call(Obligations.SECTION_KEYS))
	elif where == 1:
		section[pick.call(["extra", "obligations"])] = pick.call(ANY)
	elif where == 2:
		section[pick.call(["overdueSince", "noticeAt"])] = pick.call([null, 5, _at(3, 5, 12), _at(3, 9, 23), _at(3, 10), _at(2, 30), "hoje"])
	elif typeof(list) == TYPE_ARRAY and not list.is_empty():
		var i := random.randi_range(0, list.size() - 1)
		if typeof(list[i]) != TYPE_DICTIONARY or list[i].is_empty():
			return
		var field: String = pick.call(odd.keys())
		match where:
			3:
				list[i] = pick.call(ANY)
			4:
				list[i].erase(field)
			5:
				list[i]["extra"] = 1
			6, 7:
				list[i][field] = pick.call(ANY)
			8, 9:
				list.append(list[i].merged({"id": "obligation:%d" % random.randi_range(1, 40)}, true))
			10:
				list.append(list[i].merged({"installment": random.randi_range(0, 9)}, true))
			11:  # mudanças que só juntas passam das primeiras conferências
				list[i].merge({"kind": "marketing", "phase": "monthly_decision", "voluntary": false}, true)
			_:
				list[i][field] = pick.call(odd[field])


func test_same_answer_as_the_previous_check(t) -> void:
	var seen := {}
	var odd := _odd()
	for seed_value in SEEDS:
		var random := RandomNumberGenerator.new()
		random.seed = seed_value
		for n in ROUNDS:
			var section := _section(random, random.randi_range(0, 8))
			for _defect in random.randi_range(0, 3):
				_break(random, section, odd)
			var before := var_to_bytes(section)
			var got := Obligations.check_section(section, TODAY, NEXT_ENTITY)
			var expected := Reference.check_section(section, TODAY, NEXT_ENTITY)
			seen[str(expected.context.get("reason", ""))] = true
			if var_to_bytes([got.code, got.value, got.context]) != var_to_bytes([expected.code, expected.value, expected.context]) \
					or var_to_bytes(section) != before:
				t.eq([got.code, got.context], [expected.code, expected.context], "semente %d, rodada %d: %s" % [seed_value, n, section])
				return
	var reasons := seen.keys()
	reasons.sort()
	var all := REASONS.duplicate()
	all.sort()
	t.eq(reasons, Array(all), "a sequência passa por todos os motivos, e por seções íntegras")


## Combinações que o sorteio pode não formar: um par de obrigações, a segunda
## alterada para coincidir com a primeira em tudo menos um ponto.
func test_pairs_that_almost_match(t) -> void:
	var first := {"id": "obligation:1", "key": "k", "installment": 0, "requester": "staff", "kind": "salary_other", "voluntary": false,
			"amountCents": 5, "dueAt": _at(4, 1), "phase": "payroll", "stopsTurn": false, "status": "pending"}
	for c: Array in [["", {"requester": "facilities"}], ["", {"key": "k2"}], ["", {"installment": 1}], ["obligation_duplicated", {}],
			["obligation_duplicated", {"id": "obligation:1", "key": "k2"}],
			["obligation_due_invalid", {"key": "k2", "dueAt": {"season": 1, "month": 4.0, "day": 1, "hour": 0}}],
			["obligation_phase_invalid", {"key": "k2", "kind": "loan_prepayment", "phase": "", "voluntary": true}]]:
		var section := {"obligations": [first, first.merged({"id": "obligation:2"}, true).merged(c[1], true)], "overdueSince": null,
				"noticeAt": null, "loans": [], "nextMilestoneAt": null}
		var got := Obligations.check_section(section, TODAY, NEXT_ENTITY)
		var expected := Reference.check_section(section, TODAY, NEXT_ENTITY)
		t.eq([got.context.get("reason", ""), got.context], [c[0], expected.context], str(c[1]))


## A soma é usada fora da conferência, com listas vazias, parciais e no limite.
func test_total_keeps_the_checked_sum(t) -> void:
	for amounts: Array in [[], [5], [1, 2, 3], [Int64.MAX], [Int64.MAX, 1], [1, Int64.MAX], [Int64.MAX - 5, 5], [Int64.MAX - 5, 6], [Int64.MAX, -1, 1],
			[Int64.MAX, -1, 2], [-5, 3], [Int64.MIN, -1], [Int64.MIN, Int64.MAX, 1, 0]]:
		var list := amounts.map(func(a: int) -> Dictionary: return {"amountCents": a})
		var got := Obligations.total(list)
		var expected := Reference.total(list)
		t.eq([got.code, got.value, got.context], [expected.code, expected.value, expected.context], str(amounts))
