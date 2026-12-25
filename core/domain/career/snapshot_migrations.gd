extends RefCounted
## Cadeia de migração estrutural do snapshot lógico: v1 -> v2 -> v3 -> v4
## (DEV-011 §5.8, DEV-015 §4.2). Cada passo n -> n+1 é puro: recebe uma cópia, não usa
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
##   v3 -> v4  reputação de pontos para décimos, no estado e na prova. O valor
##             antigo é conferido (inteiro de 0 a 100) antes da conta: valor
##             adulterado é recusado, em vez de dar a volta na multiplicação.
##
## Novo passo (ex.: v4 -> v5, DEV-026): acrescentar a `_step` e subir
## CURRENT_VERSION.

const Result := preload("res://core/contracts/result.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")

const CURRENT_VERSION := 4

## Escala da reputação na v3. Literais: a escala vigente (InvestorAccess) pode
## mudar, a de um formato antigo não.
const V3_MAX_REPUTATION := 100
const TENTHS_PER_POINT := 10


## `snapshot` já passou por CareerSnapshot.check_header.
static func migrate(snapshot: Dictionary) -> Result:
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


static func _v3_to_v4(payload: Dictionary) -> Result:
	for part: String in ["state", "creation"]:
		var career: Variant = payload[part]
		if part == "creation" and career == null:
			continue
		if typeof(career) != TYPE_DICTIONARY:
			return _bad("%s_not_dictionary" % part, part)
		if not (career as Dictionary).has("reputation"):
			return _bad("missing_field", part + ".reputation")
		var points: Variant = career["reputation"]
		if typeof(points) != TYPE_INT:
			return _bad("wrong_type", part + ".reputation")
		if points < 0 or points > V3_MAX_REPUTATION:
			return _bad("reputation_out_of_range", part + ".reputation")
		career["reputation"] = points * TENTHS_PER_POINT
	return Result.success(payload)


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})
