extends RefCounted
## Snapshot lógico da carreira em memória (DEV-005 §5). NÃO é o formato
## físico de save (DEV-008): sem JSON, arquivo, slot, hash, data real ou
## estado gráfico.
##
## {schemaVersion: 2, payload: {state: Dictionary, confirmedSequence: int,
##  rng: {schemaVersion: 1, algorithm: "pm48271-v1", state: int}}}
## catalogVersion fica dentro de state.
##
## validate() confere tudo antes de qualquer uso e devolve uma CÓPIA
## defensiva, sempre na versão atual (v1 é convertido). Códigos: forma/tipo do envelope INVALID_ARGUMENT; versão não
## suportada NOT_IMPLEMENTED; estado incoerente com o catálogo INVALID_STATE
## (via CareerState). O estado de RNG é validado na faixa do contrato
## [1, 2147483646] (DEV-005-C02) e de novo pela própria fonte ao restaurar.

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")

## v2 (DEV-006): estado v2. v1 (DEV-005) ainda é aceito na restauração, com
## conversão explícita em memória (CareerState.upgrade_v1_state).
const SCHEMA_VERSION := 2
const SUPPORTED_SCHEMA_VERSIONS: Array[int] = [1, 2]
const RNG_SCHEMA_VERSION := 1
const RNG_ALGORITHM := "pm48271-v1"
## Faixa do estado do pm48271-v1 (contrato; espelha simulation/rng_pm48271.gd,
## que o domínio não pode importar — igualdade conferida em teste).
const RNG_STATE_MIN := 1
const RNG_STATE_MAX := 2147483646

const ENVELOPE_KEYS: Array[String] = ["schemaVersion", "payload"]
const PAYLOAD_KEYS: Array[String] = ["state", "confirmedSequence", "rng"]
const RNG_KEYS: Array[String] = ["schemaVersion", "algorithm", "state"]


## Monta o snapshot a partir da captura verificada da sessão (cópia).
static func build(capture: Dictionary) -> Dictionary:
	return {"schemaVersion": SCHEMA_VERSION, "payload": capture.duplicate(true)}


static func validate(snapshot: Variant, index: Dictionary) -> Result:
	if typeof(snapshot) != TYPE_DICTIONARY or not PlainData.validate(snapshot).is_ok:
		return _arg("snapshot_not_plain", "snapshot")
	var shape := _exact(snapshot, ENVELOPE_KEYS, "snapshot")
	if not shape.is_ok:
		return shape
	if typeof(snapshot["schemaVersion"]) != TYPE_INT:
		return _arg("wrong_type", "snapshot.schemaVersion")
	if not SUPPORTED_SCHEMA_VERSIONS.has(snapshot["schemaVersion"]):
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "unsupported_schema_version", "field": "snapshot.schemaVersion"})
	if typeof(snapshot["payload"]) != TYPE_DICTIONARY:
		return _arg("wrong_type", "snapshot.payload")
	var payload: Dictionary = snapshot["payload"]
	shape = _exact(payload, PAYLOAD_KEYS, "snapshot.payload")
	if not shape.is_ok:
		return shape
	if typeof(payload["confirmedSequence"]) != TYPE_INT or payload["confirmedSequence"] < 0:
		return _arg("invalid_sequence", "snapshot.payload.confirmedSequence")
	var rng := check_rng(payload["rng"])
	if not rng.is_ok:
		return rng
	var out: Dictionary = (snapshot as Dictionary).duplicate(true)
	if snapshot["schemaVersion"] == 1:
		var upgraded := CareerState.upgrade_v1_state(payload["state"])
		if not upgraded.is_ok:
			return upgraded
		out["schemaVersion"] = SCHEMA_VERSION
		out["payload"]["state"] = upgraded.value
	var state := CareerState.validate(out["payload"]["state"], index)
	if not state.is_ok:
		return state
	return Result.success(out)


## Forma do snapshot de RNG (também usada para aceitar a fonte na criação).
static func check_rng(rng: Variant) -> Result:
	if typeof(rng) != TYPE_DICTIONARY:
		return _arg("wrong_type", "snapshot.payload.rng")
	var shape := _exact(rng, RNG_KEYS, "snapshot.payload.rng")
	if not shape.is_ok:
		return shape
	if typeof(rng["schemaVersion"]) != TYPE_INT or typeof(rng["algorithm"]) != TYPE_STRING \
			or typeof(rng["state"]) != TYPE_INT:
		return _arg("wrong_type", "snapshot.payload.rng")
	if rng["schemaVersion"] != RNG_SCHEMA_VERSION:
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "unsupported_rng_schema_version", "field": "snapshot.payload.rng.schemaVersion"})
	if rng["algorithm"] != RNG_ALGORITHM:
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "unsupported_rng_algorithm", "field": "snapshot.payload.rng.algorithm"})
	if rng["state"] < RNG_STATE_MIN or rng["state"] > RNG_STATE_MAX:
		return _arg("rng_state_out_of_range", "snapshot.payload.rng.state")
	return Result.success(null)


static func _exact(d: Dictionary, keys: Array[String], path: String) -> Result:
	for k in d.keys():
		if typeof(k) != TYPE_STRING:
			return _arg("key_not_string", path)
		if not keys.has(k):
			return _arg("unexpected_field", path)  # sem ecoar a chave recebida (C02)
	for k in keys:
		if not d.has(k):
			return _arg("missing_field", "%s.%s" % [path, k])
	return Result.success(null)


static func _arg(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason, "field": field})
