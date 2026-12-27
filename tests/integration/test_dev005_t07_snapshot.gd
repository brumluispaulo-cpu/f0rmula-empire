extends RefCounted
## DEV-005 T07 — snapshot lógico e replay: versão, campos, RNG, sequência,
## compatibilidade, restauração em instância nova, isolamento, mesmos comandos
## após retomada, mutação do snapshot, duas sessões independentes e sessão
## bloqueada sem snapshot enganoso. O T09 de replay original continua intacto.

const Result := preload("res://core/contracts/result.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const FaultyRandomSource := preload("res://tests/fixtures/faulty_random_source.gd")


func test_snapshot_shape_and_contents(t) -> void:
	var s := F.session(4321)
	F.set_draft(s, {"name": "Equipe S"})
	var snap: Dictionary = s.capture_snapshot().value
	t.eq(snap.keys(), ["schemaVersion", "payload"], "envelope")
	t.eq(snap["schemaVersion"], 6, "schemaVersion 6 (DEV-026A)")
	t.eq(snap["payload"].keys(), ["state", "creation", "modules", "confirmedSequence", "rng"], "payload")
	t.eq([snap["payload"]["creation"], snap["payload"]["modules"]], [null, {}], "rascunho sem prova; produção sem módulos")
	t.eq(snap["payload"]["confirmedSequence"], 1, "sequência confirmada")
	t.eq(snap["payload"]["rng"], {"schemaVersion": 1, "algorithm": "pm48271-v1", "state": 4321}, "RNG")
	t.eq(snap["payload"]["state"]["catalogVersion"], "2.7.0", "versão do catálogo dentro do estado")
	t.eq(snap["payload"]["state"], F.state(s), "estado igual ao confirmado")
	for absent in ["slot", "savedAt", "file", "hash", "ui"]:
		t.is_false(snap.has(absent) or snap["payload"].has(absent), "sem %s" % absent)
	snap["payload"]["state"]["draft"]["name"] = "Mutado"
	t.eq(F.state(s)["draft"]["name"], "Equipe S", "snapshot é cópia defensiva")


func test_restore_new_instance_and_replay_equivalence(t) -> void:
	var a: RefCounted = Composition.create_new("career:replay", 9001).value
	var opts := F.options(a)
	var cmds := [
		[H.CMD_SET_DRAFT, {"name": "Equipe R"}], [H.CMD_SET_DRAFT, {"countryId": opts["countries"][5]["id"]}],
		[H.CMD_CLEAR_DRAFT, {}], [H.CMD_SET_DRAFT, F.full_patch(opts)], [H.CMD_SET_DRAFT, {"primaryColor": "#000000"}],
	]
	for i in 2:
		a.execute(F.cmd(cmds[i][0], cmds[i][1]))
	var snap: Dictionary = a.capture_snapshot().value
	var b_r := Composition.restore(snap)
	t.ok(b_r, "restauração em instância nova")
	var b: RefCounted = b_r.value
	t.is_false(a == b, "instâncias distintas")
	t.eq(b.last_sequence(), 2, "sequência retomada")
	for i in range(2, cmds.size()):
		var ra: Result = a.execute(F.cmd(cmds[i][0], cmds[i][1]))
		var rb: Result = b.execute(F.cmd(cmds[i][0], cmds[i][1], i + 1))
		t.eq([ra.code, rb.code], ["OK", "OK"], "comando %d nas duas sessões" % (i + 1))
	t.eq(F.state(b), F.state(a), "mesmos comandos após retomada produzem os mesmos dados")
	t.eq(b.capture_snapshot().value, a.capture_snapshot().value, "snapshots finais idênticos (estado, sequência e RNG)")
	F.set_draft(a, {"name": "Só A"})
	t.eq(F.state(b)["draft"]["name"], "Equipe Fixture", "sessões independentes após restauração")


func test_invalid_snapshots_rejected_without_session(t) -> void:
	var s := F.session()
	var good: Dictionary = s.capture_snapshot().value
	var cases := [
		[func(x: Dictionary) -> void: x["schemaVersion"] = 7, Result.NOT_IMPLEMENTED, "versão de snapshot"],
		[func(x: Dictionary) -> void: x["schemaVersion"] = 1.0, Result.INVALID_ARGUMENT, "versão float"],
		[func(x: Dictionary) -> void: x["extra"] = 1, Result.INVALID_ARGUMENT, "campo extra no envelope"],
		[func(x: Dictionary) -> void: x["payload"].erase("rng"), Result.INVALID_ARGUMENT, "sem RNG"],
		[func(x: Dictionary) -> void: x["payload"]["confirmedSequence"] = -1, Result.INVALID_ARGUMENT, "sequência negativa"],
		[func(x: Dictionary) -> void: x["payload"]["confirmedSequence"] = "3", Result.INVALID_ARGUMENT, "sequência String"],
		[func(x: Dictionary) -> void: x["payload"]["rng"]["algorithm"] = "xorshift", Result.NOT_IMPLEMENTED, "algoritmo"],
		[func(x: Dictionary) -> void: x["payload"]["rng"]["schemaVersion"] = 2, Result.NOT_IMPLEMENTED, "versão do RNG"],
		[func(x: Dictionary) -> void: x["payload"]["rng"]["extra"] = 0, Result.INVALID_ARGUMENT, "campo extra no RNG"],
		[func(x: Dictionary) -> void: x["payload"]["rng"]["state"] = 0, Result.INVALID_ARGUMENT, "estado de RNG fora da faixa"],
		[func(x: Dictionary) -> void: x["payload"]["state"]["catalogVersion"] = "0.9.0", Result.INVALID_STATE, "catálogo incompatível"],
		[func(x: Dictionary) -> void: x["payload"]["state"]["phase"] = "team_created", Result.INVALID_STATE, "fase"],
		[func(x: Dictionary) -> void: x["payload"]["state"]["finance"] = {"cashCents": 1}, Result.INVALID_STATE, "saldo injetado"],
		[func(x: Dictionary) -> void: x["payload"]["state"]["draft"]["investorId"] = "investor:selvarin", Result.INVALID_STATE, "investidor sem oferta no estado"],
		[func(x: Dictionary) -> void: x["payload"][&"rng2"] = 1, Result.INVALID_ARGUMENT, "chave StringName"],
	]
	for c in cases:
		var bad := good.duplicate(true)
		c[0].call(bad)
		var r := CareerSession.restore(bad, F.reader(), F.rng(1))
		t.fails(r, c[1], "snapshot inválido: %s" % c[2])
		t.eq(r.value, null, "nenhuma sessão: %s" % c[2])
	t.fails(CareerSession.restore(null, F.reader(), F.rng(1)), Result.INVALID_ARGUMENT, "snapshot nulo")
	t.fails(Composition.restore({"payload": 1}), Result.INVALID_ARGUMENT, "composição recusa snapshot sem RNG")
	t.ok(CareerSession.restore(good, F.reader(), F.rng(1)), "controle: snapshot original restaura")


func test_failed_restore_does_not_touch_live_session(t) -> void:
	var s := F.session()
	F.set_draft(s, {"name": "Viva"})
	var snap: Dictionary = s.capture_snapshot().value
	snap["payload"]["state"]["reputation"] = 99
	t.is_false(CareerSession.restore(snap, F.reader(), F.rng(1)).is_ok, "restauração falha")
	t.eq(F.state(s)["draft"]["name"], "Viva", "sessão viva intacta")
	t.eq(s.last_sequence(), 1, "sequência viva intacta")


func test_restore_rng_is_verified_and_independent(t) -> void:
	var s := F.session(1234)
	var snap: Dictionary = s.capture_snapshot().value
	var rng_b = F.rng(55)
	var b = CareerSession.restore(snap, F.reader(), rng_b).value
	t.eq(rng_b.capture_state()["state"], 1234, "RNG novo restaurado para o estado do snapshot")
	t.eq(b.capture_snapshot().value["payload"]["rng"]["state"], 1234, "snapshot da restaurada")
	t.fails(CareerSession.restore(snap, F.reader(), FaultyRandomSource.new()), Result.INVALID_ARGUMENT,
			"fonte que não aceita o snapshot de RNG")


func test_blocked_session_has_no_misleading_snapshot(t) -> void:
	var d := CommandDispatcher.new()
	d.register_command("career:roll_fail", func(ctx: Dictionary, _c) -> Result:
		ctx["random"].next_int(6)
		return Result.failure(Result.INVALID_STATE, {"reason": "forced"}))
	var fake := FaultyRandomSource.new()
	var app: ApplicationSession = ApplicationSession.create({"x": 1}, d, fake).value
	fake.fail_restore = true
	t.fails(app.execute(F.cmd("career:roll_fail")), Result.INTERNAL_ERROR, "rollback falho bloqueia")
	var snap := app.capture_snapshot()
	t.fails(snap, Result.INVALID_STATE, "sessão bloqueada não produz snapshot normal")
	t.eq(snap.context.get("reason"), "session_blocked", "motivo")
	var rec := app.recovery_info()
	t.ok(rec, "recuperação técnica disponível")
	t.eq(rec.value["expectedRandomState"], {"position": 0}, "estado de RNG esperado para recuperar")
	t.eq(rec.value["confirmedSequence"], 0, "sequência confirmada")
	t.fails(F.session().recovery_info(), Result.INVALID_STATE, "sessão saudável não oferece recuperação")
