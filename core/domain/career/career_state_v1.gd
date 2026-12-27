extends RefCounted
## Estado v1 (DEV-005): só a conversão para v2, usada por SnapshotMigrations.

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const TeamNamePolicy := preload("res://core/domain/career/team_name_policy.gd")
const Shape := preload("res://core/domain/career/career_state_shape.gd")


## `endedAt` só existe a partir da v5 do snapshot e `modality`, da v6.
static func _keys_v1() -> Array[String]:
	return Shape.STATE_KEYS.filter(func(key: String) -> bool: return not key in ["endedAt", Shape.MODALITY])


## Conversão explícita v1 -> v2 (snapshot do DEV-005). Valida o FORMATO
## ANTIGO antes de converter: fase setup_pending e rascunho com exatamente as
## sete chaves v1. Só acrescenta `researchCenterIds: []` (nenhuma seleção);
## não inventa capital nem escolhas. O resultado passa depois pela validação
## v2 completa.
##
## Incompatibilidade explícita (C02): um nome aceito pela regra do DEV-005
## mas recusado pela política atual (TeamNamePolicy) NÃO é limpo nem
## normalizado. A restauração falha com INVALID_STATE
## {reason: "v1_name_incompatible", field: "state.draft.name",
##  cause: <motivo da política>, action: "keep_snapshot_start_new_career"};
## o snapshot recebido não é alterado e a sessão atual segue intacta.
static func upgrade(state: Variant) -> Result:
	if typeof(state) != TYPE_DICTIONARY or not PlainData.validate(state).is_ok:
		return Shape.bad("state_not_plain", "state")
	var shape := Shape.exact_keys(state, _keys_v1(), "state")
	if not shape.is_ok:
		return shape
	if not Shape.is_phase(state["phase"], Shape.PHASE_SETUP_PENDING):
		return Shape.bad("unsupported_phase", "state.phase")
	if typeof(state["draft"]) != TYPE_DICTIONARY:
		return Shape.bad("wrong_type", "state.draft")
	var draft_shape := Shape.exact_keys(state["draft"], Shape.DRAFT_KEYS_V1, "state.draft")
	if not draft_shape.is_ok:
		return draft_shape
	var name_check := _v1_name_compatibility(state["draft"]["name"])
	if not name_check.is_ok:
		return name_check
	var out: Dictionary = (state as Dictionary).duplicate(true)
	out["draft"]["researchCenterIds"] = []
	return Result.success(out)


## Regra de nome do DEV-005 (v1), reproduzida só para distinguir "nome que
## v1 aceitava e a política atual recusa" de "nome que já era inválido".
static func _dev005_name_ok(v: Variant) -> bool:
	if typeof(v) != TYPE_STRING:
		return false
	var s: String = v
	if s.is_empty() or s.length() > Shape.NAME_MAX_LENGTH or s.strip_edges() != s:
		return false
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 0x20 or (c >= 0x7F and c <= 0x9F) or c == 0x2028 or c == 0x2029:
			return false
	return true


static func _v1_name_compatibility(v: Variant) -> Result:
	if v == null:
		return Result.success(null)
	var policy := TeamNamePolicy.check(v)
	if policy.is_ok or not _dev005_name_ok(v):
		return Result.success(null)  # válido, ou já inválido em v1 (validação v2 informa)
	return Result.failure(Result.INVALID_STATE, {"reason": "v1_name_incompatible", "field": "state.draft.name",
			"cause": policy.context["reason"], "action": "keep_snapshot_start_new_career"})
