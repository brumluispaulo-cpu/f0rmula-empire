extends RefCounted
## DEV-025A T04 — folha da rival: soma por classe, pagamento e atraso em bloco, troca
## no dia 1 e em outros dias, e ordem entre a troca e a multa. Alvos das M4, M5, M6,
## M25, M26 e M27.

const Result := preload("res://core/contracts/result.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const Payroll := preload("res://core/domain/rivals/rival_payroll.gd")
const RivalLedger := preload("res://core/domain/rivals/rival_ledger.gd")
const RivalTeam := preload("res://core/domain/rivals/rival_team.gd")
const Recurring := preload("res://core/domain/economy/recurring.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")

const RICH := 100000000


func _wage(cents: int, from: Dictionary, kind: String = "salary_capped") -> Dictionary:
	return {"kind": kind, "monthlyCents": cents, "startAt": from}


func _rules() -> Dictionary:
	return R.slice()["rules"]


## Equipe com `wages` contratados em 1/1 e o tempo levado até `until`. `cents`, o
## capital; a folha é aberta com dinheiro de sobra, que sai antes do primeiro dia 1.
func _team(wages: Array, until: Dictionary, cents: int = RICH) -> Dictionary:
	var at: Dictionary = Payroll.open(R.cursor(R.team(RICH)), _rules(), wages, R.now(D.at(1, 1))).value
	var ledger: Dictionary = at["team"]["ledger"].duplicate(true)
	ledger["season"][0]["amountCents"] = cents
	at = RivalTeam.with(at, {"ledger": ledger, "cashCents": at["team"]["cashCents"] - RICH + cents})
	return at if until == D.at(1, 1) else R.run(at, until)


func _replace(at: Dictionary, wages: Array, now: Dictionary) -> Dictionary:
	return Payroll.replace(at, _rules(), wages, now).value


## Centavos pagos da classe no mês.
func _paid(at: Dictionary, month: int, kind: String = "salary_capped") -> int:
	return -R.totals(at["team"]["ledger"]).get("1/%d/%s" % [month, kind], 0)


func test_opening_by_class(t) -> void:
	var wages := [_wage(1000, D.at(1, 1)), _wage(500, D.at(1, 1)), _wage(700, D.at(1, 1), "salary_driver"), _wage(90, D.at(1, 1), "salary_other")]
	var at := _team(wages, D.at(1, 1))
	t.eq(R.totals(at["team"]["ledger"]), {"1/1/investor_capital": RICH, "1/1/salary_capped": -1500, "1/1/salary_driver": -700, "1/1/salary_other": -90}, "janeiro no ato")
	t.eq([at["team"]["cashCents"], R.owed(at["team"], "salary_capped"), at["newIds"].size()], [RICH - 2290, range(2, 13).map(func(m: int) -> Array: return [m, 1500]), 33],
			"uma parcela por classe e mês")
	t.eq(at["team"]["economy"]["obligations"].map(func(o: Dictionary) -> Array: return [o["requester"], o["key"]]).reduce(func(seen: Array, k: Array) -> Array:
		return seen if seen.has(k) else seen + [k], []), R.KINDS.map(func(k: String) -> Array: return ["people", R.TEAM + ":" + k]), "requisitante e chave")
	t.is_true(Payroll.matches(at["team"], wages, D.at(1, 1)), "e é a folha destes contratos")


## Paga inteira ou vence inteira (D06, M4).
func test_paid_or_overdue_as_a_block(t) -> void:
	var wages := [_wage(1000, D.at(1, 1)), _wage(500, D.at(1, 1)), _wage(700, D.at(1, 1), "salary_driver")]
	var at := _team(wages, D.at(2, 1, 1), 2200 + 1499)
	t.eq([_paid(at, 2), R.owed(at["team"], "salary_capped", Obligations.OVERDUE)], [0, [[2, 1500]]], "com um centavo a menos, nada da classe é pago")
	t.eq([_paid(at, 2, "salary_driver"), at["team"]["cashCents"]], [700, 799], "a outra classe cabe e é paga")
	t.is_true(Payroll.matches(at["team"], wages, D.at(2, 1)), "vencida não é conferida contra os contratos")


## Dia 1, antes da fase `payroll`: quem sai paga o dia na multa (M25), quem entra
## pagou no ato (M26), e o resto não perde (M5) nem repete (M6) a parcela.
func test_replacing_on_the_first_day(t) -> void:
	var stays := _wage(1000, D.at(1, 1))
	var leaves := _wage(300, D.at(1, 1))
	var first := D.at(2, 1)
	var joins := _wage(50, first)
	var before := _team([stays, leaves], D.at(1, 31, 23))
	for case: Array in [["", 1000], ["income", 1000]]:
		var at := _replace(before, [stays, joins], R.now(first, case[0]))
		t.eq(R.owed(at["team"], "salary_capped").slice(0, 2), [[2, 1000], [3, 1050]], "fase '%s': hoje só quem já era e continua" % case[0])
		t.is_true(Payroll.matches(at["team"], [stays, joins], first), "e a conferência aceita")
		at = R.run(at, D.at(3, 1, 1))
		t.eq([_paid(at, 2), _paid(at, 3)], [1000, 1050], "pago uma vez")
	var after := _team([stays, leaves], D.at(2, 1, 1))
	var replaced := _replace(after, [stays, joins], R.now(D.at(2, 1, 1)))
	t.eq([_paid(replaced, 2), R.owed(replaced["team"], "salary_capped")[0]], [1300, [3, 1050]], "depois da fase: a de hoje já foi paga")
	var same_hour := _team([stays, leaves], D.at(2, 1))
	t.eq(R.owed(_replace(same_hour, [stays, joins], R.now(first, "monthly_decision"))["team"], "salary_capped")[0], [3, 1050], "às 0h, já paga: não volta")


func test_other_days(t) -> void:
	var a := _wage(1000, D.at(1, 1))
	var b := _wage(300, D.at(1, 1))
	var mid := D.at(6, 15, 9)
	var at := _team([a, b], mid)
	var joined := _replace(at, [a, b, _wage(70, mid)], R.now(mid))
	t.eq([R.owed(joined["team"], "salary_capped"), _paid(joined, 6)], [range(7, 13).map(func(m: int) -> Array: return [m, 1370]), 1300],
			"futuras de todos; a parte imediata é de quem contrata (N1)")
	var twice := _replace(joined, [a, b, _wage(70, mid), _wage(80, mid)], R.now(mid))
	t.eq([_paid(twice, 6), R.owed(twice["team"], "salary_capped")[0]], [1300, [7, 1450]], "segunda contratação no mesmo instante não cobra nada")
	t.eq(_replace(at, [], R.now(mid))["team"]["economy"]["obligations"], [], "classe esvaziada: cancelada")
	var last := _team([a, b], D.at(12, 31, 5))
	t.eq([last["team"]["economy"]["obligations"], _replace(last, [a], R.now(D.at(12, 31, 5)))["team"]], [[], last["team"]], "31/12: sem parcela, nada muda")
	var only_today := _replace(_team([a, b], D.at(11, 30)), [a], R.now(D.at(12, 1)))
	t.eq(R.owed(only_today["team"], "salary_capped"), [[12, 1000]], "1/12: só a de hoje")


func test_overdue_is_kept(t) -> void:
	var a := _wage(1000, D.at(1, 1))
	var b := _wage(300, D.at(1, 1))
	var at := _team([a, b], D.at(2, 10), 1300)
	var left := _replace(at, [a], R.now(D.at(2, 10)))
	t.eq([R.owed(left["team"], "salary_capped", Obligations.OVERDUE), R.owed(left["team"], "salary_capped")[0]], [[[2, 1300]], [3, 1000]],
			"a vencida é da classe de então (D06)")
	t.is_true(Payroll.matches(left["team"], [a], D.at(2, 10)), "e a conferência aceita")
	var none := _replace(at, [], R.now(D.at(2, 10)))
	t.eq([R.owed(none["team"], "salary_capped", Obligations.OVERDUE), R.owed(none["team"], "salary_capped")], [[[2, 1300]], []], "sem ninguém, só a vencida")


func _fee(at: Dictionary, contract: int, cents: int, now: Dictionary) -> Result:
	var id := "staff_contract:%d" % contract
	return RivalTeam.charge(at, _rules(), now, "people", {"kind": "contract_termination", "amountCents": cents, "referenceId": id, "key": id})


## A multa só cabe depois que a folha deixa de reservar quem saiu (M27).
func test_replace_before_the_fee(t) -> void:
	var a := _wage(1000, D.at(1, 1))
	var b := _wage(300, D.at(1, 1))
	var now := R.now(D.at(3, 10))
	var at := _team([a, b], D.at(3, 10), 1300 * 3 + 1000 * 9 + 2700)
	var early := _fee(at, 7, 2700, now)
	t.eq([early.is_ok, early.context.get("reason")], [false, "insufficient_free_cash"], "antes da troca: recusada")
	var paid := _fee(_replace(at, [a], now), 7, 2700, now)
	t.ok(paid, "depois da troca: à vista")
	t.eq([paid.value["team"]["cashCents"], _paid(paid.value, 3, "contract_termination")], [9000, 2700], "e o que sobra paga quem ficou")
	t.is_true(Payroll.matches(paid.value["team"], [a], D.at(3, 10)), "folha conferida")


## Com conta vencida, a multa é adiada, uma obrigação por contrato, e não se confunde
## com a folha da classe.
func test_deferred_fees(t) -> void:
	var a := _wage(1000, D.at(1, 1))
	var now := R.now(D.at(2, 10))
	var at := _team([a, _wage(300, D.at(1, 1)), _wage(200, D.at(1, 1))], D.at(2, 10), 1500)
	at = _replace(at, [a], now)
	for case: Array in [[7, 2700], [8, 1800]]:
		at = _fee(at, case[0], case[1], now).value
	t.eq(R.owed(at["team"], "contract_termination"), [[3, 2700], [3, 1800]], "duas saídas, duas obrigações")
	t.eq(at["team"]["economy"]["obligations"].filter(func(o: Dictionary) -> bool: return o["kind"] == "contract_termination").map(
			func(o: Dictionary) -> String: return o["key"]), ["staff_contract:7", "staff_contract:8"], "chave do contrato, nunca da classe")
	t.is_true(Payroll.matches(at["team"], [a], D.at(2, 10)), "a multa não é folha")
	t.eq(Obligations.check_section(at["team"]["economy"], D.at(2, 10), at["nextEntityId"]).is_ok, true, "seção válida")


func test_what_the_check_refuses(t) -> void:
	var a := _wage(1000, D.at(1, 1))
	var b := _wage(300, D.at(1, 1), "salary_driver")
	var good: Dictionary = _team([a, b], D.at(5, 20))["team"]
	t.is_true(Payroll.matches(good, [a, b], D.at(5, 20)), "controle")
	for case: Array in [["contrato a mais", [a, b, _wage(1, D.at(5, 1))], null], ["contrato a menos", [a], null], ["outra classe", [a, _wage(300, D.at(1, 1))], null],
			["parcela a menos", [a, b], func(o: Array) -> void: o.pop_back()],
			["valor trocado", [a, b], func(o: Array) -> void: o[0]["amountCents"] += 1],
			["chave trocada", [a, b], func(o: Array) -> void: o[0]["key"] = "staff_contract:7"],
			["pedido de outro módulo", [a, b], func(o: Array) -> void: o[0]["requester"] = "facilities"],
			["repetida", [a, b], func(o: Array) -> void: o.append(o[-1].duplicate())]]:
		var bad := good.duplicate(true)
		if case[2] != null:
			case[2].call(bad["economy"]["obligations"])
		t.is_false(Payroll.matches(bad, case[1], D.at(5, 20)), case[0])
