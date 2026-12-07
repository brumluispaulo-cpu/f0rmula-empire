extends RefCounted
## DEV-005-C01 e C02 (auditoria, rodada 1).
## C01: a guarda de reentrância cobre a transação inteira — captura do RNG,
## manipulador, validador, commit/rollback — e também consultas e captura de
## snapshot, inclusive callbacks das portas. Liberada em todos os caminhos.
## C02: faixa real do RNG nas fronteiras da carreira; snapshot normal nunca
## inválido; rollback confere a captura efetivamente restaurada; sorteio
## "bem-sucedido" fora de [0, bound) é rejeitado.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const DrawScope := preload("res://core/application/draw_scope.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const CareerSnapshot := preload("res://core/domain/career/career_snapshot.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Probe := preload("res://tests/fixtures/career/probe_random_source.gd")


func _cmd(type: String, seq: int = 0) -> Command:
	return Command.create(type, {}, seq).value


func _dispatcher() -> CommandDispatcher:
	var d := CommandDispatcher.new()
	d.register_command("c01:roll", func(ctx: Dictionary, _c):
		var r: Result = ctx["random"].next_int(100)
		if not r.is_ok:
			return r
		ctx["state"]["rolls"].append(r.value)
		return Result.success(ctx["state"]))
	d.register_command("c01:fail", func(ctx: Dictionary, _c):
		ctx["random"].next_int(100)
		return Result.failure(Result.INVALID_STATE, {"reason": "forced"}))
	d.register_query("c01:peek", func(s, _q): return Result.success(s))
	return d


## Sessão cujo VALIDADOR tenta reentrar (execute/query/capture_snapshot).
func test_c01_reentrant_validator_is_rejected(t) -> void:
	var holder: Array = []
	var seen: Dictionary = {}
	var validator := func(state: Dictionary) -> Result:
		if not holder.is_empty():
			var s: ApplicationSession = holder[0]
			seen["execute"] = s.execute(Command.create("c01:roll", {}, 0).value)
			seen["query"] = s.query(Query.create("c01:peek").value)
			seen["snapshot"] = s.capture_snapshot()
		return Result.success(state)
	var rng: Rng = Rng.create(1).value
	var s: ApplicationSession = ApplicationSession.create({"rolls": []}, _dispatcher(), rng, 0, validator).value
	holder.append(s)
	var r := s.execute(_cmd("c01:roll"))
	t.ok(r, "comando externo confirmado")
	for k in ["execute", "query", "snapshot"]:
		t.fails(seen[k], Result.INVALID_STATE, "validador reentrante: %s recusado" % k)
		t.eq(seen[k].context.get("reason"), "reentrant_call", "motivo %s" % k)
	t.eq(s.last_sequence(), 1, "sem commit duplo: uma só sequência")
	t.eq((s.snapshot()["rolls"] as Array).size(), 1, "um só sorteio confirmado")
	t.eq(rng.capture_state()["state"], 48271, "RNG avançou exatamente uma vez")
	holder.clear()
	t.ok(s.execute(_cmd("c01:roll")), "guarda liberada: execução normal depois")
	t.ok(s.query(Query.create("c01:peek").value), "consulta normal depois")
	t.ok(s.capture_snapshot(), "captura normal depois")


## Validador reentrante em caminho de FALHA (validador reprova): rollback sem
## efeitos e guarda liberada.
func test_c01_reentrant_failing_validator(t) -> void:
	var holder: Array = []
	var seen: Dictionary = {}
	var validator := func(state: Dictionary) -> Result:
		if not holder.is_empty() and (state["rolls"] as Array).size() > 0:
			seen["execute"] = holder[0].execute(Command.create("c01:roll").value)
			return Result.failure(Result.INVALID_STATE, {"reason": "reprovado"})
		return Result.success(state)
	var rng: Rng = Rng.create(7).value
	var s: ApplicationSession = ApplicationSession.create({"rolls": []}, _dispatcher(), rng, 0, validator).value
	holder.append(s)
	t.fails(s.execute(_cmd("c01:roll")), Result.INVALID_STATE, "validador reprova")
	t.fails(seen["execute"], Result.INVALID_STATE, "reentrância recusada no caminho de falha")
	t.eq([s.last_sequence(), s.snapshot()["rolls"], rng.capture_state()["state"]], [0, [], 7], "nada confirmado, RNG restaurado")
	holder.clear()
	t.ok(s.execute(_cmd("c01:roll")), "guarda liberada após falha")


## Callbacks das portas durante captura (execute e capture_snapshot) e
## durante o rollback tentam reentrar.
func test_c01_port_callbacks_cannot_reenter(t) -> void:
	var probe := Probe.create(10)
	var s: ApplicationSession = ApplicationSession.create({"rolls": []}, _dispatcher(), probe).value
	var seen: Array = []
	probe.on_capture = func() -> void: seen.append(s.execute(_cmd("c01:roll")))
	t.ok(s.execute(_cmd("c01:roll")), "comando externo com callback na captura")
	t.ok(s.capture_snapshot(), "captura de snapshot com callback")
	probe.on_capture = Callable()
	probe.on_restore = func() -> void: seen.append(s.query(Query.create("c01:peek").value))
	t.fails(s.execute(_cmd("c01:fail")), Result.INVALID_STATE, "falha com rollback e callback no restore")
	probe.on_restore = Callable()
	t.eq(seen.size(), 3, "três tentativas de reentrância pelas portas")
	for r in seen:
		t.fails(r, Result.INVALID_STATE, "callback de porta recusado")
		t.eq(r.context.get("reason"), "reentrant_call", "motivo")
	t.eq(s.last_sequence(), 1, "só o comando externo confirmado")
	t.ok(s.execute(_cmd("c01:roll")), "sessão utilizável depois")


# --- C02 ---------------------------------------------------------------------

func test_c02_rng_snapshot_range_enforced(t) -> void:
	for bad in [0, -1, 2147483647, 9223372036854775807]:
		var r := CareerSnapshot.check_rng({"schemaVersion": 1, "algorithm": "pm48271-v1", "state": bad})
		t.fails(r, Result.INVALID_ARGUMENT, "estado de RNG %d fora de [1, 2147483646]" % bad)
	for good in [1, 2147483646]:
		t.ok(CareerSnapshot.check_rng({"schemaVersion": 1, "algorithm": "pm48271-v1", "state": good}), "limite %d aceito" % good)
	var script_ref: Script = CareerSnapshot
	var consts: Dictionary = script_ref.get_script_constant_map()
	t.eq([consts.get("RNG_STATE_MIN"), consts.get("RNG_STATE_MAX")], [Rng.STATE_MIN, Rng.STATE_MAX],
			"faixa do contrato igual à do pm48271-v1")


func test_c02_invalid_port_state_at_creation(t) -> void:
	for bad in [0, -5, 2147483647, 1.0]:
		var probe := Probe.create(10)
		probe.forced_capture = {"schemaVersion": 1, "algorithm": "pm48271-v1", "state": bad}
		var r := CareerSession.create(F.reader(), probe, F.CAREER_ID)
		t.fails(r, Result.INVALID_ARGUMENT, "fonte com estado %s recusada na criação" % [bad])
		t.eq(r.value, null, "nenhuma sessão")


func test_c02_port_invalid_after_opening_no_normal_snapshot(t) -> void:
	var probe := Probe.create(10)
	var s = CareerSession.create(F.reader(), probe, F.CAREER_ID).value
	t.ok(s.capture_snapshot(), "controle: captura válida")
	probe.forced_capture = {"schemaVersion": 1, "algorithm": "pm48271-v1", "state": 0}
	var r: Result = s.capture_snapshot()
	t.fails(r, Result.INTERNAL_ERROR, "fonte inválida após abertura: nenhum snapshot normal")
	t.eq(r.value, null, "sem snapshot")
	probe.forced_capture = {"schemaVersion": 1, "algorithm": "outro", "state": 5}
	t.fails(s.capture_snapshot(), Result.INTERNAL_ERROR, "algoritmo divergente após abertura")


func test_c02_lying_restore_blocks_session(t) -> void:
	var probe := Probe.create(10)
	var s: ApplicationSession = ApplicationSession.create({"rolls": []}, _dispatcher(), probe).value
	probe.lying_restore = true
	var r := s.execute(_cmd("c01:fail"))
	t.fails(r, Result.INTERNAL_ERROR, "restore 'bem-sucedido' sem restaurar")
	t.eq(r.context.get("reason"), "random_rollback_failed", "motivo")
	t.eq(r.context.get("restore_result"), "mismatch", "captura pós-rollback diverge da anterior")
	t.is_true(s.is_blocked(), "sessão bloqueada")
	t.eq(r.context.get("expected_random_state")["state"], 10, "estado esperado para recuperação")
	var probe2 := Probe.create(10)
	var snap: Dictionary = F.session().capture_snapshot().value
	probe2.lying_restore = true
	t.fails(CareerSession.restore(snap, F.reader(), probe2), Result.INTERNAL_ERROR, "restauração de carreira mentirosa recusada")


func test_c02_draw_out_of_range_rejected(t) -> void:
	for v in [-1, 6, 100]:
		var probe := Probe.create(10)
		probe.forced_draw = v
		var r: Result = DrawScope.open(probe).next_int(6)
		t.fails(r, Result.INTERNAL_ERROR, "sorteio %d fora de [0, 6)" % v)
		t.eq(r.context.get("reason"), "random_port_value_out_of_range", "motivo")
	var probe_ok := Probe.create(10)
	probe_ok.forced_draw = 5
	t.ok_value(DrawScope.open(probe_ok).next_int(6), 5, "limite superior válido (bound - 1)")
	t.fails(DrawScope.open(Probe.create(10)).next_int(0), Result.INVALID_ARGUMENT, "bound inválido segue INVALID_ARGUMENT")
	var probe3 := Probe.create(10)
	probe3.forced_draw = 100  # o comando sorteia com bound 100: 100 está fora de [0, 100)
	var s: ApplicationSession = ApplicationSession.create({"rolls": []}, _dispatcher(), probe3).value
	t.fails(s.execute(_cmd("c01:roll")), Result.INTERNAL_ERROR, "comando com sorteio fora de faixa não confirma")
	t.eq([s.last_sequence(), s.snapshot()["rolls"]], [0, []], "nada confirmado")
	t.eq(probe3.capture_state()["state"], 10, "RNG revertido")


func test_c02_golden_vectors_preserved(t) -> void:
	var rng: Rng = Rng.create(1).value
	var got: Array = []
	for i in 5:
		got.append(rng.next_state())
	t.eq(got, [48271, 182605794, 1291394886, 1914720637, 2078669041], "vetor dourado da seed 1")
	var s := F.session(1)
	var scope := DrawScope.open(Rng.create(1).value)
	t.ok_value(scope.next_int(2147483646), 48270, "next_int pelo escopo preserva o valor")
	t.eq(s.capture_snapshot().value["payload"]["rng"]["state"], 1, "snapshot de carreira com estado válido")
