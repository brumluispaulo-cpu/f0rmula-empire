extends RefCounted
## Benchmark de cópias da ApplicationSession (DEV-005 / R01). Ferramenta de
## desenvolvimento: fica em tools/ (fora do runtime e do pacote exportado).
##
## Mede separadamente execute, query, capture_snapshot e restauração:
## - "carreira_real": sessão de carreira pela composição real (catálogo do
##   DEV-004 + RNG pm48271-v1), estado mínimo do DEV-005;
## - "sintetico_*": dados SINTÉTICOS rotulados, sem regra de negócio nem
##   catálogo real, para dimensionar o custo das cópias com estados maiores
##   (42 equipes, 126 vagas, histórico simples). Os comandos sintéticos só
##   alteram um contador: o custo medido é o da infraestrutura (cópia,
##   validação de dado simples, validador e snapshot), não de lógica de jogo.
## Não simula o avanço de três dias do 029F.07.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const CareerComposition := preload("res://ui/composition/career_composition.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")

const CMD_TOUCH := "bench:touch"
const QRY_SUMMARY := "bench:summary"


## Estado sintético: `teams` equipes com `slots_per_team` vagas e `seasons`
## temporadas de histórico por equipe (resultados por corrida).
static func synthetic_state(teams: int, slots_per_team: int, seasons: int, races: int) -> Dictionary:
	var team_list: Array = []
	for t in teams:
		var slots: Array = []
		for s in slots_per_team:
			slots.append({"slotId": "slot:%d_%d" % [t, s], "occupantId": "person:%d" % (t * 10 + s),
					"role": "titular" if s < 2 else "reserva", "salaryCents": 100000 * (s + 1)})
		var history: Array = []
		for y in seasons:
			var results: Array = []
			for r in races:
				results.append({"race": r + 1, "position": (t + r) % 42 + 1, "points": (r * 7 + t) % 26})
			history.append({"season": y + 1, "results": results, "budgetCents": 2500000000 - t * 1000})
		team_list.append({"id": "team:%d" % (t + 1), "name": "Equipe sintética %d" % (t + 1), "slots": slots,
				"history": history, "facilities": [{"id": "facility_instance:%d" % t, "level": 1 + t % 10}]})
	return {"counter": 0, "teams": team_list}


static func synthetic_dispatcher() -> CommandDispatcher:
	var d := CommandDispatcher.new()
	d.register_command(CMD_TOUCH, func(ctx: Dictionary, _c) -> Result:
		ctx["state"]["counter"] = ctx["state"]["counter"] + 1
		return Result.success(ctx["state"]))
	d.register_query(QRY_SUMMARY, func(state: Dictionary, _q) -> Result:
		return Result.success({"counter": state["counter"], "teams": (state["teams"] as Array).size()}))
	return d


static func size_info(state: Dictionary) -> Dictionary:
	return {"bytes": var_to_bytes(state).size(), "records": _count_records(state)}


static func _count_records(v: Variant) -> int:
	match typeof(v):
		TYPE_DICTIONARY:
			var n := 1
			for k in v:
				n += _count_records(v[k])
			return n
		TYPE_ARRAY:
			var n := 0
			for x in v:
				n += _count_records(x)
			return n
	return 0


static func stats(samples: Array) -> Dictionary:
	var s := samples.duplicate()
	s.sort()
	var n := s.size()
	return {"n": n, "median_us": s[n / 2], "p95_us": s[mini(n - 1, int(ceil(n * 0.95)) - 1)], "max_us": s[n - 1]}


static func _measure(reps: int, warmup: int, op: Callable) -> Dictionary:
	for i in warmup:
		op.call()
	var samples: Array = []
	for i in reps:
		var t0 := Time.get_ticks_usec()
		var ok: bool = op.call()
		samples.append(Time.get_ticks_usec() - t0)
		if not ok:
			return {"error": "operação falhou na repetição %d" % i}
	return stats(samples)


## Executa todos os cenários. Retorna {scenario: {size, ops: {op: stats}}}.
static func run(reps: int = 100, warmup: int = 10, scenarios: Array = ["carreira_real", "sintetico_42x3_10x20"]) -> Dictionary:
	var out: Dictionary = {}
	for name: String in scenarios:
		out[name] = _career(reps, warmup) if name == "carreira_real" else _synthetic(name, reps, warmup)
	return out


static func _career(reps: int, warmup: int) -> Dictionary:
	var s = CareerComposition.create_new("career:benchmark", 4242).value
	var names := ["Equipe A", "Equipe B"]
	var i := [0]
	var exec := func() -> bool:
		i[0] += 1
		return s.execute(Command.create("career:set_draft", {"name": names[i[0] % 2]}).value).is_ok
	var qry := func() -> bool: return s.query(Query.create("career:get_state").value).is_ok
	var snap := func() -> bool: return s.capture_snapshot().is_ok
	var snapshot: Dictionary = s.capture_snapshot().value
	var restore := func() -> bool: return CareerComposition.restore(snapshot).is_ok
	return {
		"label": "estado mínimo real do DEV-005 (catálogo DEV-004)",
		"size": size_info(snapshot["payload"]["state"]),
		"ops": {"execute": _measure(reps, warmup, exec), "query": _measure(reps, warmup, qry),
				"capture_snapshot": _measure(reps, warmup, snap), "restore": _measure(reps, warmup, restore)},
	}


static func _synthetic(name: String, reps: int, warmup: int) -> Dictionary:
	# sintetico_<equipes>x<vagas>_<temporadas>x<corridas>
	var dims := name.trim_prefix("sintetico_").split("_")
	var a := dims[0].split("x")
	var b := dims[1].split("x")
	var state := synthetic_state(int(a[0]), int(a[1]), int(b[0]), int(b[1]))
	var validator := func(st: Dictionary) -> Result:
		return Result.success(st) if typeof(st.get("counter")) == TYPE_INT else Result.failure(Result.INVALID_STATE, {})
	var s: ApplicationSession = ApplicationSession.create(state, synthetic_dispatcher(), Rng.create(7).value, 0, validator).value
	var exec := func() -> bool: return s.execute(Command.create(CMD_TOUCH).value).is_ok
	var qry := func() -> bool: return s.query(Query.create(QRY_SUMMARY).value).is_ok
	var snap := func() -> bool: return s.capture_snapshot().is_ok
	var captured: Dictionary = s.capture_snapshot().value
	var restore := func() -> bool:
		var rng: Rng = Rng.create(captured["rng"]["state"]).value
		return ApplicationSession.create(captured["state"], synthetic_dispatcher(), rng,
				captured["confirmedSequence"], validator).is_ok
	return {
		"label": "SINTÉTICO %s equipes x %s vagas, %s temporadas x %s corridas de histórico" % [a[0], a[1], b[0], b[1]],
		"size": size_info(state),
		"ops": {"execute": _measure(reps, warmup, exec), "query": _measure(reps, warmup, qry),
				"capture_snapshot": _measure(reps, warmup, snap), "restore": _measure(reps, warmup, restore)},
	}
