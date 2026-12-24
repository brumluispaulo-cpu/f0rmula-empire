extends RefCounted
## Cadeia de migração estrutural do snapshot lógico: v1 -> v2 -> v3
## (DEV-011 §5.8). Cada passo n -> n+1 é puro: recebe uma cópia, não usa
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
## Novo passo (ex.: v3 -> v4, DEV-026): acrescentar a `_step` e subir
## CURRENT_VERSION.

const Result := preload("res://core/contracts/result.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")

const CURRENT_VERSION := 3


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
