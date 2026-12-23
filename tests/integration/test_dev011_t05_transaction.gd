extends RefCounted
## DEV-011 T05 — transação e barramento: fila FIFO, ordem canônica, cascata,
## limite de eventos e falha em cada etapa com rollback completo (A05, A11).
## Alvo das mutações M1 (ordem) e M2 (RNG na falha de assinante).

const Result := preload("res://core/contracts/result.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Transaction := preload("res://core/application/module_transaction.gd")
const Probe := preload("res://tests/fixtures/career/probe_random_source.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")


## Acrescenta uma marca na própria seção e emite os eventos dados.
func _mark(tag: String, events: Array = []) -> Callable:
	return func(ctx: Dictionary, _input) -> Result:
		var section: Dictionary = ctx["section"]
		section["log"] = section.get("log", []) + [tag]
		return M.outcome(section, events)


func _sections(s: RefCounted) -> Dictionary:
	return s.capture_snapshot().value["payload"]["modules"]


## zeta e beta assinam os dois eventos de alpha; a lista não é alfabética.
func _bus() -> RefCounted:
	var trace := func(ctx: Dictionary, e: Dictionary, id: String) -> Result:
		var section: Dictionary = ctx["section"]
		section["seen"] = section.get("seen", []) + [e["type"]]
		var out: Array = []
		if e["type"] == "alpha.first":
			out = [M.event(id + ".reacted", {"at": ctx["random"].next_int(1000).value})]
		return M.outcome(section, out)
	var sub := func(id: String) -> Dictionary:
		return {"alpha.first": trace.bind(id), "alpha.second": trace.bind(id)}
	return M.registry([
		M.descriptor("zeta", {"publishes": ["zeta.reacted"], "subscribes": sub.call("zeta")}),
		M.descriptor("alpha", {"publishes": ["alpha.first", "alpha.second"],
				"commands": {"alpha:go": _mark("go", [M.event("alpha.first"), M.event("alpha.second")])}}),
		M.descriptor("beta", {"publishes": ["beta.reacted"], "subscribes": sub.call("beta")}),
	])


func test_fifo_and_canonical_order(t) -> void:
	var s := M.session(_bus())
	var r: Result = s.execute(F.cmd("alpha:go"))
	t.ok(r, "comando com cascata")
	t.eq(r.value["events"].map(func(e: Dictionary) -> String: return e["type"]),
			["alpha.first", "alpha.second", "zeta.reacted", "beta.reacted"],
			"FIFO: a reação entra no fim; zeta antes de beta (ordem da lista)")
	t.eq(r.value["events"].map(func(e: Dictionary) -> int: return e["ordinal"]), [1, 2, 3, 4], "ordinais contínuos")
	var rng = F.rng()
	t.eq(r.value["events"].slice(2).map(func(e: Dictionary) -> int: return e["payload"]["at"]),
			[rng.next_int(1000).value, rng.next_int(1000).value], "sorteios na ordem canônica, do mesmo fluxo")
	t.eq(s.capture_snapshot().value["payload"]["rng"], rng.capture_state(), "RNG confirmado uma vez")
	t.eq(_sections(s)["zeta"]["data"], {"seen": ["alpha.first", "alpha.second"]}, "seção do assinante gravada")
	t.eq([r.value.keys(), r.value["state"], r.value["sequence"]], [["sequence", "state", "events"], F.state(s), 1],
			"resultado público: estado-base, sem seções")
	r.value["events"][0]["payload"]["x"] = 1
	t.eq(s.execute(F.cmd("alpha:go")).value["events"][0]["payload"], {}, "eventos devolvidos em cópia")


func test_failure_at_each_stage_rolls_back(t) -> void:
	var draw_then := func(result: Variant) -> Callable:
		return func(ctx: Dictionary, _input) -> Variant:
			ctx["random"].next_int(50)
			ctx["section"]["dirty"] = true
			return result
	var refuse := Result.failure(Result.INVALID_STATE, {"reason": "synthetic"})
	var stages := {
		"manipulador recusa": [draw_then.call(refuse), null, Result.INVALID_STATE, "synthetic"],
		"manipulador devolve null": [draw_then.call(null), null, Result.INTERNAL_ERROR, "handler_returned_null"],
		"manipulador malformado": [draw_then.call({"section": {}}), null, Result.INTERNAL_ERROR, "handler_malformed_result"],
		"evento malformado": [draw_then.call(M.outcome({}, [{"type": 1}])), null, Result.INTERNAL_ERROR, "module_outcome_invalid"],
		"tipo não declarado": [draw_then.call(M.outcome({}, [M.event("alpha.x")])), null, Result.INTERNAL_ERROR, "module_outcome_invalid"],
		"seção que o save não grava": [draw_then.call(M.outcome({"k": &"nome"})), null, Result.INTERNAL_ERROR, "module_outcome_invalid"],
		"assinante recusa": [null, draw_then.call(refuse), Result.INVALID_STATE, "synthetic"],
		"assinante devolve null": [null, draw_then.call(null), Result.INTERNAL_ERROR, "handler_returned_null"],
		"assinante com chave extra": [null, draw_then.call(Result.success({"section": {}, "events": [], "career": {}})),
				Result.INTERNAL_ERROR, "module_outcome_invalid"],
		"validação composta": [null, draw_then.call(M.outcome({"bad": true})), Result.INVALID_STATE, "bad_section"],
	}
	var strict := func(data: Dictionary, _view) -> Result:
		return Result.failure(Result.INVALID_STATE, {"reason": "bad_section"}) if data.has("bad") else Result.success(null)
	for name: String in stages:
		var c: Array = stages[name]
		var ok_handler: Callable = draw_then.call(M.outcome({"n": 1}, [M.event("alpha.first")]))
		var s := M.session(M.registry([
			M.descriptor("alpha", {"publishes": ["alpha.first"], "commands": {"alpha:go": c[0] if c[0] != null else ok_handler}}),
			M.descriptor("beta", {"validateSection": strict,
					"subscribes": {"alpha.first": c[1]} if c[1] != null else {}}),
		]))
		F.set_draft(s, {"name": "Antes"})
		var before := M.fingerprint(s)
		var r: Result = s.execute(F.cmd("alpha:go"))
		t.eq([r.code, r.context.get("reason"), r.value], [c[2], c[3], null], name)
		t.eq(M.fingerprint(s), before, "%s: estado, seções, sequência e RNG intactos" % name)
		t.is_false(s.is_blocked(), "%s: sessão segue utilizável" % name)
		t.ok(F.set_draft(s, {"name": "Depois"}), "%s: próximo comando aceito" % name)


func test_failed_rollback_blocks_session(t) -> void:
	var probe = Probe.create(77)
	var fail := func(ctx: Dictionary, _e) -> Result:
		ctx["random"].next_int(9)
		return Result.failure(Result.INVALID_STATE, {"reason": "synthetic"})
	var s = CareerSession.create(F.reader(), probe, F.CAREER_ID, M.registry([
		M.descriptor("alpha", {"publishes": ["alpha.first"], "commands": {"alpha:go": _mark("x", [M.event("alpha.first")])}}),
		M.descriptor("beta", {"subscribes": {"alpha.first": fail}})])).value
	probe.lying_restore = true
	var r: Result = s.execute(F.cmd("alpha:go"))
	t.eq([r.code, r.context.get("reason"), s.is_blocked()], [Result.INTERNAL_ERROR, "random_rollback_failed", true],
			"falha de rollback num assinante bloqueia (DEV-002-C02)")
	t.eq(s.recovery_info().value.keys(), ["state", "creation", "modules", "confirmedSequence", "expectedRandomState"],
			"recuperação técnica inclui prova e seções")
	t.eq(s.recovery_info().value["modules"]["alpha"]["data"], {}, "seção confirmada, não a de trabalho")


func test_event_limit(t) -> void:
	var limit: int = Transaction.MAX_EVENTS_PER_COMMAND
	var burst := func(ctx: Dictionary, c) -> Result:
		var out: Array = []
		for i in c.payload()["n"]:
			out.append(M.event("alpha.tick"))
		return M.outcome(ctx["section"], out)
	var ping := func(ctx: Dictionary, e: Dictionary, reply: String) -> Result:
		return M.outcome(ctx["section"], [M.event(reply)] if e["payload"].is_empty() else [])
	var s := M.session(M.registry([
		M.descriptor("alpha", {"publishes": ["alpha.tick", "alpha.ping"],
			"commands": {"alpha:burst": burst, "alpha:loop": _mark("loop", [M.event("alpha.ping")])},
			"subscribes": {"beta.pong": ping.bind("alpha.ping")}}),
		M.descriptor("beta", {"publishes": ["beta.pong"], "subscribes": {"alpha.ping": ping.bind("beta.pong")}}),
	]))
	t.eq(s.execute(F.cmd("alpha:burst", {"n": limit})).value["events"].size(), limit, "exatamente o limite")
	var before := M.fingerprint(s)
	for c in [F.cmd("alpha:burst", {"n": limit + 1}), F.cmd("alpha:loop")]:
		var r: Result = s.execute(c)
		t.eq([r.code, r.context.get("reason")], [Result.INVALID_STATE, "event_limit_exceeded"], "além do limite: %s" % c.type)
		t.eq(M.fingerprint(s), before, "rollback: %s" % c.type)


func test_guards_still_apply(t) -> void:
	var held := {}
	var hold := func(ctx: Dictionary, _c) -> Result:
		held["random"] = ctx["random"]
		held["ask"] = ctx["ask"]
		held["reentrant"] = held["session"].execute(F.cmd("alpha:go"))
		held["reentrant_query"] = held["session"].query(F.qry(H.QRY_GET_STATE))
		return M.outcome(ctx["section"], [M.event("alpha.first")])
	var draw := func(ctx: Dictionary, _e) -> Result:
		held["open_in_subscriber"] = held["random"].next_int(5).is_ok
		return M.outcome(ctx["section"])
	var s := M.session(M.registry([
		M.descriptor("alpha", {"publishes": ["alpha.first"], "commands": {"alpha:go": hold}}),
		M.descriptor("beta", {"subscribes": {"alpha.first": draw}})]))
	held["session"] = s
	t.fails(s.execute(F.cmd("alpha:go", {}, 5)), Result.CONFLICT, "sequência inesperada")
	t.ok(s.execute(F.cmd("alpha:go", {}, 1)), "comando")
	t.eq(held["reentrant"].context.get("reason"), "reentrant_call", "execute dentro de módulo")
	t.eq(held["reentrant_query"].context.get("reason"), "reentrant_call", "query dentro de módulo")
	t.is_true(held["open_in_subscriber"], "DrawScope aberto até o último assinante")
	t.fails(held["random"].next_int(5), Result.INVALID_STATE, "DrawScope fechado depois")
	t.eq(held["ask"].call("beta:x", {}).context.get("reason"), "ask_closed", "ask guardado não responde depois")
	held.clear()


func test_team_created_event(t) -> void:
	var s := F.session()
	F.set_draft(s, F.ready_patch(F.options(s), 1))
	var r := F.confirm(s)
	var st := F.state(s)
	t.eq(r.value["events"], [{"type": "career.team_created", "source": "career", "ordinal": 1,
			"at": {"season": st["season"], "month": st["month"], "day": st["day"]},
			"payload": {"teamId": st["team"]["id"], "categoryId": st["categoryId"]}}], "uma vez, com o payload da §5.5 (A11)")
	t.eq(r.value["state"], st, "estado criado igual ao público")
	t.eq(F.set_draft(F.session(), {"name": "X"}).value["events"], [], "outros comandos da carreira não emitem")
	t.is_false(F.confirm(s).is_ok, "segunda confirmação recusada")
	var seen: Array = []
	var on_created := func(ctx: Dictionary, e: Dictionary) -> Result:
		seen.append([e["payload"], ctx["career"]["phase"]])
		return M.outcome({"team": e["payload"]["teamId"]})
	var m := M.created(M.registry([M.descriptor("alpha", {"subscribes": {H.EVT_TEAM_CREATED: on_created}})]))
	t.eq(seen, [[r.value["events"][0]["payload"], "team_created"]], "assinante roda uma vez, já com a equipe")
	t.eq(_sections(m)["alpha"]["data"], {"team": st["team"]["id"]}, "ponto de iniciação das seções")
	t.eq(F.state(m), st, "o estado criado não muda por haver assinante")
