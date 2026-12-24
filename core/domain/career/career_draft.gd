extends RefCounted
## Rascunho da criação: formato e referências de cada escolha, conferidos
## contra o índice de catálogo. Puro.

const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const TeamNamePolicy := preload("res://core/domain/career/team_name_policy.gd")
const Shape := preload("res://core/domain/career/career_state_shape.gd")

static var _color_pattern: RegEx = RegEx.create_from_string("\\A#[0-9A-F]{6}\\z")


static func check(draft: Variant, index: Dictionary, path: String) -> Result:
	if typeof(draft) != TYPE_DICTIONARY:
		return Shape.bad("wrong_type", path)
	var shape := Shape.exact_keys(draft, Shape.DRAFT_KEYS, path)
	if not shape.is_ok:
		return shape
	for k: String in Shape.DRAFT_KEYS:
		var field := validate_value(k, draft[k], index)
		if not field.is_ok:
			return Result.failure(Result.INVALID_STATE, {"reason": field.context["reason"], "field": path + "." + k})
	return Result.success(null)


## Valida um valor de rascunho (null limpa). Códigos: INVALID_ARGUMENT para
## formato, NOT_FOUND para referência inexistente.
static func validate_value(key: String, v: Variant, index: Dictionary) -> Result:
	if key == "researchCenterIds":
		return _check_selection(v, index)  # Array obrigatório; [] = nenhum (null não limpa)
	if v == null:
		return Result.success(null)
	match key:
		"name":
			return TeamNamePolicy.check(v)
		"researchCenterIds":
			return _check_selection(v, index)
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


## Seleção de centros: Array de IDs String únicos, todos selecionáveis na
## criação (recorte DEV-006), na ordem canônica do catálogo. Obrigatórias
## (já incluídas) e indisponíveis são recusadas. Sem reordenação silenciosa.
static func _check_selection(v: Variant, index: Dictionary) -> Result:
	if typeof(v) != TYPE_ARRAY:
		return _arg("selection_not_array")
	var selectable: Array = index["selectableFacilityIds"]
	var last := -1
	var seen := {}
	for id in v:
		if typeof(id) != TYPE_STRING:
			return _arg("invalid_reference")
		if seen.has(id):
			return _arg("duplicate_selection")
		seen[id] = true
		if (index["mandatoryFacilityIds"] as Array).has(id):
			return _arg("mandatory_facility_not_selectable")
		if (index["unavailableFacilityIds"] as Array).has(id):
			return _arg("facility_unavailable_in_creation")
		var pos := selectable.find(id)
		if pos < 0:
			return Result.failure(Result.NOT_FOUND, {"reason": "unknown_reference"})
		if pos < last:
			return _arg("selection_not_canonical")
		last = pos
	return Result.success(v)


static func _check_ref(v: Variant, ids: Array) -> Result:
	if typeof(v) != TYPE_STRING or not StableId.is_valid(v):
		return _arg("invalid_reference")
	if not ids.has(v):
		return Result.failure(Result.NOT_FOUND, {"reason": "unknown_reference"})
	return Result.success(v)


static func _arg(reason: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason})
