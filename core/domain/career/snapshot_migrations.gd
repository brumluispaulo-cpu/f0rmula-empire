extends RefCounted
## Cadeia de migração estrutural do snapshot lógico: v1 -> v2 -> v3 -> v4 ->
## v5 -> v6 (DEV-011 §5.8, DEV-015 §4.2, DEV-017 §4.6, DEV-026A §4.6). Cada passo n -> n+1 é puro: recebe uma cópia, não usa
## catálogo, RNG, relógio nem IO, e só muda a forma. Os valores do domínio são
## conferidos depois, por CareerSnapshot. A entrada nunca é alterada.
##
##   v1 -> v2  CareerState.upgrade_v1_state, sem mudança (inclusive a recusa
##             explícita `v1_name_incompatible`).
##   v2 -> v3  acrescenta `modules: {}` e `creation`. Na 0.1.x o estado não
##             evolui depois da confirmação; por isso a prova é a cópia
##             integral do próprio estado (null no rascunho). Copiar não
##             valida: a reconstrução estrita vem depois.
##
##   v3 -> v4  reputação de pontos para décimos, no estado e na prova. É o
##             único passo que confere a faixa antes: multiplicar um valor
##             adulterado o disfarçaria ou estouraria int64.
##
##   v4 -> v5  acrescenta `endedAt: null` ao estado e à prova.
##
##   v5 -> v6  acrescenta `modality: "formula"` ao estado e à prova. Antes da v6 o
##             campo não existia: num save anterior ele é adulteração, conferida
##             antes do primeiro passo.
##
## Novo passo: acrescentar a `_step` e subir
## CURRENT_VERSION.

const Result := preload("res://core/contracts/result.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const Shape := preload("res://core/domain/career/career_state_shape.gd")
const Reputation := preload("res://core/domain/commercial/reputation.gd")

const CURRENT_VERSION := 6
const MODALITY_SINCE := 6
const MAX_REPUTATION_POINTS := 100


## `snapshot` já passou por CareerSnapshot.check_header.
static func migrate(snapshot: Dictionary) -> Result:
	if snapshot["schemaVersion"] < MODALITY_SINCE:
		for key: String in ["state", "creation"]:
			var part: Variant = snapshot["payload"].get(key)
			if typeof(part) == TYPE_DICTIONARY and part.has(Shape.MODALITY):
				return Result.failure(Result.INVALID_STATE, {"reason": "modality_unexpected", "field": key + ".modality"})
	elif snapshot["schemaVersion"] == CURRENT_VERSION:
		return Result.success(snapshot)  # já é a versão atual: nada a converter nem a copiar
	var out: Dictionary = snapshot.duplicate(true)
	while out["schemaVersion"] < CURRENT_VERSION:
		var version: int = out["schemaVersion"]
		var step := _step(version, out["payload"])
		if not step.is_ok:
			return step
		out = {"schemaVersion": version + 1, "payload": step.value}
	return Result.success(out)


static func _step(version: int, payload: Dictionary) -> Result:
	match version:
		1:
			return _v1_to_v2(payload)
		2:
			return _v2_to_v3(payload)
		3:
			return _v3_to_v4(payload)
		4:
			return _v4_to_v5(payload)
		5:
			return _v5_to_v6(payload)
	return Result.failure(Result.INTERNAL_ERROR, {"reason": "migration_step_missing", "field": "snapshot.schemaVersion"})


static func _v1_to_v2(payload: Dictionary) -> Result:
	var state := CareerState.upgrade_v1_state(payload["state"])
	if not state.is_ok:
		return state
	payload["state"] = state.value
	return Result.success(payload)


static func _v2_to_v3(payload: Dictionary) -> Result:
	var state: Variant = payload["state"]
	if typeof(state) != TYPE_DICTIONARY:
		return Result.failure(Result.INVALID_STATE, {"reason": "state_not_dictionary", "field": "state"})
	var created: bool = CareerState.is_phase(state.get("phase"), CareerState.PHASE_TEAM_CREATED)
	return Result.success({
		"state": state,
		"creation": (state as Dictionary).duplicate(true) if created else null,
		"modules": {},
		"confirmedSequence": payload["confirmedSequence"],
		"rng": payload["rng"],
	})


## Estado ou prova que nem dicionário é segue adiante: a validação da forma, com
## o motivo próprio, vem depois.
static func _v3_to_v4(payload: Dictionary) -> Result:
	for key: String in ["state", "creation"]:
		var part: Variant = payload[key]
		if typeof(part) != TYPE_DICTIONARY or not part.has("reputation"):
			continue
		var points: Variant = part["reputation"]
		if typeof(points) != TYPE_INT or points < 0 or points > MAX_REPUTATION_POINTS:
			return Result.failure(Result.INVALID_STATE, {"reason": "reputation_out_of_range", "field": key + ".reputation"})
		part["reputation"] = points * Reputation.TENTHS_PER_POINT
	return Result.success(payload)


## Nenhuma versão anterior encerrava a carreira: o campo já presente é adulteração.
static func _v4_to_v5(payload: Dictionary) -> Result:
	for key: String in ["state", "creation"]:
		var part: Variant = payload[key]
		if typeof(part) != TYPE_DICTIONARY:
			continue
		if part.has("endedAt"):
			return Result.failure(Result.INVALID_STATE, {"reason": "unexpected_field", "field": key})
		part["endedAt"] = null
	return Result.success(payload)


static func _v5_to_v6(payload: Dictionary) -> Result:
	for key: String in ["state", "creation"]:
		if typeof(payload[key]) == TYPE_DICTIONARY:
			payload[key][Shape.MODALITY] = Shape.MODALITY_FORMULA
	return Result.success(payload)
