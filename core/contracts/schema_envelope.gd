extends RefCounted
## Envelope lógico versionado: {"schemaVersion": int > 0, "payload": Dictionary}.
## `schemaVersion` versiona o formato do dado; não é a versão do app (SemVer)
## nem a do GDD. Versão inválida ou desconhecida é rejeitada sem alterar nem
## descartar o dado de entrada (nenhuma migração aqui; migrações são DEV-008).

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")

const KEY_SCHEMA_VERSION := "schemaVersion"
const KEY_PAYLOAD := "payload"


static func make(schema_version: Variant, payload: Variant) -> Result:
	var v := _check_version(schema_version)
	if not v.is_ok:
		return v
	if typeof(payload) != TYPE_DICTIONARY:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "payload_not_dictionary"})
	var plain := PlainData.validate(payload)
	if not plain.is_ok:
		return plain
	return Result.success({KEY_SCHEMA_VERSION: schema_version, KEY_PAYLOAD: PlainData.deep_copy(payload)})


## Valida um envelope contra as versões suportadas pelo leitor. Em sucesso
## devolve uma cópia; o envelope original nunca é modificado.
static func validate(envelope: Variant, supported_versions: Array[int]) -> Result:
	if typeof(envelope) != TYPE_DICTIONARY:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "envelope_not_dictionary"})
	var env: Dictionary = envelope
	if not env.has(KEY_SCHEMA_VERSION) or not env.has(KEY_PAYLOAD):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "missing_field"})
	if env.size() != 2:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unexpected_field"})
	var version: Variant = env[KEY_SCHEMA_VERSION]
	var v := _check_version(version)
	if not v.is_ok:
		return v
	if not supported_versions.has(version):
		return Result.failure(Result.NOT_IMPLEMENTED,
				{"reason": "unknown_schema_version", "schemaVersion": version, "supported": supported_versions.duplicate()})
	return make(version, env[KEY_PAYLOAD])


static func _check_version(version: Variant) -> Result:
	if typeof(version) != TYPE_INT:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "schema_version_not_int"})
	if version <= 0:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "schema_version_not_positive", "schemaVersion": version})
	return Result.success(version)
