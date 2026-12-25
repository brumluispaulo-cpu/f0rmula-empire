extends RefCounted
## DEV-016 T01 — vencimentos recorrentes: folha cheia no dia 1, proporcional no
## ato em cada dia de meses de 28, 30 e 31 dias, e manutenção a partir do dia 1
## seguinte (E1, E2; A02, A03).

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Recurring := preload("res://core/domain/economy/recurring.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


func _plan(amount: Variant, start: Variant, kind: Variant = "salary_other") -> Result:
	return Recurring.monthly_schedule({"amountCents": amount, "startAt": start, "kind": kind})


func test_full_season_payroll(t) -> void:
	var got: Dictionary = _plan(310000, D.at(1, 1)).value
	t.eq(got["immediateCents"], 310000, "contratação em 1/1: janeiro inteiro no ato")
	t.eq(got["installments"].map(func(i: Dictionary) -> Array: return [i["dueAt"], i["amountCents"], i["phase"], i["stopsTurn"]]),
			range(2, 13).map(func(m: int) -> Array: return [D.at(m, 1), 310000, "payroll", false]),
			"1/2 a 1/12: com a do ato, 12 meses numa temporada; nada em 1/1 da seguinte")


func test_prorated_on_every_day(t) -> void:
	for month_length: Array in [[2, 28], [4, 30], [3, 31]]:
		var month: int = month_length[0]
		var length: int = month_length[1]
		for amount: int in [length * 1000, 100001, 1]:
			for day in range(1, length + 1):
				var left := length - day + 1  # conta o dia da contratação
				var exact := (2 * amount * left + length) / (2 * length)  # mais próximo; meio sobe
				t.eq(_plan(amount, D.at(month, day, 9)).value["immediateCents"], exact, "%d em %d/%d" % [amount, day, month])
	t.eq(_plan(3100, D.at(3, 31, 23)).value["immediateCents"], 100, "último dia: um dia de salário")
	t.eq(_plan(3000, D.at(4, 16)).value["immediateCents"], 1500, "16 de 30: metade")


func test_december_and_season(t) -> void:
	t.eq(_plan(3100, D.at(12, 1)).value, {"immediateCents": 3100, "installments": []}, "dezembro: só o ato")
	t.eq(_plan(3100, D.at(11, 20, 0, 4)).value["installments"].map(func(i: Dictionary) -> Dictionary: return i["dueAt"]),
			[D.at(12, 1, 0, 4)], "nunca passa de 31/12 da temporada em que começa")


func test_maintenance(t) -> void:
	for day in [1, 15, 28]:
		var got: Dictionary = _plan(5000, D.at(2, day, 12), "facility_maintenance").value
		t.eq(got["immediateCents"], 0, "término em %d/2: nada no ato" % day)
		t.eq([got["installments"].size(), got["installments"][0]], [10, E.due(5000, D.at(3, 1), "maintenance")], "a partir de 1/3")
	t.eq(_plan(5000, D.at(12, 1), "facility_maintenance").value, {"immediateCents": 0, "installments": []}, "término em dezembro")


func test_refusals(t) -> void:
	for case: Array in [[0, D.at(1, 1), "salary_other", "amount_not_positive"], [-1, D.at(1, 1), "salary_other", "amount_not_positive"],
			[1.0, D.at(1, 1), "salary_other", "amount_not_positive"], [1, D.at(1, 1), "marketing", "kind_not_recurring"],
			[1, D.at(1, 1), "loan_installment", "kind_not_recurring"], [1, D.at(1, 1), "sponsor_income", "ledger_kind_wrong_direction"],
			[1, D.at(1, 1), "academy", "unknown_ledger_kind"]]:
		var r := _plan(case[0], case[1], case[2])
		t.eq([r.code, r.context.get("reason")], [Result.INVALID_ARGUMENT, case[3]], str(case))
	for start: Variant in [null, D.at(2, 29), D.at(1, 1, 24), {"season": 1, "month": 1, "day": 1}]:
		t.is_false(_plan(1, start).is_ok, "início %s" % [start])
	t.fails(_plan(Int64.MAX, D.at(1, 2)), Result.OVERFLOW, "conta verificada")


## O resultado entra no `economy` como cobrança no ato e compromisso.
func test_registers_in_the_economy(t) -> void:
	var s := E.career()
	var start: Dictionary = D.now(s)
	for kind: String in ["salary_capped", "salary_driver", "facility_maintenance"]:
		var plan: Dictionary = _plan(1000, start, kind).value
		var requests := [["obligation_requested", E.commitment(kind, plan["installments"], {"kind": kind})]]
		if plan["immediateCents"] > 0:
			requests.append(["charge_requested", E.charge(kind, plan["immediateCents"], kind)])
		t.ok(E.emit(s, requests), kind)
	t.eq(E.open(s).size(), 33, "11 parcelas de cada")
