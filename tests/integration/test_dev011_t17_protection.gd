extends RefCounted
## DEV-011 T17 — A3 e A4 pela API de slots, comparando bytes: schema futuro,
## RNG futuro (B1), seção desconhecida com base evoluída, seção ausente (B2),
## seção futura (O2) e erro interno são preservados; dado de fato malformado
## continua recuperável.

const Result := preload("res://core/contracts/result.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const CatalogReaderPort := preload("res://core/contracts/ports/catalog_reader_port.gd")
const Composition := preload("res://ui/composition/career_composition.gd")

const PRESERVED := ["incompatible", "slot_incompatible", true]
const REPLACEABLE := ["recoverable", "", false]


func _probe(good: Dictionary, bad: Dictionary, reg: RefCounted = null, validator: Callable = Callable()) -> Array:
	var lab = Lab.open(reg, validator)
	var got: Dictionary = lab.probe(good, bad)
	lab.close()
	return [[got["state"], got["write"], got["preserved"]], got["reason"]]


func test_future_schema_and_rng(t) -> void:
	var good := SF.created_snapshot(11)
	var future := func(x: Dictionary) -> void: x["schemaVersion"] = 7
	var cases := {
		"v7": [future, "unsupported_schema_version"],
		"v7 com chave na raiz": [func(x: Dictionary) -> void: future.call(x); x["metadata"] = {}, "unsupported_schema_version"],
		"v7 sem rng": [func(x: Dictionary) -> void: future.call(x); x["payload"].erase("rng"), "unsupported_schema_version"],
		"v7 com payload lista": [func(x: Dictionary) -> void: future.call(x); x["payload"] = [], "unsupported_schema_version"],
		"RNG v2, state lista": [func(x: Dictionary) -> void:
			x["payload"]["rng"] = {"schemaVersion": 2, "algorithm": "novo-v2", "state": [1, 2]}, "unsupported_rng_schema_version"],
		"RNG v2, streams": [func(x: Dictionary) -> void:
			x["payload"]["rng"] = {"schemaVersion": 2, "algorithm": "novo-v2", "streams": {}}, "unsupported_rng_schema_version"],
		"RNG v2, state fora da faixa": [func(x: Dictionary) -> void:
			x["payload"]["rng"] = {"schemaVersion": 2, "algorithm": "novo-v2", "state": 9000000000}, "unsupported_rng_schema_version"],
		"RNG v1, algoritmo novo": [func(x: Dictionary) -> void:
			x["payload"]["rng"] = {"schemaVersion": 1, "algorithm": "xorshift", "state": [1, 2]}, "unsupported_rng_algorithm"],
	}
	for name: String in cases:
		var bad := good.duplicate(true)
		cases[name][0].call(bad)
		t.eq(_probe(good, bad), [PRESERVED, "snapshot_" + cases[name][1]], "preservado: %s" % name)


func test_malformed_controls_stay_recoverable(t) -> void:
	var good := SF.created_snapshot(12)
	var cases := {
		"chave indevida na raiz": func(x: Dictionary) -> void: x["metadata"] = {},
		"chave indevida no payload": func(x: Dictionary) -> void: x["payload"]["extra"] = 1,
		"sem schemaVersion": func(x: Dictionary) -> void: x.erase("schemaVersion"),
		"RNG atual, state lista": func(x: Dictionary) -> void: x["payload"]["rng"]["state"] = [1, 2],
		"RNG atual, state zero": func(x: Dictionary) -> void: x["payload"]["rng"]["state"] = 0,
		"RNG sem schemaVersion": func(x: Dictionary) -> void: x["payload"]["rng"].erase("schemaVersion"),
		"sem rng": func(x: Dictionary) -> void: x["payload"].erase("rng"),
		"saldo falso": func(x: Dictionary) -> void: x["payload"]["state"]["finance"]["cashCents"] = 1,
		"prova falsa": func(x: Dictionary) -> void: x["payload"]["creation"]["day"] = 2,
	}
	for name: String in cases:
		var bad := good.duplicate(true)
		cases[name].call(bad)
		t.eq(_probe(good, bad)[0], REPLACEABLE, "recuperável: %s" % name)


## As seções vêm antes da base: a evolução que este build não explica por não
## conhecer o módulo é incompatível, não corrupta (NT P5).
func test_sections_before_base(t) -> void:
	var good := SF.created_snapshot(13)
	var evolved := good.duplicate(true)
	evolved["payload"]["state"]["facilities"][0]["level"] = 2
	evolved["payload"]["modules"].erase("facilities")
	t.eq(_probe(good, evolved), [REPLACEABLE, "snapshot_change_without_owner"], "controle: evolução sem a seção do responsável pelas instalações")
	var unknown := evolved.duplicate(true)
	unknown["payload"]["modules"] = {"staff": {"sectionVersion": 1, "data": {}}}
	t.eq(_probe(good, unknown), [PRESERVED, "snapshot_unknown_module_section"], "seção desconhecida com base evoluída")
	var reg := M.registry([M.descriptor("commercial", {"initialSection": Callable()})])
	var base: Dictionary = M.created(reg).capture_snapshot().value
	var missing := base.duplicate(true)
	missing["payload"]["state"]["reputation"] = 600
	missing["payload"]["modules"] = {}
	t.eq(_probe(base, missing, reg), [PRESERVED, "snapshot_module_section_missing"], "B2: ausente sem initialSection, base evoluída")
	var newer := base.duplicate(true)
	newer["payload"]["state"]["reputation"] = 600
	newer["payload"]["modules"]["commercial"] = {"sectionVersion": 999, "data": {"novo": [1]}}
	t.eq(_probe(base, newer, reg), [PRESERVED, "snapshot_future_section_version"], "O2: versão futura de módulo conhecido")


func test_internal_errors_never_corrupt(t) -> void:
	var old: Dictionary = M.session(M.registry([M.descriptor("alpha")])).capture_snapshot().value
	var broken := func(_d) -> Result: return Result.failure(Result.INTERNAL_ERROR, {"reason": "boom"})
	var reg := M.registry([M.descriptor("alpha", {"sectionVersion": 2, "sectionMigrations": {1: broken}})])
	var current: Dictionary = M.session(reg).capture_snapshot().value
	t.eq(_probe(current, old, reg), [PRESERVED, "snapshot_section_migration_failed"], "erro interno do migrador")
	var good := SF.created_snapshot(14)
	for code in [Result.INTERNAL_ERROR, Result.OVERFLOW, Result.CONFLICT, Result.NOT_FOUND, Result.NOT_IMPLEMENTED]:
		var fail_marked := func(env: Variant) -> Result:
			return Result.failure(code, {"reason": "synthetic"}) if env.get("mark") == true else Composition.slot_validator().call(env)
		var marked := good.duplicate(true)
		marked["mark"] = true
		t.eq(_probe(good, marked, null, fail_marked), [PRESERVED, "snapshot_synthetic"], "código %s não prova corrupção" % code)
	for reason in ["v1_name_incompatible", "catalog_version_mismatch", "unsupported_phase"]:
		var known := func(env: Variant) -> Result:
			return Result.failure(Result.INVALID_STATE, {"reason": reason}) if env.get("mark") == true else Composition.slot_validator().call(env)
		var marked := good.duplicate(true)
		marked["mark"] = true
		t.eq(_probe(good, marked, null, known), [PRESERVED, "snapshot_" + reason], "motivo conhecido tem precedência: %s" % reason)


## Catálogo defeituoso do próprio aplicativo não torna o save corrompido.
func test_broken_app_catalog_preserves_save(t) -> void:
	var good := SF.created_snapshot(16)
	var broken := func(env: Variant) -> Result:
		return CareerSession.restore(env, CatalogReaderPort.new(), F.rng(1)) if env.get("mark") == true else Composition.slot_validator().call(env)
	var direct := CareerSession.restore(good, CatalogReaderPort.new(), F.rng(1))
	t.eq([direct.code, direct.context.get("reason")], [Result.INTERNAL_ERROR, "catalog_unavailable"], "porta sem catálogo")
	t.fails(CareerSession.restore(good, null, F.rng(1)), Result.INVALID_ARGUMENT, "sem leitor: erro de quem chama")
	var marked := good.duplicate(true)
	marked["mark"] = true
	t.eq(_probe(good, marked, null, broken), [PRESERVED, "snapshot_catalog_unavailable"], "cópia preservada")


func test_composition_checks_header_before_rng(t) -> void:
	var good := SF.created_snapshot(15)
	good["payload"]["rng"] = {"schemaVersion": 2, "algorithm": "novo-v2", "state": [1]}
	t.fails(Composition.restore(good), Result.NOT_IMPLEMENTED, "RNG futuro sai como não suportado pela composição")
	for bad: Variant in [null, [], {}, {"payload": 1}, {"schemaVersion": 3}, {"schemaVersion": 3, "payload": {}}]:
		t.fails(Composition.restore(bad), Result.INVALID_ARGUMENT, "malformado: %s" % [bad])
