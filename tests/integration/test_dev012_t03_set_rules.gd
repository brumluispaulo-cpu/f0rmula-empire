extends RefCounted
## DEV-012 T03 e T07 — regras de conjunto da §8, cada uma com o conjunto real
## como caso positivo e uma mutação coerente com o esquema como negativo, pelo
## leitor real; conjunto incompleto, versão e manifesto; índice da carreira.

const Result := preload("res://core/contracts/result.gd")
const Parser := preload("res://persistence/catalogs/strict_json_parser.gd")
const Cases := preload("res://tests/fixtures/catalogs/catalog_cases.gd")
const Rules := preload("res://core/domain/catalogs/catalog_content_rules.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const Manifest := preload("res://persistence/catalogs/catalog_manifest.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Loader := preload("res://core/application/career/career_catalog_loader.gd")


func _reject(t, file: String, edit: Callable, reason: String, label: String) -> void:
	var s = Cases.real_source()
	var doc: Dictionary = Parser.parse(s.files[file]).value
	edit.call(doc["payload"]["items"])
	s.set_text(file, JSON.stringify(doc, "  ", false))
	Cases.expect_reject(t, s, Result.INVALID_STATE, reason, label, file)


static func _by_id(items: Array, id: String) -> Dictionary:
	for i: Dictionary in items:
		if i["id"] == id:
			return i
	return {}


func test_set_rules(t) -> void:
	t.ok(Cases.open(Cases.real_source()), "controle positivo: conjunto real")
	var set_field := func(id: String, field: String, value: Variant) -> Callable:
		return func(items: Array) -> void: _by_id(items, id)[field] = value
	var cases := [
		["sponsor_slots.json", set_field.call("sponsor_slot:helmets", "kind", "principal"), "principal_slot_count", "dois principais"],
		["commercial_references.json", set_field.call("commercial_reference:f2000", "categoryId", "category:f500"), "reference_not_found", "categoria inexistente"],
		["commercial_references.json", func(items: Array) -> void: items.pop_back(), "references_incomplete", "categoria sem referência comercial"],
		["commercial_references.json", func(items: Array) -> void: items[0]["paymentSplitBp"]["final"] = 1501, "payment_split_total", "divisão diferente de 100%"],
		["race_economy.json", func(items: Array) -> void: items.remove_at(1), "references_incomplete", "categoria sem economia de corrida"],
		["race_economy.json", func(items: Array) -> void: items[0]["racePrizeByPositionCents"][4] = "8000000", "prizes_not_decreasing", "prêmio igual ao anterior"],
		["race_economy.json", set_field.call("race_economy:f1000", "constructorsPrizeMinCents", "3200000000"), "range_inverted", "prêmio mínimo igual ao máximo"],
		["investor_settlement.json", func(items: Array) -> void: items[0]["penaltyByPositionsBelowBp"][5] = 4000, "penalties_not_increasing", "multa que não cresce"],
		["reputation.json", set_field.call("reputation_band:emerging", "minimum", 21), "bands_not_contiguous", "buraco entre faixas"],
		["reputation.json", set_field.call("reputation_band:emerging", "minimum", 19), "bands_not_contiguous", "faixas sobrepostas"],
		["reputation.json", set_field.call("reputation_band:world_reference", "maximum", 99), "bands_not_contiguous", "faixas sem cobrir 100"],
		["investor_profile_eligibility.json", set_field.call("investor_profile_eligibility:elite", "profileId", "investor_profile:lenda"), "reference_not_found", "perfil inexistente"],
		["facility_capacities.json", func(items: Array) -> void: items.pop_back(), "capacity_levels_mismatch", "nível sem capacidade"],
		["facility_capacities.json", set_field.call("facility_capacity:10", "fundedYouths", 5), "funded_youths_above_limit", "jovens acima da academia"],
		["facility_capacities.json", set_field.call("facility_staffing_policy:standard", "maxFundedYouths", 5), "funded_youths_above_limit", "política diferente da academia"],
		["facility_capacities.json", set_field.call("facility_staffing_policy:standard", "garageDepartmentId", "department:pit"), "reference_not_found", "departamento inexistente"],
		["staff_functions.json", set_field.call("staff_function:mechanic", "departmentId", "department:pit"), "reference_not_found", "departamento da função inexistente"],
		["staff_salary_references.json", func(items: Array) -> void: items.pop_back(), "references_incomplete", "função sem salário"],
		["staff_salary_references.json", set_field.call("staff_salary_reference:engineer", "intermediateMonthlyCents", "400000"), "salaries_not_increasing", "salário que não cresce"],
		["driver_attributes.json", set_field.call("driver_attribute:speed", "physicalDecline", true), "physical_attribute_count", "três atributos físicos"],
		["driver_attributes.json", set_field.call("driver_attribute:speed", "minimum", 100), "range_inverted", "atributo sem faixa"],
		["driver_salary_bands.json", set_field.call("driver_salary_band:prospect", "titularMonthlyCents", "1000000"), "salaries_not_increasing", "faixa que não cresce"],
		["driver_development.json", set_field.call("driver_growth_limit:from_21", "minAge", 22), "bands_not_contiguous", "idade descoberta"],
		["driver_development.json", set_field.call("driver_growth_limit:from_36", "maxAge", 40), "bands_not_contiguous", "última faixa fechada"],
		["driver_development.json", func(items: Array) -> void: _by_id(items, "driver_growth_limit:from_21").erase("maxAge"), "bands_not_contiguous", "faixa do meio aberta"],
		["driver_development.json", set_field.call("driver_development_policy:standard", "declineMinPoints", 3), "range_inverted", "declínio sem faixa"],
		["contract_rules.json", set_field.call("contract_rules:standard", "minSeasons", 5), "range_inverted", "duração sem faixa"],
		["promotion_rules.json", func(items: Array) -> void: items[0]["reserves"].pop_back(), "references_incomplete", "destino sem reserva"],
		["promotion_rules.json", func(items: Array) -> void: items[0]["reserves"][0]["categoryId"] = "category:f3000", "duplicate_reference", "reserva para a categoria de entrada"],
	]
	for c: Array in cases:
		_reject(t, c[0], c[1], c[2], c[3])


func test_content_counts_of_new_catalogs(t) -> void:
	for c: Array in [["cost_cap_scope.json", "cost_cap_class:marketing"], ["reputation.json", "reputation_event:promotion"],
			["investor_profile_eligibility.json", "investor_profile_eligibility:elite"]]:
		_reject(t, c[0], func(items: Array) -> void: items.erase(_by_id(items, c[1])), "content_count_mismatch", "%s removido" % c[1])


func test_incomplete_or_unknown_set(t) -> void:
	for id: String in S.CATALOG_IDS:
		var s = Cases.real_source()
		s.remove(Manifest.CATALOG_FILES[id])
		Cases.expect_reject(t, s, Result.INVALID_STATE, "file_missing", "%s ausente" % id, Manifest.CATALOG_FILES[id])
	var extra = Cases.mutated(t, "manifest.json", '"catalogId": "catalog:credit"', '"catalogId": "catalog:tyres"')
	Cases.expect_reject(t, extra, Result.INVALID_STATE, "unknown_catalog", "catálogo não aprovado no manifesto", "manifest.json")
	Cases.expect_reject(t, Cases.mutated(t, "facility_levels.json", '"schemaVersion": 2', '"schemaVersion": 1'),
			Result.NOT_IMPLEMENTED, "unknown_schema_version", "facility_levels na versão antiga", "facility_levels.json")
	# O conjunto v1 inteiro não é publicado pelo leitor de produção.
	var old = Cases.MemorySource.new()
	for f: String in DirAccess.get_files_at("res://data/catalogs/v1"):
		old.files[f] = FileAccess.get_file_as_bytes("res://data/catalogs/v1/" + f)
	t.eq(old.files.size(), 10, "os dez arquivos da v1")
	t.fails(Cases.open(old), Result.INVALID_STATE, "conjunto v1 recusado")


func test_version_lists(t) -> void:
	t.eq(Rules.supported_versions(), ["2.8.0"] as Array[String], "um conjunto publicado")
	t.eq(Rules.compatible_from("2.8.0"), ["1.0.0", "2.0.0", "2.1.0", "2.2.0", "2.3.0", "2.4.0", "2.5.0", "2.6.0", "2.7.0"], "compatibleFrom")
	t.eq(Rules.recognized_origins("2.8.0"), ["1.0.0", "2.0.0", "2.1.0", "2.2.0", "2.3.0", "2.4.0", "2.5.0", "2.6.0", "2.7.0", "2.8.0"], "origens reconhecidas")
	Rules.compatible_from("2.8.0").append("9.9.9")
	t.eq(Rules.compatible_from("2.8.0"), ["1.0.0", "2.0.0", "2.1.0", "2.2.0", "2.3.0", "2.4.0", "2.5.0", "2.6.0", "2.7.0"], "a lista devolvida é cópia")
	t.eq([Rules.compatible_from("9.9.9"), Rules.recognized_origins("9.9.9")], [[], []], "versão sem regra: listas vazias")


## Dinheiro em lista numa porta injetada defeituosa.
func test_career_index_rejects_bad_money_list(t) -> void:
	t.ok(Loader.load_index(F.reader()), "controle")
	for bad: Variant in ["15000000", 1.0, null]:
		var w = F.wrapped()
		w.edits["catalog:race_economy"] = func(p: Dictionary) -> void: p["items"][0]["racePrizeByPositionCents"][0] = bad
		t.eq(Loader.load_index(w).context.get("reason"), "catalog_money_not_int", "prêmio %s" % str(bad))
