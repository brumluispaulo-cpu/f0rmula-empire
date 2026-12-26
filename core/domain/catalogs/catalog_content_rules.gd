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
## versão desconhecida (ex.: "2.6.1") é rejeitada com NOT_IMPLEMENTED, de modo
## que trocar o texto de catalogVersion no manifest não contorna as
## invariantes. Uma nova versão de conteúdo aprovada entra acrescentando suas
## invariantes aqui, na mesma revisão que altera os dados.
## A 1.0.0 (DEV-004) saiu da lista com a 2.0.0 (DEV-012): o aplicativo lê um
## conjunto só, e os saves antigos entram pela reassociação (CatalogRebind). A
## 2.0.0 saiu do mesmo modo com a 2.1.0 (DEV-015 e CONT-001), esta com a 2.2.0
## (DEV-017), esta com a 2.3.0 (DEV-018), esta com a 2.4.0
## (DEV-019+020), esta com a 2.5.0 (DEV-021+022) e esta com a 2.6.0 (DEV-023+024).
##
## Listas de versão, separadas de propósito (DEV-012 §7.2):
## - `compatibleFrom`: versões do ESTADO CORRENTE que são reassociadas a esta;
## - `recognizedOrigins`: versões aceitas na PROVA DA CRIAÇÃO, que guarda para
##   sempre a versão em que a carreira nasceu.
## Congelado enquanto houver origem anterior na lista (D2): preços do nível 1,
## termos dos investidores, IDs e padrões de abertura.
## Erros: Result {"reason", "catalogId", "recordId", "field"}.

const Result := preload("res://core/contracts/result.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")

const S := CatalogSchema

const RULES: Dictionary = {
	"2.6.0": {
		"compatibleFrom": ["1.0.0", "2.0.0", "2.1.0", "2.2.0", "2.3.0", "2.4.0", "2.5.0"],
		"recognizedOrigins": ["1.0.0", "2.0.0", "2.1.0", "2.2.0", "2.3.0", "2.4.0", "2.5.0", "2.6.0"],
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
			"catalog:sponsor_slots": 7,
			"catalog:commercial_references": 3,
			"catalog:race_economy": 3,
			"catalog:investor_settlement": 1,
			"catalog:reputation": 15,  # regra, 5 faixas, 9 eventos
			"catalog:investor_profile_eligibility": 2,
			"catalog:inflation": 1,
			"catalog:credit": 1,
			"catalog:cost_cap_scope": 10,  # política, 9 classes
			"catalog:facility_policy": 1,
			"catalog:facility_capacities": 11,  # política de pessoas, 10 níveis
			"catalog:staff_functions": 13,  # 6 departamentos, 7 funções
			"catalog:staff_salary_references": 7,
			"catalog:driver_attributes": 16,
			"catalog:driver_salary_bands": 7,  # 5 faixas, 2 políticas
			"catalog:driver_development": 6,  # política, 5 faixas de idade
			"catalog:contract_rules": 1,
			"catalog:academy": 1,
			"catalog:promotion_rules": 1,
			"catalog:sponsor_sectors": 12,
			"catalog:sponsors": 60,
			"catalog:market_rules": 3,  # profissionais, pilotos e jovens
			"catalog:person_names": 32,  # um por país (CONT-002)
		},
		"mandatory_core": ["facility:headquarters", "facility:factory", "facility:garage", "facility:warehouse"],
		"max_level_overrides": {"facility:warehouse": 5},
		"default_max_level": 10,
		"entry_category": "category:f3000",
		"initial_offers": 5,
		"sponsors_per_sector": 5,
	},
}


## Versões de conteúdo com invariantes registradas.
static func supported_versions() -> Array[String]:
	var out: Array[String] = []
	for v: String in RULES.keys():
		out.append(v)
	return out


## Versões do estado corrente aceitas para reassociação a `catalog_version`.
static func compatible_from(catalog_version: String) -> Array:
	return (RULES.get(catalog_version, {}).get("compatibleFrom", []) as Array).duplicate()


## Versões de origem aceitas na prova da criação sob `catalog_version`.
static func recognized_origins(catalog_version: String) -> Array:
	return (RULES.get(catalog_version, {}).get("recognizedOrigins", []) as Array).duplicate()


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
	for check: Callable in [_check_facilities, _check_entry_category, _check_initial_offers, _check_sponsors, _check_credit]:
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


## Mesma quantidade por setor e nenhuma marca com nome ou ID de investidor.
static func _check_sponsors(rules: Dictionary, payloads: Dictionary) -> Result:
	var taken := {}
	for inv: Dictionary in payloads[S.INVESTORS]["items"]:
		for text: String in [inv["namePtBr"], inv["nameEn"], inv["id"].get_slice(":", 1)]:
			taken[text.to_lower()] = true
	var by_sector := {}
	for s: Dictionary in payloads[S.SPONSORS]["items"]:
		if taken.has(s["name"].to_lower()) or taken.has(s["id"].get_slice(":", 1)):
			return _err("sponsor_name_taken", S.SPONSORS, s["id"], "name")
		by_sector[s["sectorId"]] = by_sector.get(s["sectorId"], 0) + 1
	for sector: Dictionary in payloads[S.SPONSOR_SECTORS]["items"]:
		if by_sector.get(sector["id"], 0) != rules["sponsors_per_sector"]:
			return _err("sponsors_per_sector_mismatch", S.SPONSOR_SECTORS, sector["id"], "id")
	return Result.success(null)


## A insolvência vem depois da crise (DEV-017 §4.6).
static func _check_credit(_rules: Dictionary, payloads: Dictionary) -> Result:
	for c: Dictionary in payloads[S.CREDIT]["items"]:
		if c["insolvencyDays"] <= c["crisisDays"]:
			return _err("insolvency_not_after_crisis", S.CREDIT, c["id"], "insolvencyDays")
	return Result.success(null)


static func _err(reason: String, catalog_id: String, record_id: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {
		"reason": reason, "catalogId": catalog_id, "recordId": record_id, "field": field,
	})
