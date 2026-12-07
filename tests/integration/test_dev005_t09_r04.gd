extends RefCounted
## DEV-005 T09 — R04: o manipulador recebe só um invólucro de sorteio com
## escopo; invólucro retido depois de sucesso/falha/null/malformado não sorteia;
## erros do sorteio; reentrância; consultas sem RNG; sessões independentes.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const RandomSourcePort := preload("res://core/contracts/ports/random_source_port.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const DrawScope := preload("res://core/application/draw_scope.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")


func _cmd(type: String) -> Command:
	return Command.create(type).value


func _build(handlers: Dictionary, seed_value: int = 100) -> Array:
	var d := CommandDispatcher.new()
	for type: String in handlers:
		d.register_command(type, handlers[type])
	d.register_query("t09:peek", func(state, _q): return Result.success(state))
	var rng: Rng = Rng.create(seed_value).value
	return [ApplicationSession.create({"rolls": []}, d, rng).value, rng]


func test_context_exposes_only_scoped_draws(t) -> void:
	var seen := {}
	var pair := _build({"t09:inspect": func(ctx: Dictionary, _c):
		var r = ctx["random"]
		seen["is_port"] = r is RandomSourcePort
		seen["is_scope"] = r.get_script() == DrawScope
		seen["methods"] = ["capture_state", "restore_state", "next_state", "source", "get_source"].filter(
				func(m: String) -> bool: return r.has_method(m))
		seen["draw"] = r.next_int(6).is_ok and r.next_unit_float().is_ok
		ctx["state"]["rolls"].append(1)
		return Result.success(ctx["state"])})
	t.ok(pair[0].execute(_cmd("t09:inspect")), "comando executa")
	t.is_false(seen["is_port"], "contexto não entrega a porta/fonte real")
	t.is_true(seen["is_scope"], "contexto entrega o invólucro de sorteio")
	t.eq(seen["methods"], [], "sem capture/restore/next_state nem getter de fonte")
	t.is_true(seen["draw"], "next_int e next_unit_float em Result")


func test_retained_scope_is_closed_on_every_path(t) -> void:
	var kept: Array = []
	var handlers := {
		"t09:ok": func(ctx, _c): kept.append(ctx["random"]); ctx["random"].next_int(6); return Result.success(ctx["state"]),
		"t09:fail": func(ctx, _c): kept.append(ctx["random"]); ctx["random"].next_int(6); return Result.failure(Result.INVALID_STATE, {}),
		"t09:null": func(ctx, _c): kept.append(ctx["random"]); ctx["random"].next_int(6); return null,
		"t09:malformed": func(ctx, _c): kept.append(ctx["random"]); return 7,
		"t09:not_plain": func(ctx, _c): kept.append(ctx["random"]); return Result.success({"o": RefCounted.new()}),
	}
	var pair := _build(handlers)
	var s: ApplicationSession = pair[0]
	var rng: Rng = pair[1]
	for type: String in handlers:
		s.execute(_cmd(type))
	var after: Dictionary = rng.capture_state()
	t.eq(kept.size(), 5, "invólucro retido nos cinco caminhos")
	for i in kept.size():
		var scope = kept[i]
		t.is_false(scope.is_open(), "caminho %d: fechado" % i)
		var r: Result = scope.next_int(6)
		t.fails(r, Result.INVALID_STATE, "caminho %d: sorteio depois de encerrado" % i)
		t.eq(r.context.get("reason"), "draw_scope_closed", "motivo %d" % i)
		t.fails(scope.next_unit_float(), Result.INVALID_STATE, "caminho %d: float depois de encerrado" % i)
	t.eq(rng.capture_state(), after, "sorteios após encerramento não consomem RNG")


func test_draw_errors_roll_back(t) -> void:
	var pair := _build({
		"t09:bad_bound": func(ctx, _c):
			ctx["random"].next_int(6)
			var r: Result = ctx["random"].next_int(0)
			return r if not r.is_ok else Result.success(ctx["state"]),
	}, 77)
	var r: Result = pair[0].execute(_cmd("t09:bad_bound"))
	t.fails(r, Result.INVALID_ARGUMENT, "erro do sorteio propagado")
	t.eq(pair[1].capture_state()["state"], 77, "RNG revertido ao estado anterior")
	t.eq(pair[0].last_sequence(), 0, "sequência intacta")


func test_malformed_and_out_of_range_source(t) -> void:
	var src := WeirdSource.new()
	var scope = DrawScope.open(src)
	var r: Result = scope.next_int(6)
	t.fails(r, Result.INTERNAL_ERROR, "Result malformado da fonte")
	t.eq(r.context.get("reason"), "random_port_malformed_result", "motivo")
	var f: Result = scope.next_unit_float()
	t.fails(f, Result.INTERNAL_ERROR, "float fora de [0, 1)")
	t.eq(f.context.get("reason"), "random_port_value_out_of_range", "motivo do float")
	t.fails(DrawScope.open(null).next_int(2), Result.INVALID_STATE, "escopo sem fonte nasce fechado")


func test_reentrancy_is_rejected_without_consuming_rng(t) -> void:
	var holder: Array = []
	var inner: Dictionary = {}
	var pair := _build({
		"t09:reenter": func(ctx, _c):
			var s: ApplicationSession = holder[0]
			inner["execute"] = s.execute(Command.create("t09:noop").value)
			inner["query"] = s.query(Query.create("t09:peek").value)
			inner["snapshot"] = s.capture_snapshot()
			ctx["state"]["rolls"].append(ctx["random"].next_int(100).value)
			return Result.success(ctx["state"]),
		"t09:noop": func(ctx, _c): ctx["random"].next_int(5); return Result.success(ctx["state"]),
	}, 1)
	holder.append(pair[0])
	var r: Result = pair[0].execute(_cmd("t09:reenter"))
	t.ok(r, "comando externo conclui")
	for k in ["execute", "query", "snapshot"]:
		t.fails(inner[k], Result.INVALID_STATE, "reentrância em %s" % k)
		t.eq(inner[k].context.get("reason"), "reentrant_call", "motivo %s" % k)
	t.eq(pair[0].last_sequence(), 1, "só o comando externo foi confirmado")
	t.eq(pair[1].capture_state()["state"], 48271, "RNG avançou só pelo sorteio do comando externo")
	t.ok(pair[0].execute(_cmd("t09:noop")), "sessão segue utilizável depois")


func test_independent_sessions(t) -> void:
	var a := F.session(10)
	var b := F.session(10)
	F.set_draft(a, {"name": "A"})
	t.eq(F.state(b)["draft"]["name"], null, "sessões não compartilham estado")
	t.eq(a.capture_snapshot().value["payload"]["rng"], b.capture_snapshot().value["payload"]["rng"], "cada uma com sua fonte")


class WeirdSource:
	extends "res://core/contracts/ports/random_source_port.gd"

	func next_int(_bound: Variant) -> Result:
		var r := Result.new()
		r.is_ok = true
		r.code = Result.NOT_FOUND
		return r

	func next_unit_float() -> Result:
		return Result.success(1.0)
