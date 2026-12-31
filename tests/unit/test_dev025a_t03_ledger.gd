extends RefCounted
## DEV-025A T03 — razão resumido: soma por mês e tipo, fechamento anual, forma e teto
## de gastos igual ao do razão completo.

const CostCap := preload("res://core/domain/economy/cost_cap.gd")
const Ledger := preload("res://core/domain/rivals/rival_ledger.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")

const ENTRIES := [[1, 1, "investor_capital", 900], [1, 1, "facility_purchase", -300], [1, 1, "salary_capped", -10], [1, 1, "facility_purchase", -50],
		[1, 2, "salary_capped", -10], [1, 2, "facility_maintenance", -7], [1, 2, "salary_capped", -4], [1, 12, "sponsor_income", 33]]


func _full() -> Array:
	return ENTRIES.map(func(e: Array) -> Dictionary: return {"season": e[0], "month": e[1], "day": 1, "hour": 0, "kind": e[2], "amountCents": e[3]})


func test_posts_and_totals(t) -> void:
	var empty := Ledger.empty()
	var ledger := R.condensed(_full())
	t.eq(empty, Ledger.empty(), "o razão recebido não muda")
	t.eq(ledger["season"].map(func(l: Dictionary) -> Array: return [l["month"], l["kind"], l["amountCents"]]), [[1, "investor_capital", 900],
			[1, "facility_purchase", -350], [1, "salary_capped", -10], [2, "salary_capped", -14], [2, "facility_maintenance", -7], [12, "sponsor_income", 33]], "uma linha por mês e tipo")
	t.eq([Ledger.total(ledger).value, Ledger.by_season(ledger, "salary_capped").value, Ledger.problem(ledger, D.at(12, 1))], [552, {1: -24}, ""], "somas e forma")
	t.is_true(is_same(Ledger.post(ledger, D.at(3, 1), []).value, ledger), "sem lançamento, o mesmo objeto (PERF-025)")
	var top := {"season": [{"season": 1, "month": 1, "kind": "sponsor_income", "amountCents": 9223372036854775807}], "closed": []}
	t.is_false(Ledger.post(top, D.at(1, 2), [{"kind": "sponsor_income", "amountCents": 1}]).is_ok, "estouro recusado")


func test_closing_the_season_keeps_every_cent(t) -> void:
	var ledger := R.condensed(_full())
	var closed: Dictionary = Ledger.close_season(ledger).value
	t.eq([closed["season"], closed["closed"].size(), Ledger.total(closed).value], [[], 5, 552], "uma linha por tipo, mesma soma")
	t.eq(Ledger.by_season(closed, "salary_capped").value, {1: -24}, "por temporada")
	var next: Dictionary = Ledger.post(closed, D.at(1, 1, 0, 2), [{"kind": "facility_maintenance", "amountCents": -5}]).value
	t.eq([Ledger.problem(next, D.at(1, 1, 0, 2)), Ledger.total(next).value], ["", 547], "a temporada seguinte começa outra lista")
	t.eq(Ledger.problem(next, D.at(12, 1)), "rival_ledger_order", "temporada futura recusada")


func test_malformed_ledgers(t) -> void:
	var good := R.condensed(_full())
	for case: Array in [["rival_ledger_shape", func(l: Dictionary) -> void: l.erase("closed")],
			["rival_ledger_shape", func(l: Dictionary) -> void: l["season"][0]["amountCents"] = 9.0],
			["rival_ledger_shape", func(l: Dictionary) -> void: l["season"][0]["extra"] = 1],
			["rival_ledger_order", func(l: Dictionary) -> void: l["season"].reverse()],
			["rival_ledger_order", func(l: Dictionary) -> void: l["season"][1]["kind"] = "investor_capital"],
			["rival_ledger_order", func(l: Dictionary) -> void: l["season"][0]["month"] = 0],
			["rival_ledger_order", func(l: Dictionary) -> void: l["closed"].append({"season": 1, "kind": "facility_maintenance", "amountCents": -1})],
			["rival_ledger_kind_invalid", func(l: Dictionary) -> void: l["season"][2]["amountCents"] = 10],
			["rival_ledger_kind_invalid", func(l: Dictionary) -> void: l["season"][2]["kind"] = "gift"]]:
		var bad := good.duplicate(true)
		case[1].call(bad)
		t.eq(Ledger.problem(bad, D.at(12, 1)), case[0], case[0])
	t.eq(Ledger.problem(good, D.at(11, 30)), "rival_ledger_order", "mês futuro")


func test_cost_cap_reads_the_same(t) -> void:
	for category: String in [R.BRONZE, R.SILVER, R.GOLD]:
		var ledger := R.condensed(_full())
		var full: Dictionary = CostCap.summary(E.slice(), category, _full(), [], 1, 1).value
		t.eq(CostCap.summary(E.slice(), category, Ledger.entries(ledger), [], 1, 1).value, full, "%s: corrente" % category)
		t.eq(CostCap.summary(E.slice(), category, Ledger.entries(Ledger.close_season(ledger).value), [], 1, 1).value, full, "%s: encerrada" % category)
