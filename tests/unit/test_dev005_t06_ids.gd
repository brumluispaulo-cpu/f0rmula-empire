extends RefCounted
## DEV-005 T06 — IDs de entidade: namespace, contador, unicidade, fronteira
## int64, atomicidade (contador confirmado só muda se tudo der certo),
## continuidade e nenhuma alocação na fase de rascunho.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")


func test_format_namespace_and_counter(t) -> void:
	var r := Allocator.allocate(1, "team")
	t.ok_value(r, {"id": "team:1", "next": 2}, "primeiro ID de equipe")
	t.ok_value(Allocator.allocate(41, "facility_instance"), {"id": "facility_instance:41", "next": 42}, "namespace de instalação")
	t.is_true(StableId.is_valid(r.value["id"]), "ID emitido é StableId")
	for bad_ns in ["driver", "", "team:x", "Team", &"team", 1, null]:
		t.fails(Allocator.allocate(1, bad_ns), Result.INVALID_ARGUMENT, "namespace fora da allowlist: %s" % var_to_str(bad_ns))
	for bad_counter in [0, -1, 1.0, "1", null]:
		t.fails(Allocator.allocate(bad_counter, "team"), Result.INVALID_STATE, "contador inválido: %s" % var_to_str(bad_counter))


func test_many_unique_single_counter_and_continuity(t) -> void:
	var counter := 1
	var seen: Dictionary = {}
	for i in 200:
		var ns: String = Allocator.NAMESPACES[i % 2]
		var r := Allocator.allocate(counter, ns)
		t.is_false(seen.has(r.value["id"]), "ID único %s" % r.value["id"])
		seen[r.value["id"]] = true
		t.eq(r.value["next"], counter + 1, "contador cresce 1")
		counter = r.value["next"]
	t.eq(seen.size(), 200, "200 IDs distintos com contador único por carreira")
	t.is_false(seen.has("team:2"), "contador único: team:2 não existe porque 2 foi para facility_instance")
	var batch := Allocator.allocate_many(counter, ["team", "facility_instance", "facility_instance"])
	t.ok_value(batch, {"ids": ["team:201", "facility_instance:202", "facility_instance:203"], "next": 204},
			"lote continua do contador, sem reaproveitar")


func test_int64_boundary(t) -> void:
	t.ok_value(Allocator.allocate(Int64.MAX - 1, "team"), {"id": "team:9223372036854775806", "next": Int64.MAX},
			"penúltimo valor emite e avança até INT64_MAX")
	var r := Allocator.allocate(Int64.MAX, "team")
	t.fails(r, Result.OVERFLOW, "INT64_MAX: incremento impossível")
	t.eq(r.value, null, "nenhum ID emitido no overflow")
	t.eq(r.context.get("reason"), "entity_sequence_overflow", "motivo")


func test_batch_is_all_or_nothing(t) -> void:
	var r := Allocator.allocate_many(Int64.MAX - 1, ["team", "facility_instance"])
	t.fails(r, Result.OVERFLOW, "segundo ID estoura")
	t.eq(r.value, null, "nenhum ID do lote é devolvido")
	var r2 := Allocator.allocate_many(5, ["team", "driver"])
	t.fails(r2, Result.INVALID_ARGUMENT, "namespace inválido no meio do lote")
	t.eq(r2.value, null, "nada emitido")


func test_setup_never_allocates_and_survives_restore(t) -> void:
	var s := F.session()
	F.set_draft(s, F.full_patch(F.options(s)))
	t.eq(F.state(s)["nextEntitySequence"], 1, "rascunho não aloca")
	var snap: Dictionary = s.capture_snapshot().value
	t.eq(snap["payload"]["state"]["nextEntitySequence"], 1, "contador no snapshot")
	var restored = F.CareerSession.restore(snap, F.reader(), F.rng(1)).value
	t.eq(F.state(restored)["nextEntitySequence"], 1, "contador preservado após restauração")
	var forged := snap.duplicate(true)
	forged["payload"]["state"]["nextEntitySequence"] = 7
	var r := F.CareerSession.restore(forged, F.reader(), F.rng(1))
	t.fails(r, Result.INVALID_STATE, "setup não pode ter alocações confirmadas")
	t.eq(r.context.get("reason"), "setup_has_allocations", "motivo")
