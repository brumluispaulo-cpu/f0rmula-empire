extends RefCounted
## DEV-028C T14 — cada seção, detalhe, escolha, filtro e comparação abertos em até 100 ms,
## com quatro financiados. Vale a menor de até 5 medidas.

const Y := preload("res://tests/fixtures/ui/youth_lab.gd")
const Timing := preload("res://tests/integration/test_dev028a_t13_performance.gd")
const A := Y.A
const LIMIT_MS := 100.0


func test_times(t) -> void:
	var s := A.career()
	var adult: String = A.birthdays(s)[0][0]
	A.fund(s, adult)
	for id: String in A.youth_ids(s).filter(func(x: String) -> bool: return x != adult).slice(0, 3):
		A.fund(s, id)
	Y.adults(s)
	t.eq(A.ask(s, "capacity").value["occupied"], 4, "controle: quatro financiados")
	var lab = await Y.open(s)
	var took := {}
	var measure := func(label: String, run: Callable) -> void:
		took[label] = Timing._best(LIMIT_MS, run)
		t.is_true(took[label] <= LIMIT_MS, "%s em %.1f ms" % [label, took[label]])
	var view = await Y.go(lab)
	for section: String in ["youths", "funded", "watched"]:
		measure.call(section, func() -> void: view.open_item(section))
	measure.call("detalhe", func() -> void: view.open_item(adult))
	measure.call("escolha", func() -> void: view._open_step("priorities"))
	measure.call("filtro", func() -> void: view._show_filter())
	view.open_item(adult)
	measure.call("comparar", func() -> void: view._start_comparison())
	measure.call("comparação", func() -> void: view.compare_view._on_chosen(A.youth_ids(s).filter(func(x: String) -> bool: return x != adult)[0]))
	print("[dev028c] ", ", ".join(took.keys().map(func(k: String) -> String: return "%s %.1f ms" % [k, took[k]])))
	lab.close()
