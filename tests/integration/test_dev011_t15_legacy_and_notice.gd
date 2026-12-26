extends RefCounted
## DEV-011 T15 — saves de fato gravados pela 0.1.x, válidos e adulterados, nas
## duas fases, pela API de slots; estado evoluído; aviso de conversão por eixo
## (schema, catálogo, seção) sem gravação automática (A02, A15).

const Composition := preload("res://ui/composition/career_composition.gd")
const Result := preload("res://core/contracts/result.gd")
const Saves := preload("res://tests/fixtures/modules/legacy_saves.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")


func _plant_bytes(lab, name: String) -> void:
	DirAccess.make_dir_recursive_absolute(lab.root + "/slot_1")
	SF.write_bytes(lab.path(1), Saves.bytes(name))


func test_real_legacy_files(t) -> void:
	for name: String in Saves.ALL:
		var lab = Lab.open()
		_plant_bytes(lab, name)
		var old := Saves.envelope(name)
		var loaded: Result = lab.store.load_slot("slot:1")
		t.ok(loaded, "%s carrega" % name)
		var session: RefCounted = Composition.open(loaded.value["validated"]).value
		var v5: Dictionary = session.capture_snapshot().value
		var state: Dictionary = old["payload"]["state"]
		if name == "V1_DRAFT":
			state["draft"]["researchCenterIds"] = []
		state["reputation"] *= 10  # DEV-015: décimos, no estado e na prova
		state["endedAt"] = null  # DEV-017, nos dois
		state["modality"] = "formula"  # DEV-026A, idem
		var rebound := state.duplicate(true)
		rebound["catalogVersion"] = "2.5.0"  # DEV-012: a versão corrente
		t.is_true(ExactCompare.equals(v5["payload"]["state"], rebound), "%s: estado-base idêntico" % name)
		t.is_true(ExactCompare.equals([v5["payload"]["rng"], v5["payload"]["confirmedSequence"]],
				[old["payload"]["rng"], old["payload"]["confirmedSequence"]]), "%s: RNG e sequência idênticos" % name)
		t.is_true(ExactCompare.equals(v5["payload"]["creation"], state if state["team"] != null else null), "%s: prova" % name)
		var saves := Coordinator.new(lab.store)
		saves.bind_loaded("slot:1", loaded.value["envelope"], 1, loaded.value["validated"])
		t.eq([saves.migrated, saves.is_dirty(session)], [true, false], "%s: avisa, sem sujar" % name)
		t.eq(SF.read_bytes(lab.path(1)), Saves.bytes(name), "%s: nada gravado" % name)
		t.ok(saves.save(session), "%s: salvamento explícito" % name)
		t.is_false(saves.migrated, "%s: aviso encerrado" % name)
		var again: Result = lab.store.load_slot("slot:1")
		saves.bind_loaded("slot:1", again.value["envelope"], 2, again.value["validated"])
		t.eq([again.value["envelope"]["schemaVersion"], saves.migrated], [6, false], "%s: reabertura em v6 sem aviso" % name)
		t.is_true(ExactCompare.equals(again.value["envelope"], v5), "%s: reabertura idêntica" % name)
		lab.close()


## Sob a DEV-012 o save 1.0.0 passa pela reassociação: a divergência é
## preservada como incompatível (§7.2, passo 4). Já convertido para a 2.5.0, o
## mesmo defeito continua sendo corrupção, recuperável pela outra cópia.
func test_tampered_legacy(t) -> void:
	var cases := [
		["V2_TEAM", func(s: Dictionary) -> void: s["finance"]["cashCents"] += 1],
		["V2_TEAM", func(s: Dictionary) -> void: s["day"] += 1],
		["V2_TEAM", func(s: Dictionary) -> void: s["reputation"] = 11],
		["V2_TEAM_FULL", func(s: Dictionary) -> void: s["facilities"].pop_back()],
		["V2_TEAM_FULL", func(s: Dictionary) -> void: s["nextEntitySequence"] += 1],
		["V2_DRAFT", func(s: Dictionary) -> void: s["day"] += 1],
		["V1_DRAFT", func(s: Dictionary) -> void: s["draft"]["countryId"] = "country:zz"],
	]
	for i in cases.size():
		var bad := Saves.envelope(cases[i][0])
		cases[i][1].call(bad["payload"]["state"])
		for reg: Variant in [null, M.full_registry()]:
			var r := M.restore(bad, reg)
			t.eq([r.code, r.context.get("reason")], [Result.NOT_IMPLEMENTED, "catalog_rebind_mismatch"],
					"adulteração %d em %s, módulos: %s" % [i, cases[i][0], reg != null])
		var lab = Lab.open()
		var got: Dictionary = lab.probe(Saves.envelope(cases[i][0]), bad)
		t.eq([got["state"], got["older"], got["write"], got["files_same"]], ["incompatible", true, "slot_incompatible", true],
				"adulteração %d: incompatível, bytes preservados" % i)
		lab.close()
		var current: Dictionary = M.restore(Saves.envelope(cases[i][0])).value.capture_snapshot().value
		var bad_current := current.duplicate(true)
		cases[i][1].call(bad_current["payload"]["state"])
		t.eq(M.restore(bad_current).code, Result.INVALID_STATE, "adulteração %d na 2.5.0" % i)
		lab = Lab.open()
		got = lab.probe(current, bad_current)
		t.eq([got["state"], got["older"]], ["recoverable", true], "adulteração %d na 2.5.0: recuperável pela outra cópia" % i)
		lab.close()


func test_evolved_and_retry(t) -> void:
	var reg := M.full_registry()
	var s := M.created(reg)
	M.evolve(s)
	var snap: Dictionary = s.capture_snapshot().value
	for i in 2:
		var r := M.restore(snap, reg)
		t.ok(r, "estado evoluído, tentativa %d" % (i + 1))
		t.eq(r.value.capture_snapshot().value, snap, "idêntico")
	var bad := snap.duplicate(true)
	bad["payload"]["state"]["finance"]["cashCents"] += 1
	for i in 2:
		t.fails(M.restore(bad, reg), Result.INVALID_STATE, "falha repetível %d" % (i + 1))
	t.ok(M.restore(snap, reg), "falha anterior não contamina")


func test_notice_per_axis(t) -> void:
	var old: Dictionary = M.session(M.registry([M.descriptor("alpha")])).capture_snapshot().value
	var step := func(d: Dictionary) -> Result: return Result.success(d)
	var newer := M.registry([M.descriptor("alpha", {"sectionVersion": 2, "sectionMigrations": {1: step}})])
	var converted: Dictionary = M.restore(old, newer).value.capture_snapshot().value
	t.is_true(Coordinator.was_converted(old, converted), "só seção")
	var added := M.registry([M.descriptor("alpha"), M.descriptor("beta")])
	t.is_true(Coordinator.was_converted(old, M.restore(old, added).value.capture_snapshot().value), "seção criada na carga")
	t.is_false(Coordinator.was_converted(old, old), "sem conversão")
	var schema := old.duplicate(true)
	schema["schemaVersion"] = 2
	t.is_true(Coordinator.was_converted(schema, old), "só schema")
	var catalog := old.duplicate(true)
	catalog["payload"]["state"]["catalogVersion"] = "0.9.0"
	t.is_true(Coordinator.was_converted(catalog, old), "só catálogo corrente (DEV-012)")
	catalog["schemaVersion"] = 2
	t.is_true(Coordinator.was_converted(catalog, converted), "os três combinados")
	var lab = Lab.open(newer)
	lab.plant(1, "a", 1, old)
	var bytes := SF.read_bytes(lab.path(1))
	var loaded: Result = lab.store.load_slot("slot:1")
	var saves := Coordinator.new(lab.store)
	saves.bind_loaded("slot:1", loaded.value["envelope"], 1, loaded.value["validated"])
	t.is_true(saves.migrated, "aviso com o mesmo schema")
	t.eq(SF.read_bytes(lab.path(1)), bytes, "nada gravado")
	t.ok(saves.save(Composition.open(loaded.value["validated"], newer).value), "salvar")
	loaded = lab.store.load_slot("slot:1")
	saves.bind_loaded("slot:1", loaded.value["envelope"], 2, loaded.value["validated"])
	t.is_false(saves.migrated, "não avisa de novo")
	lab.close()
