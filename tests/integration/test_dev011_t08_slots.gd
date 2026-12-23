extends RefCounted
## DEV-011 T08 — slots do DEV-008 com save v3: incompatível nunca sobrescrito
## nem apagado; recuperação pela cópia válida (A08).

const Result := preload("res://core/contracts/result.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")


func test_v3_roundtrip_through_slots(t) -> void:
	var reg := M.full_registry()
	var lab := Lab.open(reg)
	var s := M.created(reg)
	M.evolve(s)
	var snap: Dictionary = s.capture_snapshot().value
	for i in 4:
		t.ok(lab.store.write_snapshot("slot:1", snap), "gravação %d" % (i + 1))
	var info: Dictionary = lab.store.inspect("slot:1").value
	t.eq([info["state"], info["copies"].size(), info["loadGeneration"]], ["ok", 3, 4], "três cópias, ordem de commit intacta")
	t.eq(lab.store.load_slot("slot:1").value["envelope"], snap, "v3 com seções relido igual")
	lab.close()


func test_incompatible_sections_preserved(t) -> void:
	var reg := M.registry([M.descriptor("alpha"), M.descriptor("beta", {"initialSection": Callable()})])
	var cases := {
		"snapshot_unknown_module_section": func(m: Dictionary) -> void: m["omega"] = {"sectionVersion": 1, "data": {}},
		"snapshot_future_section_version": func(m: Dictionary) -> void: m["alpha"]["sectionVersion"] = 2,
		"snapshot_module_section_missing": func(m: Dictionary) -> void: m.erase("beta"),
	}
	for reason: String in cases:
		var lab := Lab.open(reg)
		var good: Dictionary = M.session(reg).capture_snapshot().value
		var bad := good.duplicate(true)
		cases[reason].call(bad["payload"]["modules"])
		var got: Dictionary = lab.probe(good, bad)
		t.eq([got["state"], got["reason"]], ["incompatible", reason], "classificação: %s" % reason)
		t.eq([got["write"], got["preserved"], got["files_same"]], ["slot_incompatible", true, true], "escrita recusada, bytes iguais: %s" % reason)
		t.eq(got["older"], true, "cópia anterior válida continua oferecida: %s" % reason)
		lab.close()


func test_invalid_section_recovers_from_valid_copy(t) -> void:
	var strict := func(data: Dictionary, _view) -> Result:
		return Result.success(null) if data.is_empty() else Result.failure(Result.INVALID_STATE, {"reason": "bad_alpha"})
	var reg := M.registry([M.descriptor("alpha", {"validateSection": strict})])
	var lab := Lab.open(reg)
	var good: Dictionary = M.session(reg).capture_snapshot().value
	var bad := good.duplicate(true)
	bad["payload"]["modules"]["alpha"]["data"] = {"x": 1}
	var got: Dictionary = lab.probe(good, bad)
	t.eq([got["state"], got["reason"], got["older"]], ["recoverable", "snapshot_bad_alpha", true], "corrompida, com recuperação")
	t.eq([got["write"], got["preserved"]], ["", false], "corrompida de fato pode ser substituída (DEV-008)")
	lab.close()
