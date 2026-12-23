extends RefCounted
## Lê todos os catálogos pela CatalogReaderPort e monta o índice da carreira
## (DEV-005 §3). Depende só da porta: nunca do adaptador concreto.
##
## Falhas explícitas, sem sessão e sem fallback:
## - porta nula: INVALID_ARGUMENT (`missing_dependency`);
## - versão de conteúdo vazia (default da porta base) ou de tipo errado:
##   INVALID_STATE (`catalog_version_missing`); versão não suportada:
##   NOT_IMPLEMENTED (CatalogContentRules);
## - Result malformado da porta: INTERNAL_ERROR (`catalog_port_malformed_result`);
## - erro de leitura: o código da porta, com `reason: catalog_read_failed`;
## - conteúdo incoerente: INVALID_STATE (CareerCatalog).

const Result := preload("res://core/contracts/result.gd")
const CatalogReaderPort := preload("res://core/contracts/ports/catalog_reader_port.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")
const CareerCatalog := preload("res://core/domain/career/career_catalog.gd")


static func load_index(reader: CatalogReaderPort) -> Result:
	if reader == null:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "missing_dependency", "field": "reader"})
	var version: Variant = reader.catalog_version()
	if typeof(version) != TYPE_STRING or (version as String).is_empty():
		return Result.failure(Result.INVALID_STATE, {"reason": "catalog_version_missing", "field": "catalogVersion"})
	var envelopes: Dictionary = {}
	for catalog_id: String in CatalogSchema.CATALOG_IDS:
		var r: Variant = reader.read_catalog(catalog_id)
		if not Result.is_wellformed(r):
			return Result.failure(Result.INTERNAL_ERROR, {"reason": "catalog_port_malformed_result", "catalogId": catalog_id})
		if not r.is_ok:
			return Result.failure(r.code, {"reason": "catalog_read_failed", "catalogId": catalog_id,
					"cause": r.context.get("reason", "")})
		envelopes[catalog_id] = r.value
	return CareerCatalog.build(version, envelopes)
