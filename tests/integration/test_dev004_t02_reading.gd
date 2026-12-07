extends RefCounted
## DEV-004 T02 — leitura real: manifest e nove arquivos reais de
## res://data/catalogs/v1 pelo adaptador de produção (open_default), 92
## registros, versão, porta existente, cópias e códigos de erro.

const Result := preload("res://core/contracts/result.gd")
const Port := preload("res://core/contracts/ports/catalog_reader_port.gd")
const Reader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const Schema := preload("res://core/domain/catalogs/catalog_schema.gd")

const EXPECTED_COUNTS: Dictionary = {
	"catalog:categories": 3, "catalog:countries": 32, "catalog:investor_profiles": 5,
	"catalog:investors": 15, "catalog:facilities": 14, "catalog:facility_levels": 10,
	"catalog:identity_symbols": 8, "catalog:livery_templates": 4, "catalog:career_defaults": 1,
}


func _reader(t):
	var r := Reader.open_default()
	t.ok(r, "open_default() abre o conjunto real")
	return r.value


func test_reads_nine_real_catalogs_and_92_records(t) -> void:
	var reader = _reader(t)
	t.is_true(reader is Port, "implementa CatalogReaderPort (porta existente)")
	t.eq(reader.catalog_version(), "1.0.0", "catalogVersion do manifest")
	t.eq(reader.catalog_ids(), Schema.CATALOG_IDS, "nove catálogos na ordem canônica")
	var total := 0
	for id: String in EXPECTED_COUNTS:
		var r: Result = reader.read_catalog(id)
		t.ok(r, "read_catalog(%s)" % id)
		var env: Dictionary = r.value
		t.eq(env.keys(), ["schemaVersion", "payload"], "%s: envelope lógico" % id)
		t.eq(env["schemaVersion"], 1, "%s: schemaVersion int 1" % id)
		t.eq(env["payload"]["catalogId"], id, "%s: catalogId" % id)
		var n: int = (env["payload"]["items"] as Array).size()
		t.eq(n, EXPECTED_COUNTS[id], "%s: contagem" % id)
		total += n
	t.eq(total, 92, "92 registros (3+32+5+15+14+10+8+4+1)")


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
	for bad: String in ["", " catalog:categories", "catalog:categories\n", "../manifest.json", "res://data/catalogs/v1/categories.json", "catalog::x"]:
		t.fails(reader.read_catalog(bad), Result.INVALID_ARGUMENT, "ID inválido %s" % bad.c_escape())
	t.fails(reader.get_record("catalog:categories", "category:f500"), Result.NOT_FOUND, "registro inexistente NOT_FOUND")
	t.fails(reader.get_record("catalog:nope", "category:f3000"), Result.NOT_FOUND, "catálogo inexistente em get_record")
	t.fails(reader.get_record("catalog:categories", "category f3000"), Result.INVALID_ARGUMENT, "ID de registro inválido")
	t.fails(Reader.open_with_source(null), Result.INVALID_ARGUMENT, "fonte nula rejeitada")
	t.fails(Reader.open_with_source(RefCounted.new()), Result.INVALID_ARGUMENT, "fonte sem read_bytes rejeitada")


func test_base_port_unchanged(t) -> void:
	t.fails(Port.new().read_catalog("catalog:categories"), Result.NOT_IMPLEMENTED, "porta base continua NOT_IMPLEMENTED")
