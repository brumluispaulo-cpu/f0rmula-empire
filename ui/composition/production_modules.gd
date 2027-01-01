extends RefCounted
## Lista ordenada dos descritores de módulos de produção (DEV-011 §4.1).
##
## Cada módulo novo acrescenta aqui UMA linha, com o preload do próprio
## descritor em modules/<id>/. A ordem é a canônica do registro
## (entrega de eventos e carga de seções) e tem de respeitar `dependsOn`: o
## `calendar` consulta os vencimentos dos demais e por isso fica por último.
##
## Módulo que depende do catálogo recebe do descritor um recorte imutável, lido
## aqui: um módulo nunca abre o catálogo (DEV-014 §4.3, B4). O `market` e o `rivals`
## recebem também a fábrica do próprio gerador: módulo não importa `simulation/` (O-01).

const Result := preload("res://core/contracts/result.gd")
const CatalogReaderPort := preload("res://core/contracts/ports/catalog_reader_port.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")
const CostCap := preload("res://core/domain/economy/cost_cap.gd")
const CreditRules := preload("res://core/domain/economy/credit_rules.gd")
const CommercialSlice := preload("res://core/domain/commercial/commercial_slice.gd")
const FacilitySlice := preload("res://core/domain/facilities/facility_slice.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const MarketSlice := preload("res://core/domain/market/market_slice.gd")
const AcademySlice := preload("res://core/domain/academy/academy_slice.gd")
const RivalSlice := preload("res://core/domain/rivals/rival_slice.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")
const CommercialModule := preload("res://modules/commercial/commercial_module.gd")
const EconomyModule := preload("res://modules/economy/economy_module.gd")
const FacilitiesModule := preload("res://modules/facilities/facilities_module.gd")
const PeopleModule := preload("res://modules/people/people_module.gd")
const MarketModule := preload("res://modules/market/market_module.gd")
const AcademyModule := preload("res://modules/academy/academy_module.gd")
const RivalsModule := preload("res://modules/rivals/rivals_module.gd")
const CalendarModule := preload("res://modules/calendar/calendar_module.gd")


## Sucesso: Array de descritores.
static func descriptors(reader: CatalogReaderPort) -> Result:
	var commercial := _commercial_slice(reader)
	if not commercial.is_ok:
		return commercial
	var economy := _economy_slice(reader)
	if not economy.is_ok:
		return economy
	var facilities := _facilities_slice(reader)
	if not facilities.is_ok:
		return facilities
	var people := _people_slice(reader, facilities.value)
	if not people.is_ok:
		return people
	var market := _market_slice(reader, people.value, economy.value)
	if not market.is_ok:
		return market
	var academy := _academy_slice(reader, people.value)
	if not academy.is_ok:
		return academy
	var rivals := _rivals_slice(reader, {"commercial": commercial.value, "economy": economy.value, "facilities": facilities.value,
			"people": people.value, "market": market.value})
	if not rivals.is_ok:
		return rivals
	return Result.success([CommercialModule.descriptor(commercial.value), EconomyModule.descriptor(economy.value),
			FacilitiesModule.descriptor(facilities.value), PeopleModule.descriptor(people.value),
			MarketModule.descriptor(market.value, random_source), AcademyModule.descriptor(academy.value),
			RivalsModule.descriptor(rivals.value, random_source), CalendarModule.descriptor()])


## Gerador no estado dado, exclusivo de quem pede.
static func random_source(state: Dictionary) -> Result:
	var rng := Rng.new()
	var restored := rng.restore_state(state)
	return Result.success(rng) if restored.is_ok else restored


static func _commercial_slice(reader: CatalogReaderPort) -> Result:
	var payloads := _payloads(reader, [CatalogSchema.SPONSOR_SLOTS, CatalogSchema.COMMERCIAL_REFERENCES, CatalogSchema.REPUTATION,
			CatalogSchema.SPONSORS])
	return payloads if not payloads.is_ok else CommercialSlice.build.callv(payloads.value)


static func _facilities_slice(reader: CatalogReaderPort) -> Result:
	var payloads := _payloads(reader, [CatalogSchema.FACILITIES, CatalogSchema.FACILITY_LEVELS, CatalogSchema.FACILITY_POLICY,
			CatalogSchema.FACILITY_CAPACITIES, CatalogSchema.CATEGORIES])
	return payloads if not payloads.is_ok else FacilitySlice.build.callv(payloads.value)


static func _people_slice(reader: CatalogReaderPort, facilities: Dictionary) -> Result:
	var payloads := _payloads(reader, [CatalogSchema.STAFF_FUNCTIONS, CatalogSchema.STAFF_SALARY_REFERENCES, CatalogSchema.CONTRACT_RULES,
			CatalogSchema.FACILITY_CAPACITIES, CatalogSchema.COUNTRIES])
	if not payloads.is_ok:
		return payloads
	var drivers := _payloads(reader, [CatalogSchema.DRIVER_ATTRIBUTES, CatalogSchema.DRIVER_SALARY_BANDS, CatalogSchema.DRIVER_DEVELOPMENT,
			CatalogSchema.CATEGORIES, CatalogSchema.MARKET_RULES, CatalogSchema.ACADEMY, CatalogSchema.RIVAL_TEAMS])
	if not drivers.is_ok:
		return drivers
	return PeopleSlice.build.callv(payloads.value + [facilities, {"attributes": drivers.value[0], "bands": drivers.value[1],
			"development": drivers.value[2], "categories": drivers.value[3], "market": drivers.value[4], "academy": drivers.value[5]},
			drivers.value[6]])


## `economy` traz o recorte do teto: diz que tipos de salário contam nele.
static func _market_slice(reader: CatalogReaderPort, people: Dictionary, economy: Dictionary) -> Result:
	var payloads := _payloads(reader, [CatalogSchema.MARKET_RULES, CatalogSchema.PERSON_NAMES, CatalogSchema.REPUTATION,
			CatalogSchema.RIVAL_DECISION_RULES])
	return payloads if not payloads.is_ok else MarketSlice.build.callv(payloads.value + [people, economy])


static func _academy_slice(reader: CatalogReaderPort, people: Dictionary) -> Result:
	var payloads := _payloads(reader, [CatalogSchema.ACADEMY])
	return payloads if not payloads.is_ok else AcademySlice.build(payloads.value[0], people)


## `rules`: os recortes dos outros módulos, que valem também para as rivais.
static func _rivals_slice(reader: CatalogReaderPort, rules: Dictionary) -> Result:
	var payloads := _payloads(reader, [CatalogSchema.RIVAL_TEAMS, CatalogSchema.RIVAL_WORLD_RULES, CatalogSchema.INVESTORS,
			CatalogSchema.INVESTOR_PROFILES, CatalogSchema.FACILITIES, CatalogSchema.RIVAL_DECISION_RULES])
	return payloads if not payloads.is_ok else RivalSlice.build.callv(payloads.value + [rules])


static func _economy_slice(reader: CatalogReaderPort) -> Result:
	var payloads := _payloads(reader, [CatalogSchema.CATEGORIES, CatalogSchema.COST_CAP_SCOPE, CatalogSchema.CREDIT])
	if not payloads.is_ok:
		return payloads
	var cost_cap := CostCap.slice_from(payloads.value[0], payloads.value[1])
	if not cost_cap.is_ok:
		return cost_cap
	var credit := CreditRules.slice_from(payloads.value[2])
	if not credit.is_ok:
		return credit
	var slice: Dictionary = cost_cap.value.merged({"credit": credit.value})
	slice.make_read_only()
	return Result.success(slice)


## Payloads lógicos dos catálogos pedidos, na ordem.
static func _payloads(reader: CatalogReaderPort, ids: Array) -> Result:
	var out: Array = []
	for id: String in ids:
		var catalog := reader.read_catalog(id)
		if not catalog.is_ok:
			return catalog
		out.append(catalog.value["payload"])
	return Result.success(out)
