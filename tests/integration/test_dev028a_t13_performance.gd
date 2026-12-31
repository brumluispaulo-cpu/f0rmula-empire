extends RefCounted
## DEV-028A T13 — cotação até 20 ms, para acompanhar o toque longo, e cada painel aberto em
## até 100 ms, com o quadro cheio e 12 propostas na fila. Vale a menor de até 5 medidas.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const P := Lab.P
const QUOTE_LIMIT_MS := 20.0
const OPEN_LIMIT_MS := 100.0
const TRIES := 5


static func _best(limit: float, run: Callable) -> float:
	var best := INF
	for i in TRIES:
		var start := Time.get_ticks_usec()
		run.call()
		best = minf(best, (Time.get_ticks_usec() - start) / 1000.0)
		if best <= limit:
			break
	return best


func test_times(t) -> void:
	var s := Lab.rich()
	P.leave_margin(s, 1000000000)
	for function_id: String in [P.MECHANIC, P.RACE_ENGINEER, P.TECHNICIAN, P.COMMERCIAL, P.ADMINISTRATIVE]:
		P.hire(s, function_id, 2)
	for i in 12:
		P.propose(s, [P.MECHANIC, P.ENGINEER, P.TECHNICIAN, P.COMMERCIAL][i % 4], 1 + i / 4) if i % 4 != 1 else P.propose(s, P.RACE_ENGINEER, 1 + i / 4)
	var free: String = P.available(s, P.ADMINISTRATIVE)[0]["personId"]
	var quote := _best(QUOTE_LIMIT_MS, func() -> void: P.ask(s, "market:quote", {"personId": free, "monthlyCents": 9000000, "durationSeasons": 3}))
	t.is_true(quote <= QUOTE_LIMIT_MS, "cotação em %.1f ms" % quote)
	var lab = await Lab.open(s)
	var took := {}
	for area in ["people", "market"]:
		took[area] = _best(OPEN_LIMIT_MS, func() -> void:
			lab.home.open_area("start")
			lab.home.open_area(area))
		t.is_true(took[area] <= OPEN_LIMIT_MS, "%s aberto em %.1f ms" % [area, took[area]])
	print("[dev028a] cotação %.1f ms, Pessoas %.1f ms, Mercado %.1f ms" % [quote, took["people"], took["market"]])
	lab.close()
