extends RefCounted
## Invariantes do conjunto de conteúdo por versão (DEV-004 §6, DEV-004-C03).
## Pura: sem IO. Roda depois de CatalogSchema (esquema genérico) e de
## CatalogSetValidator (referências), sobre o mesmo Dictionary de payloads.
##
## Separação de responsabilidades:
## - CatalogSchema / CatalogSetValidator: regras estruturais reutilizáveis por
##   qualquer versão de conteúdo (tipos, faixas, referências).
## - Este módulo: as invariantes que as regras de criação de carreira exigem de
##   uma versão de conteúdo específica (contagens, instalações obrigatórias,
##   níveis máximos, categoria de entrada, ofertas iniciais). Não repete nomes,
##   preços nem demais valores: isso é verificado pelos testes golden.
##
## Política de versão: só versões registradas em RULES são publicadas. Uma
## versão desconhecida (ex.: "1.0.1") é rejeitada com NOT_IMPLEMENTED, de modo
## que trocar o texto de catalogVersion no manifest não contorna as
## invariantes. Uma nova versão de conteúdo aprovada entra acrescentando suas
## invariantes aqui, na mesma revisão que altera os dados.
## Erros: Result {"reason", "catalogId", "recordId", "field"}.

const Result := preload("res://core/contracts/result.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")

const S := CatalogSchema

const RULES: Dictionary = {
	"1.0.0": {
		"counts": {
			"catalog:categories": 3,
			"catalog:countries": 32,
			"catalog:investor_profiles": 5,
			"catalog:investors": 15,
			"catalog:facilities": 14,
			"catalog:facility_levels": 10,
			"catalog:identity_symbols": 8,
			"catalog:livery_templates": 4,
			"catalog:career_defaults": 1,
		},
		"mandatory_core": ["facility:headquarters", "facility:factory", "facility:garage", "facility:warehouse"],
		"max_level_overrides": {"facility:warehouse": 5},
		"default_max_level": 10,
		"entry_category": "category:f3000",
		"initial_offers": 5,
	},
}


## Versões de conteúdo com invariantes registradas.
static func supported_versions() -> Array[String]:
	var out: Array[String] = []
	for v: String in RULES.keys():
		out.append(v)
	return out


static func validate(catalog_version: Variant, payloads: Dictionary) -> Result:
	if typeof(catalog_version) != TYPE_STRING or not RULES.has(catalog_version):
		return Result.failure(Result.NOT_IMPLEMENTED, {
			"reason": "unsupported_catalog_version", "catalogId": "", "recordId": "", "field": "catalogVersion",
		})
	var rules: Dictionary = RULES[catalog_version]
	var counts: Dictionary = rules["counts"]
	for catalog_id: String in CatalogSchema.CATALOG_IDS:
		if (payloads[catalog_id]["items"] as Array).size() != int(counts[catalog_id]):
			return _err("content_count_mismatch", catalog_id, "", "payload.items")
	for check: Callable in [_check_facilities, _check_entry_category, _check_initial_offers]:
		var r: Result = check.call(rules, payloads)
		if not r.is_ok:
			return r
	return Result.success(null)


static func _check_facilities(rules: Dictionary, payloads: Dictionary) -> Result:
	var expected_core: Array = rules["mandatory_core"]
	var overrides: Dictionary = rules["max_level_overrides"]
	var found_core: Array = []
	for f: Dictionary in payloads[S.FACILITIES]["items"]:
		var id: String = f["id"]
		if f["mandatoryCore"]:
			if not expected_core.has(id):
				return _err("mandatory_core_set_mismatch", S.FACILITIES, id, "mandatoryCore")
			found_core.append(id)
		var want := int(overrides.get(id, rules["default_max_level"]))
		if f["maxLevel"] != want:
			return _err("facility_max_level_mismatch", S.FACILITIES, id, "maxLevel")
	for id: String in expected_core:
		if not found_core.has(id):
			return _err("mandatory_core_set_mismatch", S.FACILITIES, id, "mandatoryCore")
	return Result.success(null)


static func _check_entry_category(rules: Dictionary, payloads: Dictionary) -> Result:
	for c: Dictionary in payloads[S.CATEGORIES]["items"]:
		if c["entryCategory"] and c["id"] != rules["entry_category"]:
			return _err("entry_category_mismatch", S.CATEGORIES, c["id"], "entryCategory")
	return Result.success(null)


static func _check_initial_offers(rules: Dictionary, payloads: Dictionary) -> Result:
	var offers := 0
	for inv: Dictionary in payloads[S.INVESTORS]["items"]:
		if inv["initialOfferProfileId"] != null:
			offers += 1
	if offers != int(rules["initial_offers"]):
		return _err("initial_offer_count_mismatch", S.INVESTORS, "", "initialOfferProfileId")
	return Result.success(null)


static func _err(reason: String, catalog_id: String, record_id: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {
		"reason": reason, "catalogId": catalog_id, "recordId": record_id, "field": field,
	})
