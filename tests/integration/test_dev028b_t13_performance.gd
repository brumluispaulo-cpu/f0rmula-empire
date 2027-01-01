extends RefCounted
## DEV-028B T13 — elenco, lista de livres, detalhe, comparação e perfil de rival abertos em
## até 100 ms cada, com as 41 rivais na carreira. Vale a menor de até 5 medidas.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const Timing := preload("res://tests/integration/test_dev028a_t13_performance.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const P := Lab.P
const LIMIT_MS := 100.0


func test_times(t) -> void:
	var s := R.career()
	Lab.C.go_to(s, Lab.D.at(1, 3, 2))
	P.hire_driver(s, P.TITULAR, 2)
	P.hire_driver(s, P.RESERVE, 2)
	var team: Array = P.ask(s, "people:drivers").value
	var free := P.drivers(s)
	t.is_true(team.size() == 4 and free.size() >= 26, "elenco cheio e %d livres" % free.size())
	var lab = await Lab.open(s)
	var took := {}
	var measure := func(label: String, run: Callable) -> void:
		took[label] = Timing._best(LIMIT_MS, run)
		t.is_true(took[label] <= LIMIT_MS, "%s em %.1f ms" % [label, took[label]])
	await lab.go("people", "", "drivers")
	measure.call("elenco", func() -> void: lab.panel().open_item(""))
	measure.call("detalhe", func() -> void: lab.panel().open_item(team[0]["personId"]))
	measure.call("escolha", func() -> void: lab.panel()._start_comparison())
	measure.call("comparação", func() -> void: lab.panel().compare_view._on_chosen(free[0]["personId"]))
	await lab.go("market", "drivers")
	measure.call("livres", func() -> void: lab.panel().open_item("drivers"))
	measure.call("proposta", func() -> void: lab.panel().open_item(free[0]["personId"]))
	var rival: String = P.ask(s, "rivals:teams", {"categoryId": P.F.state(s)["categoryId"]}).value[0]["teamId"]
	measure.call("rival", func() -> void: lab.panel()._open("rival", rival))
	print("[dev028b] ", ", ".join(took.keys().map(func(k: String) -> String: return "%s %.1f ms" % [k, took[k]])))
	lab.close()
