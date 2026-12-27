extends RefCounted
## PERF-011 T01 — equivalência: os mesmos comandos, no núcleo atual e na cópia
## congelada do da DEV-011 (tests/fixtures/core_dev011), dão o mesmo resultado
## (código, contexto, estado e eventos), a mesma consulta e o mesmo snapshot,
## RNG incluído, byte a byte e depois de cada comando.

const Result := preload("res://core/contracts/result.gd")
const Current := preload("res://core/application/career/career_session.gd")
const Reference := preload("res://tests/fixtures/core_dev011/career_session.gd")
const CareerHandlers := preload("res://core/application/career/career_handlers.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Replay := preload("res://tests/integration/test_dev011_t09_replay.gd")
const Season := preload("res://tests/integration/test_dev013_t13_performance.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const RANDOM_COMMANDS := 600
## Desvios que os comandos `probe:do` provocam: na seção, nos eventos, nos
## pedidos ao estado-base ou no próprio contexto recebido.
const KINDS: Array[String] = ["same", "same_rebuilt", "touch", "nested", "reorder", "reorder_fields", "int_to_float", "minus_zero",
		"remove_key", "clear", "string_name", "string_name_key", "not_a_number", "not_storable_and_wrong_events", "too_deep", "deepest", "int_key", "change_career", "change_section_only",
		"notify", "notify_refused", "malformed", "refuse_after_draw", "undeclared_event", "foreign_op", "bad_op",
		"rep", "rep_low", "post", "post_bad_reference", "post_overflow", "advance", "regress", "build", "build_unpaid"]


## Sessão atual e de referência, cada uma com o seu registro.
func _pair(make_registry: Callable, seed_value: int = F.SEED) -> Array:
	return [Current, Reference].map(func(core: GDScript) -> RefCounted:
		return core.create(F.reader(), F.rng(seed_value), F.CAREER_ID, make_registry.call()).value)


## Executa nos dois núcleos; devolve o código, ou "" na primeira diferença.
func _same(t, pair: Array, command: RefCounted, label: String) -> String:
	var seen: Array = pair.map(func(s: RefCounted) -> PackedByteArray:
		var r: Result = s.execute(command)
		return var_to_bytes([r.code, r.context, r.value, s.last_sequence(), s.is_blocked(), F.state(s), s.capture_snapshot().value]))
	if seen[0] == seen[1]:
		return bytes_to_var(seen[0])[0]
	# Reprova sempre: `==` não veria diferença de ordem de chaves ou de sinal do zero.
	t.is_true(false, "núcleos divergem em %s:\n%s\n%s" % [label, bytes_to_var(seen[0]), bytes_to_var(seen[1])])
	return ""


func _create_team(t, pair: Array) -> void:
	for c in [F.cmd(CareerHandlers.CMD_SET_DRAFT, {"name": 7}), F.cmd(CareerHandlers.CMD_CONFIRM_CREATION),
			F.cmd(CareerHandlers.CMD_SET_DRAFT, F.ready_patch(F.options(pair[0]), 1)), F.cmd(CareerHandlers.CMD_CONFIRM_CREATION),
			F.cmd(CareerHandlers.CMD_CONFIRM_CREATION)]:
		_same(t, pair, c, c.type)
	t.eq(F.state(pair[0])["phase"], "team_created", "equipe criada")


func test_replay_commands(t) -> void:
	var replay := Replay.new()
	var pair := _pair(replay._registry, 4242)
	_create_team(t, pair)
	var start := F.state(pair[0])
	var codes := {}
	for i in Replay.COMMANDS:
		codes[_same(t, pair, replay._command(i, start), "replay %d" % i)] = true
	t.is_true(codes.has("OK") and codes.size() >= 3 and not codes.has(""), "aceitos e recusados: %s" % [codes.keys()])


func test_evolution_of_every_base_group(t) -> void:
	var pair := _pair(M.full_registry)
	_create_team(t, pair)
	var logs: Array = pair.map(func(s: RefCounted) -> Array:
		return M.evolve(s).map(func(r: Result) -> Array: return [r.code, r.context, r.value, s.capture_snapshot().value]))
	t.eq(logs[0].map(func(x: Array) -> String: return x[0]), ["OK", "OK", "OK", "OK", "OK", "OK", "OK"], "tudo aceito")
	t.is_true(var_to_bytes(logs[0]) == var_to_bytes(logs[1]), "estado evoluído em todos os grupos")


func test_random_commands_with_deviations(t) -> void:
	var pair := _pair(_probe_registry)
	_same(t, pair, F.cmd("probe:do", {"kind": "touch", "n": 1}), "módulo antes da equipe")
	_same(t, pair, F.cmd("probe:do", {"kind": "post", "n": 1}), "pedido antes da equipe")
	_create_team(t, pair)
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var codes := {}
	for i in RANDOM_COMMANDS:
		var kind: String = KINDS[i % KINDS.size()] if i < KINDS.size() else KINDS[random.randi_range(0, KINDS.size() - 1)]
		var code := _same(t, pair, F.cmd("probe:do", {"kind": kind, "n": random.randi_range(0, 9)}), "%d %s" % [i, kind])
		if code == "":
			return
		codes[code] = codes.get(code, 0) + 1
	t.is_true(codes.get("OK", 0) > RANDOM_COMMANDS / 3, "comandos aceitos: %s" % codes)
	t.is_true(codes.get(Result.INVALID_STATE, 0) > 20 and codes.get(Result.INTERNAL_ERROR, 0) > 20, "e recusados: %s" % codes)


## O cenário de desempenho, reduzido: os passos do calendário real com os itens
## guardados nas seções, até o fim da temporada.
func test_calendar_steps_with_stored_items(t) -> void:
	var all := Season.first_days()
	var pair := _pair(func() -> RefCounted:
		var modules: Array = [D.economy(Season.MODULES.map(func(id: String) -> String: return id + ".charge"), 660)]
		for id in Season.MODULES:
			modules.append(Season._owner(id, (all[id] as Array).slice(0, 220), true))
		return D.registry(modules))
	_create_team(t, pair)
	var steps := 0
	while D.now(pair[0]) != SimInstant.season_end(1) and steps < 300:
		steps += 1
		var limit := SimInstant.add_hours(D.now(pair[0]), 240)
		if SimInstant.is_before(SimInstant.season_end(1), limit):
			limit = SimInstant.season_end(1)
		if _same(t, pair, F.cmd(D.STEP, {"limit": limit}), "passo %d" % steps) != "OK":
			break
	t.eq(D.now(pair[0]), SimInstant.season_end(1), "temporada inteira em %d passos" % steps)


func _probe_registry() -> RefCounted:
	var kept := {}  # o que o módulo guarda para mexer depois
	var command := func(ctx: Dictionary, c) -> Variant:
		for old: Variant in kept.values():
			old.clear()
		kept.clear()
		var out: Variant = _deviation(ctx, c.payload()["kind"], c.payload()["n"])
		if Result.is_wellformed(out) and out.is_ok:
			for k: String in out.value:
				if (out.value[k] is Dictionary or out.value[k] is Array) and not out.value[k].is_empty():
					kept[k] = out.value[k]
		return out
	var echo := func(ctx: Dictionary, e: Dictionary) -> Result:
		if e["payload"].get("refuse", false):
			ctx["random"].next_int(9)
			return Result.failure(Result.INVALID_STATE, {"reason": "synthetic"})
		var n: int = e["payload"]["n"]
		if n % 2 == 0:
			return M.outcome(ctx["section"])
		ctx["section"]["at"] = ctx["time"].now_instant().value  # já com o pedido de data do emissor
		ctx["section"]["seen"] = (ctx["section"].get("seen", []) + [n]).slice(-20)
		return M.outcome(ctx["section"], [M.event("echo.heard", {"n": n - 1})])
	var heard := func(ctx: Dictionary, e: Dictionary) -> Result:
		ctx["section"]["heard"] = e["payload"]["n"]
		return M.outcome(ctx["section"], [], [{"op": "set_reputation", "reputation": 30 + e["payload"]["n"]}])
	# A validade da seção de `echo` depende do estado-base.
	var needs_reputation := func(_data: Dictionary, view: Dictionary) -> Result:
		return Result.success(null) if view["career"]["reputation"] >= 5 \
				else Result.failure(Result.INVALID_STATE, {"reason": "reputation_too_low"})
	var small := func(data: Dictionary, _view: Dictionary) -> Result:
		return Result.success(null) if data.get("list", []).size() < 12 \
				else Result.failure(Result.INVALID_STATE, {"reason": "list_too_long"})
	var owners := M.owners()
	for group: String in owners:
		owners[group] = "probe"
	owners["categoryId"] = ""
	return M.registry([
		M.descriptor("echo", {"publishes": ["echo.heard"], "validateSection": needs_reputation,
				"subscribes": {"probe.noted": echo}}),
		M.descriptor("probe", {"allocatesIds": true, "publishes": ["probe.noted"], "validateSection": small,
				"commands": {"probe:do": command}, "subscribes": {"echo.heard": heard}}),
		M.calendar(),
	], owners)


func _deviation(ctx: Dictionary, kind: String, n: int) -> Variant:
	var s: Dictionary = ctx["section"]
	var career: Dictionary = ctx["career"]
	var ops: Array = []
	var events: Array = []
	match kind:
		"same_rebuilt":
			s = bytes_to_var(var_to_bytes(s))
		"touch":
			s["count"] = s.get("count", 0) + ctx["random"].next_int(100).value
		"nested":
			s["list"] = s.get("list", []) + [{"a": n, "b": {"c": [n, null, true, 0.5]}}]
		"reorder":
			s["pair"] = {"y": 1, "x": 2} if (s.get("pair", {}) as Dictionary).keys() == ["x", "y"] else {"x": 2, "y": 1}
			s = {"pair": s["pair"]}.merged(s)
		"reorder_fields":
			var fields := s.keys()
			fields.reverse()
			var reversed := {}
			for k: String in fields:
				reversed[k] = s[k]
			s = reversed
		"int_to_float":
			s["value"] = 1 if typeof(s.get("value")) == TYPE_FLOAT else 1.0
		"minus_zero":
			s["zero"] = {"v": 0.0 * (-1.0 if n % 2 == 0 else 1.0)}  # um literal -0.0 viraria a mesma constante que 0.0
		"remove_key":
			if not s.is_empty():
				s.erase(s.keys()[n % s.size()])
		"clear":
			s = {}
		"string_name":
			s["name"] = &"nome"
		"string_name_key":
			s = {&"count": s.get("count", 0)}
		"not_storable_and_wrong_events":  # o primeiro defeito é o informado
			return Result.success({"section": {"x": &"x"}, "events": n})
		"too_deep", "deepest":
			var deep: Variant = n
			for i in 64 if kind == "too_deep" else 60:
				deep = [deep]
			s["deep"] = deep
		"not_a_number":
			s["value"] = NAN
		"int_key":
			s[n] = 1
		"change_career":  # o contexto é cópia: não tem efeito
			career["reputation"] = 99
			career["finance"]["ledger"].clear()
			career["team"]["name"] = "Outra"
		"change_section_only":
			s["list"] = []
			return M.outcome({"list": [n]})
		"notify":
			events = [M.event("probe.noted", {"n": n}), M.event("probe.noted", {"n": n + 1})]
		"notify_refused":
			s["count"] = -1
			events = [M.event("probe.noted", {"n": n}), M.event("probe.noted", {"n": n, "refuse": true})]
		"malformed":
			return {"section": s}
		"refuse_after_draw":
			ctx["random"].next_int(9)
			s["count"] = -1
			return Result.failure(Result.INVALID_STATE, {"reason": "synthetic"})
		"undeclared_event":
			events = [M.event("probe.other")]
		"foreign_op":
			ops = [{"op": "set_category", "categoryId": "category:f3000"}]
		"bad_op":
			ops = [{"op": "set_reputation", "reputation": "10"}]
		"rep":
			ops = [{"op": "set_reputation", "reputation": 10 + n}]
		"rep_low":
			ops = [{"op": "set_reputation", "reputation": n}]
		"post":
			ops = [_post(career["team"]["id"] if career["team"] != null else "", n - 4), _post(career["team"]["id"] if career["team"] != null else "", 1)]
		"post_bad_reference":
			ops = [_post(career["team"]["id"], 1), _post("facility_instance:999", 1)]
		"post_overflow":
			ops = [_post(career["team"]["id"], 9223372036854775807)]
		"advance":
			ops = [{"op": "advance_date", "date": SimInstant.date_of(SimInstant.add_hours(SimInstant.at_hour(career, 0), 24 * n))}]
			events = [M.event("probe.noted", {"n": n})]
		"regress":
			ops = [{"op": "advance_date", "date": {"season": career["season"], "month": 1, "day": 1}}]
		"build", "build_unpaid":
			var id := "facility_instance:%d" % career["nextEntitySequence"]
			var facility := "facility:research_power"
			for f: Dictionary in career["facilities"]:
				if f["facilityId"] == facility:
					return M.outcome(s, [], [{"op": "remove_facility", "id": f["id"]}])
			ops = [{"op": "allocate_id", "namespace": "facility_instance"},
					{"op": "add_facility", "id": id, "facilityId": facility, "costCents": 100 + n if kind == "build_unpaid" else 0}]
			if kind == "build":
				ops.append(_post(id, -100 - n))
	return M.outcome(s, events, ops)


func _post(reference: String, amount: int) -> Dictionary:
	return {"op": "post_ledger", "kind": "synthetic", "referenceId": reference, "amountCents": amount}
