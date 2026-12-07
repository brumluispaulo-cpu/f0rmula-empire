extends RefCounted
## Estado lógico da carreira, versão 1 (DEV-005 §2). Puro: sem IO.
##
## Forma normativa (chaves String, tipos exatos, nada além disto):
## {careerId: String, catalogVersion: String, phase: "setup_pending",
##  season: int, month: int, day: int, categoryId: String, reputation: int,
##  nextEntitySequence: int, draft: Dictionary, team: null, finance: null,
##  facilities: []}
## draft = {name, countryId, primaryColor, secondaryColor, symbolId, liveryId,
##          investorId}, cada um null (escolha ainda não feita) ou valor válido.
##
## Nesta versão só existe a fase de rascunho: team/finance ficam null e
## facilities vazio até a criação confirmada (DEV-006). season/month/day/
## categoryId/reputation são os defaults do catálogo e não são editáveis.
## O índice de catálogo (CareerCatalog) é recebido, nunca copiado no estado.
##
## Erros: Result {reason, field} — field é o caminho ("state.draft.name").
## Estado incoerente: INVALID_STATE. Entrada de rascunho inválida:
## INVALID_ARGUMENT; referência inexistente: NOT_FOUND.

const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")

const PHASE_SETUP_PENDING := "setup_pending"
const CAREER_NAMESPACE := "career"
const INITIAL_ENTITY_SEQUENCE := 1
## Teto técnico provisório (não é a regra final de nome do DEV-006).
const NAME_MAX_LENGTH := 160
const DAYS_IN_MONTH: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

const STATE_KEYS: Array[String] = ["careerId", "catalogVersion", "phase", "season", "month", "day", "categoryId",
		"reputation", "nextEntitySequence", "draft", "team", "finance", "facilities"]
const DRAFT_KEYS: Array[String] = ["name", "countryId", "primaryColor", "secondaryColor", "symbolId", "liveryId",
		"investorId"]

static var _color_pattern: RegEx = RegEx.create_from_string("\\A#[0-9A-F]{6}\\z")


static func empty_draft() -> Dictionary:
	var d: Dictionary = {}
	for k in DRAFT_KEYS:
		d[k] = null
	return d


## Estado inicial a partir dos defaults do índice. career_id já validado pelo chamador.
static func initial_state(career_id: String, index: Dictionary) -> Dictionary:
	var defaults: Dictionary = index["defaults"]
	return {
		"careerId": career_id,
		"catalogVersion": index["catalogVersion"],
		"phase": PHASE_SETUP_PENDING,
		"season": defaults["season"],
		"month": defaults["month"],
		"day": defaults["day"],
		"categoryId": defaults["categoryId"],
		"reputation": defaults["reputation"],
		"nextEntitySequence": INITIAL_ENTITY_SEQUENCE,
		"draft": empty_draft(),
		"team": null,
		"finance": null,
		"facilities": [],
	}


static func validate_career_id(v: Variant) -> Result:
	if typeof(v) != TYPE_STRING or not StableId.is_valid(v) or StableId.namespace_of(v) != CAREER_NAMESPACE:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_career_id", "field": "careerId"})
	return Result.success(v)


## Validação integral do estado contra o índice de catálogo.
static func validate(state: Variant, index: Dictionary) -> Result:
	if typeof(state) != TYPE_DICTIONARY:
		return _bad("state_not_dictionary", "state")
	var plain := PlainData.validate(state)
	if not plain.is_ok:
		return _bad("state_not_plain", "state")
	var shape := _exact_keys(state, STATE_KEYS, "state")
	if not shape.is_ok:
		return shape
	var s: Dictionary = state
	var scalars := _check_scalars(s, index)
	if not scalars.is_ok:
		return scalars
	var setup := _check_setup(s, index["defaults"])
	if not setup.is_ok:
		return setup
	if typeof(s["draft"]) != TYPE_DICTIONARY:
		return _bad("wrong_type", "state.draft")
	var draft := _exact_keys(s["draft"], DRAFT_KEYS, "state.draft")
	if not draft.is_ok:
		return draft
	for k: String in DRAFT_KEYS:
		var field := validate_draft_value(k, s["draft"][k], index)
		if not field.is_ok:
			return Result.failure(Result.INVALID_STATE, {"reason": field.context["reason"], "field": "state.draft." + k})
	return Result.success(state)


## Identidade, versão, fase, tipos exatos dos escalares, data e contador.
static func _check_scalars(s: Dictionary, index: Dictionary) -> Result:
	if not validate_career_id(s["careerId"]).is_ok:
		return _bad("invalid_career_id", "state.careerId")
	if typeof(s["catalogVersion"]) != TYPE_STRING:
		return _bad("wrong_type", "state.catalogVersion")
	if s["catalogVersion"] != index["catalogVersion"]:
		return _bad("catalog_version_mismatch", "state.catalogVersion")
	if typeof(s["phase"]) != TYPE_STRING:
		return _bad("wrong_type", "state.phase")
	if s["phase"] != PHASE_SETUP_PENDING:
		return _bad("unsupported_phase", "state.phase")
	for k in ["season", "month", "day", "reputation", "nextEntitySequence"]:
		if typeof(s[k]) != TYPE_INT:
			return _bad("wrong_type", "state." + k)
	if typeof(s["categoryId"]) != TYPE_STRING:
		return _bad("wrong_type", "state.categoryId")
	if s["month"] < 1 or s["month"] > 12 or s["day"] < 1 or s["day"] > DAYS_IN_MONTH[s["month"] - 1]:
		return _bad("invalid_date", "state.day")
	if s["nextEntitySequence"] < INITIAL_ENTITY_SEQUENCE:
		return _bad("invalid_entity_sequence", "state.nextEntitySequence")
	return Result.success(null)


## Na fase de rascunho: defaults intactos, sem alocações de ID, sem equipe,
## finanças nem instalações (DEV-005 §2).
static func _check_setup(s: Dictionary, defaults: Dictionary) -> Result:
	for pair in [["season", "season"], ["month", "month"], ["day", "day"], ["categoryId", "categoryId"],
			["reputation", "reputation"]]:
		if s[pair[0]] != defaults[pair[1]]:
			return _bad("setup_defaults_mismatch", "state." + pair[0])
	if s["nextEntitySequence"] != INITIAL_ENTITY_SEQUENCE:
		return _bad("setup_has_allocations", "state.nextEntitySequence")
	if s["team"] != null:
		return _bad("setup_has_team", "state.team")
	if s["finance"] != null:
		return _bad("setup_has_finance", "state.finance")
	if typeof(s["facilities"]) != TYPE_ARRAY or not (s["facilities"] as Array).is_empty():
		return _bad("setup_has_facilities", "state.facilities")
	return Result.success(null)


## Valida um valor de rascunho (null limpa). Códigos: INVALID_ARGUMENT para
## formato, NOT_FOUND para referência inexistente.
static func validate_draft_value(key: String, v: Variant, index: Dictionary) -> Result:
	if v == null:
		return Result.success(null)
	match key:
		"name":
			return _check_name(v)
		"primaryColor", "secondaryColor":
			if typeof(v) != TYPE_STRING or _color_pattern.search(v) == null:
				return _arg("invalid_color")
			return Result.success(v)
		"countryId":
			return _check_ref(v, index["countryIds"])
		"symbolId":
			return _check_ref(v, index["symbolIds"])
		"liveryId":
			return _check_ref(v, index["liveryIds"])
		"investorId":
			var r := _check_ref(v, index["investorIds"])
			if not r.is_ok:
				return r
			if not (index["initialInvestorIds"] as Array).has(v):
				return _arg("investor_not_initial_offer")
			return r
	return _arg("unknown_draft_field")


static func _check_name(v: Variant) -> Result:
	if typeof(v) != TYPE_STRING:
		return _arg("wrong_type")
	var s: String = v
	if s.is_empty():
		return _arg("empty_name")
	if s.length() > NAME_MAX_LENGTH:
		return _arg("name_too_long")
	if s.strip_edges() != s:
		return _arg("name_untrimmed")
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 0x20 or (c >= 0x7F and c <= 0x9F) or c == 0x2028 or c == 0x2029:
			return _arg("name_control_character")
	return Result.success(v)


static func _check_ref(v: Variant, ids: Array) -> Result:
	if typeof(v) != TYPE_STRING or not StableId.is_valid(v):
		return _arg("invalid_reference")
	if not ids.has(v):
		return Result.failure(Result.NOT_FOUND, {"reason": "unknown_reference"})
	return Result.success(v)


static func _exact_keys(d: Dictionary, keys: Array[String], path: String) -> Result:
	for k in d.keys():
		if typeof(k) != TYPE_STRING:
			return _bad("key_not_string", path)
		if not keys.has(k):
			return _bad("unexpected_field", "%s.%s" % [path, k])
	for k in keys:
		if not d.has(k):
			return _bad("missing_field", "%s.%s" % [path, k])
	return Result.success(null)


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})


static func _arg(reason: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason})
