extends RefCounted
## DEV-030A T12 — desempenho: releitura do Início com um ano de razão, até 100 ms, e o
## avanço em passos, sem contar a espera dos quadros, até 10% ou até 25 ms acima de
## `advance` nos três meses; basta uma das duas (criador, 31/12/2026, na DEV-025A). A
## fotografia do resumo custa quase o mesmo sempre e pesa mais quando `advance` fica mais
## rápido. Outra carga na máquina só soma tempo: vale a menor de até SAMPLES medições
## (PERF-TESTS-01).

const App := preload("res://tests/fixtures/time/time_app.gd")
const L := preload("res://tests/fixtures/time/advance_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const AdvanceRun := preload("res://core/application/time/advance_run.gd")
const TurnService := preload("res://core/application/time/turn_service.gd")

const SAMPLES := 5
const RELOAD_MS := 100.0
const STEPS_LIMIT := 1.10
const STEPS_EXTRA_MS := 25.0
const LEDGER := 355
const MONTHS := 3


func test_reload_after_a_year(t) -> void:
	var a = await App.created()
	var s := P.career()
	L.go(s, D.at(1, 1, 1))
	L.sign_all(s)
	P.hire(s, P.MECHANIC, 2)
	L.go(s, D.at(12, 31, 22))
	var ledger: int = F.state(s)["finance"]["ledger"].size()
	while ledger < LEDGER:  # completa o ano que a especificação mediu
		E.emit(s, [["charge_requested", E.charge("marketing", 100, "ajuste:%d" % ledger)]])
		ledger += 1
	t.eq(F.state(s)["finance"]["ledger"].size(), LEDGER, "um ano de razão")
	await a.menu()
	a.app._ctx.swap_session(s, "career:lab")
	a.app.navigate(App.Router.Route.MANAGER_HOME)
	await a.h.settle(2)
	var best := INF
	for i in SAMPLES:
		var begin := Time.get_ticks_usec()
		t.is_true(a.app.screen.reload(), "releitura")
		best = minf(best, (Time.get_ticks_usec() - begin) / 1000.0)
		if best <= RELOAD_MS:
			break
	print("[dev030a] releitura do Início com %d lançamentos: %.1f ms" % [ledger, best])
	t.is_true(best <= RELOAD_MS, "%.1f ms (meta %.0f)" % [best, RELOAD_MS])
	a.close()


## Os mesmos meses de cada jeito, intercalados: turnos de `advance` e o avanço da tela, com
## a fotografia do resumo.
func test_steps_cost_the_same(t) -> void:
	var start: Dictionary = P.career().capture_snapshot().value
	var whole := INF
	var stepped := INF
	for i in SAMPLES:
		var by_turns := _months(start, func(s: RefCounted) -> void: TurnService.new(s).advance(mini(72, _hours_left(s)) if _hours_left(s) > 0 else 72))
		var by_steps := _months(start, func(s: RefCounted) -> void:
			var run: AdvanceRun = AdvanceRun.open(s, "month").value
			while not run.step():
				pass)
		t.eq(by_steps[1], by_turns[1], "mesmo razão")
		whole = minf(whole, by_turns[0])
		stepped = minf(stepped, by_steps[0])
		if i > 0 and _within(whole, stepped):
			break
	print("[dev030a] %d meses: advance %.1f ms, em passos %.1f ms" % [MONTHS, whole, stepped])
	t.is_true(_within(whole, stepped), "%.1f ms contra %.1f ms" % [stepped, whole])


static func _within(whole: float, stepped: float) -> bool:
	return stepped <= whole * STEPS_LIMIT or stepped <= whole + STEPS_EXTRA_MS


## [ms, razão no fim] de MONTHS meses com `turn` até o fim de cada um.
static func _months(start: Dictionary, turn: Callable) -> Array:
	var s: RefCounted = Composition.restore(start, P.registry()).value
	var begin := Time.get_ticks_usec()
	while D.now(s)["month"] <= MONTHS and not (D.now(s)["month"] == MONTHS and _hours_left(s) == 0):
		turn.call(s)
	return [(Time.get_ticks_usec() - begin) / 1000.0, F.state(s)["finance"]["ledger"]]


## Horas até as 23h do último dia do mês; já lá, zero, e o próximo turno é de 72.
static func _hours_left(s: RefCounted) -> int:
	var now := D.now(s)
	return (SimDate.DAYS_IN_MONTH[now["month"] - 1] - now["day"]) * 24 + 23 - now["hour"]
