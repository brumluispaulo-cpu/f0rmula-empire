extends RefCounted
## DEV-013 T13 — desempenho (§8): 5.040 itens fictícios na temporada (42 equipes
## × 120, 10% obrigatórios), nas duas distribuições, com a meta de 1.000 ms no
## pior turno de 72 h. A lista fica em ordem de posição no módulo, que guarda na
## seção só até onde chegou, como num calendário derivado de regra. Todas as
## equipes cobram, uma cobrança por módulo e fase; ao razão do estado-base, que é
## só do jogador, vai a parte da equipe dele.
##
## O último teste guarda os mesmos 5.040 itens DENTRO das seções, com a mesma
## meta desde a PERF-011: o núcleo só copia e valida o que cada passo altera.
##
## O trabalho é sempre o mesmo, mas a máquina chega a levar 2,5 vezes mais por
## alguns segundos. Como isso só soma tempo, em todos vale a menor de até SAMPLES
## medições: reprova se nenhuma couber na meta (PEND-DEV013-02-RELATORIO). Nas
## duas distribuições, uma medição é o pior turno de uma temporada inteira.

const Result := preload("res://core/contracts/result.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const ITEMS := 5040
const PER_TEAM := 120
const PLAYER := "team00/"  # prefixo da chave
const MODULES: Array[String] = ["alpha", "beta", "gamma"]
const TARGET_MS := 1000.0
const SAMPLES := 5


## Itens em dias e horas uniformes no ano.
static func spread() -> Dictionary:
	var random := RandomNumberGenerator.new()
	random.seed = 20261223
	return _split(func(_n: int) -> Dictionary: return SimInstant.add_hours(D.at(1, 1), random.randi_range(0, 8759)))


## Pior caso: 420 itens às 0h do dia 1 de cada mês.
static func first_days() -> Dictionary:
	return _split(func(n: int) -> Dictionary: return D.at(1 + n % 12, 1))


## {módulo: itens em ordem de posição e chave}
static func _split(when: Callable) -> Dictionary:
	var out := {}
	for id in MODULES:
		out[id] = []
	for n in ITEMS:
		var k := n / 12
		out[MODULES[k % 3]].append(D.item(when.call(n), SimInstant.PHASES[k % 7], "team%02d/%03d" % [n / PER_TEAM, n % PER_TEAM], k % 10 == 0))
	for id in MODULES:
		(out[id] as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var order := SimInstant.compare_positions(SimInstant.position(a["at"], a["phase"]), SimInstant.position(b["at"], b["phase"]))
			return order < 0 or (order == 0 and a["key"] < b["key"]))
	return out


func test_spread_over_the_year(t) -> void:
	_season(t, "espalhada", spread())


func test_first_day_of_each_month(t) -> void:
	_season(t, "dia 1", first_days())


func _season(t, label: String, items: Dictionary) -> void:
	var best := INF
	for n in SAMPLES:
		var s := career(items, false)
		var opening: int = F.state(s)["finance"]["cashCents"]
		var got := run(s, 2 * ITEMS)
		t.eq(got["error"], {}, "%s: nenhum erro nem estouro de eventos" % label)
		t.eq([D.now(s), got["items"]], [SimInstant.season_end(1), ITEMS], "%s: temporada inteira, cada item uma vez" % label)
		t.eq(D.section(s, "economy")["balance"], 0, "%s: as cobranças somam os itens" % label)
		t.eq(F.state(s)["finance"]["cashCents"], opening - PER_TEAM, "%s: razão do jogador" % label)
		report("%s, medição %d" % [label, n + 1], got)
		best = minf(best, got["worst"])
		if best <= TARGET_MS or not got["error"].is_empty():
			break  # as seguintes não mudariam o resultado
	t.is_true(best <= TARGET_MS, "%s: pior turno, menor de até %d medições %.0f ms (meta %.0f)" % [label, SAMPLES, best, TARGET_MS])


func test_items_stored_in_the_sections(t) -> void:
	var items := first_days()
	var best := INF
	for n in SAMPLES:
		var got := run(career(items, true), 1)
		t.eq([got["error"], got["items"], got["steps"]], [{}, ITEMS / 12, 7], "dia 1 de janeiro entregue")
		report("dia 1, itens na seção (primeiro turno), medição %d" % (n + 1), got)
		best = minf(best, got["worst"])
		if best <= TARGET_MS:
			break  # as seguintes não mudariam o resultado
	t.is_true(best <= TARGET_MS, "itens na seção: menor de %d medições %.0f ms (meta %.0f)" % [SAMPLES, best, TARGET_MS])


static func career(items: Dictionary, stored: bool) -> RefCounted:
	var modules: Array = [D.economy(MODULES.map(func(id: String) -> String: return id + ".charge"), ITEMS)]
	for id in MODULES:
		modules.append(_owner(id, items[id], stored))
	return D.career(modules)


## Joga até a fronteira da temporada ou `max_turns`.
static func run(s: RefCounted, max_turns: int) -> Dictionary:
	var got := {"turns": 0, "steps": 0, "items": 0, "worst": 0.0, "worstSteps": 0, "maxSteps": 0, "total": 0.0, "error": {}}
	while got["turns"] < max_turns and D.now(s) != SimInstant.season_end(1):
		var begin := Time.get_ticks_usec()
		var r := D.turn(s)
		var spent := (Time.get_ticks_usec() - begin) / 1000.0
		if not r.is_ok:
			got["error"] = r.context
			return got
		var steps: Array = r.value["steps"]
		if spent > got["worst"]:
			got["worst"] = spent
			got["worstSteps"] = steps.size()
		got["maxSteps"] = maxi(got["maxSteps"], steps.size())
		got["turns"] += 1
		got["steps"] += steps.size()
		got["total"] += spent
		for step: Dictionary in steps:
			got["items"] += step["items"].size()
	return got


static func report(label: String, got: Dictionary) -> void:
	print("[dev013] %s: %d itens, %d turnos, %d passos (máx. %d por turno); pior turno %.0f ms com %d passos, média %.0f ms, total %.0f ms" % [
			label, got["items"], got["turns"], got["steps"], got["maxSteps"], got["worst"], got["worstSteps"],
			got["total"] / got["turns"], got["total"]])


## Dono que lê só a frente da lista e emite uma cobrança agregada por fase.
## `stored`: a lista inteira na seção; senão, só `next`, o índice da frente.
static func _owner(id: String, items: Array, stored: bool) -> Dictionary:
	var front := func(section: Dictionary) -> Array:
		var list: Array = section["items"] if stored else items
		var out: Array = []
		for n in range(section["next"], list.size()):
			if not out.is_empty() and (list[n]["phase"] != out[0]["phase"] or list[n]["at"] != out[0]["at"]):
				break
			out.append(list[n])
		return out
	var next_due := func(view: Dictionary, _q) -> Result:
		var due: Array = front.call(view["section"])
		if due.is_empty():
			return Result.success(null)
		return Result.success({"at": due[0]["at"], "phase": due[0]["phase"],
				"items": due.map(func(i: Dictionary) -> Dictionary: return {"key": i["key"], "mandatory": i["mandatory"]})})
	var on_due := func(ctx: Dictionary, e: Dictionary) -> Result:
		var mine := (e["payload"]["items"] as Array).filter(func(i: Dictionary) -> bool: return i["module"] == id)
		if mine.is_empty():
			return M.outcome(ctx["section"])
		ctx["section"]["next"] += mine.size()
		var player := mine.filter(func(i: Dictionary) -> bool: return (i["key"] as String).begins_with(PLAYER)).size()
		return M.outcome(ctx["section"], [M.event(id + ".charge", {"amountCents": mine.size(), "playerCents": player})])
	return M.descriptor(id, {"queries": {id + ":next_due": next_due}, "publishes": [id + ".charge"],
			"subscribes": {"calendar.due": on_due},
			"initialSection": func(_view: Dictionary) -> Result:
				return Result.success({"items": items.duplicate(true) if stored else [], "next": 0})})
