extends RefCounted
## DEV-004 T02 — leitura real: manifest e arquivos reais de
## res://data/catalogs/v2 pelo adaptador de produção (open_default), 355
## registros, versão, porta existente, cópias e códigos de erro.

const Result := preload("res://core/contracts/result.gd")
const Port := preload("res://core/contracts/ports/catalog_reader_port.gd")
const Reader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const Schema := preload("res://core/domain/catalogs/catalog_schema.gd")

const EXPECTED_COUNTS: Dictionary = {
	"catalog:categories": 3, "catalog:countries": 32, "catalog:investor_profiles": 5,
	"catalog:investors": 15, "catalog:facilities": 14, "catalog:facility_levels": 10,
	"catalog:identity_symbols": 8, "catalog:livery_templates": 4, "catalog:career_defaults": 1,
	# DEV-012 §4
	"catalog:sponsor_slots": 7, "catalog:commercial_references": 3, "catalog:race_economy": 3,
	"catalog:investor_settlement": 1, "catalog:reputation": 15, "catalog:investor_profile_eligibility": 2,
	"catalog:inflation": 1, "catalog:credit": 1, "catalog:cost_cap_scope": 10, "catalog:facility_policy": 1,
	"catalog:facility_capacities": 11, "catalog:staff_functions": 13, "catalog:staff_salary_references": 7,
	"catalog:driver_attributes": 16, "catalog:driver_salary_bands": 7, "catalog:driver_development": 6,
	"catalog:contract_rules": 1, "catalog:academy": 1, "catalog:promotion_rules": 1,
	# CONT-001
	"catalog:sponsor_sectors": 12, "catalog:sponsors": 60, "catalog:market_rules": 3, "catalog:person_names": 32,
	# DEV-025A
	"catalog:management_profiles": 6, "catalog:rival_teams": 41, "catalog:rival_world_rules": 1, "catalog:rival_decision_rules": 1,
}


func _reader(t):
	var r := Reader.open_default()
	t.ok(r, "open_default() abre o conjunto real")
	return r.value


func test_reads_real_catalogs_and_355_records(t) -> void:
	var reader = _reader(t)
	t.is_true(reader is Port, "implementa CatalogReaderPort (porta existente)")
	t.eq(reader.catalog_version(), "2.8.0", "catalogVersion do manifest")
	t.eq(reader.catalog_ids(), Schema.CATALOG_IDS, "ordem canônica")
	t.eq(reader.catalog_ids(), EXPECTED_COUNTS.keys(), "36 catálogos: os nove, os dezenove do DEV-012, os dois da CONT-001, os dois da DEV-019+020, os três da DEV-025A e o da DEV-025B")
	var total := 0
	for id: String in EXPECTED_COUNTS:
		var r: Result = reader.read_catalog(id)
		t.ok(r, "read_catalog(%s)" % id)
		var env: Dictionary = r.value
		t.eq(env.keys(), ["schemaVersion", "payload"], "%s: envelope lógico" % id)
		t.eq(env["schemaVersion"], 3 if id == "catalog:market_rules" else 2 if id in ["catalog:facility_levels", "catalog:commercial_references", "catalog:credit",
				"catalog:facility_policy", "catalog:staff_salary_references",
				"catalog:person_names", "catalog:driver_development", "catalog:academy"] else 1, "%s: schemaVersion por catálogo (TD-13)" % id)
		t.eq(env["payload"]["catalogId"], id, "%s: catalogId" % id)
		var n: int = (env["payload"]["items"] as Array).size()
		t.eq(n, EXPECTED_COUNTS[id], "%s: contagem" % id)
		total += n
	t.eq(total, 355, "355 registros (92 dos nove migrados + 105 do DEV-012 + 72 da CONT-001 + 33 da DEV-019+020 + 2 da DEV-021+022 + 2 da DEV-023+024 + 48 da DEV-025A + 1 da DEV-025B)")


func test_through_port_type(t) -> void:
	var port: Port = _reader(t)
	var r := port.read_catalog("catalog:career_defaults")
	t.ok(r, "consulta pela tipagem da porta")
	t.eq(r.value["payload"]["items"][0]["id"], "career_defaults:standard", "registro único de padrões")


func test_copies_and_get_record(t) -> void:
	var reader = _reader(t)
	var a: Dictionary = reader.read_catalog("catalog:categories").value
	var b: Dictionary = reader.read_catalog("catalog:categories").value
	t.eq(a, b, "leituras repetidas iguais")
	t.is_false(is_same(a, b), "cada leitura devolve cópia própria")
	t.is_false(is_same(a["payload"]["items"], b["payload"]["items"]), "arrays aninhados não compartilhados")
	var rec: Result = reader.get_record("catalog:investors", "investor:orvantis")
	t.ok(rec, "get_record de registro existente")
	t.eq(rec.value["initialOfferProfileId"], "investor_profile:elite", "registro correto")


func test_error_codes(t) -> void:
	var reader = _reader(t)
	t.fails(reader.read_catalog("catalog:teams"), Result.NOT_FOUND, "catálogo desconhecido NOT_FOUND")
	t.fails(reader.read_catalog("catalog:manifest"), Result.NOT_FOUND, "manifest não é catálogo publicado")
	for bad: String in ["", " catalog:categories", "catalog:categories\n", "../manifest.json", "res://data/catalogs/v2/categories.json", "catalog::x"]:
		t.fails(reader.read_catalog(bad), Result.INVALID_ARGUMENT, "ID inválido %s" % bad.c_escape())
	t.fails(reader.get_record("catalog:categories", "category:f500"), Result.NOT_FOUND, "registro inexistente NOT_FOUND")
	t.fails(reader.get_record("catalog:nope", "category:f3000"), Result.NOT_FOUND, "catálogo inexistente em get_record")
	t.fails(reader.get_record("catalog:categories", "category f3000"), Result.INVALID_ARGUMENT, "ID de registro inválido")
	t.fails(Reader.open_with_source(null), Result.INVALID_ARGUMENT, "fonte nula rejeitada")
	t.fails(Reader.open_with_source(RefCounted.new()), Result.INVALID_ARGUMENT, "fonte sem read_bytes rejeitada")


func test_base_port_unchanged(t) -> void:
	t.fails(Port.new().read_catalog("catalog:categories"), Result.NOT_IMPLEMENTED, "porta base continua NOT_IMPLEMENTED")
