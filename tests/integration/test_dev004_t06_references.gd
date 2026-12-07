extends RefCounted
## DEV-004 T06 — integridade referencial e semântica do conjunto: um defeito em
## qualquer catálogo reprova os nove (nenhum leitor parcial).

const Result := preload("res://core/contracts/result.gd")
const Cases := preload("res://tests/fixtures/catalogs/catalog_cases.gd")


func _reject(t, file: String, old: String, new_text: String, reason: String, message: String, diag_file: String = "") -> void:
	Cases.expect_reject(t, Cases.mutated(t, file, old, new_text), Result.INVALID_STATE, reason, message, diag_file if diag_file != "" else file)


func test_duplicate_ids(t) -> void:
	_reject(t, "countries.json", '"id": "country:ar"', '"id": "country:br"', "id_iso_mismatch", "ID de país repetido com ISO diferente")
	_reject(t, "investors.json", '"id": "investor:velmora"', '"id": "investor:arvenor"', "duplicate_id", "ID duplicado no catálogo")
	_reject(t, "investors.json", '"order": 2,', '"order": 1,', "duplicate_value", "order duplicado")
	_reject(t, "countries.json", '"isoAlpha2": "AR"', '"isoAlpha2": "BR"', "id_iso_mismatch", "código ISO repetido")
	_reject(t, "categories.json", '"tier": 2,', '"tier": 1,', "duplicate_value", "tier duplicado")
	_reject(t, "identity_symbols.json", '"geometryKey": "wing"', '"geometryKey": "bolt"', "duplicate_value", "geometryKey duplicado")
	var dup_country := Cases.mutated(t, "countries.json", '"id": "country:ar",\n        "order": 2,\n        "namePtBr": "Argentina",\n        "nameEn": "Argentina",\n        "isoAlpha2": "AR"',
			'"id": "country:br",\n        "order": 2,\n        "namePtBr": "Argentina",\n        "nameEn": "Argentina",\n        "isoAlpha2": "BR"')
	Cases.expect_reject(t, dup_country, Result.INVALID_STATE, "duplicate_id", "país duplicado", "countries.json")


func test_duplicate_id_across_catalogs(t) -> void:
	# O validador de conjunto rejeita IDs repetidos entre catálogos. Os prefixos
	# por catálogo já impedem isso nos arquivos; o teste usa o validador direto.
	const Schema := preload("res://core/domain/catalogs/catalog_schema.gd")
	const SetValidator := preload("res://core/domain/catalogs/catalog_set_validator.gd")
	var reader = Cases.open(Cases.real_source()).value
	var payloads: Dictionary = {}
	for id in Schema.CATALOG_IDS:
		payloads[id] = reader.read_catalog(id).value["payload"]
	t.ok(SetValidator.validate(payloads), "conjunto real válido no validador")
	payloads[Schema.COUNTRIES]["items"][0]["id"] = "category:f3000"
	var r := SetValidator.validate(payloads)
	t.fails(r, Result.INVALID_STATE, "ID repetido entre catálogos")
	t.eq(r.context.get("reason"), "duplicate_id_in_set", "motivo duplicate_id_in_set")
	var missing := payloads.duplicate()
	missing.erase(Schema.LIVERY_TEMPLATES)
	t.eq(SetValidator.validate(missing).context.get("reason"), "missing_catalog", "catálogo ausente no conjunto")


func test_references(t) -> void:
	_reject(t, "investors.json", '"initialOfferProfileId": "investor_profile:elite"', '"initialOfferProfileId": "investor_profile:legend"',
			"reference_not_found", "perfil inexistente")
	_reject(t, "investor_profiles.json", '"categoryId": "category:f1000",\n            "capitalCents": "8000000000"', '"categoryId": "category:f500",\n            "capitalCents": "8000000000"',
			"reference_not_found", "categoria inexistente no perfil")
	_reject(t, "career_defaults.json", '"entryCategoryId": "category:f3000"', '"entryCategoryId": "category:f9000"',
			"reference_not_found", "categoria de entrada inexistente")
	_reject(t, "investors.json", '"initialOfferProfileId": "investor_profile:elite"', '"initialOfferProfileId": "country:br"',
			"invalid_reference", "referência para tipo errado (prefixo)")
	_reject(t, "career_defaults.json", '"entryCategoryId": "category:f3000"', '"entryCategoryId": "investor:arvenor"',
			"invalid_reference", "categoria de entrada com tipo errado")


func test_investor_offers(t) -> void:
	_reject(t, "investors.json", '"initialOfferProfileId": "investor_profile:moderate"', '"initialOfferProfileId": "investor_profile:conservative"',
			"profile_offered_twice", "perfil repetido nas ofertas iniciais")
	_reject(t, "investors.json", '"initialOfferProfileId": "investor_profile:elite"', '"initialOfferProfileId": null',
			"profile_without_initial_offer", "perfil sem oferta inicial", "investor_profiles.json")
	var eleventh := Cases.mutated(t, "investors.json", '"namePtBr": "Lorvatek Holdings",\n        "nameEn": "Lorvatek Holdings",\n        "initialOfferProfileId": null',
			'"namePtBr": "Lorvatek Holdings",\n        "nameEn": "Lorvatek Holdings",\n        "initialOfferProfileId": "investor_profile:elite"')
	Cases.expect_reject(t, eleventh, Result.INVALID_STATE, "profile_offered_twice", "investor sem perfil não pode virar sexta oferta", "investors.json")


func test_profiles_categories_and_targets(t) -> void:
	_reject(t, "investor_profiles.json", '"targetConstructorsPosition": 12', '"targetConstructorsPosition": 17',
			"target_beyond_grid", "meta além do grid de 16")
	_reject(t, "investor_profiles.json", '"targetConstructorsPosition": 12', '"targetConstructorsPosition": 0',
			"out_of_range", "meta zero")
	_reject(t, "investor_profiles.json", '"categoryId": "category:f2000",\n            "capitalCents": "3000000000"', '"categoryId": "category:f3000",\n            "capitalCents": "3000000000"',
			"duplicate_category_reference", "categoria repetida no perfil")
	var short := Cases.mutated(t, "investor_profiles.json",
			',\n          {\n            "categoryId": "category:f1000",\n            "capitalCents": "8000000000",\n            "targetConstructorsPosition": 9\n          }', "")
	Cases.expect_reject(t, short, Result.INVALID_STATE, "category_references_incomplete", "perfil sem uma categoria", "investor_profiles.json")


func test_categories_levels_and_defaults(t) -> void:
	_reject(t, "categories.json", '"annualCostCapCents": "7500000000",\n        "entryCategory": false', '"annualCostCapCents": "7500000000",\n        "entryCategory": true',
			"entry_category_count", "duas categorias de entrada")
	_reject(t, "categories.json", '"entryCategory": true', '"entryCategory": false', "entry_category_count", "nenhuma categoria de entrada")
	_reject(t, "categories.json", '"minimumCoreFacilityLevel": 3', '"minimumCoreFacilityLevel": 6', "core_minimum_above_max_level",
			"mínimo da F1000 acima do máximo do almoxarifado (5)", "facilities.json")
	_reject(t, "facility_levels.json", '"id": "facility_level:10",\n        "level": 10', '"id": "facility_level:11",\n        "level": 11',
			"levels_not_contiguous", "níveis não contíguos")
	_reject(t, "facilities.json", '"maxLevel": 5', '"maxLevel": 11', "max_level_without_level_data", "maxLevel sem dados de nível")
	_reject(t, "facility_levels.json", '"level": 4,', '"level": 3,', "id_level_mismatch", "nível repetido/incoerente")
	var cores := Cases.real_source()
	cores.set_text("facilities.json", cores.text("facilities.json").replace('"mandatoryCore": true', '"mandatoryCore": false'))
	Cases.expect_reject(t, cores, Result.INVALID_STATE, "no_mandatory_core_facility", "nenhuma instalação obrigatória", "facilities.json")
	var not_entry := Cases.real_source()
	t.is_true(not_entry.replace_once("career_defaults.json", '"entryCategoryId": "category:f3000"', '"entryCategoryId": "category:f1000"'), "fixture")
	Cases.expect_reject(t, not_entry, Result.INVALID_STATE, "default_not_entry_category", "padrão aponta para categoria que não é de entrada", "career_defaults.json")
	var feb30 := Cases.real_source()
	feb30.set_text("career_defaults.json", feb30.text("career_defaults.json").replace('"startMonth": 1', '"startMonth": 2').replace('"startDay": 1', '"startDay": 30'))
	Cases.expect_reject(t, feb30, Result.INVALID_STATE, "invalid_day_of_month", "30 de fevereiro", "career_defaults.json")


func test_ten_extra_investors_not_selectable(t) -> void:
	var reader = Cases.open(Cases.real_source()).value
	var items: Array = reader.read_catalog("catalog:investors").value["payload"]["items"]
	var offers := items.filter(func(i): return i["initialOfferProfileId"] != null)
	var others := items.filter(func(i): return i["initialOfferProfileId"] == null)
	t.eq(offers.size(), 5, "cinco opções iniciais")
	t.eq(others.size(), 10, "dez identidades sem oferta inicial (null explícito)")
	for i: Dictionary in others:
		t.is_true(i.has("initialOfferProfileId"), "%s: campo presente com null" % i["id"])
