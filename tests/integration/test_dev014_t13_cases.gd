extends RefCounted
## DEV-014 T13 — casos das auditorias, cada um com os números da especificação:
## R1 a R4, R6, T1, T3, V2 e V3. A vencida na virada (A7) está no T03.

const Result := preload("res://core/contracts/result.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const CAP := 2500000000


## Vencida de 100 desde 2/1, caixa zero, e folha de `payroll` no dia 9 às 0h,
## parada às 0h do dia 9 com a folha por processar.
func _with_old_debt(t, payroll: int) -> RefCounted:
	var s := E.career([E.client("staff")], 0)
	E.emit(s, [["obligation_requested", E.commitment("antiga", [E.due(100, D.at(1, 2))])]])
	D.turn(s)
	D.move_to(s, D.at(1, 9))
	t.ok(E.emit(s, [["obligation_requested", E.commitment("folha", [E.due(payroll, D.at(1, 9))])]]), "folha do próprio instante registrada")
	return s


func test_r1_same_instant_first(t) -> void:
	var s := _with_old_debt(t, 100)
	E.emit(s, [["income_requested", E.charge("sponsor_income", 120, "cota")]])
	t.eq([E.balance(s)["cashCents"], E.open(s, "overdue")], [120, ["antiga#0"]], "a folha de hoje fica garantida")
	D.step(s, D.at(1, 9))
	t.eq([E.balance(s)["cashCents"], E.open(s)], [20, ["antiga#0"]], "folha paga, antiga segue vencida")
	# Se a do mesmo instante não couber, o dinheiro volta a servir à antiga.
	s = _with_old_debt(t, 150)
	E.emit(s, [["income_requested", E.charge("sponsor_income", 120, "cota")]])
	t.eq(E.balance(s)["cashCents"], 120, "reservado enquanto a folha não vence")
	D.step(s, D.at(1, 9))
	t.eq([E.balance(s)["cashCents"], E.open(s, "overdue"), E.section(s)["overdueSince"]], [20, ["folha#0"], D.at(1, 2)], "folha vence, antiga quitada")


func test_r2_two_optional_decisions(t) -> void:
	var decide := func(id: String) -> Callable:
		return func(ctx: Dictionary, _keys: Array, _e) -> Result:
			return M.outcome(ctx["section"], E.events(id, [["charge_requested", E.charge("marketing", 80, id, {"ifAffordable": true})]]))
	var item := [D.item(D.at(1, 2), "monthly_decision", "mes")]
	var s := E.career([E.client("staff"), E.client("ai1", item, decide.call("ai1")), E.client("ai2", item, decide.call("ai2"))], 100)
	var turn := D.turn(s)
	t.eq([turn.is_ok, E.balance(s)["cashCents"]], [true, 20], "uma só")
	t.eq(E.log_of(s).slice(-2).map(func(e: Array) -> Array: return [e[0], e[1]["key"]]), [["charged", "ai1"], ["charge_declined", "ai2"]], "aceita e declinada")


func test_r3_voluntary_inside_due(t) -> void:
	var decide := func(ctx: Dictionary, _keys: Array, _e) -> Result:
		return M.outcome(ctx["section"], E.events("ai", [["obligation_requested",
				E.commitment("piloto", [E.due(101, D.at(2, 1))], {"kind": "salary_driver", "voluntary": true, "ifAffordable": true})]]))
	var s := E.career([E.client("staff"), E.client("ai", [D.item(D.at(1, 2), "monthly_decision", "mes")], decide)], 100)
	t.ok(D.turn(s), "turno segue")
	t.eq([E.open(s), E.log_of(s)[-1]], [[], ["charge_declined", {"key": "piloto", "reason": "insufficient_free_cash"}]], "a origem não dispensa a trava")


func test_r4_notice_survives_save(t) -> void:
	var registry := E.registry([E.client("staff")])
	var s := E.career([E.client("staff")], 0)
	E.emit(s, [["obligation_requested", E.commitment("folha", [E.due(5, D.at(1, 2))])]])
	D.step(s, D.at(1, 4))
	t.eq(E.section(s)["noticeAt"], D.at(1, 2), "aviso pendente depois da folha")
	var again: Result = M.restore(s.capture_snapshot().value, registry)
	t.ok(again, "restaura com o aviso pendente")
	var turn := D.turn(again.value)
	t.eq([turn.value["stoppedBy"], turn.value["to"], D.trace(turn.value["steps"])], ["mandatory", D.at(1, 2), ["notice:economy/notice"]], "para o turno")
	t.eq(E.section(again.value)["noticeAt"], null, "zerado")
	t.eq(D.turn(again.value).value["stoppedBy"], "limit", "e não se repete")


func test_r6_replacement_checks_only_the_increase(t) -> void:
	var s := E.career([E.client("staff")], 1000)
	var team := func(amount: int, extra: Dictionary = {}) -> Dictionary:
		return E.commitment("folha", [E.due(amount, D.at(2, 1)), E.due(amount, D.at(3, 1))], {"voluntary": true}.merged(extra))
	t.ok(E.emit(s, [["obligation_requested", team.call(400)]]), "800 de 1.000")
	t.ok(E.emit(s, [["obligation_replaced", team.call(500)]]), "acréscimo de 200, exatamente o livre")
	t.eq([E.open(s), E.balance(s)["freeCashCents"]], [["folha#2", "folha#3"], 0], "trocadas; numeração continua")
	var before := M.fingerprint(s)
	var r := E.emit(s, [["obligation_replaced", team.call(501)]])
	t.eq([r.context.get("reason"), M.fingerprint(s) == before], ["insufficient_free_cash", true], "acréscimo acima do livre recusado, antigas preservadas")
	t.ok(E.emit(s, [["obligation_replaced", team.call(501, {"ifAffordable": true})]]), "opcional")
	t.eq([E.log_of(s)[-1][0], E.open(s)], ["charge_declined", ["folha#2", "folha#3"]], "declinada, antigas preservadas")
	t.ok(E.emit(s, [["obligation_replaced", E.commitment("nova", [E.due(1, D.at(2, 1))])]]), "sem compromisso anterior vale como registro")


func test_r6_margin_by_season(t) -> void:
	var s := E.career([E.client("staff")])
	E.emit(s, [["income_requested", E.charge("sponsor_income", 9 * CAP, "aporte")]])
	var team := func(first: int, second: int) -> Dictionary:
		return E.commitment("folha", [E.due(first, D.at(2, 1)), E.due(second, D.at(2, 1, 0, 2))], {"kind": "salary_capped", "voluntary": true})
	t.ok(E.emit(s, [["obligation_requested", team.call(CAP, CAP)]]), "o teto inteiro de cada temporada")
	var r := E.emit(s, [["obligation_replaced", team.call(CAP - 10, CAP + 1)]])
	t.eq(r.context.get("reason"), "cap_margin_exceeded", "a folga de uma temporada não cobre a outra")
	t.ok(E.emit(s, [["obligation_replaced", team.call(CAP - 10, CAP)]]), "sem acréscimo em nenhuma")
	r = E.emit(s, [["obligation_requested", E.commitment("x", [E.due(1, D.at(2, 1, 0, 2))], {"kind": "salary_capped", "voluntary": true})]])
	t.eq(r.context.get("reason"), "cap_margin_exceeded", "registro confere a temporada do vencimento")


func test_t1_forty_three_contracts(t) -> void:
	var s := E.career([E.client("staff")])
	var requests: Array = []
	for n in 43:
		requests.append(["obligation_requested", E.commitment("staff%d" % n, range(1, 13).map(func(month: int) -> Dictionary: return E.due(1, D.at(month, 5))))])
	t.ok(E.emit(s, requests), "um evento por compromisso")
	t.eq(E.section(s)["obligations"].size(), 43 * 12, "516 parcelas")


func test_t3_commitment_barrier(t) -> void:
	var twelve := func(total: int, extra: Dictionary) -> Dictionary:
		return E.commitment("piloto", [E.due(total - 11, D.at(2, 1))] + range(2, 13).map(func(month: int) -> Dictionary: return E.due(1, D.at(month, 9))),
				{"kind": "salary_driver"}.merged(extra))
	var s := E.career([E.client("staff")], 1000)
	var before := M.fingerprint(s)
	var r := E.emit(s, [["obligation_requested", twelve.call(1001, {"voluntary": true})]])
	t.eq([r.code, r.context.get("reason"), M.fingerprint(s) == before], [Result.INVALID_STATE, "insufficient_free_cash", true], "acima: recusado inteiro")
	t.ok(E.emit(s, [["obligation_requested", twelve.call(1000, {"voluntary": true})]]), "igual ao livre: aceito")
	t.ok(E.emit(s, [["obligation_requested", E.commitment("folha", [E.due(5000, D.at(2, 1))])]]), "obrigatório aceito")
	t.eq(E.balance(s)["freeCashCents"], -5000, "caixa livre negativo")
	r = E.emit(s, [["obligation_requested", E.commitment("depois", [E.due(1, D.at(1, 5, 0, 2))], {"voluntary": true})]])
	t.eq(r.context.get("reason"), "insufficient_free_cash", "livre negativo bloqueia voluntário mesmo sem parcela até 31/12")
	t.ok(E.emit(s, [["obligation_requested", E.commitment("teto", [E.due(CAP + 7, D.at(2, 1))], {"kind": "salary_capped"})]]), "obrigatório acima da margem")
	t.eq(E.cap(s)["marginCents"], -7, "excesso visível")


func test_v2_keys_and_numbering(t) -> void:
	var s := E.career([E.client("staff")], 0)
	var year := func(key: String) -> Dictionary:
		return E.commitment(key, range(1, 13).map(func(month: int) -> Dictionary: return E.due(1, D.at(month, 5))))
	t.ok(E.emit(s, [["obligation_requested", year.call("staff1")], ["obligation_requested", year.call("staff11")]]), "staff1 e staff11")
	for i in 2:
		D.turn(s)
	t.eq(E.open(s, "overdue"), ["staff1#0", "staff11#0"], "janeiro vencido")
	t.ok(E.emit(s, [["obligation_replaced", E.commitment("staff1", range(2, 13).map(func(month: int) -> Dictionary: return E.due(2, D.at(month, 5))))]]), "troca")
	var mine: Array = E.section(s)["obligations"].filter(func(o: Dictionary) -> bool: return o["key"] == "staff1")
	t.eq(mine.map(func(o: Dictionary) -> int: return o["installment"]), [0] + range(12, 23), "janeiro fica; as novas continuam de 12")
	t.eq(E.section(s)["obligations"].filter(func(o: Dictionary) -> bool: return o["key"] == "staff11").size(), 12, "staff11 intocado")
	# Só a vencida resta e ela tem o maior número.
	E.emit(s, [["obligation_cancelled", {"key": "staff1"}]])
	t.ok(E.emit(s, [["obligation_replaced", E.commitment("staff1", [E.due(1, D.at(6, 1))])]]), "troca só com a vencida")
	t.eq(E.open(s).filter(func(k: String) -> bool: return k.begins_with("staff1#")), ["staff1#0", "staff1#1"], "sem colidir com a vencida")


func test_v3_reduction_is_always_allowed(t) -> void:
	var s := E.career([E.client("staff")], 100)
	var payroll := func(amount: int) -> Dictionary:
		return E.commitment("folha", [E.due(amount, D.at(2, 1))], {"kind": "salary_capped"})
	E.emit(s, [["obligation_requested", payroll.call(CAP + 500)]])
	t.is_true(E.balance(s)["freeCashCents"] < 0 and E.cap(s)["marginCents"] < 0, "livre negativo e margem em excesso")
	for amount in [CAP + 400, CAP + 400, CAP]:
		t.ok(E.emit(s, [["obligation_replaced", payroll.call(amount).merged({"voluntary": true}, true)]]), "redução ou igual: %d" % amount)
	var r := E.emit(s, [["obligation_replaced", payroll.call(CAP + 1).merged({"voluntary": true}, true)]])
	t.eq(r.context.get("reason"), "insufficient_free_cash", "qualquer acréscimo volta à trava")
