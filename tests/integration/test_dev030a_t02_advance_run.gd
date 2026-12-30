extends RefCounted
## DEV-030A T02 — avanço até o fim do mês e de 3 dias: onde termina, por que para, a
## ordem dos motivos e a interrupção (§4.1 e §4.2).

const AdvanceRun := preload("res://core/application/time/advance_run.gd")
const TurnService := preload("res://core/application/time/turn_service.gd")
const Result := preload("res://core/contracts/result.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/time/advance_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const DAYS: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]


func _why(r: Dictionary) -> Array:
	return [r["to"], r["stoppedBy"], r["reasons"]]


func test_month_end(t) -> void:
	for month in range(1, 13):
		var end := D.at(month, DAYS[month - 1], 23)
		for from in [D.at(month, 1), D.at(month, 15, 7), D.at(month, DAYS[month - 1], 22)]:
			t.eq(AdvanceRun.month_end(from), end, "mês %d" % month)
		t.eq(AdvanceRun.month_end(end), D.at(month % 12 + 1, DAYS[month % 12], 23, 1 + month / 12), "às 23h do último dia, o seguinte")


## Um ano só com "Até o fim do mês", com os espaços ocupados: cada mês termina às 23h do
## último dia, sem vencimento perdido, e é igual aos mesmos turnos dados à mão.
func test_a_year_of_months(t) -> void:
	var s := P.career()
	L.go(s, D.at(1, 1, 1))
	L.sign_all(s)
	var hand := P.career()
	L.go(hand, D.at(1, 1, 1))
	L.sign_all(hand)
	var months := L.year(s)
	t.eq(months.filter(func(r: Dictionary) -> bool: return r["stoppedBy"] == "limit").map(func(r: Dictionary) -> Dictionary: return r["to"]),
			range(1, 12).map(func(m: int) -> Dictionary: return D.at(m, DAYS[m - 1], 23)), "onze meses inteiros")
	t.eq(_why(months[-1]), [D.at(12, 31, 23), "season_end", ["season_end"]], "e 31/12")
	while D.now(hand) != D.at(12, 31, 23):
		var left: int = AdvanceRun.SimInstant.hours_between(D.now(hand), AdvanceRun.month_end(D.now(hand)))
		TurnService.new(hand).advance(mini(72, left))
	t.is_true(hand.capture_snapshot().value == s.capture_snapshot().value, "mesmo estado, sequência e RNG dos turnos à mão")


func test_three_days_is_one_turn(t) -> void:
	var a := P.career()
	var b := P.career()
	for n in 20:
		var turn := D.turn(b)
		var run := L.run(a, "turn")
		if [run["from"], run["to"], run["steps"]] != [turn.value["from"], turn.value["to"], turn.value["steps"]]:
			t.is_true(false, "turno %d diferente" % n)
	t.is_true(a.capture_snapshot().value == b.capture_snapshot().value, "mesmo estado, sequência e RNG que advance(72)")


## No modo de 3 dias a resposta e a oferta aparecem em `reasons`, sem mudar o turno.
func test_three_days_reports_reasons(t) -> void:
	var s := P.career()
	L.go(s, D.at(1, 31))
	P.propose(s, P.MECHANIC)
	t.eq(_why(L.run(s, "turn")), [D.at(2, 3), "answer", ["answer", "offers"]], "resposta em 1/2 e ofertas novas em 1/2")


func test_stops_at_the_end_of_the_turn_with_an_answer(t) -> void:
	var s := P.career()
	L.go(s, D.at(1, 3))
	P.propose(s, P.MECHANIC)
	t.eq(_why(L.run(s)), [D.at(1, 6), "answer", ["answer"]], "respondida em 4/1, para no fim do turno")
	t.eq(_why(L.run(s)), [D.at(1, 31, 23), "limit", ["limit"]], "a mesma resposta não para outra vez")


func test_stops_with_new_offers_only(t) -> void:
	var s := P.career()
	L.go(s, D.at(1, 31, 23))
	t.eq(_why(L.run(s)), [D.at(2, 3, 23), "offers", ["offers"]], "ofertas de fevereiro")
	# Espaços ocupados: o passo de ofertas de março continua existindo, sem oferta nenhuma.
	L.sign_all(s)
	t.eq(P.ask(s, "commercial:offers").value["slots"].filter(func(x: Dictionary) -> bool: return not x["offers"].is_empty()), [], "nada livre")
	t.eq(_why(L.run(s)), [D.at(2, 28, 23), "limit", ["limit"]], "fevereiro inteiro")
	var march := L.run(s)
	t.is_true(march["steps"].any(func(x: Dictionary) -> bool: return x["items"].any(func(i: Dictionary) -> bool: return i["module"] == "commercial")),
			"há vencimento do comercial em março")
	t.eq(_why(march), [D.at(3, 31, 23), "limit", ["limit"]], "e ele não para o mês")


## Vale o motivo mais forte, qualquer que seja a ordem em que aconteceram.
func test_strongest_reason_in_both_orders(t) -> void:
	for bill in [D.at(1, 6), D.at(1, 4)]:  # conta obrigatória depois e junto da resposta
		var s := P.career()
		L.go(s, D.at(1, 3))
		P.propose(s, P.MECHANIC)
		L.owe(s, "grande", L.UNPAYABLE, bill)
		t.eq(_why(L.run(s)), [bill, "mandatory", ["mandatory", "answer"]], "conta vencida em %d/1 e resposta em 4/1" % bill["day"])
	var late := P.career()
	L.go(late, D.at(12, 30))
	P.propose(late, P.MECHANIC)
	L.owe(late, "grande", L.UNPAYABLE, D.at(12, 31, 23))
	var last := L.run(late)
	t.eq(_why(last), [D.at(12, 31, 23), "season_end", ["season_end", "mandatory", "answer"]], "31/12 às 23h com conta vencida nesse instante")
	t.eq(last["summary"]["overdue"].size(), 1, "que continua no resumo")
	t.eq(AdvanceRun.STRENGTH, ["error", "career_ended", "season_end", "mandatory", "answer", "offers", "stopped", "limit"], "ordem")


## Pedir para parar termina o turno em curso e não começa outro.
func test_stop_request(t) -> void:
	for after in [0, 1, 2]:
		var s := P.career([], [D.owner("alpha", [D.item(D.at(1, 2), "notice", "a"), D.item(D.at(1, 3), "notice", "b")])])
		L.go(s, D.at(1, 1, 1))
		L.sign_all(s)
		t.eq(_why(L.run(s, "month", after)), [D.at(1, 4, 1), "stopped", ["stopped"]], "pedido antes do passo %d" % (after + 1))
		t.eq(_why(L.run(s, "turn", 0)), [D.at(1, 7, 1), "limit", ["limit"]], "no turno de 3 dias não há o que cortar")
	var end := P.career()
	L.go(end, D.at(1, 30))
	t.eq(_why(L.run(end, "month", 0)), [D.at(1, 31, 23), "limit", ["limit"]], "nem no último turno do mês")


func test_overdue_until_the_career_ends(t) -> void:
	var s := L.broke()
	L.go(s, D.at(1, 1, 1))
	L.sign_all(s)
	var runs := L.year(s)
	t.eq(runs.filter(func(r: Dictionary) -> bool: return r["stoppedBy"] in ["mandatory", "career_ended"]).map(_why), [
			[D.at(3, 1), "mandatory", ["mandatory"]], [D.at(5, 30), "mandatory", ["mandatory"]],
			[D.at(6, 29), "career_ended", ["career_ended", "mandatory"]]], "vencida, crise e fim")
	t.eq(L.run(s), {"refused": "career_ended"}, "depois, recusado")


func test_error_keeps_what_was_done(t) -> void:
	var refuse := func(ctx: Dictionary, keys: Array, _e) -> Result:
		return Result.failure(Result.INVALID_STATE, {"reason": "x"}) if keys == ["bad"] else M.outcome(ctx["section"])
	var s := P.career([], [D.owner("alpha", [D.item(D.at(1, 5), "payroll", "good"), D.item(D.at(1, 9), "payroll", "bad")], refuse)])
	var r := L.run(s)
	t.eq(_why(r), [D.at(1, 7), "error", ["error"]], "o terceiro turno falhou em 9/1; o anterior chegou a 7/1")
	t.is_true(r["summary"] != null and r["steps"].size() > 0, "resumo até ali")
	t.eq(D.now(s), D.at(1, 7), "estado confirmado")
	t.eq(_why(L.run(s)), [D.at(1, 7), "error", ["error"]], "e falha de novo no mesmo lugar")


func test_refusals(t) -> void:
	t.eq(AdvanceRun.open(P.career(), "year").context["reason"], "unknown_mode", "modo")
	var draft := M.session(P.registry())
	t.eq(L.run(draft), {"refused": "career_not_created"}, "sem equipe")
	var end := P.career()
	L.go(end, D.at(12, 31, 23))
	for mode in ["turn", "month"]:
		t.eq(_why(L.run(end, mode)), [D.at(12, 31, 23), "season_end", ["season_end"]], "em 31/12, %s não sai do lugar" % mode)
