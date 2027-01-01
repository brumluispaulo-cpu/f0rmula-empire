extends RefCounted
## Validação referencial e semântica do conjunto (DEV-004 §6, DEV-012 §8),
## depois que cada um passou por CatalogSchema.decode_payload. Pura: sem IO.
##
## Entrada: Dictionary catalogId -> payload lógico normalizado.
## Verifica: presença exata dos catálogos conhecidos; IDs únicos em todo o conjunto;
## referências existentes e do tipo certo; uma única categoria de entrada;
## perfis de investidor com exatamente uma referência por categoria e meta
## dentro do número de equipes; uma oferta inicial por perfil; níveis contíguos
## 1..N cobrindo o maxLevel de toda instalação; mínimo por categoria dentro do
## maxLevel das instalações obrigatórias; padrão de carreira apontando para a
## categoria de entrada; e, dos catálogos do DEV-012, um registro por categoria,
## por nível ou por função, setor e país de cada patrocinador, biblioteca de nomes
## por país, referências e pesos do mundo das rivais (DEV-025A), faixas salariais no ponto médio, coeficientes inteiros do mercado e do treino, faixas contíguas e tabelas crescentes ou
## decrescentes. Os valores aprovados em si são verificados pelos
## testes golden, não aqui.
## Erros: Result INVALID_STATE com {"reason", "catalogId", "recordId", "field"}.

const Result := preload("res://core/contracts/result.gd")
const Money := preload("res://core/domain/values/money.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")

const S := CatalogSchema
const SALARY_BANDS := 5
const TRAINING_STEP := 1000
const MAX_LEARNING_FACTOR := 20000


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
			_check_facility_levels, _check_facilities, _check_career_defaults,
			_check_sponsor_slots, _check_per_category, _check_race_economy, _check_reputation, _check_eligibility,
			_check_facility_capacities, _check_staff, _check_driver_attributes, _check_salary_bands,
			_check_driver_development, _check_ranges, _check_promotion, _check_sponsors, _check_market_rules, _check_driver_market,
			_check_youth_market, _check_training,
			_check_person_names, _check_rival_teams, _check_rival_world, _check_rival_decisions]:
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


# --- DEV-012 §8 ---------------------------------------------------------------

## Registros de um tipo (prefixo do ID) dentro de um catálogo.
static func _kind(payloads: Dictionary, catalog_id: String, prefix: String) -> Array:
	return _items(payloads, catalog_id).filter(func(i: Dictionary) -> bool: return S.prefix_of(i["id"]) == prefix)


static func _check_sponsor_slots(payloads: Dictionary, _owner: Dictionary) -> Result:
	var principal := _items(payloads, S.SPONSOR_SLOTS).filter(func(i: Dictionary) -> bool: return i["kind"] == "principal")
	if principal.size() != 1:
		return _err("principal_slot_count", S.SPONSOR_SLOTS, "", "kind")
	return Result.success(null)


## Exatamente um registro por categoria, com referência válida.
static func _check_per_category(payloads: Dictionary, owner: Dictionary) -> Result:
	for catalog_id: String in [S.COMMERCIAL_REFERENCES, S.RACE_ECONOMY]:
		var r := _one_per_target(payloads, owner, catalog_id, _items(payloads, catalog_id), "categoryId", S.CATEGORIES, "category")
		if not r.is_ok:
			return r
	for c: Dictionary in _items(payloads, S.COMMERCIAL_REFERENCES):
		var split: Dictionary = c["paymentSplitBp"]
		if split["signature"] + split["perRace"] + split["final"] != S.BP_BASE:
			return _err("payment_split_total", S.COMMERCIAL_REFERENCES, c["id"], "paymentSplitBp")
	return Result.success(null)


## `items` referencia, pelo campo `field`, cada registro `prefix` de `target`
## exatamente uma vez.
static func _one_per_target(payloads: Dictionary, owner: Dictionary, catalog_id: String, items: Array, field: String,
		target: String, prefix: String) -> Result:
	var seen: Dictionary = {}
	for i: Dictionary in items:
		var r := _check_ref(owner, i[field], target, catalog_id, i["id"], field)
		if not r.is_ok:
			return r
		if seen.has(i[field]):
			return _err("duplicate_reference", catalog_id, i["id"], field)
		seen[i[field]] = true
	if seen.size() != _kind(payloads, target, prefix).size():
		return _err("references_incomplete", catalog_id, "", field)
	return Result.success(null)


static func _check_race_economy(payloads: Dictionary, _owner: Dictionary) -> Result:
	for e: Dictionary in _items(payloads, S.RACE_ECONOMY):
		if not _is_monotonic(e["racePrizeByPositionCents"], -1):
			return _err("prizes_not_decreasing", S.RACE_ECONOMY, e["id"], "racePrizeByPositionCents")
		if e["constructorsPrizeMaxCents"] <= e["constructorsPrizeMinCents"]:
			return _err("range_inverted", S.RACE_ECONOMY, e["id"], "constructorsPrizeMinCents")
	var settlement: Dictionary = _items(payloads, S.INVESTOR_SETTLEMENT)[0]
	if not _is_monotonic(settlement["penaltyByPositionsBelowBp"], 1):
		return _err("penalties_not_increasing", S.INVESTOR_SETTLEMENT, settlement["id"], "penaltyByPositionsBelowBp")
	return Result.success(null)


static func _check_reputation(payloads: Dictionary, _owner: Dictionary) -> Result:
	var rule: Dictionary = _kind(payloads, S.REPUTATION, "reputation_rule")[0]
	var next: int = rule["minimum"]
	for b: Dictionary in _by_order(_kind(payloads, S.REPUTATION, "reputation_band")):
		if b["minimum"] != next or b["maximum"] < b["minimum"]:
			return _err("bands_not_contiguous", S.REPUTATION, b["id"], "minimum")
		next = b["maximum"] + 1
	if next != rule["maximum"] + 1:
		return _err("bands_not_contiguous", S.REPUTATION, rule["id"], "maximum")
	return Result.success(null)


static func _check_eligibility(payloads: Dictionary, owner: Dictionary) -> Result:
	for e: Dictionary in _items(payloads, S.INVESTOR_PROFILE_ELIGIBILITY):
		var r := _check_ref(owner, e["profileId"], S.INVESTOR_PROFILES, S.INVESTOR_PROFILE_ELIGIBILITY, e["id"], "profileId")
		if not r.is_ok:
			return r
	return Result.success(null)


static func _check_facility_capacities(payloads: Dictionary, owner: Dictionary) -> Result:
	var capacities := _kind(payloads, S.FACILITY_CAPACITIES, "facility_capacity")
	var levels: Dictionary = {}
	for c: Dictionary in capacities:
		levels[c["level"]] = true
	for l: Dictionary in _items(payloads, S.FACILITY_LEVELS):
		if not levels.has(l["level"]):
			return _err("capacity_levels_mismatch", S.FACILITY_CAPACITIES, "facility_capacity:%d" % l["level"], "level")
	if capacities.size() != _items(payloads, S.FACILITY_LEVELS).size():
		return _err("capacity_levels_mismatch", S.FACILITY_CAPACITIES, "", "level")
	var limit: int = _items(payloads, S.ACADEMY)[0]["maxFundedYouths"]
	for c: Dictionary in capacities:
		if c["fundedYouths"] > limit:
			return _err("funded_youths_above_limit", S.FACILITY_CAPACITIES, c["id"], "fundedYouths")
	var staffing: Dictionary = _kind(payloads, S.FACILITY_CAPACITIES, "facility_staffing_policy")[0]
	if staffing["maxFundedYouths"] != limit:
		return _err("funded_youths_above_limit", S.FACILITY_CAPACITIES, staffing["id"], "maxFundedYouths")
	for id: String in staffing["headquartersSharedBy"] + [staffing["garageDepartmentId"]]:
		var r := _check_ref(owner, id, S.STAFF_FUNCTIONS, S.FACILITY_CAPACITIES, staffing["id"], "headquartersSharedBy")
		if not r.is_ok:
			return r
	return Result.success(null)


static func _check_staff(payloads: Dictionary, owner: Dictionary) -> Result:
	for f: Dictionary in _kind(payloads, S.STAFF_FUNCTIONS, "staff_function"):
		var r := _check_ref(owner, f["departmentId"], S.STAFF_FUNCTIONS, S.STAFF_FUNCTIONS, f["id"], "departmentId")
		if not r.is_ok:
			return r
	var salaries := _items(payloads, S.STAFF_SALARY_REFERENCES)
	for s: Dictionary in salaries:
		if not _is_monotonic([s["initialMonthlyCents"], s["intermediateMonthlyCents"], s["specialistMonthlyCents"]], 1):
			return _err("salaries_not_increasing", S.STAFF_SALARY_REFERENCES, s["id"], "initialMonthlyCents")
		for band: Array in [["band2MonthlyCents", "initialMonthlyCents", "intermediateMonthlyCents"],
				["band4MonthlyCents", "intermediateMonthlyCents", "specialistMonthlyCents"]]:
			if s[band[0]] != _midpoint(s[band[1]], s[band[2]]):
				return _err("band_not_midpoint", S.STAFF_SALARY_REFERENCES, s["id"], band[0])
	return _one_per_target(payloads, owner, S.STAFF_SALARY_REFERENCES, salaries, "functionId", S.STAFF_FUNCTIONS, "staff_function")


static func _check_driver_attributes(payloads: Dictionary, _owner: Dictionary) -> Result:
	var physical := 0
	for a: Dictionary in _items(payloads, S.DRIVER_ATTRIBUTES):
		if a["maximum"] <= a["minimum"]:
			return _err("range_inverted", S.DRIVER_ATTRIBUTES, a["id"], "maximum")
		physical += int(a["physicalDecline"])
	if physical != 2:
		return _err("physical_attribute_count", S.DRIVER_ATTRIBUTES, "", "physicalDecline")
	return Result.success(null)


static func _check_salary_bands(payloads: Dictionary, _owner: Dictionary) -> Result:
	var bands := _by_order(_kind(payloads, S.DRIVER_SALARY_BANDS, "driver_salary_band"))
	if not _is_monotonic(bands.map(func(b: Dictionary) -> int: return b["titularMonthlyCents"]), 1):
		return _err("salaries_not_increasing", S.DRIVER_SALARY_BANDS, "", "titularMonthlyCents")
	return Result.success(null)


## Faixas de idade contíguas a partir da idade mínima da academia; só a última
## (e sempre ela) é aberta, sem `maxAge`.
static func _check_driver_development(payloads: Dictionary, _owner: Dictionary) -> Result:
	var next: int = _items(payloads, S.ACADEMY)[0]["minAge"]
	var limits := _by_order(_kind(payloads, S.DRIVER_DEVELOPMENT, "driver_growth_limit"))
	for i in limits.size():
		var l: Dictionary = limits[i]
		if l["minAge"] != next or l.has("maxAge") == (i == limits.size() - 1) or l.get("maxAge", next) < next:
			return _err("bands_not_contiguous", S.DRIVER_DEVELOPMENT, l["id"], "minAge")
		next = l.get("maxAge", next) + 1
	return Result.success(null) if not limits.is_empty() else _err("bands_not_contiguous", S.DRIVER_DEVELOPMENT, "", "minAge")


## Pares mínimo/máximo em registros únicos.
static func _check_ranges(payloads: Dictionary, _owner: Dictionary) -> Result:
	for c: Array in [[S.CONTRACT_RULES, "contract_rules", "minSeasons", "maxSeasons"], [S.ACADEMY, "academy", "minAge", "maxAge"],
			[S.DRIVER_DEVELOPMENT, "driver_development_policy", "declineMinPoints", "declineMaxPoints"],
			[S.REPUTATION, "reputation_rule", "minimum", "maximum"]]:
		var item: Dictionary = _kind(payloads, c[0], c[1])[0]
		if item[c[3]] <= item[c[2]]:
			return _err("range_inverted", c[0], item["id"], c[3])
	return Result.success(null)


## Uma reserva para cada categoria de destino (todas menos a de entrada).
static func _check_promotion(payloads: Dictionary, owner: Dictionary) -> Result:
	var rules: Dictionary = _items(payloads, S.PROMOTION_RULES)[0]
	var pending: Dictionary = {}
	for c: Dictionary in _items(payloads, S.CATEGORIES):
		if not c["entryCategory"]:
			pending[c["id"]] = true
	for reserve: Dictionary in rules["reserves"]:
		var r := _check_ref(owner, reserve["categoryId"], S.CATEGORIES, S.PROMOTION_RULES, rules["id"], "reserves")
		if not r.is_ok:
			return r
		if not pending.erase(reserve["categoryId"]):
			return _err("duplicate_reference", S.PROMOTION_RULES, rules["id"], "reserves")
	if not pending.is_empty():
		return _err("references_incomplete", S.PROMOTION_RULES, rules["id"], "reserves")
	return Result.success(null)


static func _check_sponsors(payloads: Dictionary, owner: Dictionary) -> Result:
	for s: Dictionary in _items(payloads, S.SPONSORS):
		for pair: Array in [["sectorId", S.SPONSOR_SECTORS], ["countryId", S.COUNTRIES]]:
			var r := _check_ref(owner, s[pair[0]], pair[1], S.SPONSORS, s["id"], pair[0])
			if not r.is_ok:
				return r
	return Result.success(null)


## As contas do escore são inteiras (O-02): divisão com resto é recusada. Quem
## as faz é core/domain/market/offer_scoring.gd.
static func _check_market_rules(payloads: Dictionary, _owner: Dictionary) -> Result:
	var rules: Dictionary = _kind(payloads, S.MARKET_RULES, "market_rules")[0]
	if rules["salaryWeightBp"] + rules["reputationWeightBp"] + rules["durationWeightBp"] != S.BP_BASE:
		return _err("weights_total", S.MARKET_RULES, rules["id"], "salaryWeightBp")
	var top_reputation: int = _kind(payloads, S.REPUTATION, "reputation_rule")[0]["maximum"] * 10
	for pair: Array in [["salaryWeightBp", rules["offerRatioLimitBp"]], ["reputationWeightBp", top_reputation],
			["durationWeightBp", _items(payloads, S.CONTRACT_RULES)[0]["maxSeasons"]]]:
		if rules[pair[0]] * 10 % int(pair[1]) != 0:
			return _err("score_not_exact", S.MARKET_RULES, rules["id"], pair[0])
	for pair: Array in [["factorMinBp", "factorMaxBp"], ["minAge", "maxAge"]]:
		if rules[pair[1]] <= rules[pair[0]]:
			return _err("range_inverted", S.MARKET_RULES, rules["id"], pair[1])
	if rules["freePerFunction"] != rules["freePerBand"] * SALARY_BANDS:
		return _err("free_per_function_mismatch", S.MARKET_RULES, rules["id"], "freePerFunction")
	return Result.success(null)


## Um intervalo de atributo por faixa salarial, na ordem dela, e idade acima da
## mínima das categorias principais (DEV-021+022 J1 e J2).
static func _check_driver_market(payloads: Dictionary, _owner: Dictionary) -> Result:
	var rules: Dictionary = _kind(payloads, S.MARKET_RULES, "driver_market_rules")[0]
	var ranges: Array = rules["attributeRanges"]
	var bands := _by_order(_kind(payloads, S.DRIVER_SALARY_BANDS, "driver_salary_band"))
	if ranges.map(func(r: Dictionary) -> String: return r["bandId"]) != bands.map(func(b: Dictionary) -> String: return b["id"]):
		return _err("references_incomplete", S.MARKET_RULES, rules["id"], "attributeRanges")
	for r: Dictionary in ranges:
		if r["maxValue"] <= r["minValue"]:
			return _err("range_inverted", S.MARKET_RULES, rules["id"], "attributeRanges")
	if rules["freeDrivers"] != rules["freePerBand"] * ranges.size():
		return _err("free_drivers_mismatch", S.MARKET_RULES, rules["id"], "freeDrivers")
	if rules["maxAge"] < _kind(payloads, S.DRIVER_DEVELOPMENT, "driver_development_policy")[0]["minimumAgeMainCategories"]:
		return _err("range_inverted", S.MARKET_RULES, rules["id"], "maxAge")
	return Result.success(null)


## Os jovens nascem dentro das idades da academia, e as faixas não se invertem.
static func _check_youth_market(payloads: Dictionary, _owner: Dictionary) -> Result:
	var rules: Dictionary = _kind(payloads, S.MARKET_RULES, "youth_market_rules")[0]
	var academy: Dictionary = _items(payloads, S.ACADEMY)[0]
	for pair: Array in [["minAge", "maxAge"], ["minValue", "maxValue"], ["minPotentialGain", "maxPotentialGain"]]:
		if rules[pair[1]] <= rules[pair[0]]:
			return _err("range_inverted", S.MARKET_RULES, rules["id"], pair[1])
	if rules["minAge"] < academy["minAge"] or rules["maxAge"] > academy["maxAge"]:
		return _err("youth_age_outside_academy", S.MARKET_RULES, rules["id"], "minAge")
	if academy["financingEndsAtAge"] != academy["maxAge"] + 1:
		return _err("youth_age_outside_academy", S.ACADEMY, academy["id"], "financingEndsAtAge")
	return Result.success(null)


## Parâmetros do treino (DEV-023+024 §4.4): a conta só é exata no mês cheio se a
## proximidade do potencial anda em múltiplos de 1.000 (R1), e só cabe em int64
## com pesos e fator de aprendizado limitados. A chance de aposentadoria não cai.
static func _check_training(payloads: Dictionary, _owner: Dictionary) -> Result:
	var p: Dictionary = _kind(payloads, S.DRIVER_DEVELOPMENT, "driver_development_policy")[0]
	var distance: int = p["nearPotentialFullDistance"]
	var problem := ""
	if S.BP_BASE % distance != 0 or (S.BP_BASE / distance) % TRAINING_STEP != 0:
		problem = "nearPotentialFullDistance"
	elif p["nearPotentialFloorBp"] % TRAINING_STEP != 0 or p["nearPotentialFloorBp"] > S.BP_BASE:
		problem = "nearPotentialFloorBp"
	elif p["trainingWeightPriorityBp"] > S.BP_BASE or p["trainingWeightOtherBp"] > p["trainingWeightPriorityBp"]:
		problem = "trainingWeightPriorityBp"
	elif p["learningFactorBaseBp"] + 100 * p["learningFactorSlopeBp"] > MAX_LEARNING_FACTOR:
		problem = "learningFactorSlopeBp"
	elif p["retirementCurve"]["startBp"] > p["retirementCurve"]["maxBp"] or p["retirementCurve"]["maxBp"] > S.BP_BASE:
		problem = "retirementCurve"
	return Result.success(null) if problem.is_empty() else _err("training_not_exact", S.DRIVER_DEVELOPMENT, p["id"], problem)


static func _check_person_names(payloads: Dictionary, owner: Dictionary) -> Result:
	return _one_per_target(payloads, owner, S.PERSON_NAMES, _items(payloads, S.PERSON_NAMES), "countryId", S.COUNTRIES, "country")


static func _check_rival_teams(payloads: Dictionary, owner: Dictionary) -> Result:
	for t: Dictionary in _items(payloads, S.RIVAL_TEAMS):
		for pair: Array in [["categoryId", S.CATEGORIES], ["countryId", S.COUNTRIES], ["managementProfileId", S.MANAGEMENT_PROFILES],
				["investorId", S.INVESTORS], ["investorProfileId", S.INVESTOR_PROFILES], ["symbolId", S.IDENTITY_SYMBOLS],
				["liveryId", S.LIVERY_TEMPLATES]]:
			var r := _check_ref(owner, t[pair[0]], pair[1], S.RIVAL_TEAMS, t["id"], pair[0])
			if not r.is_ok:
				return r
	return Result.success(null)


## Uma ocupação por perfil de administração e um quadro de faixas por categoria,
## cada um somando 100% e com todas as faixas, na ordem delas (DEV-025A §4.1).
static func _check_rival_world(payloads: Dictionary, owner: Dictionary) -> Result:
	var rules: Dictionary = _items(payloads, S.RIVAL_WORLD_RULES)[0]
	var facilities: Array = rules["initialFacilityIds"].map(func(id: String) -> Array: return [id, S.FACILITIES, "initialFacilityIds"])
	for ref: Array in facilities + rules["trainingCenterProfileIds"].map(
			func(id: String) -> Array: return [id, S.MANAGEMENT_PROFILES, "trainingCenterProfileIds"]):
		var r := _check_ref(owner, ref[0], ref[1], S.RIVAL_WORLD_RULES, rules["id"], ref[2])
		if not r.is_ok:
			return r
	for pair: Array in [["occupancyByProfile", "managementProfileId", S.MANAGEMENT_PROFILES, "management_profile"],
			["bandWeights", "categoryId", S.CATEGORIES, "category"]]:
		var rows: Array = rules[pair[0]].map(func(row: Dictionary) -> Dictionary: return {"id": rules["id"], pair[1]: row[pair[1]]})
		var r := _one_per_target(payloads, owner, S.RIVAL_WORLD_RULES, rows, pair[1], pair[2], pair[3])
		if not r.is_ok:
			return r
	var bands := _by_order(_kind(payloads, S.DRIVER_SALARY_BANDS, "driver_salary_band")).map(func(b: Dictionary) -> String: return b["id"])
	for row: Dictionary in rules["bandWeights"]:
		if row["titularBp"].map(func(w: Dictionary) -> String: return w["bandId"]) != bands:
			return _err("references_incomplete", S.RIVAL_WORLD_RULES, rules["id"], "titularBp")
		for weights: Array in [row["staffBp"], row["titularBp"].map(func(w: Dictionary) -> int: return w["weightBp"])]:
			if weights.reduce(func(sum: int, w: int) -> int: return sum + w, 0) != S.BP_BASE:
				return _err("weights_total", S.RIVAL_WORLD_RULES, rules["id"], "bandWeights")
	return Result.success(null)


## Uma linha por perfil, na ordem dele, com o peso de cada instalação, na dela (DEV-025B §4.1).
static func _check_rival_decisions(payloads: Dictionary, owner: Dictionary) -> Result:
	var rules: Dictionary = _items(payloads, S.RIVAL_DECISION_RULES)[0]
	if rules["factorMinBp"] > rules["factorMaxBp"]:
		return _err("range_invalid", S.RIVAL_DECISION_RULES, rules["id"], "factorMinBp")
	var rows: Array = rules["profiles"].map(func(p: Dictionary) -> Dictionary:
		return {"id": rules["id"], "managementProfileId": p["managementProfileId"]})
	var r := _one_per_target(payloads, owner, S.RIVAL_DECISION_RULES, rows, "managementProfileId", S.MANAGEMENT_PROFILES, "management_profile")
	if not r.is_ok:
		return r
	var facilities := _by_order(_items(payloads, S.FACILITIES)).map(func(f: Dictionary) -> String: return f["id"])
	for p: Dictionary in rules["profiles"]:
		if p["workWeights"].map(func(w: Dictionary) -> String: return w["facilityId"]) != facilities:
			return _err("references_incomplete", S.RIVAL_DECISION_RULES, rules["id"], "workWeights")
	return Result.success(null)


## Ponto médio das faixas 2 e 4 (H2). Os valores do catálogo cabem na soma.
static func _midpoint(low: int, high: int) -> int:
	return low + Money.apply_ratio(high - low, 1, 2, Money.ROUND_HALF_AWAY_FROM_ZERO).value


static func _by_order(items: Array) -> Array:
	var out := items.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	return out


## Estritamente crescente (direction 1) ou decrescente (-1).
static func _is_monotonic(values: Array, direction: int) -> bool:
	for i in range(1, values.size()):
		if (values[i] > values[i - 1]) != (direction > 0) or values[i] == values[i - 1]:
			return false
	return true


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
