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
## versão desconhecida (ex.: "2.8.1") é rejeitada com NOT_IMPLEMENTED, de modo
## que trocar o texto de catalogVersion no manifest não contorna as
## invariantes. Uma nova versão de conteúdo aprovada entra acrescentando suas
## invariantes aqui, na mesma revisão que altera os dados.
## A 1.0.0 (DEV-004) saiu da lista com a 2.0.0 (DEV-012): o aplicativo lê um
## conjunto só, e os saves antigos entram pela reassociação (CatalogRebind). A
## 2.0.0 saiu do mesmo modo com a 2.1.0 (DEV-015 e CONT-001), esta com a 2.2.0
## (DEV-017), esta com a 2.3.0 (DEV-018), esta com a 2.4.0
## (DEV-019+020), esta com a 2.5.0 (DEV-021+022), esta com a 2.6.0 (DEV-023+024), esta com a 2.7.0
## (DEV-025A) e esta com a 2.8.0 (DEV-025B).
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
	"2.8.0": {
		"compatibleFrom": ["1.0.0", "2.0.0", "2.1.0", "2.2.0", "2.3.0", "2.4.0", "2.5.0", "2.6.0", "2.7.0"],
		"recognizedOrigins": ["1.0.0", "2.0.0", "2.1.0", "2.2.0", "2.3.0", "2.4.0", "2.5.0", "2.6.0", "2.7.0", "2.8.0"],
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
			"catalog:management_profiles": 6,
			"catalog:rival_teams": 41,  # CONT-003
			"catalog:rival_world_rules": 1,
			"catalog:rival_decision_rules": 1,
		},
		"mandatory_core": ["facility:headquarters", "facility:factory", "facility:garage", "facility:warehouse"],
		"max_level_overrides": {"facility:warehouse": 5},
		"default_max_level": 10,
		"entry_category": "category:f3000",
		"initial_offers": 5,
		"sponsors_per_sector": 5,
		"rivals": {  # CONT-003 §1; perfis pela D09 e pela D10 do LEV-025
			"teams": {"category:f3000": 15, "category:f2000": 14, "category:f1000": 12},
			"reputation": {"category:f3000": 10, "category:f2000": 40, "category:f1000": 60},
			"management": {
				"category:f3000": {"developer": 3, "commercial": 3, "balanced": 3, "innovative": 2, "conservative": 2, "aggressive": 2},
				"category:f2000": {"developer": 3, "commercial": 3, "balanced": 2, "innovative": 2, "conservative": 2, "aggressive": 2},
				"category:f1000": {"developer": 2, "commercial": 2, "balanced": 2, "innovative": 2, "conservative": 2, "aggressive": 2},
			},
			"investor": {
				"category:f3000": {"conservative": 3, "moderate": 3, "competitive": 3, "ambitious": 3, "elite": 3},
				"category:f2000": {"conservative": 2, "moderate": 3, "competitive": 3, "ambitious": 3, "elite": 3},
				"category:f1000": {"conservative": 2, "moderate": 2, "competitive": 3, "ambitious": 3, "elite": 2},
			},
			"teams_per_investor": 3,
			"repeated_investors": {"category:f3000": 1},
		},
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
	for check: Callable in [_check_facilities, _check_entry_category, _check_initial_offers, _check_sponsors, _check_credit,
			_check_rivals, _check_rival_openings]:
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


## As 41 rivais (CONT-003 §1): quantas por categoria e por perfil, investidores
## repetidos, reputação de partida e nomes que não são os de outra marca.
static func _check_rivals(rules: Dictionary, payloads: Dictionary) -> Result:
	var want: Dictionary = rules["rivals"]
	var floor_of := {}
	for e: Dictionary in payloads[S.INVESTOR_PROFILE_ELIGIBILITY]["items"]:
		floor_of[e["profileId"]] = e["minimumReputation"]
	var taken := {}
	for source: Array in [[S.INVESTORS, "namePtBr"], [S.INVESTORS, "nameEn"], [S.SPONSORS, "name"]]:
		for item: Dictionary in payloads[source[0]]["items"]:
			taken[item[source[1]].to_lower()] = true
			taken[item["id"].get_slice(":", 1)] = true
	var teams := {}
	var management := {}
	var investor := {}
	var by_investor := {}
	var pairs := {}
	for t: Dictionary in payloads[S.RIVAL_TEAMS]["items"]:
		var category: String = t["categoryId"]
		if taken.has(t["name"].to_lower()) or taken.has(t["id"].get_slice(":", 1)):
			return _err("rival_name_taken", S.RIVAL_TEAMS, t["id"], "name")
		if t["initialReputation"] != maxi(want["reputation"][category], floor_of.get(t["investorProfileId"], 0)):
			return _err("rival_reputation_mismatch", S.RIVAL_TEAMS, t["id"], "initialReputation")
		teams[category] = teams.get(category, 0) + 1
		_count(management.get_or_add(category, {}), t["managementProfileId"].get_slice(":", 1))
		_count(investor.get_or_add(category, {}), t["investorProfileId"].get_slice(":", 1))
		_count(by_investor, t["investorId"])
		_count(pairs.get_or_add(category, {}), t["investorId"])
	for pair: Array in [[teams, "teams", "categoryId"], [management, "management", "managementProfileId"], [investor, "investor", "investorProfileId"]]:
		if pair[0] != want[pair[1]]:
			return _err("rival_count_mismatch", S.RIVAL_TEAMS, "", pair[2])
	if by_investor.values().any(func(n: int) -> bool: return n > want["teams_per_investor"]):
		return _err("rival_investor_repeated", S.RIVAL_TEAMS, "", "investorId")
	for category: String in pairs:
		if teams[category] - pairs[category].size() > want["repeated_investors"].get(category, 0):
			return _err("rival_investor_repeated", S.RIVAL_TEAMS, "", "investorId")
	return Result.success(null)


## O capital de cada rival paga as instalações da abertura (DEV-025A §4.4), e os
## centros iniciais existem no nível mínimo da categoria.
static func _check_rival_openings(_rules: Dictionary, payloads: Dictionary) -> Result:
	var world: Dictionary = payloads[S.RIVAL_WORLD_RULES]["items"][0]
	var share := {}  # nível -> pontos-base acumulados do nível 1 até ele
	var levels: Array = payloads[S.FACILITY_LEVELS]["items"].duplicate()
	levels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["level"] < b["level"])
	for l: Dictionary in levels:
		share[l["level"]] = share.get(l["level"] - 1, 0) + l["incrementalBuildBp"]
	var level_of := {}
	for c: Dictionary in payloads[S.CATEGORIES]["items"]:
		level_of[c["id"]] = c["minimumCoreFacilityLevel"]
	var capital := {}
	for p: Dictionary in payloads[S.INVESTOR_PROFILES]["items"]:
		for ref: Dictionary in p["categoryReferences"]:
			capital[[p["id"], ref["categoryId"]]] = ref["capitalCents"]
	for t: Dictionary in payloads[S.RIVAL_TEAMS]["items"]:
		var level: int = level_of[t["categoryId"]]
		var cost := 0
		for f: Dictionary in payloads[S.FACILITIES]["items"]:
			if f["mandatoryCore"] or world["initialFacilityIds"].has(f["id"]) \
					or (f["id"] == S.TRAINING_CENTER and world["trainingCenterProfileIds"].has(t["managementProfileId"])):
				if level > f["maxLevel"]:
					return _err("rival_facility_above_max_level", S.RIVAL_WORLD_RULES, world["id"], "initialFacilityIds")
				cost += f["baseBuildCents"] * share[level] / S.BP_BASE
		if capital[[t["investorProfileId"], t["categoryId"]]] <= cost:
			return _err("rival_capital_below_opening", S.RIVAL_TEAMS, t["id"], "investorProfileId")
	return Result.success(null)


static func _count(totals: Dictionary, key: String) -> void:
	totals[key] = totals.get(key, 0) + 1


static func _err(reason: String, catalog_id: String, record_id: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {
		"reason": reason, "catalogId": catalog_id, "recordId": record_id, "field": field,
	})
