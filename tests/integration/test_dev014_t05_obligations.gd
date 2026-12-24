extends RefCounted
## DEV-014 T05, T06, T07 e T12 — obrigações pela sessão e pelo turno: registro,
## reserva, pagamento, vencida, quitação, cancelamento, agendamento e a garantia
## de que o calendário nunca trava.

const Result := preload("res://core/contracts/result.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


func _names(s: RefCounted) -> Array:
	return E.log_of(s).map(func(e: Array) -> String: return e[0])


func test_register_reserve_and_pay(t) -> void:
	var s := E.career([E.client("staff")], 1000)
	var next: int = F.state(s)["nextEntitySequence"]
	t.ok(E.emit(s, [["obligation_requested", E.commitment("folha", [E.due(300, D.at(1, 2)), E.due(300, D.at(2, 2))], {"kind": "salary_capped"})]]), "aceita")
	t.eq(E.log_of(s)[-1], ["obligation_registered", {"key": "folha", "ids": ["obligation:%d" % next, "obligation:%d" % (next + 1)]}], "IDs")
	t.eq(E.section(s)["obligations"][0], {"id": "obligation:%d" % next, "key": "folha", "installment": 0, "requester": "staff",
			"kind": "salary_capped", "voluntary": false, "amountCents": 300, "dueAt": D.at(1, 2), "phase": "payroll", "stopsTurn": false,
			"status": "pending"}, "forma guardada")
	var margin: int = E.cap(s)["marginCents"]
	t.eq([E.cap(s)["reservedCents"], E.cap(s)["spentCents"], E.balance(s)["freeCashCents"]], [600, 0, 400], "reservado")
	var turn := D.turn(s)
	t.eq([turn.value["stoppedBy"], D.trace(turn.value["steps"])], ["limit", ["payroll:economy/obligation:%d" % next]], "vence sem parar")
	t.eq(E.log_of(s)[-1], ["due_processed", {"at": D.at(1, 2), "phase": "payroll", "paid": ["obligation:%d" % next], "overdue": []}], "um evento agregado")
	var entry: Dictionary = F.state(s)["finance"]["ledger"][-1]
	t.eq([entry["kind"], entry["referenceId"], entry["amountCents"], entry["day"]], ["salary_capped", "obligation:%d" % next, -300, 2], "lançamento")
	t.eq([E.cap(s)["reservedCents"], E.cap(s)["spentCents"], E.cap(s)["marginCents"]], [300, 300, margin], "reserva virou gasto, margem igual")
	t.eq([E.balance(s)["cashCents"], E.balance(s)["freeCashCents"], E.open(s)], [700, 400, ["folha#1"]], "paga sai da seção; livre igual")


func test_overdue_notice_and_settlement(t) -> void:
	var s := E.career([E.client("staff")], 100)
	E.emit(s, [["obligation_requested", E.commitment("a", [E.due(150, D.at(1, 2)), E.due(60, D.at(1, 2)), E.due(70, D.at(1, 9))])]])
	var turn := D.turn(s)
	t.eq([turn.value["stoppedBy"], turn.value["to"], turn.value["steps"].size()], ["mandatory", D.at(1, 2), 2], "para no dia do atraso, no aviso")
	t.eq([E.balance(s)["cashCents"], E.open(s, "overdue"), E.section(s)["overdueSince"], E.section(s)["noticeAt"]],
			[40, ["a#0"], D.at(1, 2), null], "a que cabe foi paga; caixa não negativo; aviso já processado")
	# B1: a vencida continua ocupando o caixa livre. B2: o turno seguinte anda.
	t.eq([E.balance(s)["freeCashCents"], E.balance(s)["overdueCents"]], [40 - 150 - 70, 150], "vencida no caixa livre")
	t.fails(E.emit(s, [["charge_requested", E.charge("marketing", 1, "x")]]), Result.INVALID_STATE, "gasto voluntário bloqueado")
	turn = D.turn(s)
	t.eq([turn.value["stoppedBy"], turn.value["to"]], ["limit", D.at(1, 5)], "turno seguinte avança")
	turn = D.turn(s)
	turn = D.turn(s)
	t.eq([turn.value["stoppedBy"], E.open(s, "overdue"), E.section(s)["overdueSince"]], ["mandatory", ["a#0", "a#2"], D.at(1, 2)], "segunda vencida, mesmo início")
	# A4: a mais antiga é paga e a outra resta: o início não avança.
	E.emit(s, [["income_requested", E.charge("sponsor_income", 110, "cota")]])
	t.eq([E.balance(s)["cashCents"], E.open(s), E.section(s)["overdueSince"]], [0, ["a#2"], D.at(1, 2)], "quita a mais antiga")
	E.emit(s, [["income_requested", E.charge("sponsor_income", 70, "cota")]])
	t.eq([E.open(s), E.section(s)["overdueSince"], E.log_of(s).slice(-3).map(func(e: Array) -> String: return e[0])],
			[[], null, ["received", "overdue_settled", "recovered"]], "recuperada")
	t.eq(E.ledger_sum(s), 0, "razão fecha")


func test_cancellation(t) -> void:
	var s := E.career([E.client("staff"), E.client("garage")], 10)
	E.emit(s, [["obligation_requested", E.commitment("a", [E.due(50, D.at(1, 2)), E.due(50, D.at(2, 1)), E.due(50, D.at(3, 1))])],
			["obligation_requested", E.commitment("b", [E.due(1, D.at(3, 1))])]])
	D.turn(s)
	t.ok(E.emit(s, [["obligation_cancelled", {"key": "a"}]], "garage"), "outro módulo não alcança o compromisso")
	t.eq(E.open(s), ["a#0", "a#1", "a#2", "b#0"], "nada mudou")
	t.ok(E.emit(s, [["obligation_cancelled", {"key": "a"}]]), "o dono cancela")
	t.eq(E.open(s), ["a#0", "b#0"], "só as pendentes daquele compromisso; a vencida continua devida")
	t.ok(E.emit(s, [["obligation_cancelled", {"key": "a"}], ["obligation_cancelled", {"key": "nunca"}]]), "sem pendente: aceito sem efeito")
	t.eq(E.open(s), ["a#0", "b#0"], "igual")


func test_identity(t) -> void:
	var s := E.career([E.client("staff"), E.client("garage")], 0)
	var one := E.commitment("folha", [E.due(1, D.at(2, 1))])
	t.ok(E.emit(s, [["obligation_requested", one]]), "primeira")
	t.ok(E.emit(s, [["obligation_requested", one]], "garage"), "mesma chave de outro módulo")
	var before := M.fingerprint(s)
	var again := E.emit(s, [["obligation_requested", one]])
	t.eq([again.code, again.context.get("reason")], [Result.INVALID_STATE, "duplicate_commitment"], "repetida")
	t.eq(M.fingerprint(s), before, "desfeita")
	t.eq(E.section(s)["obligations"].map(func(o: Dictionary) -> String: return o["requester"]), ["staff", "garage"], "requester = emissor do evento")


func test_scheduling_rule(t) -> void:
	var s := E.career([E.client("staff")], 1000)
	D.move_to(s, D.at(1, 10, 5))
	for case in [[D.at(1, 10, 4), "payroll", "salary_other", "schedule_in_past"], [D.at(1, 9, 23), "payroll", "salary_other", "schedule_in_past"],
			[D.at(1, 11), "maintenance", "salary_other", "phase_does_not_match_kind"], [D.at(1, 11), "notice", "salary_other", "phase_does_not_match_kind"],
			[D.at(1, 11), "race_weekend", "salary_other", "phase_does_not_match_kind"], [D.at(2, 29), "payroll", "salary_other", "invalid_date"]]:
		var before := M.fingerprint(s)
		var r := E.emit(s, [["obligation_requested", E.commitment("x", [E.due(1, D.at(5, 1), case[1] if case[1] == "payroll" else "payroll"),
				E.due(1, case[0], case[1])], {"kind": case[2]})]])
		t.eq([r.is_ok, r.context.get("reason")], [false, case[3]], "recusada: %s %s" % [case[0], case[1]])
		t.eq(M.fingerprint(s), before, "antes de confirmar")
	t.ok(E.emit(s, [["obligation_requested", E.commitment("agora", [E.due(1, D.at(1, 10, 5))])]]), "fase ainda não processada do instante atual")
	for bad in [E.commitment("x", []), E.commitment("x", [E.due(0, D.at(2, 1))]), E.commitment("x", [{"amountCents": 1}]),
			E.commitment("x", [E.due(1, D.at(2, 1), "monthly_decision")], {"kind": "marketing"})]:
		t.fails(E.emit(s, [["obligation_requested", bad]]), Result.INVALID_ARGUMENT, "malformado ou não pode ser obrigatório")


## T06: a receita da fase `income` paga a folha do mesmo instante.
func test_income_before_payroll(t) -> void:
	var sponsor := func(ctx: Dictionary, _keys: Array, _e) -> Result:
		return M.outcome(ctx["section"], E.events("commercial", [["income_requested", E.charge("sponsor_income", 100, "cota")]]))
	var s := E.career([E.client("staff"), E.client("commercial", [D.item(D.at(1, 2), "income", "cota")], sponsor)], 0)
	E.emit(s, [["obligation_requested", E.commitment("folha", [E.due(100, D.at(1, 2))])]])
	var turn := D.turn(s)
	t.eq([turn.value["stoppedBy"], E.open(s), E.balance(s)["cashCents"], E.section(s)["overdueSince"]], ["limit", [], 0, null], "sem vencida")
	t.is_false(_names(s).has("overdue_settled"), "nada vencido")


## T12 B5/V6: dentro de `calendar.due` o opcional é declinado e o obrigatório, aceito.
func test_never_refuses_inside_due(t) -> void:
	var decide := func(ctx: Dictionary, _keys: Array, _e) -> Result:
		return M.outcome(ctx["section"], E.events("ai", [
				["charge_requested", E.charge("marketing", 500, "campanha", {"ifAffordable": true})],
				["obligation_requested", E.commitment("piloto", [E.due(500, D.at(2, 1))], {"kind": "salary_driver", "voluntary": true, "ifAffordable": true})],
				["obligation_requested", E.commitment("folha", [E.due(500, D.at(2, 1))], {"ifAffordable": true})]]))
	var s := E.career([E.client("staff"), E.client("ai", [D.item(D.at(1, 2), "monthly_decision", "mes")], decide)], 100)
	var turn := D.turn(s)
	t.eq([turn.is_ok, turn.value["stoppedBy"]], [true, "limit"], "turno segue")
	t.eq(E.log_of(s, "ai").slice(-3).map(func(e: Array) -> Array: return [e[0], e[1]["key"]]),
			[["charge_declined", "campanha"], ["charge_declined", "piloto"], ["obligation_registered", "folha"]], "declinados e obrigatório aceito")
	t.eq([E.open(s), E.balance(s)["freeCashCents"]], [["folha#0"], -400], "caixa livre negativo, sem insolvência")


## T12 A6: 1.100 no mesmo instante, com eventos agregados.
func test_many_at_the_same_instant(t) -> void:
	var s := E.career([E.client("staff")], 600)
	var installments: Array = []
	for i in 1100:
		installments.append(E.due(1, D.at(1, 2)))
	t.ok(E.emit(s, [["obligation_requested", E.commitment("folha", installments)]]), "1.100 parcelas num evento")
	var turn := D.turn(s)
	t.eq([turn.is_ok, turn.value["stoppedBy"], turn.value["steps"].size()], [true, "mandatory", 2], "folha e aviso")
	t.eq([E.balance(s)["cashCents"], E.open(s, "overdue").size(), E.open(s, "pending").size()], [0, 500, 0], "600 pagas e 500 vencidas")
	t.eq(_names(s).count("due_processed"), 2, "um evento por fase")
	E.emit(s, [["income_requested", E.charge("sponsor_income", 500, "cota")]])
	t.eq([E.open(s), E.section(s)["overdueSince"]], [[], null], "500 quitadas de uma vez")
