extends "res://core/contracts/ports/catalog_reader_port.gd"
## Leitor de catálogos de produção (DEV-004): implementa CatalogReaderPort.
## Adaptador de IO somente leitura; não implementa saves (DEV-008).
##
## Uso: open_default() -> Result. Carrega o manifest e os catálogos da
## allowlist, valida tudo (JSON estrito, envelope, esquema, referências e
## invariantes da versão de conteúdo) e só
## então devolve um leitor. Qualquer falha reprova o conjunto inteiro: nunca há
## leitor parcial. Um leitor já publicado é imutável: não relê arquivos, não
## escreve e não é afetado por aberturas posteriores que falhem.
##
## Códigos:
##   read_catalog / get_record: INVALID_ARGUMENT (ID inválido), NOT_FOUND
##   (catálogo ou registro inexistente). Sucesso devolve cópia profunda.
##   open_*: INVALID_STATE (arquivo ausente/corrompido/grande demais, tipo,
##   faixa, referência, invariante do conjunto inicial ou manifest incoerente),
##   NOT_IMPLEMENTED (versão de esquema positiva desconhecida ou versão de
##   conteúdo sem invariantes registradas em CatalogContentRules).
## Diagnóstico: {"reason", "catalogId", "recordId", "field", "file"}, sem
## copiar conteúdo do arquivo.

const SchemaEnvelope := preload("res://core/contracts/schema_envelope.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")
const CatalogSetValidator := preload("res://core/domain/catalogs/catalog_set_validator.gd")
const CatalogContentRules := preload("res://core/domain/catalogs/catalog_content_rules.gd")
const CatalogManifest := preload("res://persistence/catalogs/catalog_manifest.gd")
const StrictJsonParser := preload("res://persistence/catalogs/strict_json_parser.gd")
const ResCatalogSource := preload("res://persistence/catalogs/res_catalog_source.gd")

const MAX_FILE_BYTES := 1048576       # 1 MiB por arquivo
const MAX_TOTAL_BYTES := 8388608      # 8 MiB no conjunto
const SUPPORTED_MANIFEST_VERSIONS: Array[int] = [1]

var _catalog_version: String = ""
var _envelopes: Dictionary = {}   # catalogId -> envelope lógico (privado)
var _records: Dictionary = {}     # catalogId -> {recordId -> registro} (índice interno)


## Leitor sobre os arquivos empacotados em res://data/catalogs/v2/.
static func open_default() -> Result:
	return open_with_source(ResCatalogSource.new())


## Leitor sobre uma fonte com read_bytes(file_name, max_bytes) -> Result.
## Em produção use open_default(); fontes alternativas existem só para testes.
static func open_with_source(source: Object) -> Result:
	if source == null or not source.has_method("read_bytes"):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_source"})
	var files := _read_all(source)
	if not files.is_ok:
		return files
	var payloads := _decode_all(files.value["entries"], files.value["raw"])
	if not payloads.is_ok:
		return payloads
	var set_check := CatalogSetValidator.validate(payloads.value)
	if not set_check.is_ok:
		return _with_file(set_check, CatalogManifest.CATALOG_FILES.get(set_check.context.get("catalogId", ""), ""))
	var content_check := CatalogContentRules.validate(files.value["catalogVersion"], payloads.value)
	if not content_check.is_ok:
		var cid: String = content_check.context.get("catalogId", "")
		return _with_file(content_check, CatalogManifest.CATALOG_FILES.get(cid, CatalogManifest.MANIFEST_FILE))
	return _publish(payloads.value, files.value["catalogVersion"])


## Fase 1: manifest e bytes dos arquivos da allowlist, com tamanhos e total verificados
## antes de qualquer decodificação de catálogo.
static func _read_all(source: Object) -> Result:
	var budget := [MAX_TOTAL_BYTES]
	var manifest_bytes := _read_checked(source, CatalogManifest.MANIFEST_FILE, "", budget)
	if not manifest_bytes.is_ok:
		return manifest_bytes
	var manifest_doc := _decode_document(manifest_bytes.value, CatalogManifest.MANIFEST_FILE, "", SUPPORTED_MANIFEST_VERSIONS)
	if not manifest_doc.is_ok:
		return manifest_doc
	var manifest := CatalogManifest.decode(manifest_doc.value[SchemaEnvelope.KEY_PAYLOAD])
	if not manifest.is_ok:
		return manifest
	var entries: Dictionary = manifest.value["entries"]
	var raw: Dictionary = {}
	for catalog_id in CatalogSchema.CATALOG_IDS:
		var read := _read_checked(source, entries[catalog_id]["file"], catalog_id, budget)
		if not read.is_ok:
			return read
		raw[catalog_id] = read.value
	return Result.success({"catalogVersion": manifest.value["catalogVersion"], "entries": entries, "raw": raw})


## Fase 2: JSON estrito, envelope, versão coerente com o manifest e esquema.
static func _decode_all(entries: Dictionary, raw: Dictionary) -> Result:
	var payloads: Dictionary = {}
	for catalog_id in CatalogSchema.CATALOG_IDS:
		var entry: Dictionary = entries[catalog_id]
		var file_name: String = entry["file"]
		var doc := _decode_document(raw[catalog_id], file_name, catalog_id, CatalogSchema.supported_versions(catalog_id))
		if not doc.is_ok:
			return doc
		var envelope: Dictionary = doc.value
		if envelope[SchemaEnvelope.KEY_SCHEMA_VERSION] != entry["schemaVersion"]:
			return _fail(Result.INVALID_STATE, "schema_version_mismatch", catalog_id, "schemaVersion", file_name)
		var decoded := CatalogSchema.decode_payload(catalog_id, envelope[SchemaEnvelope.KEY_PAYLOAD])
		if not decoded.is_ok:
			return _with_file(decoded, file_name)
		payloads[catalog_id] = decoded.value
	return Result.success(payloads)


## Fase 3 (depois das referências): monta o leitor imutável com cópias.
static func _publish(payloads: Dictionary, catalog_version: String) -> Result:
	var reader := new()
	for catalog_id in CatalogSchema.CATALOG_IDS:
		var made := SchemaEnvelope.make(CatalogSchema.schema_version(catalog_id), payloads[catalog_id])
		if not made.is_ok:
			return _fail(Result.INVALID_STATE, "not_plain_data", catalog_id, "payload", CatalogManifest.CATALOG_FILES[catalog_id])
		reader._envelopes[catalog_id] = made.value
		var index: Dictionary = {}
		for item: Dictionary in made.value[SchemaEnvelope.KEY_PAYLOAD]["items"]:
			index[item["id"]] = item
		reader._records[catalog_id] = index
	reader._catalog_version = catalog_version
	return Result.success(reader)


## Porta CatalogReaderPort: envelope {"schemaVersion": int, "payload": Dictionary}.
func read_catalog(catalog_id: String) -> Result:
	if not StableId.is_valid(catalog_id):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_catalog_id"})
	if not _envelopes.has(catalog_id):
		return Result.failure(Result.NOT_FOUND, {"reason": "catalog_not_found", "catalogId": catalog_id})
	return Result.success((_envelopes[catalog_id] as Dictionary).duplicate(true))


## Um registro pelo ID (cópia profunda).
func get_record(catalog_id: String, record_id: String) -> Result:
	if not StableId.is_valid(catalog_id) or not StableId.is_valid(record_id):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_id"})
	if not _records.has(catalog_id):
		return Result.failure(Result.NOT_FOUND, {"reason": "catalog_not_found", "catalogId": catalog_id})
	var index: Dictionary = _records[catalog_id]
	if not index.has(record_id):
		return Result.failure(Result.NOT_FOUND, {"reason": "record_not_found", "catalogId": catalog_id, "recordId": record_id})
	return Result.success((index[record_id] as Dictionary).duplicate(true))


## Versão de conteúdo do conjunto (manifest.catalogVersion, SemVer técnica).
func catalog_version() -> String:
	return _catalog_version


## IDs dos catálogos publicados, na ordem canônica.
func catalog_ids() -> Array[String]:
	return CatalogSchema.CATALOG_IDS.duplicate()


## Lê um arquivo pela fonte, com limite por arquivo e orçamento do conjunto.
static func _read_checked(source: Object, file_name: String, catalog_id: String, budget: Array) -> Result:
	var read: Result = source.read_bytes(file_name, MAX_FILE_BYTES)
	if not read.is_ok:
		var reason := "file_missing" if read.code == Result.NOT_FOUND else str(read.context.get("reason", "read_error"))
		return _fail(Result.INVALID_STATE, reason, catalog_id, "", file_name)
	if typeof(read.value) != TYPE_PACKED_BYTE_ARRAY:
		return _fail(Result.INVALID_STATE, "read_error", catalog_id, "", file_name)
	var bytes: PackedByteArray = read.value
	if bytes.size() > MAX_FILE_BYTES:
		return _fail(Result.INVALID_STATE, "file_too_large", catalog_id, "", file_name)
	budget[0] -= bytes.size()
	if budget[0] < 0:
		return _fail(Result.INVALID_STATE, "catalog_set_too_large", catalog_id, "", file_name)
	return Result.success(bytes)


## Decodifica (JSON estrito) e valida o envelope de um arquivo.
## Versão de esquema positiva desconhecida: NOT_IMPLEMENTED; demais: INVALID_STATE.
static func _decode_document(bytes: PackedByteArray, file_name: String, catalog_id: String, supported: Array[int]) -> Result:
	var parsed := StrictJsonParser.parse(bytes)
	if not parsed.is_ok:
		var r := _fail(Result.INVALID_STATE, parsed.context["reason"], catalog_id, "", file_name)
		r.context["offset"] = parsed.context.get("offset", -1)
		return r
	if typeof(parsed.value) == TYPE_DICTIONARY and not CatalogSchema.has_only_string_keys(parsed.value):
		return _fail(Result.INVALID_STATE, "key_not_string", catalog_id, "envelope", file_name)
	var env := SchemaEnvelope.validate(parsed.value, supported)
	if not env.is_ok:
		var code := Result.NOT_IMPLEMENTED if env.code == Result.NOT_IMPLEMENTED else Result.INVALID_STATE
		var reason := str(env.context.get("reason", "invalid_envelope"))
		var field := "schemaVersion" if reason.contains("schema_version") else "envelope"
		return _fail(code, reason, catalog_id, field, file_name)
	return env


static func _fail(code: String, reason: String, catalog_id: String, field: String, file_name: String) -> Result:
	return Result.failure(code, {
		"reason": reason, "catalogId": catalog_id, "recordId": "", "field": field,
		"file": CatalogManifest.relative_path(file_name) if file_name != "" else "",
	})


static func _with_file(r: Result, file_name: String) -> Result:
	var ctx: Dictionary = r.context.duplicate()
	if not ctx.has("file") or str(ctx["file"]) == "":
		ctx["file"] = CatalogManifest.relative_path(file_name) if file_name != "" else ""
	return Result.failure(r.code, ctx)
