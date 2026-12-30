extends RefCounted
## DEV-017 T07 — crise aos 90 dias: para o turno no marco, bloqueia só
## desenvolvimento, marketing e obras voluntários; salários e crédito seguem
## (§4.6, C1, B1; A10, A11).

const Result := preload("res://core/contracts/result.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")

const VOLUNTARY: Array[String] = ["development", "marketing", "facility_purchase"]
const CRISIS := [Result.INVALID_STATE, "financial_crisis"]


## 100 centavos em caixa, obra voluntária de 50 em novembro e folha de 2 milhões
## vencida em 2/1; `day` do atraso.
func _late(when: Dictionary) -> RefCounted:
	var s := K.opened(100)
	E.emit(s, [["obligation_requested", _work(50)]])
	K.owe(s, "folha", 2 * K.MIN, D.at(1, 2))
	C.go_to(s, when)
	return s


func _work(amount: int, extra: Dictionary = {}) -> Dictionary:
	return E.commitment("obra", [E.due(amount, D.at(11, 5), "construction")], {"kind": "facility_purchase", "voluntary": true}.merged(extra))


func _stage(s: RefCounted) -> Array:
	var got: Dictionary = K.ask(s, "delinquency").value
	return [got["stage"], got["days"], got["nextMilestoneAt"]]


func test_the_turn_stops_at_the_milestone(t) -> void:
	var s := _late(D.at(3, 31, 20))
	t.eq(_stage(s), ["alert", 88, D.at(4, 2)], "véspera")  # 2/1 + 90 dias = 2/4
	var turn := D.turn(s)
	t.eq([turn.value["stoppedBy"], turn.value["to"], D.trace(turn.value["steps"].slice(-1))], ["mandatory", D.at(4, 2), ["notice:economy/milestone"]], "para na 0h do dia 90")
	t.eq(_stage(s), ["crisis", 90, D.at(5, 2)], "crise; o próximo marco é o da insolvência")
	turn = D.turn(s)
	t.eq([turn.value["stoppedBy"], turn.value["to"]], ["limit", D.at(4, 5)], "o turno seguinte continua")
	t.eq(E.section(s)["overdueSince"], D.at(1, 2), "início do atraso")


func test_voluntary_spending_is_blocked(t) -> void:
	for case: Array in [[D.at(4, 1, 23), "insufficient_free_cash"], [D.at(4, 2, 0), "financial_crisis"]]:
		var s := _late(case[0])
		for kind: String in VOLUNTARY:
			t.eq(K.why(E.emit(s, [["charge_requested", E.charge(kind, 1, "x")]])), [Result.INVALID_STATE, case[1]], "%s em %s" % [kind, case[0]])
			t.eq(K.ask(s, "can_charge", {"kind": kind, "amountCents": 1}).value["reason"], case[1], "prévia de %s" % kind)
		t.eq(K.why(E.emit(s, [["obligation_requested", E.commitment("nova", [E.due(1, D.at(9, 1), "construction")], {"kind": "facility_purchase", "voluntary": true})]])),
				[Result.INVALID_STATE, case[1]], "obra nova")


func test_if_affordable_is_declined(t) -> void:
	var s := _late(D.at(4, 3))
	var size := E.log_of(s).size()
	t.ok(E.emit(s, [["charge_requested", E.charge("marketing", 1, "ad", {"ifAffordable": true})]]), "sem erro")
	t.ok(E.emit(s, [["obligation_replaced", _work(51, {"ifAffordable": true})]]), "obra maior, opcional")
	t.eq(E.log_of(s).slice(size).map(func(e: Array) -> Array: return [e[0], e[1]["reason"]]),
			[["charge_declined", "financial_crisis"], ["charge_declined", "financial_crisis"]], "declinados com o motivo")


## Só o acréscimo é barrado: reduzir ou manter continua possível (C1, M19).
func test_replacement(t) -> void:
	var s := _late(D.at(4, 3))
	t.eq(K.why(E.emit(s, [["obligation_replaced", _work(51)]])), CRISIS, "acréscimo")
	t.ok(E.emit(s, [["obligation_replaced", _work(50)]]), "mesmo valor")
	t.ok(E.emit(s, [["obligation_replaced", _work(40)]]), "redução")
	t.eq(K.why(E.emit(s, [["obligation_replaced", _work(41)]])), CRISIS, "volta a ser acréscimo")
	t.ok(E.emit(s, [["obligation_cancelled", {"key": "obra"}]]), "cancelar")


## Folha, manutenção e empréstimo seguem na crise (M12).
func test_salaries_and_credit_continue(t) -> void:
	var s := _late(D.at(4, 3))
	for kind: Array in [["salary_other", "payroll"], ["salary_driver", "payroll"], ["salary_capped", "payroll"], ["facility_maintenance", "maintenance"]]:
		t.ok(E.emit(s, [["obligation_requested", E.commitment(kind[0], [E.due(10, D.at(6, 1), kind[1])], {"kind": kind[0]})]]), "compromisso de %s" % kind[0])
		t.eq(K.ask(s, "can_charge", {"kind": kind[0], "amountCents": 1}).value["reason"], "insufficient_free_cash", "%s: só o caixa barra" % kind[0])
	t.ok(K.take(s, K.MIN), "crédito que ainda não cobre a vencida")
	t.eq(_stage(s)[0], "crisis", "segue em crise")
	t.ok(K.take(s, K.MIN), "com o segundo, a vencida é quitada")
	t.eq(_stage(s), [null, null, null], "fora do atraso")
	K.with_cash(s, E.balance(s)["cashCents"] + 60000000)
	t.ok(E.emit(s, [["charge_requested", E.charge("marketing", 1, "x")]]), "e o gasto voluntário volta")


## Caixa zero sem vencida não é atraso (A11).
func test_no_overdue_no_stage(t) -> void:
	var s := K.opened(0)
	C.go_to(s, D.at(12, 30))
	t.eq(K.ask(s, "delinquency").value, {"stage": null, "days": null, "oldestDueAt": null, "nextMilestoneAt": null, "overdueCents": 0,
			"overdue": [], "endedAt": null, "nextStage": null, "daysToNextStage": null, "nextEndsCareer": false}, "um ano sem caixa")


func test_query_lists_the_overdue(t) -> void:
	var s := _late(D.at(1, 5))
	K.owe(s, "outra", 900, D.at(1, 6))
	C.go_to(s, D.at(1, 7, 3))
	var got: Dictionary = K.ask(s, "delinquency").value
	t.eq([got["stage"], got["days"], got["oldestDueAt"], got["overdueCents"], got["overdue"].map(func(o: Dictionary) -> String: return o["key"])],
			["alert", 5, D.at(1, 2), 2 * K.MIN + 900, ["folha", "outra"]], "da mais antiga à mais nova")
