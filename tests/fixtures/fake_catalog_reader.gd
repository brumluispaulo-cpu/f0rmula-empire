extends "res://core/contracts/ports/catalog_reader_port.gd"
## FAKE DE TESTE — leitor de catálogo em memória. Só existe em tests/fixtures;
## sem FileAccess/JSON real (implementação de produção: DEV-004).

const SchemaEnvelope := preload("res://core/contracts/schema_envelope.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")

var supported_versions: Array[int] = [1]
var _catalogs: Dictionary = {}


func seed_catalog(catalog_id: String, envelope: Dictionary) -> void:
	_catalogs[catalog_id] = envelope.duplicate(true)


func read_catalog(catalog_id: String) -> Result:
	if not StableId.is_valid(catalog_id):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_catalog_id"})
	if not _catalogs.has(catalog_id):
		return Result.failure(Result.NOT_FOUND, {"catalog_id": catalog_id})
	return SchemaEnvelope.validate(_catalogs[catalog_id], supported_versions)
