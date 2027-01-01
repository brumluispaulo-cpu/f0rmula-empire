extends RefCounted
## DEV-012 T08, T09, T12 e T15 — reassociação 1.0.0 -> 2.8.0: regra pura,
## índice alterado, saves reais da 0.1.x nas duas fases, v3 com catálogo antigo,
## origem da prova, bytes preservados e aviso, pela API de slots.

const Composition := preload("res://ui/composition/career_composition.gd")
const Result := preload("res://core/contracts/result.gd")
const Rebind := preload("res://core/domain/catalogs/catalog_rebind.gd")
const CareerSnapshot := preload("res://core/domain/career/career_snapshot.gd")
const Loader := preload("res://core/application/career/career_catalog_loader.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Saves := preload("res://tests/fixtures/modules/legacy_saves.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_snapshots.gd")

const OLD := "1.0.0"
const NOW := "2.8.0"


## Captura v3 como a gravaria a versão entre a DEV-011 e esta: catálogo 1.0.0.
static func old_v3(snapshot: Dictionary) -> Dictionary:
	var out := Legacy.as_v3(snapshot)
	out["payload"]["state"]["catalogVersion"] = OLD
	if out["payload"]["creation"] != null:
		out["payload"]["creation"]["catalogVersion"] = OLD
	return out


static func _index(edits: Dictionary = {}) -> Dictionary:
	var w = F.wrapped()
	w.edits = edits
	return Loader.load_index(w).value


static func _why(r: Result) -> Array:
	return [r.code, r.context.get("reason"), r.context.get("field")]


func test_pure_rule(t) -> void:
	var state := {"catalogVersion": OLD, "x": {"y": [1]}}
	var proof := {"catalogVersion": OLD}
	var before := [state.duplicate(true), proof.duplicate(true)]
	var r := Rebind.resolve(state, proof, NOW)
	t.ok(r, "1.0.0 admitida")
	t.eq(r.value, {"state": {"catalogVersion": NOW, "x": {"y": [1]}}, "rebound": true}, "só a versão corrente muda")
	r.value["state"]["x"]["y"].append(2)
	t.eq([state, proof], before, "entrada intacta e sem referência comum")
	r = Rebind.resolve({"catalogVersion": NOW}, proof, NOW)
	t.eq(r.value, {"state": {"catalogVersion": NOW}, "rebound": false}, "2.8.0 com origem 1.0.0: sem nova reassociação")
	r = Rebind.resolve({"catalogVersion": "2.0.0"}, {"catalogVersion": "2.0.0"}, NOW)
	t.eq(r.value, {"state": {"catalogVersion": NOW}, "rebound": true}, "2.0.0 admitida (DEV-015)")
	for version in ["1.0.1", "0.9.0", "3.0.0", "2.0.1", "2.8.1", "", "1.0.0 "]:
		t.eq(_why(Rebind.resolve({"catalogVersion": version}, null, NOW)),
				[Result.INVALID_STATE, "catalog_version_mismatch", "state.catalogVersion"], "versão corrente %s" % version.c_escape())
	for origin in ["9.9.9", "1.0.1", ""]:
		for current in [OLD, NOW]:
			t.eq(_why(Rebind.resolve({"catalogVersion": current}, {"catalogVersion": origin}, NOW)),
					[Result.NOT_IMPLEMENTED, "unknown_creation_origin", "snapshot.payload.creation.catalogVersion"], "origem %s em %s" % [origin, current])
	t.eq(_why(Rebind.resolve({"catalogVersion": "3.0.0"}, {"catalogVersion": "9.9.9"}, NOW))[1], "catalog_version_mismatch", "a versão corrente vem antes da origem")
	for odd: Variant in [null, 5, {}, {"catalogVersion": 1}]:
		t.eq(Rebind.resolve(odd, null, NOW).value, {"state": odd, "rebound": false}, "forma inválida segue para o passo próprio: %s" % str(odd))


func test_mismatch_codes(t) -> void:
	for code in [Result.INVALID_STATE, Result.INVALID_ARGUMENT]:
		var r := Rebind.mismatch(Result.failure(code, {"reason": "x", "field": "state.y"}))
		t.eq([r.code, r.context], [Result.NOT_IMPLEMENTED, {"reason": "catalog_rebind_mismatch", "field": "state.y", "cause": "x"}], str(code))
	for code in [Result.NOT_IMPLEMENTED, Result.INTERNAL_ERROR]:
		var original := Result.failure(code, {"reason": "x"})
		t.is_true(is_same(Rebind.mismatch(original), original), "%s mantém o próprio código" % code)


## Saves de fato gravados pela 0.1.x, sob um índice v2 alterado: o que incide
## na abertura bloqueia; o que não incide é aceito (D2, NT P1).
func test_opening_divergence(t) -> void:
	var level1 := func(p: Dictionary) -> void: p["items"][0]["baseBuildCents"] += 1
	var reputation := func(p: Dictionary) -> void: p["items"][0]["initialReputation"] = 11
	var capital := func(p: Dictionary) -> void:
		for profile: Dictionary in p["items"]:
			profile["categoryReferences"][0]["capitalCents"] += 1
	var blocking := {"um centavo no nível 1": {"catalog:facilities": level1}, "reputação inicial 11": {"catalog:career_defaults": reputation},
			"um centavo no capital": {"catalog:investor_profiles": capital}}
	for name in ["V2_TEAM", "V2_TEAM_FULL"]:
		var old := Saves.envelope(name)
		for label: String in blocking:
			var r := CareerSnapshot.validate(old, _index(blocking[label]))
			t.eq([r.code, r.context.get("reason")], [Result.NOT_IMPLEMENTED, "catalog_rebind_mismatch"], "%s: %s" % [name, label])
			t.is_false(str(r.context.get("cause", "")).is_empty(), "%s: %s guarda a causa" % [name, label])
	for name in ["V1_DRAFT", "V2_DRAFT"]:
		var r := CareerSnapshot.validate(Saves.envelope(name), _index(blocking["reputação inicial 11"]))
		t.eq(r.context.get("reason"), "catalog_rebind_mismatch", "%s: reputação inicial 11" % name)
	var harmless := {
		"catalog:categories": func(p: Dictionary) -> void:
			p["items"][0]["namePtBr"] = "Outro rótulo"
			p["items"][2]["minimumCoreFacilityLevel"] = 4,
		"catalog:facility_levels": func(p: Dictionary) -> void: p["items"][4]["incrementalBuildBp"] = 20000,
		"catalog:facilities": func(p: Dictionary) -> void: p["items"][0]["baseMonthlyMaintenanceCents"] += 100,
	}
	for name: String in Saves.ALL:
		t.ok(CareerSnapshot.validate(Saves.envelope(name), _index(harmless)), "%s: mudança que não incide na abertura" % name)


func test_id_divergence(t) -> void:
	var index := _index()
	for field in ["countryId", "symbolId", "liveryId"]:
		var bad := Saves.envelope("V2_TEAM")
		bad["payload"]["state"]["team"][field] = "country:zz"
		t.eq(CareerSnapshot.validate(bad, index).context.get("reason"), "catalog_rebind_mismatch", "%s divergente" % field)
	var facility := Saves.envelope("V2_TEAM_FULL")
	facility["payload"]["state"]["facilities"][0]["facilityId"] = "facility:outra"
	t.eq(CareerSnapshot.validate(facility, index).context.get("reason"), "catalog_rebind_mismatch", "instalação divergente")


## T12 — v3 com catálogo antigo: estado evoluído, seções, sequência e RNG preservados.
func test_v3_with_old_catalog(t) -> void:
	var reg := M.full_registry()
	var evolved := M.created(reg)
	M.evolve(evolved)
	for case: Array in [["rascunho", M.session(reg)], ["equipe", M.created(reg)], ["equipe evoluída", evolved]]:
		var native: Dictionary = case[1].capture_snapshot().value
		var old := old_v3(native)
		var copy := old.duplicate(true)
		var r := M.restore(old, reg)
		t.ok(r, "%s abre" % case[0])
		t.is_true(ExactCompare.equals(old, copy), "%s: entrada intacta" % case[0])
		var got: Dictionary = r.value.capture_snapshot().value
		var expected := native.duplicate(true)
		if expected["payload"]["creation"] != null:
			expected["payload"]["creation"]["catalogVersion"] = OLD
		t.is_true(ExactCompare.equals(got, expected), "%s: idêntico à 2.8.0, com a origem 1.0.0 na prova" % case[0])
		t.is_true(ExactCompare.equals(M.restore(old, reg).value.capture_snapshot().value, got), "%s: repetível" % case[0])
		var lab = Lab.open(reg)
		lab.plant(1, "a", 1, old)
		var bytes := SF.read_bytes(lab.path(1))
		var loaded: Result = lab.store.load_slot("slot:1")
		var saves := Coordinator.new(lab.store)
		saves.bind_loaded("slot:1", loaded.value["envelope"], 1, loaded.value["validated"])
		t.eq([saves.migrated, saves.is_dirty(Composition.open(loaded.value["validated"], reg).value)], [true, false], "%s: aviso de conversão" % case[0])
		t.eq(SF.read_bytes(lab.path(1)), bytes, "%s: listar e carregar não gravam" % case[0])
		t.ok(saves.save(Composition.open(loaded.value["validated"], reg).value), "%s: salva" % case[0])
		loaded = lab.store.load_slot("slot:1")
		saves.bind_loaded("slot:1", loaded.value["envelope"], 2, loaded.value["validated"])
		t.is_false(saves.migrated, "%s: aviso único" % case[0])
		t.is_true(ExactCompare.equals(loaded.value["envelope"], got), "%s: reaberto sem reescrever a origem" % case[0])
		lab.close()


func test_v3_divergence_after_rebind(t) -> void:
	var reg := M.full_registry()
	var s := M.created(reg)
	M.evolve(s)
	var old := old_v3(s.capture_snapshot().value)
	var cases := {
		"caixa": func(p: Dictionary) -> void: p["state"]["finance"]["cashCents"] += 1,
		"prova": func(p: Dictionary) -> void: p["creation"]["finance"]["cashCents"] += 1,
		"prova ausente": func(p: Dictionary) -> void: p["creation"] = null,
		"campo do estado ausente": func(p: Dictionary) -> void: p["state"].erase("day"),
	}
	for label: String in cases:
		var bad := old.duplicate(true)
		cases[label].call(bad["payload"])
		t.eq(_why(M.restore(bad, reg)).slice(0, 2), [Result.NOT_IMPLEMENTED, "catalog_rebind_mismatch"], label)
	var refuse := func(_data: Dictionary, _view: Dictionary) -> Result: return Result.failure(Result.INVALID_STATE, {"reason": "secao_ruim"})
	var broken := func(_data: Dictionary, _view: Dictionary) -> Variant: return null
	var plain: Dictionary = M.session(M.registry([M.descriptor("alpha")])).capture_snapshot().value
	var r := M.restore(old_v3(plain), M.registry([M.descriptor("alpha", {"validateSection": refuse})]))
	t.eq([r.context.get("reason"), r.context.get("cause")], ["catalog_rebind_mismatch", "secao_ruim"], "conteúdo de seção depois da reassociação")
	t.eq(M.restore(old_v3(plain), M.registry([M.descriptor("alpha", {"validateSection": broken})])).code, Result.INTERNAL_ERROR,
			"defeito de módulo não vira divergência de catálogo")
	var future := old_v3(plain)
	future["payload"]["modules"]["zeta"] = {"sectionVersion": 1, "data": {}}
	future["payload"]["state"]["catalogVersion"] = "3.0.0"
	t.eq(M.restore(future, M.registry([M.descriptor("alpha")])).context.get("reason"), "unknown_module_section", "seção desconhecida para antes do catálogo")


## T09 e T15 — recusa pela API de slots: estado, motivo, escrita e bytes.
func test_refusals_through_slots(t) -> void:
	var good: Dictionary = SF.created_snapshot(9)
	var cases := []
	for version in ["1.0.1", "3.0.0"]:
		var bad := good.duplicate(true)
		bad["payload"]["state"]["catalogVersion"] = version
		cases.append(["versão corrente " + version, bad, "snapshot_catalog_version_mismatch"])
	for current in [OLD, NOW]:
		var bad := good.duplicate(true)
		bad["payload"]["state"]["catalogVersion"] = current
		bad["payload"]["creation"]["catalogVersion"] = "9.9.9"
		cases.append(["origem 9.9.9 em " + current, bad, "snapshot_unknown_creation_origin"])
	var cent := old_v3(good)
	cent["payload"]["state"]["finance"]["cashCents"] += 1
	cases.append(["um centavo no caixa", cent, "snapshot_catalog_rebind_mismatch"])
	var legacy := Saves.envelope("V2_TEAM")
	legacy["payload"]["state"]["reputation"] = 11
	cases.append(["0.1.x com reputação 11", legacy, "snapshot_catalog_rebind_mismatch"])
	for c: Array in cases:
		var lab = Lab.open()
		# A cópia íntegra é da mesma carreira do arquivo recusado.
		var base: Dictionary = good
		if is_same(c[1], legacy):
			base = M.restore(Saves.envelope("V2_TEAM")).value.capture_snapshot().value
		var got: Dictionary = lab.probe(base, c[1])
		t.eq([got["state"], got["reason"], got["write"], got["preserved"], got["files_same"]],
				["incompatible", c[2], "slot_incompatible", true, true], "%s: incompatível, escrita recusada, bytes iguais" % c[0])
		lab.close()


## A13 — o save antigo mostra o nome vigente da categoria, sem mudar o ID.
func test_category_label_after_rebind(t) -> void:
	for name in ["V2_TEAM", "V2_TEAM_FULL"]:
		var session: RefCounted = M.restore(Saves.envelope(name)).value
		var overview: Result = session.query(F.qry("career:get_overview"))
		t.ok(overview, "%s: visão geral" % name)
		t.eq([overview.value["category"]["id"], overview.value["category"]["namePtBr"], overview.value["category"]["nameEn"]],
				["category:f3000", "Empire Bronze", "Empire Bronze"], "%s: rótulo da v2" % name)
