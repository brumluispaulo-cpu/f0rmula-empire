extends RefCounted
## Estado de abertura: o rascunho e a equipe no instante da confirmação, que é
## também a prova da criação (DEV-011 §5.2.1). Puro.

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const CareerCreation := preload("res://core/domain/career/career_creation.gd")
const Shape := preload("res://core/domain/career/career_state_shape.gd")
const Draft := preload("res://core/domain/career/career_draft.gd")


## Validação integral do estado de ABERTURA contra o índice de catálogo:
## rascunho, ou equipe no instante da confirmação. O estado que já evoluiu
## passa por `validate_current`, com esta validação aplicada à prova.
static func validate(state: Variant, index: Dictionary) -> Result:
	if typeof(state) != TYPE_DICTIONARY:
		return Shape.bad("state_not_dictionary", "state")
	var plain := PlainData.validate(state)
	if not plain.is_ok:
		return Shape.bad("state_not_plain", "state")
	var shape := Shape.exact_keys(state, Shape.STATE_KEYS, "state")
	if not shape.is_ok:
		return shape
	var s: Dictionary = state
	var scalars := Shape.check_scalars(s, index)
	if not scalars.is_ok:
		return scalars
	var defaults := _check_defaults(s, index["defaults"])
	if not defaults.is_ok:
		return defaults
	if s["phase"] == Shape.PHASE_TEAM_CREATED:
		return _check_team_created(s, index)
	var setup := _check_setup(s)
	if not setup.is_ok:
		return setup
	var draft := Draft.check(s["draft"], index, "state.draft")
	if not draft.is_ok:
		return draft
	return Result.success(state)


## DEV-011 §5.2.1 — prova da criação: a cópia integral do estado no instante
## da confirmação, conferida pela mesma reconstrução estrita do DEV-006. A
## versão de catálogo da prova é histórica (o reconhecimento da origem é do
## CareerSnapshot): aqui só o conteúdo é conferido, contra o índice ativo.
static func validate_creation(creation: Variant, index: Dictionary) -> Result:
	if typeof(creation) != TYPE_DICTIONARY:
		return Shape.bad("creation_missing", "creation")
	if not Shape.is_phase((creation as Dictionary).get("phase"), Shape.PHASE_TEAM_CREATED) \
			or typeof((creation as Dictionary).get("catalogVersion")) != TYPE_STRING:
		return Shape.bad("creation_invalid", "creation")
	var proof: Dictionary = (creation as Dictionary).duplicate(true)
	proof["catalogVersion"] = index["catalogVersion"]
	var checked := validate(proof, index)
	if checked.is_ok:
		return Result.success(null)
	var context := checked.context.duplicate(true)
	context["field"] = "creation" + str(context.get("field", "state")).trim_prefix("state")
	return Result.failure(checked.code, context)


## Na abertura (rascunho e instante da confirmação), data, categoria e
## reputação são os defaults do catálogo, e a carreira não terminou.
static func _check_defaults(s: Dictionary, defaults: Dictionary) -> Result:
	for k in ["season", "month", "day", "categoryId", "reputation"]:
		if s[k] != defaults[k]:
			return Shape.bad("setup_defaults_mismatch", "state." + k)
	return Result.success(null) if s["endedAt"] == null else Shape.bad("opening_already_ended", "state.endedAt")


## Na fase de rascunho: sem alocações de ID, sem equipe, finanças nem
## instalações (DEV-005 §2).
static func _check_setup(s: Dictionary) -> Result:
	if s["nextEntitySequence"] != Shape.INITIAL_ENTITY_SEQUENCE:
		return Shape.bad("setup_has_allocations", "state.nextEntitySequence")
	if s["team"] != null:
		return Shape.bad("setup_has_team", "state.team")
	if s["finance"] != null:
		return Shape.bad("setup_has_finance", "state.finance")
	if typeof(s["facilities"]) != TYPE_ARRAY or not (s["facilities"] as Array).is_empty():
		return Shape.bad("setup_has_facilities", "state.facilities")
	return Result.success(null)


## Fase team_created (DEV-006 §2): formas exatas e, depois, revalidação por
## RECONSTRUÇÃO — a seleção é extraída do próprio estado (identidade,
## investidor, centros), validada como rascunho e passada pelo mesmo
## construtor da confirmação; o resultado tem de ser exatamente igual
## (ExactCompare). Assim preço, saldo, meta, IDs, níveis, sede, contador e
## livro-caixa falsificados não passam.
static func _check_team_created(s: Dictionary, index: Dictionary) -> Result:
	if s["draft"] != null:
		return Shape.bad("created_has_draft", "state.draft")
	var shape := Shape.check_created_shapes(s)
	if not shape.is_ok:
		return shape
	var selection := CareerCreation.selection_of(s, index)
	var draft := Draft.check(selection, index, "state.team")
	if not draft.is_ok:
		return draft
	var base: Dictionary = s.duplicate(true)
	base["phase"] = Shape.PHASE_SETUP_PENDING
	base["draft"] = selection
	base["team"] = null
	base["finance"] = null
	base["facilities"] = []
	base["nextEntitySequence"] = Shape.INITIAL_ENTITY_SEQUENCE
	var rebuilt := CareerCreation.build_team_state(base, index, false)  # UX-INV-01: exigência só na criação
	if not rebuilt.is_ok:
		return Result.failure(Result.INVALID_STATE, {"reason": "team_state_unbuildable", "field": "state.team",
				"cause": rebuilt.context.get("reason", "")})
	var diff := ExactCompare.first_difference(rebuilt.value, s, "state")
	if not diff.is_empty():
		return Shape.bad("team_state_mismatch", diff)
	return Result.success(s)
