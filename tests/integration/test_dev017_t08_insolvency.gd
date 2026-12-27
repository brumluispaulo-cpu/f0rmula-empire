extends RefCounted
## DEV-017 T08 — insolvência na Bronze, pelo TurnService: marco do dia 120,
## tentativa de pagamento antes do fim, reputação, recusas depois dele e save
## encerrado (§4.6, B2, B6, N1, Q1; A10, A13).

const Composition := preload("res://ui/composition/career_composition.gd")
const Result := preload("res://core/contracts/result.gd")
const CareerHandlers := preload("res://core/application/career/career_handlers.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const ENDED := [Result.INVALID_STATE, "career_ended"]


## Avança por turnos de 72 h até o motivo `reason` ou 31/12. O último turno.
func _turns(s: RefCounted, reason: String = "career_ended") -> Result:
	var turn := D.turn(s)
	while turn.is_ok and not turn.value["stoppedBy"] in [reason, "season_end"]:
		turn = D.turn(s)
	return turn


## Folha de 500 vencida em `when`, com 100 em caixa.
func _late(when: Dictionary) -> RefCounted:
	var s := K.opened(100)
	K.owe(s, "folha", 500, when)
	return s


## 2/9 + 120 dias = 31/12: a última data que ainda encerra na temporada.
func test_the_career_ends_at_day_120(t) -> void:
	var s := _late(D.at(9, 2))
	t.eq([_turns(s, "mandatory").value["to"], _turns(s, "mandatory").value["to"]], [D.at(9, 2), D.at(12, 1)], "para no aviso e na crise")
	var turn := _turns(s)
	t.eq([turn.is_ok, turn.value["stoppedBy"], turn.value["to"], D.trace(turn.value["steps"].slice(-1))],
			[true, "career_ended", D.at(12, 31), ["notice:economy/milestone"]], "sucesso, no próprio marco, sem passo de conclusão (M21)")
	var state := F.state(s)
	t.eq([state["endedAt"], state["reputation"], E.section(s)["nextMilestoneAt"], E.balance(s)["cashCents"]], [D.at(12, 31), 0, null, 100], "encerrada; reputação 10,0 − 10")
	t.eq(E.log_of(s).slice(-1), [["insolvency_declared", {"at": D.at(12, 31), "oldestDueAt": D.at(9, 2)}]], "evento")
	t.is_false(s.is_blocked(), "sessão íntegra")


func test_after_the_end(t) -> void:
	var s := _late(D.at(2, 5))
	_turns(s)
	var before := M.fingerprint(s)
	t.eq(K.why(D.turn(s)), ENDED, "turno (M14)")
	for c: RefCounted in [F.cmd("commercial:accept_offer", {"offerId": "sponsor_offer:1"}), F.cmd("commercial:decline_offer", {"offerId": "sponsor_offer:1"}),
			F.cmd("calendar:step", {"limit": D.at(12, 1)}), F.cmd("economy:take_loan", {"amountCents": K.MIN, "termMonths": 12}),
			F.cmd("economy:repay_loan", {"loanId": "loan:1"}), F.cmd("staff:emit", {"events": [["income_requested", E.charge("sponsor_income", 900, "x")]]})]:
		t.eq(K.why(s.execute(c)), ENDED, c.type)
	t.is_false(s.execute(F.cmd(CareerHandlers.CMD_CONFIRM_CREATION)).is_ok, "a criação já era recusada")
	t.eq(M.fingerprint(s), before, "nada mudou")
	for name: String in ["balance", "cap", "obligations", "loans", "debt_limit", "delinquency"]:
		t.ok(K.ask(s, name), "consulta %s" % name)
	t.eq([K.ask(s, "delinquency").value["stage"], K.ask(s, "delinquency").value["endedAt"]], ["insolvent", D.at(6, 5)], "situação final")
	t.ok(K.ask(s, "monthly_report", {"season": 1, "month": 6}), "relatório")
	t.ok(K.ask(s, "projection", {"until": {"season": 1, "month": 12, "day": 31}}), "projeção")
	t.ok(C.ask(s, "offers"), "ofertas")
	# O save abre encerrado, igual.
	var lab := Lab.open(K.registry())
	t.ok(lab.store.write_snapshot("slot:1", s.capture_snapshot().value), "grava")
	var again: RefCounted = Composition.open(lab.store.load_slot("slot:1").value["validated"], K.registry()).value
	t.eq([again.capture_snapshot().value, K.why(D.turn(again))], [s.capture_snapshot().value, ENDED], "reabre encerrado")
	lab.close()


## Outra obrigação vence na 0h do dia 90: os dois avisos saem juntos.
func test_two_notices_in_the_same_position(t) -> void:
	var s := _late(D.at(2, 5))
	K.owe(s, "outra", 700, D.at(5, 6))  # 5/2 + 90 dias
	_turns(s, "mandatory")
	var turn := _turns(s, "mandatory")
	t.eq([turn.value["to"], D.trace(turn.value["steps"].slice(-2))], [D.at(5, 6), ["payroll:economy/" + _id(s, "outra"), "notice:economy/milestone,economy/notice"]], "um passo, dois itens")
	t.eq([E.section(s)["noticeAt"], E.section(s)["nextMilestoneAt"]], [null, D.at(6, 5)], "os dois saíram")
	turn = D.turn(s)
	t.eq([turn.value["stoppedBy"], turn.value["to"]], ["limit", D.at(5, 9)], "e o turno segue (B2)")
	t.eq(_turns(s).value["to"], D.at(6, 5), "conta pela mais antiga")


func _id(s: RefCounted, key: String) -> String:
	return K.ask(s, "obligations").value.filter(func(o: Dictionary) -> bool: return o["key"] == key)[0]["id"]


## Vencida de 1º/2 e folha em 1º/6, dia 120: a mensalidade do patrocínio entra na
## fase das receitas. Se cobre a vencida, não há fim; faltando um centavo, há (Q1, M13).
func test_income_of_the_same_instant(t) -> void:
	for missing: int in [0, 1]:
		var s := K.opened(0)
		C.accept(s, C.offer(s, C.SLOTS[0])["id"])
		K.with_cash(s, 0)
		K.owe(s, "antiga", 5 * 8000000 + missing, D.at(2, 1))  # mensalidades de fevereiro a junho
		var turn := _turns(s, "mandatory")
		t.eq(turn.value["to"], D.at(2, 1), "vencida em 1/2")
		t.eq(_turns(s, "mandatory").value["to"], D.at(5, 2), "crise")
		K.owe(s, "folha", 3, D.at(6, 1))
		if missing == 0:
			C.go_to(s, D.at(5, 31, 23))
			E.emit(s, [["income_requested", E.charge("sponsor_income", 3, "folha")]])
		turn = D.turn(s)
		while turn.is_ok and turn.value["stoppedBy"] == "limit" and D.now(s)["month"] < 6:
			turn = D.turn(s)
		var state := F.state(s)
		if missing == 0:
			t.eq([turn.is_ok, state["endedAt"], K.ask(s, "delinquency").value["stage"], E.open(s)], [true, null, null, []], "paga no próprio dia 120")
			t.eq(D.turn(s).value["stoppedBy"], "limit", "a carreira segue")
		else:
			t.eq([turn.is_ok, turn.value["stoppedBy"], state["endedAt"]], [true, "career_ended", D.at(6, 1)], "a folha do dia 1 passa, e o marco encerra")
			t.eq(D.trace(turn.value["steps"].slice(-2)).map(func(x: String) -> String: return x.get_slice(":", 0)), ["payroll", "notice"], "duas transações no dia 120")


## Quitar a mais antiga na véspera adia pela idade da seguinte (B2).
func test_settling_the_oldest_postpones(t) -> void:
	var s := _late(D.at(2, 5))
	K.owe(s, "outra", 9000, D.at(2, 20))
	_turns(s, "mandatory")
	C.go_to(s, D.at(6, 4))
	E.emit(s, [["income_requested", E.charge("sponsor_income", 400, "x")]])
	t.eq([E.open(s), E.section(s)["nextMilestoneAt"], K.ask(s, "delinquency").value["days"]], [["outra#0"], D.at(6, 20), 104], "a crise dela não se repete (M16)")
	t.eq(_turns(s).value["to"], D.at(6, 20), "120 dias da que restou")


## O economy não encerra por outro caminho: só pela operação dele, no dia, uma vez.
func test_only_economy_ends_a_career(t) -> void:
	var end := func(at: Dictionary) -> Callable:
		return func(ctx: Dictionary, _c) -> Result: return M.outcome(ctx["section"], [], [{"op": "end_career", "at": at}])
	var intruder := M.descriptor("staff", {"commands": {"staff:end": end.call(D.at(1, 1))}})
	var s := M.created(M.registry([intruder]))
	t.is_false(s.execute(F.cmd("staff:end")).is_ok, "outro módulo não encerra")
	t.eq(F.state(s)["endedAt"], null, "segue")
	var owner := M.descriptor("economy", {"commands": {"economy:end": end.call(D.at(1, 1)), "economy:later": end.call(D.at(1, 2)),
			"economy:bad": end.call({"season": 1, "month": 1, "day": 1})}})
	s = M.created(M.registry([owner]))
	t.is_false(s.execute(F.cmd("economy:later")).is_ok, "só no dia atual")
	t.is_false(s.execute(F.cmd("economy:bad")).is_ok, "instante com hora")
	t.ok(s.execute(F.cmd("economy:end")), "o dono encerra")
	t.eq(K.why(s.execute(F.cmd("economy:end"))), ENDED, "e só uma vez")
