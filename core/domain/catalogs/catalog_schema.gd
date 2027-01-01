extends RefCounted
## Esquemas dos catálogos do conjunto v2 (nove do DEV-004, dezenove do DEV-012
## dois da CONT-001, dois da DEV-019+020 e três da DEV-025A) e decodificação estrutural de um payload já decodificado do JSON.
## Puro: sem IO, JSON, Node, relógio ou aleatoriedade.
##
## Cada catálogo tem a própria versão de esquema (SCHEMA_VERSIONS; TD-13).
## Um catálogo pode reunir tipos de registro diferentes ("kinds"), escolhidos
## pelo prefixo do ID (ex.: regra, faixas e eventos em catalog:reputation).
## Unidades (DEV-012 §3.2): `*Cents` dinheiro, `*Bp` ponto-base (1/10.000),
## `*Tenths` décimo de ponto de reputação. `status` dormant = dado aprovado cuja
## execução está bloqueada: exige `blockedBy`; active exige `blockedBy` vazio.
##
## Entrada: payload {"catalogId": String, "items": Array} vindo do decodificador
## estrito (valores Dictionary/Array/String/int/bool/null).
## Saída: payload lógico normalizado (cópia nova): campos `*Cents` passam de
## string decimal canônica para int64 (centavos); os demais tipos já chegam
## no tipo lógico. Nada é auto-preenchido, truncado, arredondado nem ignorado:
## campo ausente, campo extra, tipo errado ou valor fora da faixa reprovam o
## catálogo inteiro.
## Erros: Result INVALID_STATE com {"reason", "catalogId", "recordId", "field"}.
## Os valores rejeitados não são copiados para o diagnóstico.
##
## As faixas numéricas abaixo são limites técnicos de validação (não regras de
## negócio). Os valores de conteúdo aprovados ficam nos arquivos de dados e nos
## testes golden, não aqui. Ver docs/CATALOGOS.md.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Money := preload("res://core/domain/values/money.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")

const DEFAULT_SCHEMA_VERSION := 1

const MAX_SAFE_INTEGER := 9007199254740991  # 2^53 - 1
const MAX_NAME_LENGTH := 160
const MAX_ITEMS := 10000
const MAX_ORDER := 10000
const MAX_BP := 1000000
const BP_BASE := 10000
const MAX_TENTHS := 1000
const MAX_AGE := 150
const MAX_REPUTATION := 100

const CATEGORIES := "catalog:categories"
const COUNTRIES := "catalog:countries"
const INVESTOR_PROFILES := "catalog:investor_profiles"
const INVESTORS := "catalog:investors"
const FACILITIES := "catalog:facilities"
const FACILITY_LEVELS := "catalog:facility_levels"
const IDENTITY_SYMBOLS := "catalog:identity_symbols"
const LIVERY_TEMPLATES := "catalog:livery_templates"
const CAREER_DEFAULTS := "catalog:career_defaults"
const SPONSOR_SLOTS := "catalog:sponsor_slots"
const COMMERCIAL_REFERENCES := "catalog:commercial_references"
const RACE_ECONOMY := "catalog:race_economy"
const INVESTOR_SETTLEMENT := "catalog:investor_settlement"
const REPUTATION := "catalog:reputation"
const INVESTOR_PROFILE_ELIGIBILITY := "catalog:investor_profile_eligibility"
const INFLATION := "catalog:inflation"
const CREDIT := "catalog:credit"
const COST_CAP_SCOPE := "catalog:cost_cap_scope"
const FACILITY_POLICY := "catalog:facility_policy"
const FACILITY_CAPACITIES := "catalog:facility_capacities"
const STAFF_FUNCTIONS := "catalog:staff_functions"
const STAFF_SALARY_REFERENCES := "catalog:staff_salary_references"
const DRIVER_ATTRIBUTES := "catalog:driver_attributes"
const DRIVER_SALARY_BANDS := "catalog:driver_salary_bands"
const DRIVER_DEVELOPMENT := "catalog:driver_development"
const CONTRACT_RULES := "catalog:contract_rules"
const ACADEMY := "catalog:academy"
const PROMOTION_RULES := "catalog:promotion_rules"
const SPONSOR_SECTORS := "catalog:sponsor_sectors"
const SPONSORS := "catalog:sponsors"
const MARKET_RULES := "catalog:market_rules"
const PERSON_NAMES := "catalog:person_names"
const MANAGEMENT_PROFILES := "catalog:management_profiles"
const RIVAL_TEAMS := "catalog:rival_teams"
const RIVAL_WORLD_RULES := "catalog:rival_world_rules"
const RIVAL_DECISION_RULES := "catalog:rival_decision_rules"

## Ordem canônica: os nove do DEV-004 §2, os do DEV-012 §4, os da CONT-001 e os da
## DEV-019+020 (com a CONT-002), os da DEV-025A (com a CONT-003) e o da DEV-025B.
const CATALOG_IDS: Array[String] = [
	CATEGORIES, COUNTRIES, INVESTOR_PROFILES, INVESTORS, FACILITIES,
	FACILITY_LEVELS, IDENTITY_SYMBOLS, LIVERY_TEMPLATES, CAREER_DEFAULTS,
	SPONSOR_SLOTS, COMMERCIAL_REFERENCES, RACE_ECONOMY, INVESTOR_SETTLEMENT, REPUTATION,
	INVESTOR_PROFILE_ELIGIBILITY, INFLATION, CREDIT, COST_CAP_SCOPE, FACILITY_POLICY,
	FACILITY_CAPACITIES, STAFF_FUNCTIONS, STAFF_SALARY_REFERENCES, DRIVER_ATTRIBUTES,
	DRIVER_SALARY_BANDS, DRIVER_DEVELOPMENT, CONTRACT_RULES, ACADEMY, PROMOTION_RULES,
	SPONSOR_SECTORS, SPONSORS, MARKET_RULES, PERSON_NAMES,
	MANAGEMENT_PROFILES, RIVAL_TEAMS, RIVAL_WORLD_RULES, RIVAL_DECISION_RULES,
]

## Versão de esquema de cada catálogo que não está em DEFAULT_SCHEMA_VERSION.
const SCHEMA_VERSIONS: Dictionary = {FACILITY_LEVELS: 2, COMMERCIAL_REFERENCES: 2, CREDIT: 2, FACILITY_POLICY: 2,
		STAFF_SALARY_REFERENCES: 2, MARKET_RULES: 3, PERSON_NAMES: 2, DRIVER_DEVELOPMENT: 2, ACADEMY: 2}

const COLOR_SLOTS: Array[String] = ["primary", "secondary"]
const GEOMETRY_KEYS: Array[String] = ["chevron", "diamond", "hexagon", "orbit", "wing", "bolt", "shield", "apex"]
const PATTERN_KEYS: Array[String] = ["solid", "stripe", "diagonal", "split"]

const _NAME := {"type": "name"}
const _ORDER := {"type": "int", "min": 1, "max": MAX_ORDER}
const _BOOL := {"type": "bool"}
const _MONEY := {"type": "money", "positive": true}
const _BP := {"type": "int", "min": 0, "max": MAX_BP}
const _TENTHS := {"type": "int", "min": -MAX_TENTHS, "max": MAX_TENTHS}
const _POINTS := {"type": "int", "min": 0, "max": 100}
const _AGE := {"type": "int", "min": 1, "max": MAX_AGE}
const _COUNT := {"type": "int", "min": 1, "max": 1000}
const _CATEGORY := {"type": "ref", "prefix": "category", "nullable": false}
const _DEPARTMENT := {"type": "ref", "prefix": "department", "nullable": false}
const _MANAGEMENT_PROFILE := {"type": "ref", "prefix": "management_profile", "nullable": false}
const _COLOR := {"type": "color"}
## A única instalação que uma regra de conteúdo cita pelo nome (DEV-025A §4.1).
const TRAINING_CENTER := "facility:training_center"
const _FACILITY := {"type": "ref", "prefix": "facility", "nullable": false}
const _SHARE := {"type": "int", "min": 0, "max": BP_BASE}
const _LIMIT := {"type": "int", "min": 1, "max": 100}
## Limites que o código desta versão só atende com 1 (DEV-025B §4.1).
const _ONE := {"type": "int", "min": 1, "max": 1}
const STATUS_ACTIVE := "active"
const STATUS_DORMANT := "dormant"
const _STATUS := {"type": "enum", "values": [STATUS_ACTIVE, STATUS_DORMANT]}
const _BLOCKED_BY := {"type": "list", "of": {"type": "blocker"}, "min_items": 0, "max_items": 8, "distinct": true}
const _SOURCES := {"type": "list", "of": {"type": "decision"}, "min_items": 1, "max_items": 16, "distinct": true}
## Biblioteca de um país (CONT-002 §1).
const _PERSON_NAMES := {"type": "list", "of": _NAME, "min_items": 30, "max_items": 30, "distinct": true}
## Só nos países que flexionam o sobrenome (CONT-002 rev. 2.1).
const _FEMININE_NAMES := {"type": "list", "of": _NAME, "min_items": 30, "max_items": 30, "distinct": true, "optional": true}
## Valor com situação própria dentro de um registro (DEV-012 §4.8, §4.10).
const _GATED_BP := {"type": "object", "fields": {"value": _BP, "status": _STATUS, "blockedBy": _BLOCKED_BY}}
const _GATED_AGE := {"type": "object", "fields": {"value": _AGE, "status": _STATUS, "blockedBy": _BLOCKED_BY}}

## Esquema por catálogo: prefixo do ID dos registros, campos exatos, campos
## únicos dentro do catálogo e contagem de registros permitida. Catálogo com
## mais de um tipo de registro usa "kinds": {prefixo: {unique, fields, exact_items?}}.
const SCHEMAS: Dictionary = {
	CATEGORIES: {
		"prefix": "category",
		"unique": ["order", "tier"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"tier": {"type": "int", "min": 1, "max": 100},
			"gridSize": {"type": "int", "min": 1, "max": 1000},
			"titularSlotsPerTeam": {"type": "int", "min": 1, "max": 100},
			"reserveSlotsPerTeam": {"type": "int", "min": 0, "max": 100},
			"carsPerTeam": {"type": "int", "min": 1, "max": 100},
			"racesPerSeason": {"type": "int", "min": 1, "max": 1000},
			"minimumCoreFacilityLevel": {"type": "int", "min": 1, "max": 100},
			"annualCostCapCents": {"type": "money", "positive": true},
			"entryCategory": {"type": "bool"},
		},
	},
	COUNTRIES: {
		"prefix": "country",
		"unique": ["order", "isoAlpha2"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"isoAlpha2": {"type": "iso_alpha2"},
		},
	},
	INVESTOR_PROFILES: {
		"prefix": "investor_profile",
		"unique": ["order"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"categoryReferences": {
				"type": "object_array", "min_items": 1, "max_items": 100,
				"fields": {
					"categoryId": {"type": "ref", "prefix": "category", "nullable": false},
					"capitalCents": {"type": "money", "positive": true},
					"targetConstructorsPosition": {"type": "int", "min": 1, "max": 1000},
				},
			},
		},
	},
	INVESTORS: {
		"prefix": "investor",
		"unique": ["order"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"initialOfferProfileId": {"type": "ref", "prefix": "investor_profile", "nullable": true},
		},
	},
	FACILITIES: {
		"prefix": "facility",
		"unique": ["order"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"maxLevel": {"type": "int", "min": 1, "max": 100},
			"mandatoryCore": {"type": "bool"},
			"baseBuildCents": {"type": "money", "positive": true},
			"baseMonthlyMaintenanceCents": {"type": "money", "positive": true},
		},
	},
	FACILITY_LEVELS: {
		"prefix": "facility_level",
		"unique": ["level"],
		"fields": {
			"id": {"type": "id"},
			"level": {"type": "int", "min": 1, "max": 100},
			"incrementalBuildBp": {"type": "int", "min": 1, "max": MAX_BP},
			"buildDays": {"type": "int", "min": 1, "max": 100000},
		},
	},
	IDENTITY_SYMBOLS: {
		"prefix": "symbol",
		"unique": ["order", "geometryKey"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"geometryKey": {"type": "enum", "values": GEOMETRY_KEYS},
			"colorSlots": {"type": "color_slots"},
		},
	},
	LIVERY_TEMPLATES: {
		"prefix": "livery",
		"unique": ["order", "patternKey"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"patternKey": {"type": "enum", "values": PATTERN_KEYS},
			"colorSlots": {"type": "color_slots"},
		},
	},
	CAREER_DEFAULTS: {
		"prefix": "career_defaults",
		"exact_items": 1,
		"unique": [],
		"fields": {
			"id": {"type": "id"},
			"entryCategoryId": {"type": "ref", "prefix": "category", "nullable": false},
			"initialSeason": {"type": "int", "min": 1, "max": 1000000},
			"startMonth": {"type": "int", "min": 1, "max": 12},
			"startDay": {"type": "int", "min": 1, "max": 31},
			"initialReputation": {"type": "int", "min": 0, "max": 100},
		},
	},
	SPONSOR_SLOTS: {
		"prefix": "sponsor_slot",
		"exact_items": 7,
		"unique": ["order"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"kind": {"type": "enum", "values": ["principal", "secondary"]},
			"sources": _SOURCES,
		},
	},
	COMMERCIAL_REFERENCES: {
		"prefix": "commercial_reference",
		"unique": ["categoryId"],
		"fields": {
			"id": {"type": "id"},
			"categoryId": _CATEGORY,
			"principalAnnualCents": _MONEY,
			"secondaryAnnualCents": _MONEY,
			"broadcastAnnualCents": _MONEY,
			"broadcastTiming": {"type": "enum", "values": ["season_start"]},
			"paymentSplitBp": {"type": "object", "fields": {
				"signature": _BP, "perRace": _BP, "final": _BP, "status": _STATUS, "blockedBy": _BLOCKED_BY,
				"finalStatus": _STATUS, "finalBlockedBy": _BLOCKED_BY,
			}},
			"status": _STATUS,
			"blockedBy": _BLOCKED_BY,
			"sources": _SOURCES,
		},
	},
	RACE_ECONOMY: {
		"prefix": "race_economy",
		"unique": ["categoryId"],
		"fields": {
			"id": {"type": "id"},
			"categoryId": _CATEGORY,
			"racePrizeByPositionCents": {"type": "list", "of": _MONEY, "min_items": 10, "max_items": 10},
			"constructorsPrizeMaxCents": _MONEY,
			"constructorsPrizeMinCents": _MONEY,
			"constructorsPrizeFormulaId": {"type": "enum", "values": ["linear_by_position_v1"]},
			"status": _STATUS,
			"blockedBy": _BLOCKED_BY,
			"sources": _SOURCES,
		},
	},
	INVESTOR_SETTLEMENT: {
		"prefix": "investor_settlement",
		"exact_items": 1,
		"unique": [],
		"fields": {
			"id": {"type": "id"},
			"bonusPerPositionAboveBp": _BP,
			"bonusMaxBp": _BP,
			"penaltyByPositionsBelowBp": {"type": "list", "of": _BP, "min_items": 6, "max_items": 6},
			"baseValue": {"type": "enum", "values": ["annual_contract_value"]},
			"settlementTiming": {"type": "enum", "values": ["season_end"]},
			"status": _STATUS,
			"blockedBy": _BLOCKED_BY,
			"sources": _SOURCES,
		},
	},
	REPUTATION: {
		"kinds": {
			"reputation_rule": {
				"exact_items": 1,
				"unique": [],
				"fields": {
					"id": {"type": "id"},
					"minimum": _POINTS,
					"maximum": _POINTS,
					"commercialMultiplierBaseBp": _BP,
					"commercialMultiplierPerPointBp": _BP,
					"status": _STATUS,
					"blockedBy": _BLOCKED_BY,
					"sources": _SOURCES,
				},
			},
			"reputation_band": {
				"exact_items": 5,
				"unique": ["order"],
				"fields": {
					"id": {"type": "id"},
					"order": _ORDER,
					"namePtBr": _NAME,
					"nameEn": _NAME,
					"minimum": _POINTS,
					"maximum": _POINTS,
					"sources": _SOURCES,
				},
			},
			"reputation_event": {
				"unique": ["order"],
				"fields": {
					"id": {"type": "id"},
					"order": _ORDER,
					"namePtBr": _NAME,
					"nameEn": _NAME,
					"deltaTenths": _TENTHS,
					"status": _STATUS,
					"blockedBy": _BLOCKED_BY,
					"sources": _SOURCES,
				},
			},
		},
	},
	INVESTOR_PROFILE_ELIGIBILITY: {
		"prefix": "investor_profile_eligibility",
		"unique": ["profileId"],
		"fields": {
			"id": {"type": "id"},
			"profileId": {"type": "ref", "prefix": "investor_profile", "nullable": false},
			"minimumReputation": {"type": "int", "min": 1, "max": MAX_REPUTATION},
			"status": _STATUS,
			"blockedBy": _BLOCKED_BY,
			"sources": _SOURCES,
		},
	},
	INFLATION: {
		"prefix": "inflation",
		"exact_items": 1,
		"unique": [],
		"fields": {
			"id": {"type": "id"},
			"annualRateBp": _BP,
			"appliesTo": {"type": "fixed_list", "values": ["new_offers", "prices", "reference_salaries", "cost_cap"]},
			"existingContracts": {"type": "enum", "values": ["fixed_until_expiry"]},
			"status": _STATUS,
			"blockedBy": _BLOCKED_BY,
			"sources": _SOURCES,
		},
	},
	CREDIT: {
		"prefix": "credit",
		"exact_items": 1,
		"unique": [],
		"fields": {
			"id": {"type": "id"},
			"monthlyInterestBp": _BP,
			"termsMonths": {"type": "list", "of": {"type": "int", "min": 1, "max": 1200}, "min_items": 3, "max_items": 3, "distinct": true},
			"installmentFormulaId": {"type": "enum", "values": ["fixed_installment_v1"]},
			"minimumPrincipalCents": _MONEY,
			"maxActiveLoans": _COUNT,
			"debtLimitBp": _BP,
			"debtLimitBase": {"type": "enum", "values": ["guaranteed_contract_revenue_season"]},
			"debtMeasure": {"type": "enum", "values": ["aggregate_outstanding_principal"]},
			"multipleLoans": _BOOL,
			"earlyRepaymentReducesFutureInterest": _BOOL,
			"collateral": {"type": "enum", "values": ["none"]},
			"crisisDays": {"type": "int", "min": 1, "max": 100000},
			"insolvencyDays": {"type": "int", "min": 1, "max": 100000},
			"insolvencyRecoveryDays": {"type": "int", "min": 1, "max": 100000},
			"status": _STATUS,
			"blockedBy": _BLOCKED_BY,
			"sources": _SOURCES,
		},
	},
	COST_CAP_SCOPE: {
		"kinds": {
			"cost_cap_policy": {
				"exact_items": 1,
				"unique": [],
				"fields": {
					"id": {"type": "id"},
					"unusedMarginCarriesOver": _BOOL,
					"cashCarriesOver": _BOOL,
					"nextSeasonDevelopmentCountsInSpendingYear": _BOOL,
					"sources": _SOURCES,
				},
			},
			"cost_cap_class": {
				"unique": ["order"],
				"fields": {
					"id": {"type": "id"},
					"order": _ORDER,
					"namePtBr": _NAME,
					"nameEn": _NAME,
					"insideCap": _BOOL,
					"sources": _SOURCES,
				},
			},
		},
	},
	FACILITY_POLICY: {
		"prefix": "facility_policy",
		"exact_items": 1,
		"unique": [],
		"fields": {
			"id": {"type": "id"},
			"maintenanceFormulaId": {"type": "enum", "values": ["base_times_operational_level_v1"]},
			"buildPaidUpfront": _BOOL,
			"previousLevelOperatesDuringUpgrade": _BOOL,
			"saleRecoveryBp": _GATED_BP,
			"cancelRecoveryBp": _GATED_BP,
			"saleInflationCorrection": {"type": "object", "fields": {"status": _STATUS, "blockedBy": _BLOCKED_BY}},
			"saleForbiddenFor": {"type": "fixed_list", "values": ["below_category_minimum", "activity_in_progress", "capacity_occupied"]},
			"status": _STATUS,
			"blockedBy": _BLOCKED_BY,
			"sources": _SOURCES,
		},
	},
	FACILITY_CAPACITIES: {
		"kinds": {
			"facility_staffing_policy": {
				"exact_items": 1,
				"unique": [],
				"fields": {
					"id": {"type": "id"},
					"headquartersStaffPerLevel": _COUNT,
					"headquartersSharedBy": {"type": "list", "of": _DEPARTMENT, "min_items": 1, "max_items": 6, "distinct": true},
					"factoryStaffPerLevel": _COUNT,
					"garageStaffPerLevel": _COUNT,
					"garageDepartmentId": _DEPARTMENT,
					"trainingCenterStaffPerLevel": _COUNT,
					"trainingCenterMaxStaff": _COUNT,
					"maxFundedYouths": _COUNT,
					"status": _STATUS,
					"blockedBy": _BLOCKED_BY,
					"sources": _SOURCES,
				},
			},
			"facility_capacity": {
				"unique": ["level"],
				"fields": {
					"id": {"type": "id"},
					"level": {"type": "int", "min": 1, "max": 100},
					"engineersPerCenter": _COUNT,
					"fundedYouths": _COUNT,
					"sources": _SOURCES,
				},
			},
		},
	},
	STAFF_FUNCTIONS: {
		"kinds": {
			"department": {
				"exact_items": 6,
				"unique": ["order"],
				"fields": {
					"id": {"type": "id"},
					"order": _ORDER,
					"namePtBr": _NAME,
					"nameEn": _NAME,
					"sources": _SOURCES,
				},
			},
			"staff_function": {
				"unique": ["order"],
				"fields": {
					"id": {"type": "id"},
					"order": _ORDER,
					"namePtBr": _NAME,
					"nameEn": _NAME,
					"departmentId": _DEPARTMENT,
					"sources": _SOURCES,
				},
			},
		},
	},
	STAFF_SALARY_REFERENCES: {
		"prefix": "staff_salary_reference",
		"unique": ["functionId"],
		"fields": {
			"id": {"type": "id"},
			"functionId": {"type": "ref", "prefix": "staff_function", "nullable": false},
			"initialMonthlyCents": _MONEY,
			"band2MonthlyCents": _MONEY,
			"intermediateMonthlyCents": _MONEY,
			"band4MonthlyCents": _MONEY,
			"specialistMonthlyCents": _MONEY,
			"sources": _SOURCES,
		},
	},
	DRIVER_ATTRIBUTES: {
		"prefix": "driver_attribute",
		"exact_items": 16,
		"unique": ["order"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"minimum": _POINTS,
			"maximum": _POINTS,
			"physicalDecline": _BOOL,
			"sources": _SOURCES,
		},
	},
	DRIVER_SALARY_BANDS: {
		"kinds": {
			"driver_salary_band": {
				"exact_items": 5,
				"unique": ["order"],
				"fields": {
					"id": {"type": "id"},
					"order": _ORDER,
					"namePtBr": _NAME,
					"nameEn": _NAME,
					"titularMonthlyCents": _MONEY,
					"sources": _SOURCES,
				},
			},
			"driver_salary_policy": {
				"exact_items": 1,
				"unique": [],
				"fields": {
					"id": {"type": "id"},
					"reserveShareBp": _BP,
					"status": _STATUS,
					"blockedBy": _BLOCKED_BY,
					"sources": _SOURCES,
				},
			},
			"driver_bonus_policy": {
				"exact_items": 1,
				"unique": [],
				"fields": {
					"id": {"type": "id"},
					"poleBp": _BP,
					"winBp": _BP,
					"secondPlaceBp": _BP,
					"thirdPlaceBp": _BP,
					"driversTitleBp": _BP,
					"constructorsTitleBp": _BP,
					"podiumBonusesCumulative": _BOOL,
					"status": _STATUS,
					"blockedBy": _BLOCKED_BY,
					"sources": _SOURCES,
				},
			},
		},
	},
	DRIVER_DEVELOPMENT: {
		"kinds": {
			"driver_development_policy": {
				"exact_items": 1,
				"unique": [],
				"fields": {
					"id": {"type": "id"},
					"potentialUncertaintyPoints": _POINTS,
					"declineStartAge": _AGE,
					"declineMinPoints": _POINTS,
					"declineMaxPoints": _POINTS,
					"retirementLikelyFromAge": _GATED_AGE,
					"retirementCurve": {"type": "object", "fields": {"fromAge": _AGE, "startBp": _BP, "stepBp": _BP, "maxBp": _BP}},
					"trainingWeightPriorityBp": _BP,
					"trainingWeightOtherBp": _BP,
					"learningFactorBaseBp": _BP,
					"learningFactorSlopeBp": _BP,
					"nearPotentialFloorBp": _BP,
					"nearPotentialFullDistance": _COUNT,
					"minimumAgeMainCategories": _AGE,
					"status": _STATUS,
					"blockedBy": _BLOCKED_BY,
					"sources": _SOURCES,
				},
			},
			"driver_growth_limit": {
				"unique": ["order", "minAge"],
				"fields": {
					"id": {"type": "id"},
					"order": _ORDER,
					"minAge": _AGE,
					"maxAge": {"type": "int", "min": 1, "max": MAX_AGE, "optional": true},
					"maxAnnualGainPoints": _POINTS,
					"sources": _SOURCES,
				},
			},
		},
	},
	CONTRACT_RULES: {
		"prefix": "contract_rules",
		"exact_items": 1,
		"unique": [],
		"fields": {
			"id": {"type": "id"},
			"minSeasons": _COUNT,
			"maxSeasons": _COUNT,
			"terminationPenaltyBp": _BP,
			"terminationBase": {"type": "enum", "values": ["remaining_time_by_simulated_month_length"]},
			"terminationRounding": {"type": "enum", "values": ["final_amount_nearest_cent_half_away_from_zero"]},
			"freeAgentFee": {"type": "enum", "values": ["none"]},
			"rivalHirePaysPreviousTeamPenalty": _BOOL,
			"payrollDay": {"type": "int", "min": 1, "max": 28},
			"proRataWhenNeeded": _BOOL,
			"maxActiveContractsPerPerson": _COUNT,
			"status": _STATUS,
			"blockedBy": _BLOCKED_BY,
			"sources": _SOURCES,
		},
	},
	ACADEMY: {
		"prefix": "academy",
		"exact_items": 1,
		"unique": [],
		"fields": {
			"id": {"type": "id"},
			"minAge": _AGE,
			"maxAge": _AGE,
			"monthlyFeePerYouthCents": _MONEY,
			"maxFundedYouths": _COUNT,
			"fundedYouthsSource": {"type": "enum", "values": ["facility_capacities.fundedYouths"]},
			"transferCompensationBp": _BP,
			"compensationBase": {"type": "enum", "values": ["fees_effectively_paid"]},
			"maxPriorityAttributes": _COUNT,
			"maxWatchedYouths": _COUNT,
			"maxFilterMinimums": _COUNT,
			"financingEndsAtAge": _AGE,
			"status": _STATUS,
			"blockedBy": _BLOCKED_BY,
			"sources": _SOURCES,
		},
	},
	PROMOTION_RULES: {
		"prefix": "promotion_rules",
		"exact_items": 1,
		"unique": [],
		"fields": {
			"id": {"type": "id"},
			"accessPointsByConstructorsPosition": {"type": "list", "of": {"type": "int", "min": 1, "max": 1000}, "min_items": 3, "max_items": 3},
			"accessPointsOtherPositions": {"type": "int", "min": 0, "max": 1000},
			"accessPointsThreshold": _COUNT,
			"promotionsPerTransition": _COUNT,
			"reserves": {
				"type": "object_array", "min_items": 1, "max_items": 100,
				"fields": {"categoryId": _CATEGORY, "reserveCents": _MONEY},
			},
			"reserveIndexedByInflation": _BOOL,
			"engineerAttributeFactorBp": _BP,
			"requiresConstructorsTop": _COUNT,
			"status": _STATUS,
			"blockedBy": _BLOCKED_BY,
			"sources": _SOURCES,
		},
	},
	SPONSOR_SECTORS: {
		"prefix": "sponsor_sector",
		"unique": ["order", "namePtBr", "nameEn"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"status": _STATUS,
		},
	},
	SPONSORS: {
		"prefix": "sponsor",
		"unique": ["order", "name"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"name": _NAME,
			"sectorId": {"type": "ref", "prefix": "sponsor_sector", "nullable": false},
			"countryId": {"type": "ref", "prefix": "country", "nullable": false},
			"status": _STATUS,
		},
	},
	MARKET_RULES: {
		"kinds": {
			"market_rules": {
				"exact_items": 1,
				"unique": [],
				"fields": {
					"id": {"type": "id"},
					"salaryWeightBp": _BP,
					"reputationWeightBp": _BP,
					"durationWeightBp": _BP,
					"offerRatioLimitBp": {"type": "int", "min": BP_BASE, "max": MAX_BP},
					"factorMinBp": _BP,
					"factorMaxBp": _BP,
					"freePerFunction": _COUNT,
					"freePerBand": _COUNT,
					"minAge": _AGE,
					"maxAge": _AGE,
					"status": _STATUS,
					"blockedBy": _BLOCKED_BY,
					"sources": _SOURCES,
				},
			},
			"driver_market_rules": {
				"exact_items": 1,
				"unique": [],
				"fields": {
					"id": {"type": "id"},
					"freeDrivers": _COUNT,
					"freePerBand": _COUNT,
					"attributeRanges": {
						"type": "object_array", "min_items": 1, "max_items": 100,
						"fields": {
							"bandId": {"type": "ref", "prefix": "driver_salary_band", "nullable": false},
							"minValue": _POINTS,
							"maxValue": _POINTS,
						},
					},
					"maxPotentialGain": _POINTS,
					"maxAge": _AGE,
					"status": _STATUS,
					"blockedBy": _BLOCKED_BY,
					"sources": _SOURCES,
				},
			},
			"youth_market_rules": {
				"exact_items": 1,
				"unique": [],
				"fields": {
					"id": {"type": "id"},
					"youths": _COUNT,
					"minAge": _AGE,
					"maxAge": _AGE,
					"minValue": _POINTS,
					"maxValue": _POINTS,
					"minPotentialGain": _POINTS,
					"maxPotentialGain": _POINTS,
					"status": _STATUS,
					"blockedBy": _BLOCKED_BY,
					"sources": _SOURCES,
				},
			},
		},
	},
	PERSON_NAMES: {
		"prefix": "person_names",
		"unique": ["countryId"],
		"fields": {
			"id": {"type": "id"},
			"countryId": {"type": "ref", "prefix": "country", "nullable": false},
			"givenNames": _PERSON_NAMES,
			"familyNames": _PERSON_NAMES,
			"familyNamesFeminine": _FEMININE_NAMES,
			"forbiddenCombinations": {"type": "list", "of": {"type": "object", "fields": {"given": _NAME, "family": _NAME}},
					"min_items": 1, "max_items": 900},
			"status": _STATUS,
		},
	},
	MANAGEMENT_PROFILES: {
		"prefix": "management_profile",
		"unique": ["order", "namePtBr", "nameEn"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
		},
	},
	RIVAL_TEAMS: {
		"prefix": "rival_team",
		"unique": ["order", "name"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"name": _NAME,
			"categoryId": _CATEGORY,
			"countryId": {"type": "ref", "prefix": "country", "nullable": false},
			"foundedYear": {"type": "int", "min": 1900, "max": 2100},
			"managementProfileId": _MANAGEMENT_PROFILE,
			"investorId": {"type": "ref", "prefix": "investor", "nullable": false},
			"investorProfileId": {"type": "ref", "prefix": "investor_profile", "nullable": false},
			"initialReputation": {"type": "int", "min": 0, "max": MAX_REPUTATION},
			"primaryColor": _COLOR,
			"secondaryColor": _COLOR,
			"symbolId": {"type": "ref", "prefix": "symbol", "nullable": false},
			"liveryId": {"type": "ref", "prefix": "livery", "nullable": false},
			"historyPtBr": _NAME,
			"historyEn": _NAME,
			"status": _STATUS,
		},
	},
	RIVAL_WORLD_RULES: {
		"prefix": "rival_world_rules",
		"exact_items": 1,
		"unique": [],
		"fields": {
			"id": {"type": "id"},
			"occupancyByProfile": {
				"type": "object_array", "min_items": 1, "max_items": 100,
				"fields": {"managementProfileId": _MANAGEMENT_PROFILE, "occupancyBp": {"type": "int", "min": 1, "max": BP_BASE}},
			},
			"initialFacilityIds": {"type": "list", "of": _FACILITY, "min_items": 1, "max_items": 14, "distinct": true},
			"trainingCenterProfileIds": {"type": "list", "of": _MANAGEMENT_PROFILE, "min_items": 0, "max_items": 100, "distinct": true},
			"bandWeights": {
				"type": "object_array", "min_items": 1, "max_items": 100,
				"fields": {
					"categoryId": _CATEGORY,
					"staffBp": {"type": "list", "of": _SHARE, "min_items": 5, "max_items": 5},
					"titularBp": {
						"type": "object_array", "min_items": 1, "max_items": 100,
						"fields": {"bandId": {"type": "ref", "prefix": "driver_salary_band", "nullable": false}, "weightBp": _SHARE},
					},
				},
			},
			"reserveBandsBelow": {"type": "int", "min": 0, "max": 4},
			"status": _STATUS,
			"blockedBy": _BLOCKED_BY,
			"sources": _SOURCES,
		},
	},
	RIVAL_DECISION_RULES: {
		"prefix": "rival_decision_rules",
		"exact_items": 1,
		"unique": [],
		"fields": {
			"id": {"type": "id"},
			"levelsAboveMinimum": _LIMIT,
			"maxResearchCenters": _LIMIT,
			"staffOffersPerMonth": _ONE,
			"driverOffersPerMonth": _ONE,
			"maxWorks": _ONE,
			"factorMinBp": {"type": "int", "min": 1, "max": 2 * BP_BASE},
			"factorMaxBp": {"type": "int", "min": 1, "max": 2 * BP_BASE},
			"maxLossesPerMonth": _ONE,
			"replenishStaffPerFunction": _COUNT,
			"replenishDrivers": _COUNT,
			"restructuringInstallments": _LIMIT,
			"restructuringMonthlyBp": {"type": "int", "min": 1, "max": BP_BASE},
			"maxFundedYouths": _ONE,
			"profiles": {
				"type": "object_array", "min_items": 1, "max_items": 100,
				"fields": {
					"managementProfileId": _MANAGEMENT_PROFILE,
					"reserveMonths": _LIMIT,
					"offerBonusBp": _SHARE,
					"offerSeasons": _LIMIT,
					"comparesContracted": _BOOL,
					"valuesPotential": _BOOL,
					"workWeights": {
						"type": "object_array", "min_items": 1, "max_items": 100,
						"fields": {"facilityId": _FACILITY, "weight": {"type": "int", "min": 0, "max": 10}},
					},
				},
			},
			"status": _STATUS,
			"blockedBy": _BLOCKED_BY,
			"sources": _SOURCES,
		},
	},
}

## Dias por mês sem ano civil (DEV-004 §4.7 não define ano): fevereiro com 28.
const _DAYS_IN_MONTH: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

static var _slug_pattern: RegEx = RegEx.create_from_string("\\A[a-z0-9][a-z0-9_]*\\z")
static var _iso_pattern: RegEx = RegEx.create_from_string("\\A[A-Z]{2}\\z")
static var _color_pattern: RegEx = RegEx.create_from_string("\\A#[0-9A-F]{6}\\z")
## IDs de decisão do registro (029A.09, 029E.1.03, GP-03, Q02, DESIGN-001...).
const _DECISION := "[0-9]{3}[A-Z]?(\\.[0-9])?\\.[0-9]{2}|Q[0-9]{2}|(GP|DP)-[0-9]{2}|(DESIGN|NOME)-[0-9]{3}|ORG-D[0-9]{2}[a-z]?|CONS-C[0-9]{2}|UX-[A-Z]+-[0-9]{2}|(ECO|LEV)-[0-9]{3}-D[0-9]{2,3}"
static var _decision_pattern: RegEx = RegEx.create_from_string("\\A(" + _DECISION + ")\\z")
## Bloqueio: decisão, pendência do plano da 0.2.0 (V2-N03) ou versão do jogo (0.4.0).
static var _blocker_pattern: RegEx = RegEx.create_from_string("\\A(" + _DECISION + "|V2-[BN][0-9]{2}|[0-9]\\.[0-9]{1,2}\\.[0-9]{1,2})\\z")


static func is_known_catalog(catalog_id: String) -> bool:
	return SCHEMAS.has(catalog_id)


## Versão de esquema vigente do catálogo; é também a única aceita na leitura.
static func schema_version(catalog_id: String) -> int:
	return SCHEMA_VERSIONS.get(catalog_id, DEFAULT_SCHEMA_VERSION)


static func supported_versions(catalog_id: String) -> Array[int]:
	return [schema_version(catalog_id)]


## Tipos de registro do catálogo: {prefixo: {unique, fields, exact_items?}}.
static func record_kinds(catalog_id: String) -> Dictionary:
	var schema: Dictionary = SCHEMAS.get(catalog_id, {})
	if schema.is_empty() or schema.has("kinds"):
		return schema.get("kinds", {})
	return {schema["prefix"]: schema}


static func prefix_of(record_id: String) -> String:
	return record_id.get_slice(":", 0)


## Valida o formato de ID de registro: StableId com exatamente um namespace,
## igual ao prefixo esperado, e slug em minúsculas ([a-z0-9_]).
static func check_record_id(id: Variant, prefix: String) -> String:
	if not StableId.is_valid(id):
		return "invalid_id"
	var s: String = id
	var parts := s.split(":")
	if parts.size() != 2 or parts[0] != prefix:
		return "wrong_id_prefix"
	if _slug_pattern.search(parts[1]) == null:
		return "invalid_id_slug"
	return ""


## true se todas as chaves de `d` são String (TYPE_STRING). StringName e int
## são rejeitados sem coerção: no Godot 4.7 `&"a" == "a"` e o Dictionary trata
## as duas formas como a mesma chave, então comparar não basta (DEV-004-C03).
static func has_only_string_keys(d: Dictionary) -> bool:
	for key in d.keys():
		if typeof(key) != TYPE_STRING:
			return false
	return true


## Decodifica e valida o payload de um catálogo. Não altera a entrada.
static func decode_payload(catalog_id: String, payload: Variant) -> Result:
	if not SCHEMAS.has(catalog_id):
		return _err("unknown_catalog", catalog_id, "", "")
	if typeof(payload) != TYPE_DICTIONARY:
		return _err("payload_not_object", catalog_id, "", "payload")
	var p: Dictionary = payload
	if not has_only_string_keys(p):
		return _err("key_not_string", catalog_id, "", "payload")
	for key in p.keys():
		if key != "catalogId" and key != "items":
			return _err("unexpected_field", catalog_id, "", "payload.%s" % _safe_key(key))
	if not p.has("catalogId") or not p.has("items"):
		return _err("missing_field", catalog_id, "", "payload")
	if typeof(p["catalogId"]) != TYPE_STRING or p["catalogId"] != catalog_id:
		return _err("catalog_id_mismatch", catalog_id, "", "payload.catalogId")
	if typeof(p["items"]) != TYPE_ARRAY:
		return _err("items_not_array", catalog_id, "", "payload.items")
	var kinds := record_kinds(catalog_id)
	var items: Array = p["items"]
	var single: Dictionary = kinds.values()[0] if kinds.size() == 1 else {}
	if single.has("exact_items") and items.size() != int(single["exact_items"]):
		return _err("wrong_item_count", catalog_id, "", "payload.items")
	if items.is_empty():
		return _err("empty_catalog", catalog_id, "", "payload.items")
	if items.size() > MAX_ITEMS:
		return _err("too_many_items", catalog_id, "", "payload.items")
	var out_items: Array = []
	var seen: Dictionary = {}
	var kind_counts: Dictionary = {}
	for i in items.size():
		var path := "payload.items[%d]" % i
		var prefix := _kind_of(items[i], kinds)
		if prefix == "":
			return _err("unknown_record_kind", catalog_id, "", path)
		var schema: Dictionary = kinds[prefix]
		kind_counts[prefix] = kind_counts.get(prefix, 0) + 1
		var decoded := _decode_object(catalog_id, "", items[i], schema["fields"], path)
		if not decoded.is_ok:
			return decoded
		var item: Dictionary = decoded.value
		var record_id: String = item["id"]
		var id_problem := check_record_id(record_id, prefix)
		if id_problem != "":
			# Um ID malformado é conteúdo arbitrário do arquivo: só entra no
			# diagnóstico se ao menos tiver a forma segura de StableId.
			return _err(id_problem, catalog_id, record_id if StableId.is_valid(record_id) else "", path + ".id")
		var semantic := _check_item(catalog_id, item, path)
		if not semantic.is_ok:
			return semantic
		for field: String in ["id"] + (schema["unique"] as Array):
			var key := "%s.%s=%s" % [prefix, field, str(item[field])]
			if seen.has(key):
				return _err("duplicate_id" if field == "id" else "duplicate_value", catalog_id, record_id, "%s.%s" % [path, field])
			seen[key] = true
		out_items.append(item)
	for prefix: String in kinds:
		if kinds[prefix].has("exact_items") and kind_counts.get(prefix, 0) != int(kinds[prefix]["exact_items"]):
			return _err("wrong_item_count", catalog_id, "", "payload.items")
	return Result.success({"catalogId": catalog_id, "items": out_items})


## Prefixo do tipo de registro. Com um só tipo, é sempre ele (o defeito do ID
## sai com o motivo próprio); com vários, "" se o ID não aponta para nenhum.
static func _kind_of(record: Variant, kinds: Dictionary) -> String:
	if kinds.size() == 1:
		return kinds.keys()[0]
	if typeof(record) != TYPE_DICTIONARY or typeof(record.get("id")) != TYPE_STRING:
		return ""
	var prefix := prefix_of(record["id"])
	return prefix if kinds.has(prefix) else ""


## Regras por registro que dependem de mais de um campo do mesmo registro.
static func _check_item(catalog_id: String, item: Dictionary, path: String) -> Result:
	var record_id: String = item["id"]
	match catalog_id:
		COUNTRIES:
			if record_id != "country:" + (item["isoAlpha2"] as String).to_lower():
				return _err("id_iso_mismatch", catalog_id, record_id, path + ".id")
		PERSON_NAMES:
			if record_id != "person_names:" + (item["countryId"] as String).get_slice(":", 1):
				return _err("id_country_mismatch", catalog_id, record_id, path + ".id")
			return _check_forbidden_names(catalog_id, record_id, item, path + ".forbiddenCombinations")
		FACILITY_LEVELS, FACILITY_CAPACITIES:
			if item.has("level") and record_id != "%s:%d" % [prefix_of(record_id), item["level"]]:
				return _err("id_level_mismatch", catalog_id, record_id, path + ".id")
		CAREER_DEFAULTS:
			if item["startDay"] > _DAYS_IN_MONTH[item["startMonth"] - 1]:
				return _err("invalid_day_of_month", catalog_id, record_id, path + ".startDay")
		INVESTOR_PROFILES:
			var seen: Dictionary = {}
			var refs: Array = item["categoryReferences"]
			for i in refs.size():
				var cat: String = refs[i]["categoryId"]
				if seen.has(cat):
					return _err("duplicate_category_reference", catalog_id, record_id, "%s.categoryReferences[%d].categoryId" % [path, i])
				seen[cat] = true
		RIVAL_TEAMS:
			if item["primaryColor"] == item["secondaryColor"]:
				return _err("same_colors", catalog_id, record_id, path + ".secondaryColor")
	return Result.success(null)


static func _decode_object(catalog_id: String, record_id: String, value: Variant, fields: Dictionary, path: String) -> Result:
	if typeof(value) != TYPE_DICTIONARY:
		return _err("record_not_object", catalog_id, record_id, path)
	var obj: Dictionary = value
	var rid := record_id
	if rid == "" and obj.has("id") and StableId.is_valid(obj["id"]):
		rid = obj["id"]
	for key in obj.keys():
		if typeof(key) != TYPE_STRING:
			return _err("key_not_string", catalog_id, rid, path)
		if not fields.has(key):
			return _err("unexpected_field", catalog_id, rid, "%s.%s" % [path, _safe_key(key)])
	var out: Dictionary = {}
	for field: String in fields.keys():
		var field_path := "%s.%s" % [path, field]
		if not obj.has(field):
			if fields[field].get("optional", false):
				continue
			return _err("missing_field", catalog_id, rid, field_path)
		var decoded := _decode_value(catalog_id, rid, obj[field], fields[field], field_path)
		if not decoded.is_ok:
			return decoded
		out[field] = decoded.value
	# Registro sem campo de motivo só pode ser active.
	for pair: Array in [["status", "blockedBy"], ["finalStatus", "finalBlockedBy"]]:
		if out.has(pair[0]) and (out[pair[0]] == STATUS_DORMANT) == (out.get(pair[1], []) as Array).is_empty():
			return _err("status_blockers_mismatch", catalog_id, rid, "%s.%s" % [path, pair[1]])
	return Result.success(out)


static func _decode_value(catalog_id: String, record_id: String, v: Variant, spec: Dictionary, path: String) -> Result:
	var t: String = spec["type"]
	match t:
		"id":
			if typeof(v) != TYPE_STRING:
				return _err("wrong_type", catalog_id, record_id, path)
			return Result.success(v)
		"name":
			var problem := check_name(v)
			if problem != "":
				return _err(problem, catalog_id, record_id, path)
			return Result.success(v)
		"int":
			if typeof(v) != TYPE_INT:
				return _err("wrong_type", catalog_id, record_id, path)
			if v < int(spec["min"]) or v > int(spec["max"]):
				return _err("out_of_range", catalog_id, record_id, path)
			return Result.success(v)
		"bool":
			if typeof(v) != TYPE_BOOL:
				return _err("wrong_type", catalog_id, record_id, path)
			return Result.success(v)
		"money":
			return _decode_money(catalog_id, record_id, v, spec, path)
		"enum":
			if typeof(v) != TYPE_STRING:
				return _err("wrong_type", catalog_id, record_id, path)
			if not (spec["values"] as Array).has(v):
				return _err("invalid_enum", catalog_id, record_id, path)
			return Result.success(v)
		"iso_alpha2":
			if typeof(v) != TYPE_STRING:
				return _err("wrong_type", catalog_id, record_id, path)
			if _iso_pattern.search(v) == null:
				return _err("invalid_iso_code", catalog_id, record_id, path)
			return Result.success(v)
		"color":
			if typeof(v) != TYPE_STRING:
				return _err("wrong_type", catalog_id, record_id, path)
			return Result.success(v) if _color_pattern.search(v) != null else _err("invalid_color", catalog_id, record_id, path)
		"ref":
			if v == null:
				if spec["nullable"]:
					return Result.success(null)
				return _err("null_not_allowed", catalog_id, record_id, path)
			if typeof(v) != TYPE_STRING:
				return _err("wrong_type", catalog_id, record_id, path)
			var problem := check_record_id(v, spec["prefix"])
			if problem != "":
				return _err("invalid_reference", catalog_id, record_id, path)
			return Result.success(v)
		"color_slots":
			if typeof(v) != TYPE_ARRAY:
				return _err("wrong_type", catalog_id, record_id, path)
			var arr: Array = v
			if arr.size() != COLOR_SLOTS.size():
				return _err("invalid_color_slots", catalog_id, record_id, path)
			for i in arr.size():
				if typeof(arr[i]) != TYPE_STRING or arr[i] != COLOR_SLOTS[i]:
					return _err("invalid_color_slots", catalog_id, record_id, path)
			return Result.success(COLOR_SLOTS.duplicate())
		"object_array":
			if typeof(v) != TYPE_ARRAY:
				return _err("wrong_type", catalog_id, record_id, path)
			var arr: Array = v
			if arr.size() < int(spec["min_items"]) or arr.size() > int(spec["max_items"]):
				return _err("wrong_item_count", catalog_id, record_id, path)
			var out: Array = []
			for i in arr.size():
				var decoded := _decode_object(catalog_id, record_id, arr[i], spec["fields"], "%s[%d]" % [path, i])
				if not decoded.is_ok:
					return decoded
				out.append(decoded.value)
			return Result.success(out)
		"object":
			return _decode_object(catalog_id, record_id, v, spec["fields"], path)
		"list":
			return _decode_list(catalog_id, record_id, v, spec, path)
		"fixed_list":
			if typeof(v) != TYPE_ARRAY:
				return _err("wrong_type", catalog_id, record_id, path)
			var expected: Array = spec["values"]
			# Tipo elemento a elemento: no Godot 4.7, &"a" == "a".
			if (v as Array).size() != expected.size() or not (v as Array).all(func(e: Variant) -> bool: return typeof(e) == TYPE_STRING) \
					or v != expected:
				return _err("invalid_fixed_list", catalog_id, record_id, path)
			return Result.success(expected.duplicate())
		"decision", "blocker":
			if typeof(v) != TYPE_STRING:
				return _err("wrong_type", catalog_id, record_id, path)
			if (_decision_pattern if t == "decision" else _blocker_pattern).search(v) == null:
				return _err("invalid_decision_id", catalog_id, record_id, path)
			return Result.success(v)
	return _err("unknown_field_type", catalog_id, record_id, path)


## Lista homogênea de valores do esquema `of`, com tamanho limitado e, se
## `distinct`, sem repetição.
static func _decode_list(catalog_id: String, record_id: String, v: Variant, spec: Dictionary, path: String) -> Result:
	if typeof(v) != TYPE_ARRAY:
		return _err("wrong_type", catalog_id, record_id, path)
	var arr: Array = v
	if arr.size() < int(spec["min_items"]) or arr.size() > int(spec["max_items"]):
		return _err("wrong_item_count", catalog_id, record_id, path)
	var out: Array = []
	for i in arr.size():
		var decoded := _decode_value(catalog_id, record_id, arr[i], spec["of"], "%s[%d]" % [path, i])
		if not decoded.is_ok:
			return decoded
		if spec.get("distinct", false) and out.has(decoded.value):
			return _err("duplicate_value", catalog_id, record_id, "%s[%d]" % [path, i])
		out.append(decoded.value)
	return Result.success(out)


## Combinações proibidas de um país (CONT-002 §1): cada par usa nomes das listas
## e aparece uma vez, e todo prenome mantém algum sobrenome para o sorteio.
static func _check_forbidden_names(catalog_id: String, record_id: String, item: Dictionary, path: String) -> Result:
	var forbidden := {}
	for given: String in item["givenNames"]:
		forbidden[given] = {}
	var pairs: Array = item["forbiddenCombinations"]
	for i in pairs.size():
		var given: String = pairs[i]["given"]
		var family: String = pairs[i]["family"]
		if not forbidden.has(given):
			return _err("name_not_in_library", catalog_id, record_id, "%s[%d]" % [path, i])
		var families := family_names_for(item, given)
		if not families.has(family):
			return _err("name_not_in_library", catalog_id, record_id, "%s[%d]" % [path, i])
		if forbidden[given].has(family):
			return _err("duplicate_value", catalog_id, record_id, "%s[%d]" % [path, i])
		forbidden[given][family] = true
		if forbidden[given].size() == families.size():
			return _err("given_name_without_family", catalog_id, record_id, "%s[%d]" % [path, i])
	return Result.success(null)


## Os sobrenomes que valem para o prenome (CONT-002 §1): a forma feminina, onde
## o país a tem, para os prenomes da segunda metade da lista.
static func family_names_for(item: Dictionary, given: String) -> Array:
	var given_names: Array = item["givenNames"]
	var feminine: bool = given_names.find(given) >= given_names.size() / 2
	return item["familyNamesFeminine"] if feminine and item.has("familyNamesFeminine") else item["familyNames"]


## Dinheiro físico: string decimal canônica de int64 em centavos (DEV-004 §3).
## Número JSON, sinal "+", "-0", zeros à esquerda, separadores, espaços e
## overflow são rejeitados. Retorno lógico: int (TYPE_INT).
static func _decode_money(catalog_id: String, record_id: String, v: Variant, spec: Dictionary, path: String) -> Result:
	if typeof(v) != TYPE_STRING:
		return _err("money_not_string", catalog_id, record_id, path)
	var parsed := Int64.parse_canonical_string(v)
	if not parsed.is_ok:
		return _err("money_overflow" if parsed.code == Result.OVERFLOW else "money_not_canonical", catalog_id, record_id, path)
	var cents := Money.from_cents(parsed.value, false)
	if not cents.is_ok:
		return _err("money_negative", catalog_id, record_id, path)
	if spec.get("positive", false) and cents.value == 0:
		return _err("money_not_positive", catalog_id, record_id, path)
	return Result.success(cents.value)


## Nome de exibição: String não vazia, até MAX_NAME_LENGTH caracteres, sem
## espaços nas pontas e sem caracteres de controle (C0, DEL, C1) nem
## separadores de linha/parágrafo Unicode. Acentos e demais letras são válidos.
## Devolve "" se válido, ou o motivo.
static func check_name(v: Variant) -> String:
	if typeof(v) != TYPE_STRING:
		return "wrong_type"
	var s: String = v
	if s.is_empty():
		return "empty_name"
	if s.length() > MAX_NAME_LENGTH:
		return "name_too_long"
	if s.strip_edges() != s:
		return "name_outer_whitespace"
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 0x20 or (c >= 0x7F and c <= 0x9F) or c == 0x2028 or c == 0x2029:
			return "name_control_character"
	return ""


static func _safe_key(key: Variant) -> String:
	# Chave desconhecida vem do arquivo: o diagnóstico mostra só uma forma segura.
	if typeof(key) == TYPE_STRING and StableId.is_valid(key) and (key as String).length() <= 64:
		return key
	return "<chave inválida>"


static func _err(reason: String, catalog_id: String, record_id: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {
		"reason": reason, "catalogId": catalog_id, "recordId": record_id, "field": field,
	})
