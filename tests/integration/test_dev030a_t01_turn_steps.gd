extends RefCounted
## DEV-030A T01 — o turno em passos repete o da DEV-013: mesmo resultado, erros, estado,
## sequência e RNG que a cópia congelada de antes da mudança.

const TurnService := preload("res://core/application/time/turn_service.gd")
const Reference := preload("res://tests/fixtures/time/turn_reference.gd")
const Result := preload("res://core/contracts/result.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/time/advance_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


func _plain(r: Result) -> Array:
	return [r.is_ok, r.code, r.value, r.context]


func _stepped(s: RefCounted, hours: Variant) -> Result:
	var begun := TurnService.new(s).begin(hours)
	if not begun.is_ok:
		return begun
	while not begun.value.step():
		pass
	return begun.value.result()


## Três carreiras iguais, uma por caminho, até a parada definitiva.
func _compare(t, make: Callable, label: String, turns: int = 200) -> String:
	var sessions: Array = [make.call(), make.call(), make.call()]
	var last := ""
	for n in turns:
		var hours := 72 if n % 3 != 1 else 1 + (n * 31) % 72
		var old: Result = Reference.new(sessions[0]).advance(hours)
		var same := _plain(TurnService.new(sessions[1]).advance(hours)) == _plain(old) and _plain(_stepped(sessions[2], hours)) == _plain(old)
		if not same:
			t.is_true(false, "%s, turno %d: diferente da referência" % [label, n])
			return ""
		last = old.value["stoppedBy"] if old.is_ok else old.context["reason"]
		if last in ["season_end", "career_ended", "due_processing_refused", "career_not_created", "session_blocked"]:
			break
	for i in [1, 2]:
		t.is_true(sessions[i].capture_snapshot().value == sessions[0].capture_snapshot().value, "%s: mesmo estado, sequência e RNG" % label)
	return last


func test_a_year(t) -> void:
	t.eq(_compare(t, func() -> RefCounted: return P.career(), "ano comum"), "season_end", "até 31/12")


func test_overdue_until_the_career_ends(t) -> void:
	t.eq(_compare(t, func() -> RefCounted: return L.broke(), "sem caixa"), "career_ended", "até o fim de carreira")


func test_mandatory_and_refusals(t) -> void:
	var busy := func() -> RefCounted: return D.career([D.owner("alpha", [D.item(D.at(1, 2, 6), "installment", "m1", true),
			D.item(D.at(1, 2, 6), "notice", "n2"), D.item(D.at(12, 31, 23), "payroll", "z", true), D.item(D.at(12, 31, 23), "notice", "zz")])])
	t.eq(_compare(t, busy, "obrigatórios"), "season_end", "com obrigatório em 31/12")
	var refuse := func(ctx: Dictionary, keys: Array, _e) -> Result:
		return Result.failure(Result.INVALID_STATE, {"reason": "no_cash"}) if keys == ["bad"] else M.outcome(ctx["section"])
	t.eq(_compare(t, func() -> RefCounted: return D.career([D.owner("alpha", [D.item(D.at(1, 2), "payroll", "good"),
			D.item(D.at(1, 3), "payroll", "bad")], refuse)]), "falha"), "due_processing_refused", "vencimento recusado")
	t.eq(_compare(t, func() -> RefCounted: return M.session(D.registry([])), "sem equipe"), "career_not_created", "antes da equipe")


func test_invalid_hours(t) -> void:
	var s := D.career([])
	for hours: Variant in [0, 73, 1.0, "72", null]:
		t.eq([TurnService.new(s).begin(hours).context.get("reason"), D.now(s)], ["invalid_hours", D.at(1, 1)], "horas %s" % [hours])


## Cada passo é uma transação confirmada; depois do fim, `step` não faz mais nada.
func test_one_step_at_a_time(t) -> void:
	var s := D.career([D.owner("alpha", [D.item(D.at(1, 2), "income", "a"), D.item(D.at(1, 3), "income", "b")])])
	var turn: TurnService.Turn = TurnService.new(s).begin().value
	t.eq([turn.result(), turn.reached()], [null, D.at(1, 1)], "nada aconteceu ainda")
	var seen: Array = []
	for i in 5:
		var before: int = s.last_sequence()
		seen.append([turn.step(), D.now(s), s.last_sequence() - before])
	t.eq(seen, [[false, D.at(1, 2), 1], [false, D.at(1, 3), 1], [true, D.at(1, 4), 1], [true, D.at(1, 4), 0], [true, D.at(1, 4), 0]], "um passo por chamada")
	t.eq(turn.result().value["stoppedBy"], "limit", "resultado só no fim")
