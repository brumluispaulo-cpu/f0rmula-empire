extends RefCounted
## Recorte imutável do catálogo que o módulo `people` recebe no descritor
## (DEV-019+020): só o que as regras leem. Puro.
##
## {functionIds: em `order`, departmentIds: em `order`,
##  functions: {functionId: {departmentId, kind, groupId, bandCents: [5 valores, faixa 1 = índice 0]}},
##  groups: [{groupId, functionIds}], na ordem das funções,
##  capacity: {staffing, byLevel}, do FacilitySlice, countryIds: {countryId: true},
##  minSeasons, maxSeasons, terminationPenaltyBp,
##  drivers: {attributeIds: em `order`, bandIds: em `order`, asking: {bandId: {titular, reserve}},
##   uncertainty: pontos de desvio, minAge, slots: {categoryId: {titular, reserve}},
##   centres: de driver_band.gd, youth: {minAge, maxAge}, development: regras de evolution.gd},
##  rivalCategories: {teamId: categoryId}, das rivais do catálogo}

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const Money := preload("res://core/domain/values/money.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const StaffVacancies := preload("res://core/domain/people/staff_vacancies.gd")

const ACTIVE := "active"
const BANDS := 5
const _DEPARTMENT := "department:"
const _ENGINEERING := "department:engineering"
const _MANUFACTURING := "department:manufacturing"
const _SPORTING := "department:sporting_operations"
const _DRIVERS := "department:driver_development"
## Salários dentro do teto (029A.27); os demais departamentos ficam fora.
const CAPPED_DEPARTMENTS: Array[String] = [_ENGINEERING, _MANUFACTURING, _SPORTING]
const KIND_CAPPED := "salary_capped"
const KIND_OTHER := "salary_other"
const KIND_DRIVER := "salary_driver"
const BP := 10000
const _LEARNING := "driver_attribute:learning"
const _DRIVER_BAND := "driver_salary_band:"
const _BAND_FIELDS: Array[String] = ["initialMonthlyCents", "band2MonthlyCents", "intermediateMonthlyCents", "band4MonthlyCents",
		"specialistMonthlyCents"]


## Recebe os payloads lógicos dos catálogos, já validados pelo leitor, e o
## recorte das instalações. `driver_catalogs`: {attributes, bands, development,
## categories, market, academy}. `rival_teams`: sem ele, só a equipe do jogador
## pode ter contratos.
static func build(functions: Dictionary, salaries: Dictionary, contracts: Dictionary, capacities: Dictionary, countries: Dictionary,
		facility_slice: Dictionary, driver_catalogs: Dictionary, rival_teams: Dictionary = {"items": []}) -> Result:
	var staffing: Dictionary = (capacities["items"] as Array).filter(func(i: Dictionary) -> bool: return i.has("garageDepartmentId"))[0]
	var terms: Dictionary = contracts["items"][0]
	for rule: Dictionary in [staffing, terms]:
		if rule["status"] != ACTIVE:
			return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "people_rules_unsupported", "field": rule["id"]})
	var drivers := _drivers(driver_catalogs)
	if not drivers.is_ok:
		return drivers
	var group_of := {_ENGINEERING: StaffVacancies.RESEARCH, _MANUFACTURING: StaffVacancies.FACTORY, staffing["garageDepartmentId"]: StaffVacancies.GARAGE,
			_DRIVERS: StaffVacancies.TRAINING_CENTER}
	for department: String in staffing["headquartersSharedBy"]:
		group_of[department] = StaffVacancies.HEADQUARTERS
	var bands := {}
	for s: Dictionary in salaries["items"]:
		bands[s["functionId"]] = _BAND_FIELDS.map(func(field: String) -> int: return s[field])
	var rows := {}
	var groups := {}
	for f: Dictionary in _ordered(functions["items"], false):
		var department: String = f["departmentId"]
		if not group_of.has(department):
			return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "department_without_vacancies", "field": department})
		rows[f["id"]] = {"departmentId": department, "kind": KIND_CAPPED if CAPPED_DEPARTMENTS.has(department) else KIND_OTHER,
				"groupId": group_of[department], "bandCents": bands[f["id"]]}
		if not groups.has(group_of[department]):
			groups[group_of[department]] = []
		groups[group_of[department]].append(f["id"])
	var country_ids := {}
	for c: Dictionary in countries["items"]:
		country_ids[c["id"]] = true
	var rival_categories := {}
	for t: Dictionary in rival_teams["items"]:
		rival_categories[t["id"]] = t["categoryId"]
	var slice := {
		"functionIds": rows.keys(),
		"departmentIds": _ordered(functions["items"], true).map(func(d: Dictionary) -> String: return d["id"]),
		"functions": rows,
		"groups": groups.keys().map(func(id: String) -> Dictionary: return {"groupId": id, "functionIds": groups[id]}),
		"capacity": {"staffing": facility_slice["staffing"].duplicate(), "byLevel": facility_slice["byLevel"].duplicate(true)},
		"countryIds": country_ids,
		"minSeasons": terms["minSeasons"],
		"maxSeasons": terms["maxSeasons"],
		"terminationPenaltyBp": terms["terminationPenaltyBp"],
		"drivers": drivers.value,
		"rivalCategories": rival_categories,
	}
	PlainData.seal(slice)
	return Result.success(slice)


## Salário de referência da faixa (029B.18 e .19). Na temporada 1, é o pedido (H3).
static func reference_cents(slice: Dictionary, function_id: String, band: int) -> int:
	return slice["functions"][function_id]["bandCents"][band - 1]


## Salário pedido por papel: o da faixa para o titular e a parte da reserva
## (029D.03), arredondada ao centavo.
static func _drivers(catalogs: Dictionary) -> Result:
	var bands: Array = _by_order(catalogs["bands"]["items"].filter(func(i: Dictionary) -> bool: return i["id"].begins_with(_DRIVER_BAND)))
	var policy: Dictionary = catalogs["bands"]["items"].filter(func(i: Dictionary) -> bool: return i.has("reserveShareBp"))[0]
	var development: Dictionary = catalogs["development"]["items"].filter(func(i: Dictionary) -> bool: return i.has("potentialUncertaintyPoints"))[0]
	var ranges: Dictionary = catalogs["market"]["items"].filter(func(i: Dictionary) -> bool: return i.has("attributeRanges"))[0]
	var academy: Dictionary = catalogs["academy"]["items"][0]
	for rule: Dictionary in [policy, development, ranges, academy]:
		if rule["status"] != ACTIVE:
			return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "people_rules_unsupported", "field": rule["id"]})
	var asking := {}
	for b: Dictionary in bands:
		var reserve := Money.apply_ratio(b["titularMonthlyCents"], policy["reserveShareBp"], BP, Money.ROUND_HALF_AWAY_FROM_ZERO)
		if not reserve.is_ok:
			return reserve
		asking[b["id"]] = {Roster.TITULAR: b["titularMonthlyCents"], Roster.RESERVE: reserve.value}
	var slots := {}
	for c: Dictionary in catalogs["categories"]["items"]:
		slots[c["id"]] = {Roster.TITULAR: c["titularSlotsPerTeam"], Roster.RESERVE: c["reserveSlotsPerTeam"]}
	var attributes := _by_order(catalogs["attributes"]["items"])
	return Result.success({"attributeIds": attributes.map(func(a: Dictionary) -> String: return a["id"]),
			"bandIds": asking.keys(), "asking": asking, "uncertainty": development["potentialUncertaintyPoints"],
			"minAge": development["minimumAgeMainCategories"], "slots": slots,
			"centres": ranges["attributeRanges"].map(func(r: Dictionary) -> Dictionary: return {"bandId": r["bandId"], "twice": r["minValue"] + r["maxValue"]}),
			"youth": {"minAge": academy["minAge"], "maxAge": academy["maxAge"]}, "development": _development(development, attributes, catalogs["development"]["items"])})


## Regras de evolution.gd (DEV-023+024 §4.4 e §4.6).
static func _development(policy: Dictionary, attributes: Array, items: Array) -> Dictionary:
	var ids := attributes.map(func(a: Dictionary) -> String: return a["id"])
	return {"limits": _by_order(items.filter(func(i: Dictionary) -> bool: return i.has("maxAnnualGainPoints"))).map(
				func(l: Dictionary) -> Dictionary: return {"minAge": l["minAge"], "points": l["maxAnnualGainPoints"]}),
			"learningIndex": ids.find(_LEARNING), "learningBase": policy["learningFactorBaseBp"], "learningSlope": policy["learningFactorSlopeBp"],
			"priorityWeight": policy["trainingWeightPriorityBp"], "otherWeight": policy["trainingWeightOtherBp"],
			"nearFloor": policy["nearPotentialFloorBp"], "nearStep": BP / int(policy["nearPotentialFullDistance"]),
			"declineIndexes": range(attributes.size()).filter(func(i: int) -> bool: return attributes[i]["physicalDecline"]),
			"declineFromAge": policy["declineStartAge"], "declineMin": policy["declineMinPoints"], "declineMax": policy["declineMaxPoints"],
			"retirement": policy["retirementCurve"].duplicate()}


## Tipo do salário de um contrato, de funcionário ou de piloto.
static func kind_of(slice: Dictionary, contract: Dictionary) -> String:
	return KIND_DRIVER if contract["role"] != "" else slice["functions"][contract["functionId"]]["kind"]


static func _ordered(items: Array, departments: bool) -> Array:
	return _by_order(items.filter(func(i: Dictionary) -> bool: return (i["id"] as String).begins_with(_DEPARTMENT) == departments))


static func _by_order(items: Array) -> Array:
	var out := items.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	return out
