extends RefCounted
## DEV-015 T11 — desempenho (§4.10) com o `commercial` real no registro: a meta
## da DEV-014 §4.8 (razão com 5.000 lançamentos, 500 obrigações, 420 vencendo num
## turno de 72 h com 9 passos, 1.000 ms) e, só registrados, um aceite e o turno
## de 72 h de 1/1 com a transmissão.

const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const CommercialModule := preload("res://modules/commercial/commercial_module.gd")

const LEDGER := 5000
const OBLIGATIONS := 500
const DUE := 420
const STEPS := 9
const TARGET_MS := 1000.0


func test_opening_turn_recorded(t) -> void:
	var s := M.created(M.production())
	var accept := _timed(func() -> void: t.ok(C.accept(s, C.offers_of(s, C.MAIN)[0]["id"]), "aceite"))
	var steps := [0]
	var turn := _timed(func() -> void: steps[0] = D.turn(s).value["steps"].size())
	t.eq([C.entries(s, "broadcast_income").size(), C.entries(s, "sponsor_income").size()], [1, 1], "transmissão e assinatura")
	print("[dev015] aceite %.1f ms, turno de 72 h de 1/1 com %d passos %.1f ms" % [accept, steps[0], turn])


func test_dev014_target_with_commercial(t) -> void:
	var s := _loaded()
	t.eq([F.state(s)["finance"]["ledger"].size() >= LEDGER, E.section(s)["obligations"].size(), C.section(s)["contracts"].size()],
			[true, OBLIGATIONS, 7], "cenário")
	var taken: Array = [null]
	var spent := _timed(func() -> void: taken[0] = D.turn(s))
	var turn: Dictionary = taken[0].value
	t.eq([turn["steps"].size(), turn["stoppedBy"], E.section(s)["obligations"].size()], [STEPS, "limit", OBLIGATIONS - DUE], "%d passos" % STEPS)
	print("[dev015] razão %d, %d obrigações, 7 contratos, %d vencendo, %d passos: turno %.0f ms" % [LEDGER, OBLIGATIONS, DUE, STEPS, spent])
	t.is_true(spent <= TARGET_MS, "turno %.0f ms (meta %.0f)" % [spent, TARGET_MS])


func _timed(work: Callable) -> float:
	var begin := Time.get_ticks_usec()
	work.call()
	return (Time.get_ticks_usec() - begin) / 1000.0


## O cenário da DEV-014 T11, com os sete espaços ocupados.
func _loaded() -> RefCounted:
	var requester := E.client("staff")
	requester["subscribes"] = {}
	var s := M.created(E.registry([requester], CommercialModule.descriptor(C.slice())))
	for slot: Dictionary in C.slice()["slots"]:
		C.accept(s, C.offers_of(s, slot["id"])[0]["id"])
	var past: Array = []
	for i in LEDGER:
		past.append(E.due(1, D.at(1, 2)))
	E.emit(s, [["obligation_requested", E.commitment("historico", past)]])
	C.run_to(s, D.at(1, 5))
	var ahead: Array = []
	for i in OBLIGATIONS:
		ahead.append(E.due(1, D.at(1, 6 + (i % STEPS) / 24, (i % STEPS) % 24) if i < DUE else D.at(6, 1)))
	E.emit(s, [["obligation_requested", E.commitment("folha", ahead, {"kind": "salary_capped"})]])
	return s
