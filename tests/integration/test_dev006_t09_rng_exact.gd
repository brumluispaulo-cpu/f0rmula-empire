extends RefCounted
## DEV-006 T09 — R-DEV005-03: igualdade estrutural com tipos exatos e cópia
## defensiva da captura de RNG anterior. Porta com dicionário compartilhado,
## troca int/float e restauração mentirosa; vetores dourados preservados.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const Probe := preload("res://tests/fixtures/career/probe_random_source.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")


func test_exact_compare(t) -> void:
	t.is_true(ExactCompare.equals({"a": 1, "b": [1, "x"]}, {"b": [1, "x"], "a": 1}), "ordem de chaves irrelevante")
	t.is_false(ExactCompare.equals(1, 1.0), "int ≠ float (o == do GDScript diz igual: %s)" % [1 == 1.0])
	t.is_false(ExactCompare.equals({"s": 10}, {"s": 10.0}), "aninhado int ≠ float")
	t.is_false(ExactCompare.equals("a", &"a"), "String ≠ StringName")
	t.is_false(ExactCompare.equals({1: "x"}, {"1": "x"}), "chave int ≠ chave String")
	t.is_false(ExactCompare.equals([1, 2], [2, 1]), "ordem de Array importa")
	t.is_false(ExactCompare.equals({"a": 1}, {"a": 1, "b": 2}), "chaves extras")
	t.eq(ExactCompare.first_difference({"t": {"x": [1, 2]}}, {"t": {"x": [1, 3]}}), "$.t.x[1]", "caminho da diferença")
	var loop: Array = []
	loop.append(loop)
	t.is_false(ExactCompare.equals(loop, [[[]]]), "estrutura cíclica termina (profundidade limitada)")
	loop.clear()


func _session(probe) -> ApplicationSession:
	var d := CommandDispatcher.new()
	d.register_command("t09:fail", func(ctx: Dictionary, _c) -> Result:
		ctx["random"].next_int(1000)
		ctx["random"].next_int(1000)
		return Result.failure(Result.INVALID_STATE, {"reason": "forçada"}))
	return ApplicationSession.create({}, d, probe).value


func test_shared_dictionary_port_rolls_back_correctly(t) -> void:
	var probe := Probe.create(10)
	probe.shared_capture = true
	var s := _session(probe)
	t.fails(s.execute(Command.create("t09:fail").value), Result.INVALID_STATE, "comando falha e faz rollback")
	t.is_false(s.is_blocked(), "rollback verificado com a cópia defensiva")
	t.eq(probe.inner.capture_state()["state"], 10, "RNG realmente restaurado ao estado anterior (sem a cópia, voltaria ao estado avançado)")


func test_int_float_swap_blocks(t) -> void:
	var probe := Probe.create(10)
	probe.float_after_restore = true
	var s := _session(probe)
	var r := s.execute(Command.create("t09:fail").value)
	t.fails(r, Result.INTERNAL_ERROR, "captura pós-rollback com float no lugar de int")
	t.eq(r.context.get("restore_result"), "mismatch", "divergência de tipo detectada")
	t.is_true(s.is_blocked(), "sessão bloqueada")


func test_career_restore_uses_exact_compare(t) -> void:
	var snap: Dictionary = F.session().capture_snapshot().value
	var probe := Probe.create(10)
	probe.float_after_restore = true
	t.fails(CareerSession.restore(snap, F.reader(), probe), Result.INTERNAL_ERROR, "restauração com tipo trocado recusada")
	var liar := Probe.create(10)
	liar.lying_restore = true
	t.fails(CareerSession.restore(snap, F.reader(), liar), Result.INTERNAL_ERROR, "restauração mentirosa recusada")


func test_golden_vectors(t) -> void:
	var rng: Rng = Rng.create(1).value
	var got: Array = []
	for i in 5:
		got.append(rng.next_state())
	t.eq(got, [48271, 182605794, 1291394886, 1914720637, 2078669041], "vetor dourado da seed 1")
	t.ok_value(Rng.create(1).value.next_unit_float(), 48270.0 / 2147483646.0, "float inalterado")
