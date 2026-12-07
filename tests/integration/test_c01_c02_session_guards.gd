extends RefCounted
## DEV-002-C01 — overflow da sequência lógica.
## DEV-002-C02 — falha de restauração do RNG bloqueia a sessão.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const Fx := preload("res://tests/fixtures/technical_fixture.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")
const FaultyRandomSource := preload("res://tests/fixtures/faulty_random_source.gd")


func _cmd(type: String, payload: Dictionary = {}, seq: int = Command.NO_SEQUENCE) -> Command:
	return Command.create(type, payload, seq).value


func _fingerprint(s, rng) -> Dictionary:
	return {"state": s.snapshot(), "seq": s.last_sequence(), "rng": rng.capture_state()}


func test_c01_sequence_at_int64_max_is_rejected_without_changes(t) -> void:
	var rng = Rng.create(1).value
	var created: Result = ApplicationSession.create(Fx.initial_state(), Fx.build_dispatcher(), rng, Int64.MAX)
	t.ok(created, "sessão com sequência confirmada = INT64_MAX")
	var s = created.value
	var before := _fingerprint(s, rng)
	t.fails(s.execute(_cmd(Fx.CMD_INCREMENT, {"amount": 1})), Result.OVERFLOW, "comando sem sequência explícita")
	t.fails(s.execute(_cmd(Fx.CMD_ROLL, {"sides": 6})), Result.OVERFLOW, "comando que consumiria RNG")
	t.eq(_fingerprint(s, rng), before, "estado, sequência e RNG inalterados após overflow")
	t.eq(s.last_sequence(), Int64.MAX, "sequência permanece em INT64_MAX (sem wrap)")


func test_c01_last_valid_sequence_before_max(t) -> void:
	var rng = Rng.create(1).value
	var s = ApplicationSession.create(Fx.initial_state(), Fx.build_dispatcher(), rng, Int64.MAX - 1).value
	var r: Result = s.execute(_cmd(Fx.CMD_INCREMENT, {"amount": 1}, Int64.MAX))
	t.ok(r, "sequência INT64_MAX explícita aceita uma vez")
	t.eq(s.last_sequence(), Int64.MAX, "chegou ao máximo")
	t.fails(s.execute(_cmd(Fx.CMD_INCREMENT, {"amount": 1})), Result.OVERFLOW, "a seguinte transbordaria")
	t.eq(s.snapshot()["counter"], 1, "somente o primeiro comando foi aplicado")


func test_c02_failed_rng_restore_blocks_session(t) -> void:
	var faulty := FaultyRandomSource.new()
	faulty.fail_restore = true
	var s = ApplicationSession.create(Fx.initial_state(), Fx.build_dispatcher(), faulty).value
	var state_before: Dictionary = s.snapshot()
	var r: Result = s.execute(_cmd(Fx.CMD_ROLL_THEN_FAIL))
	t.fails(r, Result.INTERNAL_ERROR, "falha de rollback vira erro interno explícito")
	t.eq(r.context.get("reason"), "random_rollback_failed", "motivo identificado")
	t.eq(r.context.get("original_code"), Result.INVALID_STATE, "erro original preservado no contexto")
	t.eq(r.context.get("expected_random_state"), {"position": 0}, "estado do RNG esperado exposto para recuperação")
	t.is_true(s.is_blocked(), "sessão bloqueada")
	t.eq(s.snapshot(), state_before, "estado confirmado não foi alterado")
	t.eq(s.last_sequence(), 0, "sequência não avançou")
	t.fails(s.execute(_cmd(Fx.CMD_INCREMENT, {"amount": 1})), Result.INVALID_STATE, "comando recusado com sessão bloqueada")
	t.fails(s.query(Query.create(Fx.QRY_COUNTER).value), Result.INVALID_STATE, "consulta recusada com sessão bloqueada")
	t.eq(s.snapshot(), state_before, "nada mudou depois do bloqueio")


func test_c02_rollback_paths_all_checked(t) -> void:
	# Três caminhos de rollback: manipulador falha, retorna nulo, retorna estado inválido.
	var handlers := {
		"probe.fails": func(ctx, _c): ctx["random"].next_int(6); return Result.failure(Result.INVALID_STATE, {}),
		"probe.null": func(ctx, _c): ctx["random"].next_int(6); return null,
		"probe.not_plain": func(ctx, _c): ctx["random"].next_int(6); return Result.success({"o": RefCounted.new()}),
	}
	for type: String in handlers:
		var faulty := FaultyRandomSource.new()
		faulty.fail_restore = true
		var d := Fx.build_dispatcher()
		d.register_command(type, handlers[type])
		var s = ApplicationSession.create(Fx.initial_state(), d, faulty).value
		var r: Result = s.execute(_cmd(type))
		t.fails(r, Result.INTERNAL_ERROR, "%s: erro interno" % type)
		t.eq(r.context.get("reason"), "random_rollback_failed", "%s: rollback verificado" % type)
		t.is_true(s.is_blocked(), "%s: sessão bloqueada" % type)


func test_c02_successful_restore_keeps_session_usable(t) -> void:
	var faulty := FaultyRandomSource.new()  # restaura corretamente
	var s = ApplicationSession.create(Fx.initial_state(), Fx.build_dispatcher(), faulty).value
	t.fails(s.execute(_cmd(Fx.CMD_ROLL_THEN_FAIL)), Result.INVALID_STATE, "falha normal do manipulador")
	t.is_false(s.is_blocked(), "sessão não bloqueada quando o rollback funciona")
	t.eq(faulty.capture_state(), {"position": 0}, "RNG restaurado")
	t.ok(s.execute(_cmd(Fx.CMD_INCREMENT, {"amount": 1})), "sessão continua utilizável")


func test_c02_recovery_by_new_session_from_snapshot(t) -> void:
	var faulty := FaultyRandomSource.new()
	faulty.fail_restore = true
	var s = ApplicationSession.create(Fx.initial_state(), Fx.build_dispatcher(), faulty).value
	s.execute(_cmd(Fx.CMD_INCREMENT, {"amount": 2}))
	var r: Result = s.execute(_cmd(Fx.CMD_ROLL_THEN_FAIL))
	t.is_true(s.is_blocked(), "bloqueada")
	# Recuperação segura: nova sessão a partir do último estado confirmado + RNG esperado.
	var rng = Rng.create(1).value
	var recovered: Result = ApplicationSession.create(s.snapshot(), Fx.build_dispatcher(), rng, s.last_sequence())
	t.ok(recovered, "nova sessão criada a partir do snapshot confirmado")
	t.eq(recovered.value.snapshot()["counter"], 2, "estado confirmado preservado")
	t.eq(r.context.get("expected_random_state"), {"position": 0}, "estado esperado disponível para restaurar a fonte aleatória")
