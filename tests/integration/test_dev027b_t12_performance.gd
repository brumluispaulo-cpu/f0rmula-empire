extends RefCounted
## DEV-027B T12 — desempenho das abas de Empresa com um ano de razão, em 2/1 com elenco,
## funcionários e jovens completos, e com 20 empréstimos de 36 meses. Outra carga na
## máquina só soma tempo: vale a menor de até SAMPLES medições (PERF-TESTS-01). No save
## pesado da DEV-026A, só registra.

const Co := preload("res://tests/fixtures/ui/company_app.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const Lab := preload("res://tests/fixtures/time/advance_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const World := preload("res://tools/diagnostics/save_world.gd")

const SAMPLES := 5
const TAB_MS := 100.0
const LOANS_MS := 150.0
const OVERVIEW_MS := 50.0
const LEDGER := 355
const ONE_YEAR := 12


## Menor tempo, em ms, de `run`, parando quando cabe em `goal`.
static func _best(run: Callable, goal: float) -> float:
	var best := INF
	for i in SAMPLES:
		var begin := Time.get_ticks_usec()
		run.call()
		best = minf(best, (Time.get_ticks_usec() - begin) / 1000.0)
		if best <= goal:
			break
	return best


## Abrir = trocar de aba ou de seção, com as consultas e a montagem; sem os quadros.
func _measure(t, label: String, s: RefCounted, loans_goal: float = TAB_MS, goals: bool = true) -> void:
	var c = await Co.open(s, "contracts")
	var panel = c.panel()
	var times := {}
	for row: Array in [["finances", "summary", TAB_MS], ["finances", "movements", TAB_MS], ["finances", "loans", loans_goal], ["facilities", "", TAB_MS], ["contracts", "", TAB_MS]]:
		var open := func() -> void:
			panel.finance.section = row[1] if row[1] != "" else "summary"
			panel.open_tab(row[0])
		var name: String = row[1] if row[1] != "" else row[0]
		times[name] = snappedf(_best(open, row[2]), 0.1)
		t.is_true(c.node("ReadError") == null, "%s: %s lido" % [label, name])
		if goals:
			t.is_true(times[name] <= row[2], "%s, %s: %.1f ms (meta %d)" % [label, name, times[name], row[2]])
	times["overview"] = snappedf(_best(func() -> void: s.query(F.qry("facilities:overview")), OVERVIEW_MS), 0.1)
	if goals:
		t.is_true(times["overview"] <= OVERVIEW_MS, "%s: overview %.1f ms (meta %d)" % [label, times["overview"], OVERVIEW_MS])
	print("[dev027b] %s: %s ms" % [label, times])
	c.close()


func test_a_year_of_ledger(t) -> void:
	var s := Co.career([L.AERO])
	C.go_to(s, D.at(1, 1, 1))
	Lab.sign_all(s)
	P.hire(s, P.MECHANIC, 2)
	C.go_to(s, D.at(12, 31, 22))
	var ledger: int = F.state(s)["finance"]["ledger"].size()
	for i in range(ledger, LEDGER):
		E.emit(s, [["charge_requested", E.charge("marketing", 100, "ajuste:%d" % i)]])
	t.eq(F.state(s)["finance"]["ledger"].size(), LEDGER, "um ano de razão")
	await _measure(t, "um ano de razão", s)


func test_many_loans(t) -> void:
	var s := Co.career()
	C.go_to(s, D.at(1, 1, 1))
	Lab.sign_all(s)
	while K.take(s, K.MIN, 36).is_ok:
		pass
	t.eq(K.loans(s).size(), 20, "20 empréstimos de 36 meses")
	await _measure(t, "20 empréstimos", s, LOANS_MS)


## Quem contrata em 1/1 tem a resposta em 2/1. As vagas que o nível inicial não tem entram
## como folhas e mensalidades sintéticas do ano inteiro.
func test_full_team_in_january(t) -> void:
	var s := Co.career([L.AERO])
	C.go_to(s, D.at(1, 1, 1))
	Lab.sign_all(s)
	for function: String in P.FUNCTIONS:
		for i in P.available(s, function, 1).size():
			if P.propose(s, function).has("refused"):
				break
	for role: String in [P.TITULAR, P.TITULAR, P.RESERVE]:
		P.propose_driver(s, role)
	C.go_to(s, D.at(1, 2, 2))
	t.is_true(P.staff_count(s) > 10, "funcionários: %d" % P.staff_count(s))
	for person in 40:
		var dues: Array = range(2, ONE_YEAR + 1).map(func(month: int) -> Dictionary: return E.due(100000, D.at(month, 1)))
		t.ok(E.emit(s, [["obligation_requested", E.commitment("folha:%d" % person, dues)]]), "folhas")
	var open: int = E.section(s)["obligations"].size()
	t.is_true(open > 700, "obrigações: %d" % open)
	await _measure(t, "elenco completo em janeiro, %d obrigações" % open, s)


func test_heavy_save_only_recorded(t) -> void:
	var modules = World.registry()
	var s: RefCounted = M.restore(World.snapshot("heavy", modules), modules).value
	t.is_true(F.state(s)["finance"]["ledger"].size() >= 13000, "save pesado")
	await _measure(t, "save pesado", s, INF, false)
