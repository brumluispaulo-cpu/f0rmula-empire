extends RefCounted
## DEV-025B T15 — os tempos da §4.14: o dia 1 com as 41 decisões e o dia 2 com as respostas.

const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")

const DAY_ONE_MS := 1500
const DAY_TWO_MS := 1000


## O melhor de três: a medida é do código, não da carga da máquina.
static func _best(snapshot: Dictionary, until: Dictionary) -> int:
	var best := 1 << 40
	for _i in 3:
		var s: RefCounted = M.restore(snapshot, R.registry()).value
		var from := Time.get_ticks_msec()
		C.go_to(s, until)
		best = mini(best, Time.get_ticks_msec() - from)
	return best


func test_goals(t) -> void:
	var s := R.career()
	C.go_to(s, D.at(3, 31, 23))
	var one := _best(s.capture_snapshot().value, D.at(4, 1))
	C.go_to(s, D.at(4, 1, 23))
	t.is_true(P.market(s)["offers"].size() > 10, "controle: há respostas no dia 2")
	var two := _best(s.capture_snapshot().value, D.at(4, 2))
	print("[dev025b] dia 1: %d ms, dia 2: %d ms" % [one, two])
	t.is_true(one <= DAY_ONE_MS, "dia 1: %d ms (meta %d)" % [one, DAY_ONE_MS])
	t.is_true(two <= DAY_TWO_MS, "dia 2: %d ms (meta %d)" % [two, DAY_TWO_MS])
