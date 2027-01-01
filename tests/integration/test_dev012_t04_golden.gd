extends RefCounted
## DEV-012 T04, T05 e T06 — golden: cada registro novo, inteiro, contra as
## tabelas do GDD 1.4.0 e das decisões; derivados não gravados; paridade v1×v2
## dos nove migrados; existência das fontes; ausência dos itens da §6.

const Reader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const Parser := preload("res://persistence/catalogs/strict_json_parser.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const InvestorAccess := preload("res://core/domain/career/investor_access.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Loader := preload("res://core/application/career/career_catalog_loader.gd")

const USD := 100
const ACTIVE := {"status": "active", "blockedBy": []}
const DORMANT_GP := {"status": "dormant", "blockedBy": ["GP-06", "0.4.0"]}
const CATEGORIES := ["f3000", "f2000", "f1000"]

var _reader


func _items(t, catalog_id: String, prefix: String = "") -> Array:
	if _reader == null:
		var r = Reader.open_default()
		t.ok(r, "conjunto real abre")
		_reader = r.value
	var items: Array = _reader.read_catalog(catalog_id).value["payload"]["items"]
	return items if prefix == "" else items.filter(func(i: Dictionary) -> bool: return S.prefix_of(i["id"]) == prefix)


## Compara o registro inteiro, menos `sources` (conferidas à parte).
func _same(t, got: Dictionary, expected: Dictionary) -> void:
	var g := got.duplicate(true)
	t.is_true(not (g.get("sources", []) as Array).is_empty(), "%s com fonte" % got["id"])
	g.erase("sources")
	t.eq(_sorted(g), _sorted(expected), str(got["id"]))


static func _sorted(d: Dictionary) -> Array:
	var keys := d.keys()
	keys.sort()
	return keys.map(func(k: String) -> Array: return [k, _sorted(d[k]) if typeof(d[k]) == TYPE_DICTIONARY else d[k]])


static func _merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate(true)
	out.merge(b.duplicate(true))
	return out


func test_sponsorship_and_broadcast(t) -> void:
	var names := ["Principal", "Asa dianteira", "Asa traseira", "Sidepods", "Cobertura do motor", "Uniformes", "Capacetes"]
	var slots := _items(t, S.SPONSOR_SLOTS)
	t.eq(slots.map(func(s: Dictionary) -> Array: return [s["order"], s["namePtBr"], s["kind"]]),
			range(7).map(func(i: int) -> Array: return [i + 1, names[i], "principal" if i == 0 else "secondary"]), "sete espaços (029A.08)")
	var expected := [[3000000, 600000, 2000000, 4500, 4000, 1500, 6600000, 8600000],
			[9000000, 1800000, 6000000, 3500, 5000, 1500, 19800000, 25800000],
			[25000000, 5000000, 16000000, 2500, 6000, 1500, 55000000, 71000000]]
	var items := _items(t, S.COMMERCIAL_REFERENCES)
	for i in 3:
		var e: Array = expected[i]
		var c: Dictionary = items[i]
		_same(t, c, _merge(ACTIVE, {"id": "commercial_reference:" + CATEGORIES[i], "categoryId": "category:" + CATEGORIES[i],
				"principalAnnualCents": e[0] * USD, "secondaryAnnualCents": e[1] * USD, "broadcastAnnualCents": e[2] * USD,
				"broadcastTiming": "season_start",
				"paymentSplitBp": _merge(ACTIVE, {"signature": e[3], "perRace": e[4], "final": e[5],
						"finalStatus": "dormant", "finalBlockedBy": ["GP-06"]})}))  # DEV-015: só a parte final segue dormente
		var spaces: int = c["principalAnnualCents"] + 6 * int(c["secondaryAnnualCents"])
		t.eq([spaces, spaces + int(c["broadcastAnnualCents"])], [e[6] * USD, e[7] * USD], "derivados: sete espaços e total com transmissão")


func test_race_economy_and_settlement(t) -> void:
	var prizes := [
		[150000, 120000, 100000, 80000, 65000, 50000, 40000, 30000, 20000, 10000],
		[450000, 360000, 300000, 240000, 195000, 150000, 120000, 90000, 60000, 30000],
		[1200000, 960000, 800000, 640000, 520000, 400000, 320000, 240000, 160000, 80000]]
	var extremes := [[4000000, 500000], [12000000, 1500000], [32000000, 4000000]]
	var items := _items(t, S.RACE_ECONOMY)
	for i in 3:
		_same(t, items[i], _merge(DORMANT_GP, {"id": "race_economy:" + CATEGORIES[i], "categoryId": "category:" + CATEGORIES[i],
				"racePrizeByPositionCents": prizes[i].map(func(v: int) -> int: return v * USD),
				"constructorsPrizeMaxCents": extremes[i][0] * USD, "constructorsPrizeMinCents": extremes[i][1] * USD,
				"constructorsPrizeFormulaId": "linear_by_position_v1"}))
	_same(t, _items(t, S.INVESTOR_SETTLEMENT)[0], {"id": "investor_settlement:standard", "bonusPerPositionAboveBp": 500,
			"bonusMaxBp": 2500, "penaltyByPositionsBelowBp": [500, 1000, 2000, 3000, 4000, 5000],
			"baseValue": "annual_contract_value", "settlementTiming": "season_end", "status": "dormant", "blockedBy": ["GP-06", "Q02"]})


func test_reputation(t) -> void:
	_same(t, _items(t, S.REPUTATION, "reputation_rule")[0], _merge(ACTIVE, {"id": "reputation_rule:standard", "minimum": 0,
			"maximum": 100, "commercialMultiplierBaseBp": 7500, "commercialMultiplierPerPointBp": 50}))
	t.eq(_items(t, S.REPUTATION, "reputation_band").map(func(b: Dictionary) -> Array: return [b["order"], b["namePtBr"], b["minimum"], b["maximum"]]),
			[[1, "Desconhecida", 0, 19], [2, "Emergente", 20, 39], [3, "Reconhecida", 40, 59], [4, "Prestigiada", 60, 79],
			[5, "Referência mundial", 80, 100]], "faixas (029D.23)")
	t.eq(_items(t, S.REPUTATION, "reputation_event").map(func(e: Dictionary) -> Array: return [e["namePtBr"], e["deltaTenths"], e["status"], e["blockedBy"]]), [
		["Vitória em corrida", 5, "dormant", ["Q03"]], ["Pódio sem vitória", 2, "dormant", ["Q03"]],
		["Cumprir meta do investidor", 20, "dormant", ["Q02", "GP-06"]], ["Superar meta do investidor", 40, "dormant", ["Q02", "GP-06"]],
		["Título de construtores", 50, "dormant", ["Q03"]], ["Promoção", 50, "dormant", ["Q02"]],
		["Descumprir meta do investidor", -30, "dormant", ["Q02", "GP-06"]], ["Rebaixamento", -50, "dormant", ["Q02"]],
		["Insolvência não regularizada", -100, "active", []]], "eventos (029D.25)")


## R2 (§5.1): o dado e a constante de domínio não podem divergir.
func test_eligibility_equals_domain_constant(t) -> void:
	var data := {}
	for e: Dictionary in _items(t, S.INVESTOR_PROFILE_ELIGIBILITY):
		data[e["profileId"]] = e["minimumReputation"]
		t.eq([e["status"], e["blockedBy"]], ["active", []], str(e["id"]))
	t.eq(data, {"investor_profile:ambitious": 30, "investor_profile:elite": 50}, "GDD §12.1")
	t.eq(data, InvestorAccess.REQUIRED_REPUTATION, "igual a investor_access.gd (TD-14)")


func test_inflation_credit_and_cost_cap(t) -> void:
	_same(t, _items(t, S.INFLATION)[0], _merge(ACTIVE, {"id": "inflation:standard", "annualRateBp": 300,
			"appliesTo": ["new_offers", "prices", "reference_salaries", "cost_cap"], "existingContracts": "fixed_until_expiry"}))
	_same(t, _items(t, S.CREDIT)[0], _merge(ACTIVE, {"id": "credit:standard", "monthlyInterestBp": 100, "termsMonths": [12, 24, 36],
			"installmentFormulaId": "fixed_installment_v1", "minimumPrincipalCents": 1000000, "maxActiveLoans": 20, "debtLimitBp": 3000, "debtLimitBase": "guaranteed_contract_revenue_season",
			"debtMeasure": "aggregate_outstanding_principal", "multipleLoans": true, "earlyRepaymentReducesFutureInterest": true,
			"collateral": "none", "crisisDays": 90, "insolvencyDays": 120, "insolvencyRecoveryDays": 90}))
	_same(t, _items(t, S.COST_CAP_SCOPE, "cost_cap_policy")[0], {"id": "cost_cap_policy:standard", "unusedMarginCarriesOver": false,
			"cashCarriesOver": true, "nextSeasonDevelopmentCountsInSpendingYear": true})
	t.eq(_items(t, S.COST_CAP_SCOPE, "cost_cap_class").map(func(c: Dictionary) -> Array: return [c["namePtBr"], c["insideCap"]]), [
		["Desenvolvimento, fabricação e engenharia", true], ["Operação de corrida (logística, pneus)", true],
		["Salários de engenharia, fabricação e operação esportiva", true],
		["Construção, melhorias e manutenção de instalações", false], ["Salários de pilotos", false],
		["Salários dos demais departamentos (administração, comercial, desenvolvimento de pilotos)", false],
		["Marketing", false], ["Multas de rescisão e transferência", false],
		["Mensalidades da academia de jovens pilotos", false]], "classes do teto: pneus dentro, marketing fora (§5.1); as multas de contrato (DEV-021) e a academia (DEV-023) também")


func test_facility_policy_and_capacities(t) -> void:
	var active := {"status": "active", "blockedBy": []}  # DEV-018 F4, F5
	_same(t, _items(t, S.FACILITY_POLICY)[0], _merge(ACTIVE, {"id": "facility_policy:standard",
			"maintenanceFormulaId": "base_times_operational_level_v1", "buildPaidUpfront": true, "previousLevelOperatesDuringUpgrade": true,
			"saleRecoveryBp": _merge(active, {"value": 6000}), "cancelRecoveryBp": _merge(active, {"value": 5000}),
			"saleInflationCorrection": {"status": "dormant", "blockedBy": ["Q02"]},
			"saleForbiddenFor": ["below_category_minimum", "activity_in_progress", "capacity_occupied"]}))
	_same(t, _items(t, S.FACILITY_CAPACITIES, "facility_staffing_policy")[0], _merge(ACTIVE, {"id": "facility_staffing_policy:standard",
			"headquartersStaffPerLevel": 4, "headquartersSharedBy": ["department:administration", "department:commercial"],
			"factoryStaffPerLevel": 3, "garageStaffPerLevel": 6, "garageDepartmentId": "department:sporting_operations",
			"trainingCenterStaffPerLevel": 2, "trainingCenterMaxStaff": 8, "maxFundedYouths": 4}))
	var youths := [1, 2, 3, 4, 4, 4, 4, 4, 4, 4]
	t.eq(_items(t, S.FACILITY_CAPACITIES, "facility_capacity").map(func(c: Dictionary) -> Array: return [c["level"], c["engineersPerCenter"], c["fundedYouths"]]),
			range(10).map(func(i: int) -> Array: return [i + 1, 5 * (i + 1), youths[i]]), "capacidades por nível (GDD §3)")


func test_staff(t) -> void:
	t.eq(_items(t, S.STAFF_FUNCTIONS, "department").map(func(d: Dictionary) -> String: return d["namePtBr"]),
			["Engenharia", "Fabricação", "Operação esportiva", "Administração", "Comercial", "Desenvolvimento de pilotos"], "016.16")
	var expected := [["engineer", "Engenheiro", "engineering", 4000, 10000, 25000],
			["manufacturing_technician", "Técnico de fabricação", "manufacturing", 2500, 6000, 12000],
			["mechanic", "Mecânico", "sporting_operations", 2500, 6000, 12000],
			["race_engineer", "Engenheiro de corrida", "sporting_operations", 5000, 12000, 30000],
			["administrative", "Administrativo", "administration", 2000, 4000, 8000],
			["commercial", "Comercial", "commercial", 3000, 7000, 15000],
			["driver_development", "Desenvolvimento de pilotos", "driver_development", 3000, 8000, 18000]]
	var functions := _items(t, S.STAFF_FUNCTIONS, "staff_function")
	var salaries := _items(t, S.STAFF_SALARY_REFERENCES)
	t.eq([functions.size(), salaries.size()], [7, 7], "sete funções e sete salários")
	for i in 7:
		var e: Array = expected[i]
		t.eq([functions[i]["id"], functions[i]["namePtBr"], functions[i]["departmentId"]], ["staff_function:" + e[0], e[1], "department:" + e[2]],
				"%s (DP-07)" % e[1])
		_same(t, salaries[i], {"id": "staff_salary_reference:" + e[0], "functionId": "staff_function:" + e[0],
				"initialMonthlyCents": e[3] * USD, "intermediateMonthlyCents": e[4] * USD, "specialistMonthlyCents": e[5] * USD,
				"band2MonthlyCents": (e[3] + e[4]) * USD / 2, "band4MonthlyCents": (e[4] + e[5]) * USD / 2})  # DEV-019+020 H2


func test_drivers(t) -> void:
	var names := ["Velocidade", "Classificação", "Consistência", "Ultrapassagem", "Defesa", "Frenagem", "Reflexos", "Controle de pneus",
			"Gestão de combustível", "Gestão de energia", "Chuva", "Resistência física", "Concentração", "Feedback técnico", "Adaptabilidade", "Aprendizado"]
	t.eq(_items(t, S.DRIVER_ATTRIBUTES).map(func(a: Dictionary) -> Array: return [a["namePtBr"], a["minimum"], a["maximum"], a["physicalDecline"]]),
			names.map(func(n: String) -> Array: return [n, 0, 100, n in ["Reflexos", "Resistência física"]]), "16 atributos (017.01, GP-01)")
	var bands := _items(t, S.DRIVER_SALARY_BANDS, "driver_salary_band")
	t.eq(bands.map(func(b: Dictionary) -> Array: return [b["namePtBr"], b["titularMonthlyCents"]]),
			[["Iniciante", 1000000], ["Promessa", 2500000], ["Experiente", 6000000], ["Elite", 15000000], ["Excepcional", 35000000]], "029D.01")
	var policy: Dictionary = _items(t, S.DRIVER_SALARY_BANDS, "driver_salary_policy")[0]
	_same(t, policy, _merge(ACTIVE, {"id": "driver_salary_policy:standard", "reserveShareBp": 4000}))
	t.eq(bands.map(func(b: Dictionary) -> int: return b["titularMonthlyCents"] * int(policy["reserveShareBp"]) / S.BP_BASE),
			[400000, 1000000, 2400000, 6000000, 14000000], "derivado: reserva a 40%")
	_same(t, _items(t, S.DRIVER_SALARY_BANDS, "driver_bonus_policy")[0], _merge(DORMANT_GP, {"id": "driver_bonus_policy:standard",
			"poleBp": 1000, "winBp": 3000, "secondPlaceBp": 2000, "thirdPlaceBp": 1000, "driversTitleBp": 20000,
			"constructorsTitleBp": 10000, "podiumBonusesCumulative": false}))
	_same(t, _items(t, S.DRIVER_DEVELOPMENT, "driver_development_policy")[0], _merge(ACTIVE, {"id": "driver_development_policy:standard",
			"potentialUncertaintyPoints": 5, "declineStartAge": 33, "declineMinPoints": 1, "declineMaxPoints": 3, "retirementCurve": {"fromAge": 35, "startBp": 500, "stepBp": 500, "maxBp": 7500},
			"trainingWeightPriorityBp": 8000, "trainingWeightOtherBp": 4000, "learningFactorBaseBp": 7500, "learningFactorSlopeBp": 50,
			"nearPotentialFloorBp": 2000, "nearPotentialFullDistance": 10,  # DEV-023+024 §4.4 e §4.6
			"retirementLikelyFromAge": {"value": 35, "status": "dormant", "blockedBy": ["V2-B12"]}, "minimumAgeMainCategories": 18}))
	t.eq(_items(t, S.DRIVER_DEVELOPMENT, "driver_growth_limit").map(func(l: Dictionary) -> Array: return [l["minAge"], l.get("maxAge"), l["maxAnnualGainPoints"]]),
			[[16, 20, 6], [21, 25, 4], [26, 30, 3], [31, 35, 2], [36, null, 1]], "029D.09")


func test_contracts_academy_promotion(t) -> void:
	_same(t, _items(t, S.CONTRACT_RULES)[0], _merge(ACTIVE, {"id": "contract_rules:standard", "minSeasons": 1, "maxSeasons": 5,
			"terminationPenaltyBp": 2500, "terminationBase": "remaining_time_by_simulated_month_length",
			"terminationRounding": "final_amount_nearest_cent_half_away_from_zero", "freeAgentFee": "none",
			"rivalHirePaysPreviousTeamPenalty": true, "payrollDay": 1, "proRataWhenNeeded": true, "maxActiveContractsPerPerson": 1}))
	var academy: Dictionary = _items(t, S.ACADEMY)[0]
	_same(t, academy, _merge(ACTIVE, {"id": "academy:standard", "minAge": 16, "maxAge": 23, "monthlyFeePerYouthCents": 1500000,
			"maxFundedYouths": 4, "fundedYouthsSource": "facility_capacities.fundedYouths", "transferCompensationBp": 15000,
			"compensationBase": "fees_effectively_paid", "maxPriorityAttributes": 3, "financingEndsAtAge": 24,
			"maxWatchedYouths": 24, "maxFilterMinimums": 3}))
	t.eq(12 * int(academy["monthlyFeePerYouthCents"]), 18000000, "derivado: US$ 180 mil por ano")
	_same(t, _items(t, S.PROMOTION_RULES)[0], {"id": "promotion_rules:standard", "accessPointsByConstructorsPosition": [25, 15, 5],
			"accessPointsOtherPositions": 0, "accessPointsThreshold": 50, "promotionsPerTransition": 1,
			"reserves": [{"categoryId": "category:f2000", "reserveCents": 500000000}, {"categoryId": "category:f1000", "reserveCents": 1500000000}],
			"reserveIndexedByInflation": true, "engineerAttributeFactorBp": 8000, "requiresConstructorsTop": 3,
			"status": "dormant", "blockedBy": ["Q02", "0.4.0"]})


## Acumulado das quatro obrigatórias nos mínimos 1, 3 e 5 (V020-PLAN A.3) e
## preço exato em centavos de toda instalação em todo nível.
func test_mandatory_core_cumulative_cost(t) -> void:
	var levels := _items(t, S.FACILITY_LEVELS)
	var totals := {}
	var running := 0
	for l: Dictionary in levels:
		for f: Dictionary in _items(t, S.FACILITIES):
			t.eq(int(f["baseBuildCents"]) * int(l["incrementalBuildBp"]) % S.BP_BASE, 0, "%s nível %d: centavos inteiros" % [f["id"], l["level"]])
			if f["mandatoryCore"]:
				running += int(f["baseBuildCents"]) * int(l["incrementalBuildBp"]) / S.BP_BASE
		totals[l["level"]] = running
	t.eq([totals[1], totals[3], totals[5]], [140000000, 507500000, 1085000000], "US$ 1,4 mi; 5,075 mi; 10,85 mi")


# --- T05: paridade com a v1 ----------------------------------------------------

static func _file(version: String, name: String) -> Dictionary:
	return Parser.parse(FileAccess.get_file_as_bytes("res://data/catalogs/%s/%s.json" % [version, name])).value


func test_parity_with_v1(t) -> void:
	for name in ["countries", "investor_profiles", "investors", "facilities", "identity_symbols", "livery_templates", "career_defaults"]:
		t.eq(FileAccess.get_sha256("res://data/catalogs/v2/%s.json" % name), FileAccess.get_sha256("res://data/catalogs/v1/%s.json" % name),
				"%s: bytes idênticos à v1" % name)
	var old := _file("v1", "categories")
	var labels := ["Empire Bronze", "Empire Silver", "Empire Gold"]
	for i in 3:
		var c: Dictionary = old["payload"]["items"][i]
		c.merge({"namePtBr": labels[i], "nameEn": labels[i], "reserveSlotsPerTeam": 2, "minimumCoreFacilityLevel": [1, 3, 5][i]}, true)
	t.eq(_file("v2", "categories"), old, "categories: só rótulos, reservas e mínimos mudam")
	old = _file("v1", "facility_levels")
	var bp := [10000, 11250, 15000, 18750, 22500, 30000, 37500, 45000, 60000, 75000]
	old["schemaVersion"] = 2
	for i in 10:
		var l: Dictionary = old["payload"]["items"][i]
		l.erase("incrementalBuildPercent")
		l["incrementalBuildBp"] = bp[i]
	t.eq(_file("v2", "facility_levels"), old, "facility_levels: só o custo e a unidade mudam")


# --- fontes, itens da §6 e floats ------------------------------------------------

static func _collect(v: Variant, keys: Dictionary, sources: Dictionary, floats: Array, path: String) -> void:
	match typeof(v):
		TYPE_FLOAT:
			floats.append(path)
		TYPE_ARRAY:
			for x: Variant in v:
				_collect(x, keys, sources, floats, path)
		TYPE_DICTIONARY:
			for k: String in v:
				keys[k] = true
				if k == "sources":
					for s: String in v[k]:
						sources[s] = true
				_collect(v[k], keys, sources, floats, path + "." + k)


func test_sources_exist_and_nothing_undefined(t) -> void:
	var keys := {}
	var sources := {}
	var floats: Array = []
	for id: String in S.CATALOG_IDS:
		_collect(_items(t, id), keys, sources, floats, id)
	t.eq(floats, [], "nenhum float")
	var register := FileAccess.get_file_as_string("res://docs/REGISTRO-DE-DECISOES.md")
	var others := FileAccess.get_file_as_string("res://docs/GDD-CONSOLIDADO.md") + FileAccess.get_file_as_string("res://docs/entregas/DEV-012.md")
	var lev_025 := FileAccess.get_file_as_string("res://docs/analises/LEV-025.md")
	t.is_true(sources.size() >= 60, "fontes distintas: %d" % sources.size())
	for s: String in sources:
		var numbered := s[0] >= "0" and s[0] <= "9"
		var survey := s.begins_with("LEV-025-")  # DEV-025A: decisões do levantamento, uma por linha da tabela
		t.is_true(register.contains("\n- %s:" % s) if numbered else lev_025.contains("| **%s** |" % s.trim_prefix("LEV-025-")) if survey \
				else others.contains(s), "fonte %s existe" % s)
	# §6 e §5.1: ausência deliberada, nem como zero, nulo ou provisório. Os pesos
	# do escore do mercado (029F.24) entraram na DEV-019+020 os do treino, na DEV-023+024, e os das
	# faixas das pessoas das rivais, na DEV-025A; os das obras das
	# rivais, na DEV-025B, só com estes nomes.
	for k: String in keys:
		if ["salaryWeightBp", "reputationWeightBp", "durationWeightBp", "trainingWeightPriorityBp", "trainingWeightOtherBp", "bandWeights", "weightBp",
				"workWeights", "weight"].has(k):
			continue
		for absent in ["operationPerGp", "lateInterest", "beginner", "tier4", "probability", "weight", "distribution", "tyrePrice",
				"entryBonus", "marketingLevel", "pitCrew", "installmentRounding", "inflationRounding", "interestRounding"]:
			t.is_false(k.to_lower().contains(absent.to_lower()), "%s fora do v2 (%s)" % [absent, k])
	t.eq(keys.keys().filter(func(k: String) -> bool: return k.to_lower().contains("rounding")), ["terminationRounding"], "só o arredondamento do GP-03")


## A09 — a criação com a v2 dá os mesmos valores de abertura da v1.
func test_opening_values_frozen(t) -> void:
	var index: Dictionary = Loader.load_index(F.reader()).value
	t.eq(index["defaults"], {"season": 1, "month": 1, "day": 1, "categoryId": "category:f3000", "reputation": 100}, "padrões (D2), reputação em décimos (DEV-015)")
	var v1 := _file("v1", "facilities")["payload"]["items"] as Array
	for f: Dictionary in v1:
		t.eq(str(index["facilities"][f["id"]]["level1CostCents"]), f["baseBuildCents"], "%s: preço do nível 1" % f["id"])
