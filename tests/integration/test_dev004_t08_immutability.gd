extends RefCounted
## DEV-004 T08 — imutabilidade e determinismo: dados devolvidos são cópias;
## reabrir dá a mesma ordem e os mesmos valores; sem RNG nem relógio; falha
## nunca publica conjunto parcial nem afeta um leitor já publicado.

const Result := preload("res://core/contracts/result.gd")
const Reader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const Cases := preload("res://tests/fixtures/catalogs/catalog_cases.gd")


func test_returned_data_is_a_private_copy(t) -> void:
	var reader = Reader.open_default().value
	var env: Dictionary = reader.read_catalog("catalog:investor_profiles").value
	var original: Dictionary = env.duplicate(true)
	env["schemaVersion"] = 99
	env["payload"]["items"][0]["namePtBr"] = "ALTERADO"
	env["payload"]["items"][0]["categoryReferences"][0]["capitalCents"] = 1
	(env["payload"]["items"] as Array).append({"id": "investor_profile:intruder"})
	env["payload"]["catalogId"] = "catalog:x"
	t.eq(reader.read_catalog("catalog:investor_profiles").value, original, "alterar envelope, itens e arrays aninhados não afeta leitura posterior")
	var rec: Dictionary = reader.get_record("catalog:identity_symbols", "symbol:orbit").value
	(rec["colorSlots"] as Array).clear()
	t.eq(reader.get_record("catalog:identity_symbols", "symbol:orbit").value["colorSlots"], ["primary", "secondary"], "get_record devolve cópia")
	var listed: Dictionary = reader.read_catalog("catalog:identity_symbols").value
	t.eq(listed["payload"]["items"][3]["colorSlots"], ["primary", "secondary"], "índice interno não foi alterado pela cópia")


func test_input_bytes_are_not_modified(t) -> void:
	var source := Cases.real_source()
	var before: Dictionary = {}
	for f: String in source.files:
		before[f] = (source.files[f] as PackedByteArray).duplicate()
	var reader = Cases.open(source).value
	reader.read_catalog("catalog:countries").value["payload"]["items"].clear()
	for f: String in before:
		t.eq(source.files[f], before[f], "%s inalterado" % f)


func test_reopen_is_deterministic(t) -> void:
	var a = Reader.open_default().value
	var b = Reader.open_default().value
	t.eq(a.catalog_ids(), b.catalog_ids(), "mesma ordem de catálogos")
	for id: String in a.catalog_ids():
		var ea: Dictionary = a.read_catalog(id).value
		var eb: Dictionary = b.read_catalog(id).value
		t.eq(var_to_str(ea), var_to_str(eb), "%s: mesma serialização (ordem de chaves e itens)" % id)
		t.eq((ea["payload"]["items"] as Array).map(func(i): return i["id"]), (eb["payload"]["items"] as Array).map(func(i): return i["id"]), "%s: mesma ordem de registros" % id)


func test_no_rng_or_clock_in_catalog_code(t) -> void:
	var forbidden := RegEx.create_from_string("\\b(randi|randf|randomize|RandomNumberGenerator|Time|OS|Engine|seed)\\b")
	for path in ["res://persistence/catalogs/catalog_file_reader.gd", "res://persistence/catalogs/catalog_manifest.gd",
			"res://persistence/catalogs/res_catalog_source.gd", "res://persistence/catalogs/strict_json_parser.gd",
			"res://core/domain/catalogs/catalog_schema.gd", "res://core/domain/catalogs/catalog_set_validator.gd",
			"res://core/domain/catalogs/catalog_content_rules.gd", "res://core/domain/catalogs/catalog_rebind.gd"]:
		var code := FileAccess.get_file_as_string(path)
		var hits := forbidden.search_all(code).map(func(m): return m.get_string())
		t.eq(hits, [], "%s sem RNG/relógio" % path)


func test_failure_never_publishes_partial_set(t) -> void:
	var good: Result = Reader.open_default()
	t.ok(good, "conjunto válido publicado")
	var bad := Cases.mutated(t, "career_defaults.json", '"initialReputation": 10', '"initialReputation": -1')
	var r := Cases.open(bad)
	t.fails(r, Result.INVALID_STATE, "último catálogo inválido reprova tudo")
	t.eq(r.value, null, "nenhum leitor (nem parcial) devolvido em falha")
	t.eq(bad.requested.size(), 31, "todos os arquivos lidos antes de publicar")
	t.ok(good.value.read_catalog("catalog:categories"), "leitor já publicado segue intacto após falha")
	t.eq(good.value.catalog_version(), "2.1.0", "versão do leitor publicado preservada")
