extends RefCounted
## DEV-027B T04 — campos novos de `economy:delinquency`, `debt_limit` e `loans`, contra
## o catálogo, o estágio que o tempo produz e a recusa do comando. M29 e M39.

const Result := preload("res://core/contracts/result.gd")
const Handlers := preload("res://modules/economy/credit/credit_handlers.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


static func _next(got: Dictionary) -> Array:
	return [got["stage"], got["days"], got["nextStage"], got["daysToNextStage"], got["nextEndsCareer"]]


## Vence em 2/1: 90 dias em 2/4, 120 em 2/5.
func test_next_stage(t) -> void:
	var s := K.opened(100)
	t.eq(_next(K.ask(s, "delinquency").value), [null, null, null, null, false], "sem vencida")
	K.owe(s, "folha", 2 * K.MIN, D.at(1, 2))
	for case: Array in [[D.at(1, 3), ["alert", 1, "crisis", 89, false]], [D.at(4, 1), ["alert", 89, "crisis", 1, false]], [D.at(4, 2), ["crisis", 90, "insolvent", 30, true]],
			[D.at(5, 1), ["crisis", 119, "insolvent", 1, true]], [D.at(5, 2), ["insolvent", 120, null, null, false]]]:
		C.go_to(s, case[0])
		var got: Dictionary = K.ask(s, "delinquency").value
		t.eq(_next(got), case[1], "%s" % case[0])
	t.is_true(F.state(s)["endedAt"] != null, "e a carreira terminou no dia anunciado")


## O fim só é anunciado onde a regra encerra (M39).
func test_other_categories_do_not_end(t) -> void:
	var section := {"obligations": [{"status": "overdue", "dueAt": D.at(1, 2), "phase": "payroll", "requester": "staff", "key": "x", "installment": 0, "amountCents": 5, "id": "obligation:1", "kind": "salary_other"}], "nextMilestoneAt": null}
	for case: Array in [[D.at(4, 1), "crisis", 1], [D.at(4, 2), "insolvent", 30], [D.at(5, 1), "insolvent", 1], [D.at(5, 2), null, null]]:
		for category: String in [K.BRONZE, K.SILVER]:
			var got: Dictionary = Handlers.delinquency({"categoryId": category, "endedAt": null}.merged(case[0]), K.team({"categoryId": category}, section), E.slice()).value
			t.eq([got["nextStage"], got["daysToNextStage"], got["nextEndsCareer"]], [case[1], case[2], category == K.BRONZE and case[1] == "insolvent"], "%s em %s" % [category, case[0]])


func test_debt_limit(t) -> void:
	var s := K.opened(100000000)
	var catalog: Dictionary = F.reader().read_catalog(S.CREDIT).value["payload"]["items"][0]
	var rules := func() -> Array: return ["debtLimitBp", "minimumPrincipalCents", "termsMonths", "monthlyInterestBp", "maxActiveLoans"].map(func(k: String) -> Variant: return K.ask(s, "debt_limit").value[k])
	t.eq(rules.call(), ["debtLimitBp", "minimumPrincipalCents", "termsMonths", "monthlyInterestBp", "maxActiveLoans"].map(func(k: String) -> Variant: return catalog[k]), "as do catálogo")
	for n in 3:
		t.eq(K.ask(s, "debt_limit").value["activeLoans"], n, "%d ativos" % n)
		K.take(s, K.MIN)
	K.repay(s, K.loans(s)[0]["id"])
	t.eq(K.ask(s, "debt_limit").value["activeLoans"], 2, "o quitado sai da conta")
	var limit: Dictionary = K.ask(s, "debt_limit").value
	t.eq(K.why(K.take(s, limit["availableCents"] + 1)), [Result.INVALID_STATE, "debt_limit_exceeded"], "acima do disponível")
	t.eq(K.why(K.take(s, limit["minimumPrincipalCents"] - 1)), [Result.INVALID_ARGUMENT, "below_minimum_principal"], "abaixo do mínimo")
	t.ok(K.take(s, limit["availableCents"]), "o disponível inteiro")


## Os quatro casos: livre, já quitado, sem caixa livre e com parcela vencida.
func test_repay_reason(t) -> void:
	var s := K.opened(100)
	K.take(s, 2 * K.MIN)
	K.take(s, K.MIN)
	_same_as_the_command(t, s, [null, null], "livres")
	K.repay(s, K.loans(s)[0]["id"])
	_same_as_the_command(t, s, ["loan_already_repaid", null], "um quitado")
	K.with_cash(s, E.balance(s)["cashCents"] - E.balance(s)["freeCashCents"])
	_same_as_the_command(t, s, ["loan_already_repaid", "insufficient_free_cash"], "sem caixa livre")
	K.owe(s, "folha", 2 * K.MIN, D.at(1, 20))
	E.emit(s, [["charge_requested", E.charge("salary_other", 1, "x")]])
	var cash: int = E.balance(s)["cashCents"]
	K.owe(s, "tudo", cash, D.at(1, 15))
	C.go_to(s, D.at(2, 2))
	_same_as_the_command(t, s, ["loan_already_repaid", "overdue_installments"], "parcela vencida")


func _same_as_the_command(t, s: RefCounted, reasons: Array, label: String) -> void:
	var before := M.fingerprint(s)
	var rows: Array = K.ask(s, "loans").value
	t.eq(rows.map(func(l: Dictionary) -> Variant: return l["repayReason"]), reasons, label)
	t.eq(M.fingerprint(s), before, "%s: a consulta não quita nada" % label)
	for row: Dictionary in rows:
		var copy: RefCounted = M.restore(s.capture_snapshot().value, K.registry()).value
		t.eq(K.repay(copy, row["id"]).context.get("reason"), row["repayReason"], "%s: recusa de verdade" % label)
