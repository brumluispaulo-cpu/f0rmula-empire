extends RefCounted
## DEV-011 T07 — snapshot v3: v1 -> v3, v2 -> v3, ida e volta, versão futura,
## seção desconhecida, futura, ausente com e sem `initialSection`, migração de
## seção e ordem de chaves. Alvo das mutações M3 e M4.

const Result := preload("res://core/contracts/result.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_snapshots.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")
const Migrations := preload("res://core/domain/career/snapshot_migrations.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")


func _reason(r: Result) -> Array:
	return [r.code, r.context.get("reason", "")]


## alpha v2: v1 guardava "n"; v2 guarda "count".
func _alpha_v2(overrides: Dictionary = {}) -> Dictionary:
	var d := M.descriptor("alpha", {"sectionVersion": 2,
		"sectionMigrations": {1: func(data: Dictionary) -> Result: return Result.success({"count": data["n"]})},
		"validateSection": func(data: Dictionary, _view) -> Result:
			return Result.success(null) if data.keys() == ["count"] and typeof(data["count"]) == TYPE_INT \
					else Result.failure(Result.INVALID_STATE, {"reason": "bad_alpha"}),
		"initialSection": func(_view) -> Result: return Result.success({"count": 0})})
	d.merge(overrides, true)
	return d


func test_chain_from_every_version(t) -> void:
	var draft := F.session()
	F.set_draft(draft, {"name": "Legado", "countryId": "country:br"})
	for s in [draft, F.created_session()]:
		var v5: Dictionary = s.capture_snapshot().value
		var versions := [Legacy.as_v4(v5), Legacy.as_v3(v5), Legacy.as_v2(v5)]
		if s == draft:
			versions.append(Legacy.as_v1(v5))
		for old: Dictionary in versions:
			var before := old.duplicate(true)
			var r := M.restore(old)
			var label := "v%d %s" % [old["schemaVersion"], v5["payload"]["state"]["phase"]]
			t.ok(r, label)
			t.is_true(ExactCompare.equals(r.value.capture_snapshot().value, v5), "%s: base, sequência e RNG idênticos em v5" % label)
			t.is_true(ExactCompare.equals(old, before), "%s: entrada intacta" % label)
	var created: Dictionary = F.created_session().capture_snapshot().value["payload"]
	t.is_true(ExactCompare.equals(created["creation"], created["state"]), "prova = cópia integral da abertura")
	t.is_false(is_same(created["creation"], created["state"]), "sem referência compartilhada")


func test_migration_steps_are_structural(t) -> void:
	var v2 := Legacy.as_v2(F.created_session().capture_snapshot().value)
	v2["payload"]["state"]["finance"]["cashCents"] = -7
	var r := Migrations.migrate(v2)
	t.eq([r.is_ok, r.value["payload"]["creation"]["finance"]["cashCents"]], [true, -7], "copiar não valida")
	t.is_false(M.restore(v2).is_ok, "a reconstrução recusa a prova adulterada")
	t.eq(_reason(Migrations.migrate({"schemaVersion": 2, "payload": {"state": 1, "confirmedSequence": 0, "rng": {}}})),
			[Result.INVALID_STATE, "state_not_dictionary"], "estado que não é dicionário")
	t.eq(_reason(Migrations.migrate({"schemaVersion": 0, "payload": {}})), [Result.INTERNAL_ERROR, "migration_step_missing"],
			"passo ausente é defeito do código")


func test_roundtrip_is_byte_identical(t) -> void:
	var s := M.created(M.full_registry())
	for r: Result in M.evolve(s):
		t.ok(r, "evolução por comando")
	var snap: Dictionary = s.capture_snapshot().value
	var bytes: PackedByteArray = Codec.encode(snap).value
	var decoded: Dictionary = Codec.decode(bytes).value
	var r := M.restore(decoded, M.full_registry())
	t.ok(r, "estado evoluído restaura")
	t.eq(Codec.encode(r.value.capture_snapshot().value).value, bytes, "ida e volta byte a byte")


func test_sections_sorted_whatever_the_order(t) -> void:
	var regs := [M.registry([M.descriptor("zeta"), M.descriptor("alpha"), M.descriptor("mid")]),
			M.registry([M.descriptor("mid"), M.descriptor("zeta"), M.descriptor("alpha")])]
	var a: Dictionary = M.session(regs[0]).capture_snapshot().value
	var b: Dictionary = M.session(regs[1]).capture_snapshot().value
	t.eq(a["payload"]["modules"].keys(), ["alpha", "mid", "zeta"], "ordem crescente de id, não a de registro")
	t.eq(Codec.encode(a).value, Codec.encode(b).value, "mesmos bytes com registros em ordens diferentes")
	var shuffled := a.duplicate(true)
	shuffled["payload"]["modules"] = {"zeta": a["payload"]["modules"]["zeta"], "alpha": a["payload"]["modules"]["alpha"],
			"mid": a["payload"]["modules"]["mid"]}
	var r := M.restore(shuffled, regs[0])
	t.ok(r, "aceita qualquer ordem")
	t.eq(Codec.encode(r.value.capture_snapshot().value).value, Codec.encode(a).value, "e normaliza")


func test_unknown_future_and_missing(t) -> void:
	var reg := M.registry([M.descriptor("alpha"), M.descriptor("beta", {"initialSection": Callable()})])
	var good: Dictionary = M.session(reg).capture_snapshot().value
	t.eq(good["payload"]["modules"], {"alpha": {"sectionVersion": 1, "data": {}}, "beta": {"sectionVersion": 1, "data": {}}},
			"carreira nova: seção vazia, mas presente")
	t.ok(M.restore(good, reg), "controle")
	var cases := [
		[func(m: Dictionary) -> void: m["omega"] = {"sectionVersion": 1, "data": {}}, Result.NOT_IMPLEMENTED, "unknown_module_section"],
		[func(m: Dictionary) -> void: m["omega"] = "outra forma", Result.NOT_IMPLEMENTED, "unknown_module_section"],
		[func(m: Dictionary) -> void: m["alpha"]["sectionVersion"] = 2, Result.NOT_IMPLEMENTED, "future_section_version"],
		[func(m: Dictionary) -> void: m["alpha"] = {"sectionVersion": 9, "streams": []}, Result.NOT_IMPLEMENTED, "future_section_version"],
		[func(m: Dictionary) -> void: m.erase("beta"), Result.NOT_IMPLEMENTED, "module_section_missing"],
		[func(m: Dictionary) -> void: m["alpha"]["extra"] = 1, Result.INVALID_ARGUMENT, "unexpected_field"],
		[func(m: Dictionary) -> void: m["alpha"].erase("data"), Result.INVALID_ARGUMENT, "missing_field"],
		[func(m: Dictionary) -> void: m["alpha"]["data"] = [], Result.INVALID_ARGUMENT, "wrong_type"],
		[func(m: Dictionary) -> void: m["alpha"]["sectionVersion"] = 0, Result.INVALID_ARGUMENT, "invalid_section_version"],
		[func(m: Dictionary) -> void: m["alpha"]["sectionVersion"] = 1.0, Result.INVALID_ARGUMENT, "invalid_section_version"],
		[func(m: Dictionary) -> void: m["alpha"] = 1, Result.INVALID_ARGUMENT, "wrong_type"],
	]
	for c in cases:
		var bad := good.duplicate(true)
		c[0].call(bad["payload"]["modules"])
		var r := M.restore(bad, reg)
		t.eq(_reason(r), [c[1], c[2]], "%s" % c[2])
		t.is_false(str(r.context).contains("omega"), "id desconhecido não é ecoado")
	var no_alpha := good.duplicate(true)
	no_alpha["payload"]["modules"].erase("alpha")
	var restored := M.restore(no_alpha, reg)
	t.ok(restored, "ausente com initialSection e base não evoluída")
	t.eq(restored.value.capture_snapshot().value, good, "seção criada de forma pura")
	t.eq(_reason(M.restore(good)), [Result.NOT_IMPLEMENTED, "unknown_module_section"], "build sem módulos recusa seções")


func test_section_migration(t) -> void:
	var v1 := M.registry([M.descriptor("alpha", {"commands": {"alpha:set": func(_ctx, c) -> Result:
		return M.outcome({"n": c.payload()["n"]})}})])
	var s := M.session(v1)
	t.ok(s.execute(F.cmd("alpha:set", {"n": 12})), "seção v1 gravada")
	var old: Dictionary = s.capture_snapshot().value
	var before := old.duplicate(true)
	var r := M.restore(old, M.registry([_alpha_v2()]))
	t.ok(r, "seção v1 migrada (A03)")
	t.eq(r.value.capture_snapshot().value["payload"]["modules"], {"alpha": {"sectionVersion": 2, "data": {"count": 12}}}, "conteúdo v2")
	t.is_true(ExactCompare.equals(old, before), "entrada intacta")
	t.eq(r.value.last_sequence(), 1, "sequência preservada")
	var bad: Dictionary = r.value.capture_snapshot().value
	bad["payload"]["modules"]["alpha"]["data"]["count"] = "doze"
	var refused := M.restore(bad, M.registry([_alpha_v2()]))
	t.eq([_reason(refused), refused.context.get("field")], [[Result.INVALID_STATE, "bad_alpha"], "snapshot.payload.modules.alpha.data"],
			"seção inválida na versão atual, com o caminho")


## Defeito do código do módulo nunca é apresentado como dado inválido.
func test_module_defects_are_internal_errors(t) -> void:
	var old: Dictionary = M.session(M.registry([M.descriptor("alpha")])).capture_snapshot().value
	var failing := {
		"nulo": func(_d): return null,
		"recusa": func(_d) -> Result: return Result.failure(Result.INVALID_STATE, {"reason": "x"}),
		"valor de outro tipo": func(_d) -> Result: return Result.success([]),
	}
	for name: String in failing:
		t.eq(_reason(M.restore(old, M.registry([_alpha_v2({"sectionMigrations": {1: failing[name]}})]))),
				[Result.INTERNAL_ERROR, "section_migration_failed"], "migrador: %s" % name)
	t.eq(_reason(M.restore(old, M.registry([_alpha_v2({"sectionMigrations": {1: func(_d) -> Result: return Result.success({"z": 1})}})]))),
			[Result.INTERNAL_ERROR, "section_conversion_invalid"], "migrador que produz seção inválida")
	t.eq(_reason(M.restore(old, M.registry([M.descriptor("alpha", {"validateSection": func(_d, _v): return null})]))),
			[Result.INTERNAL_ERROR, "section_validator_failed"], "validador malformado")
	var none := old.duplicate(true)
	none["payload"]["modules"] = {}
	t.eq(_reason(M.restore(none, M.registry([M.descriptor("alpha", {"initialSection": func(_v): return null})]))),
			[Result.INTERNAL_ERROR, "initial_section_failed"], "initialSection malformado")
	var saw: Array = []
	var peek := func(view: Dictionary) -> Result:
		saw.append([view.keys(), view["career"]["phase"]])
		return Result.success({})
	t.ok(M.restore(none, M.registry([M.descriptor("alpha", {"initialSection": peek})])), "initialSection pura")
	t.eq(saw, [[["career"], "setup_pending"]], "chamada uma vez, só com a base validada (sem RNG)")
