extends RefCounted
## Validação referencial e semântica do conjunto dos nove catálogos (DEV-004 §6),
## depois que cada um passou por CatalogSchema.decode_payload. Pura: sem IO.
##
## Entrada: Dictionary catalogId -> payload lógico normalizado.
## Verifica: presença exata dos nove catálogos; IDs únicos em todo o conjunto;
## referências existentes e do tipo certo; uma única categoria de entrada;
## perfis de investidor com exatamente uma referência por categoria e meta
## dentro do número de equipes; uma oferta inicial por perfil; níveis contíguos
## 1..N cobrindo o maxLevel de toda instalação; mínimo por categoria dentro do
## maxLevel das instalações obrigatórias; padrão de carreira apontando para a
## categoria de entrada. Os valores aprovados em si são verificados pelos
## testes golden, não aqui.
## Erros: Result INVALID_STATE com {"reason", "catalogId", "recordId", "field"}.

const Result := preload("res://core/contracts/result.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")

const S := CatalogSchema


static func validate(payloads: Dictionary) -> Result:
	if not CatalogSchema.has_only_string_keys(payloads):
		return _err("key_not_string", "", "", "")
	for catalog_id: String in payloads.keys():
		if not CatalogSchema.is_known_catalog(catalog_id):
			return _err("unknown_catalog", catalog_id, "", "")
	for catalog_id in CatalogSchema.CATALOG_IDS:
		if not payloads.has(catalog_id):
			return _err("missing_catalog", catalog_id, "", "")
	var owner: Dictionary = {}  # id -> catalogId
	for catalog_id in CatalogSchema.CATALOG_IDS:
		for item: Dictionary in payloads[catalog_id]["items"]:
			var id: String = item["id"]
			if owner.has(id):
				return _err("duplicate_id_in_set", catalog_id, id, "id")
			owner[id] = catalog_id
	for check: Callable in [_check_categories, _check_investor_profiles, _check_investors,
			_check_facility_levels, _check_facilities, _check_career_defaults]:
		var r: Result = check.call(payloads, owner)
		if not r.is_ok:
			return r
	return Result.success(null)


static func _items(payloads: Dictionary, catalog_id: String) -> Array:
	return payloads[catalog_id]["items"]


static func _check_categories(payloads: Dictionary, _owner: Dictionary) -> Result:
	var entries := 0
	for c: Dictionary in _items(payloads, S.CATEGORIES):
		if c["entryCategory"]:
			entries += 1
	if entries != 1:
		return _err("entry_category_count", S.CATEGORIES, "", "entryCategory")
	return Result.success(null)


static func _check_investor_profiles(payloads: Dictionary, owner: Dictionary) -> Result:
	var grid: Dictionary = {}
	for c: Dictionary in _items(payloads, S.CATEGORIES):
		grid[c["id"]] = c["gridSize"]
	for p: Dictionary in _items(payloads, S.INVESTOR_PROFILES):
		var refs: Array = p["categoryReferences"]
		if refs.size() != grid.size():
			return _err("category_references_incomplete", S.INVESTOR_PROFILES, p["id"], "categoryReferences")
		for i in refs.size():
			var ref: Dictionary = refs[i]
			var field := "categoryReferences[%d]" % i
			var r := _check_ref(owner, ref["categoryId"], S.CATEGORIES, S.INVESTOR_PROFILES, p["id"], field + ".categoryId")
			if not r.is_ok:
				return r
			if ref["targetConstructorsPosition"] > grid[ref["categoryId"]]:
				return _err("target_beyond_grid", S.INVESTOR_PROFILES, p["id"], field + ".targetConstructorsPosition")
	return Result.success(null)


static func _check_investors(payloads: Dictionary, owner: Dictionary) -> Result:
	var offered: Dictionary = {}
	for inv: Dictionary in _items(payloads, S.INVESTORS):
		var profile: Variant = inv["initialOfferProfileId"]
		if profile == null:
			continue
		var r := _check_ref(owner, profile, S.INVESTOR_PROFILES, S.INVESTORS, inv["id"], "initialOfferProfileId")
		if not r.is_ok:
			return r
		if offered.has(profile):
			return _err("profile_offered_twice", S.INVESTORS, inv["id"], "initialOfferProfileId")
		offered[profile] = inv["id"]
	for p: Dictionary in _items(payloads, S.INVESTOR_PROFILES):
		if not offered.has(p["id"]):
			return _err("profile_without_initial_offer", S.INVESTOR_PROFILES, p["id"], "id")
	return Result.success(null)


static func _check_facility_levels(payloads: Dictionary, _owner: Dictionary) -> Result:
	var levels: Array = _items(payloads, S.FACILITY_LEVELS)
	var present: Dictionary = {}
	for l: Dictionary in levels:
		present[l["level"]] = true
	for n in range(1, levels.size() + 1):
		if not present.has(n):
			return _err("levels_not_contiguous", S.FACILITY_LEVELS, "facility_level:%d" % n, "level")
	return Result.success(null)


static func _check_facilities(payloads: Dictionary, _owner: Dictionary) -> Result:
	var level_count: int = _items(payloads, S.FACILITY_LEVELS).size()
	var max_minimum := 0
	for c: Dictionary in _items(payloads, S.CATEGORIES):
		max_minimum = maxi(max_minimum, c["minimumCoreFacilityLevel"])
	var cores := 0
	for f: Dictionary in _items(payloads, S.FACILITIES):
		if f["maxLevel"] > level_count:
			return _err("max_level_without_level_data", S.FACILITIES, f["id"], "maxLevel")
		if f["mandatoryCore"]:
			cores += 1
			if f["maxLevel"] < max_minimum:
				return _err("core_minimum_above_max_level", S.FACILITIES, f["id"], "maxLevel")
	if cores == 0:
		return _err("no_mandatory_core_facility", S.FACILITIES, "", "mandatoryCore")
	return Result.success(null)


static func _check_career_defaults(payloads: Dictionary, owner: Dictionary) -> Result:
	var d: Dictionary = _items(payloads, S.CAREER_DEFAULTS)[0]
	var r := _check_ref(owner, d["entryCategoryId"], S.CATEGORIES, S.CAREER_DEFAULTS, d["id"], "entryCategoryId")
	if not r.is_ok:
		return r
	for c: Dictionary in _items(payloads, S.CATEGORIES):
		if c["id"] == d["entryCategoryId"] and not c["entryCategory"]:
			return _err("default_not_entry_category", S.CAREER_DEFAULTS, d["id"], "entryCategoryId")
	return Result.success(null)


static func _check_ref(owner: Dictionary, target_id: String, target_catalog: String, catalog_id: String, record_id: String, field: String) -> Result:
	if not owner.has(target_id):
		return _err("reference_not_found", catalog_id, record_id, field)
	if owner[target_id] != target_catalog:
		return _err("reference_wrong_catalog", catalog_id, record_id, field)
	return Result.success(null)


static func _err(reason: String, catalog_id: String, record_id: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {
		"reason": reason, "catalogId": catalog_id, "recordId": record_id, "field": field,
	})
