extends RefCounted
## PERF-025 T05 — folha agregada das rivais (DP-01): cada mês soma o mesmo que os
## contratos um a um, com uma parcela por mês e classe; ainda não ligada a módulo.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Aggregate := preload("res://core/domain/economy/payroll_aggregate.gd")
const Recurring := preload("res://core/domain/economy/recurring.gd")
const Requests := preload("res://core/domain/economy/economy_requests.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")

const KINDS: Array[String] = ["salary_other", "salary_capped", "salary_driver"]


func _contract(kind: String, cents: int, start: Dictionary) -> Dictionary:
	return {"kind": kind, "monthlyCents": cents, "startAt": start}


## {kind: {immediate, mês: total}} somando os contratos um a um.
func _one_by_one(contracts: Array, now: Dictionary) -> Dictionary:
	var out := {}
	for c: Dictionary in contracts:
		var plan: Dictionary = Recurring.monthly_schedule({"amountCents": c["monthlyCents"], "startAt": now, "kind": c["kind"]}).value
		var sums: Dictionary = out.get_or_add(c["kind"], {"immediate": 0})
		if c["startAt"] == now:
			sums["immediate"] += plan["immediateCents"]
		for i: Dictionary in plan["installments"]:
			sums[i["dueAt"]["month"]] = sums.get(i["dueAt"]["month"], 0) + i["amountCents"]
	return out


func test_same_total_every_month(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 25
	for case_ in 40:
		var now := D.at(rng.randi_range(1, 12), rng.randi_range(1, 28), rng.randi_range(0, 23))
		var contracts: Array = []
		for i in rng.randi_range(1, 60):
			contracts.append(_contract(KINDS[rng.randi_range(0, 2)], rng.randi_range(1, 90000001), now if rng.randf() < 0.5 else D.at(1, 1)))
		var got: Array = Aggregate.of(contracts, now, "rival:7").value
		var sums := {}
		for c: Dictionary in got:
			sums[c["kind"]] = {"immediate": c["immediateCents"]}
			if c["commitment"] != null:
				t.ok(Requests.check_commitment(c["commitment"]), "pedido aceito pelo economy")
				t.eq(c["commitment"]["installments"].size(), 12 - now["month"], "uma parcela por mês")
				for i: Dictionary in c["commitment"]["installments"]:
					sums[c["kind"]][i["dueAt"]["month"]] = i["amountCents"]
		t.eq(sums, _one_by_one(contracts, now), "caso %d: mesmos centavos por classe e mês" % case_)
		contracts.reverse()
		t.eq(Aggregate.of(contracts, now, "rival:7").value, got, "a ordem dos contratos não importa")


func test_shape(t) -> void:
	var got: Array = Aggregate.of([_contract("salary_other", 100, D.at(1, 1)), _contract("salary_driver", 300, D.at(3, 10)),
			_contract("salary_other", 50, D.at(3, 10))], D.at(3, 10), "rival:3").value
	t.eq(got.map(func(c: Dictionary) -> Array: return [c["kind"], c["commitment"]["key"], c["commitment"]["voluntary"]]),
			[["salary_driver", "rival:3:salary_driver", false], ["salary_other", "rival:3:salary_other", false]], "um compromisso por classe")
	t.eq(got[1]["immediateCents"], 35, "no ato, só quem começa agora: 22 de 31 dias de 50")
	t.eq(got[1]["commitment"]["installments"][0], {"amountCents": 150, "dueAt": D.at(4, 1), "phase": "payroll", "stopsTurn": false}, "os dois na parcela")
	var made := Obligations.from_request(got[1]["commitment"], "rivals", ["obligation:1", "obligation:2"], 1)
	t.eq(made.map(func(o: Dictionary) -> Array: return [o["amountCents"], o["key"], o["dueAt"]["month"]]),
			[[150, "rival:3:salary_other", 4], [150, "rival:3:salary_other", 5]], "vira obrigação")
	t.eq(Aggregate.of([], D.at(1, 1), "rival:3").value, [], "sem contratos, nada")
	t.eq(Aggregate.of([_contract("salary_other", 31, D.at(12, 1))], D.at(12, 1), "rival:3").value,
			[{"kind": "salary_other", "immediateCents": 31, "commitment": null}], "dezembro: só o ato")


func test_refusals(t) -> void:
	var now := D.at(3, 10)
	for case_: Array in [[_contract("facility_maintenance", 10, now), "kind_not_payroll"], [_contract("salary_other", 0, now), "amount_not_positive"],
			[_contract("salary_other", 10, D.at(3, 11)), "contract_not_started"], [_contract("nope", 10, now), "unknown_ledger_kind"]]:
		var r := Aggregate.of([_contract("salary_other", 10, now), case_[0]], now, "rival:1")
		t.eq([r.is_ok, r.context.get("reason")], [false, case_[1]], case_[1])
	var huge := _contract("salary_other", Int64.MAX / 40, D.at(1, 1))
	var many: Array = []
	many.resize(41)
	many.fill(huge)
	t.ok(Aggregate.of([huge], now, "rival:1"), "um cabe")
	t.fails(Aggregate.of(many, now, "rival:1"), Result.OVERFLOW, "soma do mês não dá a volta")
	huge["startAt"] = D.at(12, 1)
	t.fails(Aggregate.of(many, D.at(12, 1), "rival:1"), Result.OVERFLOW, "nem a do ato")


## A folha do jogador continua por contrato: só a das rivais é agregada (DEV-025A).
func test_only_the_rivals_use_it(t) -> void:
	for case: Array in [["res://modules", []], ["res://ui", []], ["res://core", ["rival_payroll.gd"]]]:
		t.eq(_users(case[0]), case[1], "%s: quem a usa" % case[0])


func _users(dir: String) -> Array:
	var out: Array = []
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_users(dir + "/" + d))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and FileAccess.get_file_as_string(dir + "/" + f).contains("economy/payroll_aggregate.gd"):
			out.append(f)
	return out
