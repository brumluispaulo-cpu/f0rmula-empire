extends RefCounted
## DEV-011 T06 — isolamento (A07): módulo que devolve base ou seção alheia,
## `ask` não declarado, leitura sobre cópia, consultas sem efeito.
## Alvo da mutação M6 (módulo devolve o estado-base).

const Result := preload("res://core/contracts/result.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")


func test_module_cannot_return_base_or_other_section(t) -> void:
	var base := {}
	var give := func(ctx: Dictionary, c) -> Result:
		ctx["career"]["reputation"] = 99
		var out := {"section": ctx["section"], "events": []}
		match c.payload()["what"]:
			"career", "state", "creation":
				out[c.payload()["what"]] = ctx["career"]
			"modules":
				out["modules"] = {"beta": {"stolen": true}}
			"base_only":
				return Result.success(ctx["career"])
			"composite":
				return Result.success({"career": ctx["career"], "creation": null, "modules": {}})
		return Result.success(out)
	var s := M.created(M.registry([M.descriptor("alpha", {"commands": {"alpha:give": give}}), M.descriptor("beta")]))
	base = M.fingerprint(s)
	for what in ["career", "state", "creation", "modules", "base_only", "composite"]:
		var r: Result = s.execute(F.cmd("alpha:give", {"what": what}))
		t.eq([r.code, r.context.get("reason")], [Result.INTERNAL_ERROR, "module_outcome_invalid"], "devolveu %s" % what)
		t.eq(M.fingerprint(s), base, "%s: nada mudou" % what)
	t.ok(s.execute(F.cmd("alpha:give", {"what": "nothing"})), "retorno correto")
	t.eq(F.state(s)["reputation"], base["snapshot"]["payload"]["state"]["reputation"],
			"alterar a cópia recebida em ctx.career não muda a base")


func test_malformed_outcomes(t) -> void:
	var box := {}
	var s := M.session(M.registry([M.descriptor("alpha", {"commands": {"alpha:x": func(_ctx, _c) -> Result:
		return Result.success(box["value"])}})]))
	for bad: Variant in [null, [], {}, {"section": {}}, {"events": []}, {"section": [], "events": []}, {"section": {}, "events": {}},
			{"section": {}, "events": [], "baseOps": {}}, {"section": {1: 2}, "events": []},
			{"section": {}, "events": [], "baseOps": [RefCounted.new()]}, {"section": {}, "events": [], &"extra": 1}]:
		box["value"] = bad
		t.eq(s.execute(F.cmd("alpha:x")).context.get("reason"), "module_outcome_invalid", "retorno recusado: %s" % [str(bad).left(60)])
	t.eq(s.last_sequence(), 0, "nada confirmado")


func test_ask_only_declared_and_current(t) -> void:
	var log: Array = []
	var asking := func(ctx: Dictionary, _c) -> Result:
		var dto: Result = ctx["ask"].call("beta:count", {"plus": 1})
		dto.value["n"] = 500
		log.append([ctx["ask"].call("beta:count", {"plus": 1}).value, ctx["ask"].call("gamma:count", {}).context.get("reason"),
				ctx["ask"].call("alpha:self", {}).context.get("reason"), ctx["ask"].call("career:get_state", {}).context.get("reason"),
				ctx["ask"].call("beta:nope", {}).code, ctx["ask"].call("x y", {}).code, ctx["ask"].call("beta:broken", {}).context.get("reason")])
		return M.outcome({"asked": true}, [M.event("alpha.asked")])
	var count := func(view: Dictionary, q) -> Result:
		view["career"]["reputation"] = 77  # cópia; a seção chega travada (PERF-019 T01)
		return Result.success({"n": view["section"].get("base", 10) + q.params().get("plus", 0), "keys": view.keys()})
	var react := func(ctx: Dictionary, _e) -> Result:
		return M.outcome({"base": 40})
	var after := func(ctx: Dictionary, _e) -> Result:
		log.append(ctx["ask"].call("beta:count", {}).value["n"])
		return M.outcome(ctx["section"])
	var s := M.session(M.registry([
		M.descriptor("beta", {"queries": {"beta:count": count, "beta:broken": func(_v, _q): return null}, "subscribes": {"alpha.asked": react}}),
		M.descriptor("gamma", {"queries": {"gamma:count": count}}),
		M.descriptor("alpha", {"dependsOn": ["beta"], "publishes": ["alpha.asked"], "commands": {"alpha:ask": asking},
				"queries": {"alpha:self": count}}),
		M.descriptor("omega", {"dependsOn": ["beta"], "subscribes": {"alpha.asked": after}}),
	]))
	t.ok(s.execute(F.cmd("alpha:ask")), "comando que consulta")
	t.eq(log[0], [{"n": 11, "keys": ["career", "section", "ask"]}, "undeclared_dependency", "undeclared_dependency",
			"undeclared_dependency", Result.NOT_IMPLEMENTED, Result.INVALID_ARGUMENT, "handler_returned_null"],
			"só consultas declaradas, sobre cópias")
	t.eq(log[1], 40, "ask vê a cópia de trabalho atual da transação")


func test_public_queries_have_no_effect(t) -> void:
	var peek := func(view: Dictionary, _q) -> Result:
		view["career"]["reputation"] = 1
		var section: Dictionary = view["section"].duplicate(true)  # a recebida é travada (PERF-019 T01)
		section["x"] = 1
		return Result.success({"has_random": view.has("random"), "section": section})
	var chained := func(view: Dictionary, _q) -> Result:
		return view["ask"].call("alpha:peek", {})
	var s := M.session(M.registry([M.descriptor("alpha", {"queries": {"alpha:peek": peek}}),
			M.descriptor("beta", {"dependsOn": ["alpha"], "queries": {"beta:chained": chained}})]))
	var before := M.fingerprint(s)
	var expected := {"has_random": false, "section": {"x": 1}}
	t.eq(s.query(F.qry("alpha:peek")).value, expected, "consulta de módulo")
	t.eq(s.query(F.qry("beta:chained")).value, expected, "consulta que consulta")
	t.eq(M.fingerprint(s), before, "nada mudou")
	t.fails(s.query(F.qry("alpha:nope")), Result.NOT_IMPLEMENTED, "consulta desconhecida")


func test_two_sessions_with_different_registries(t) -> void:
	var a := M.session(M.full_registry())
	var b := M.session(null)
	t.eq([a.capture_snapshot().value["payload"]["modules"].size(), b.capture_snapshot().value["payload"]["modules"].size()], [5, 0],
			"registros independentes")
	t.fails(b.execute(F.cmd("economy:freeze")), Result.NOT_IMPLEMENTED, "comando só existe na sessão com o módulo")
	t.ok(a.execute(F.cmd("economy:freeze")), "e funciona nela")
