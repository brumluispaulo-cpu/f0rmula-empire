extends RefCounted
## Recorte imutável do catálogo que o módulo `rivals` recebe no descritor (DEV-025A
## §4.1). Puro. As regras de dinheiro, instalações, patrocínio e pessoas leem os
## mesmos recortes do jogador, guardados em `rules`.
##
## {teams: [as linhas do catálogo, em `order`], byId: {teamId: linha},
##  investorIds: {investorId: true}, countryIds: {countryId: true},
##  capital: {perfil do investidor: {categoryId: centavos}},
##  world: {perfil de administração: {occupancyBp, facilityIds: em `order`}},
##  weights: {categoryId: {staff: [pontos-base por faixa], titular: [idem]}},
##  driverBands: [{bandId, minValue, maxValue}], bandIndex: {bandId: posição}, reserveBandsBelow,
##  decisions: {levelsAboveMinimum, maxResearchCenters, staffOffersPerMonth,
##   driverOffersPerMonth, maxWorks, factorMinBp, factorMaxBp, profiles: {perfil de
##   administração: {reserveMonths, offerBonusBp, offerSeasons, comparesContracted,
##   valuesPotential, workWeights: {facilityId: peso}, em `order`}}} (DEV-025B §4.1),
##  rules: {commercial, economy, facilities, people, market}}

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const FacilityCapacity := preload("res://core/domain/facilities/facility_capacity.gd")

const ACTIVE := "active"
const _DECISION_LIMITS: Array[String] = ["levelsAboveMinimum", "maxResearchCenters", "staffOffersPerMonth", "driverOffersPerMonth", "maxWorks",
		"factorMinBp", "factorMaxBp"]
const _PROFILE_RULES: Array[String] = ["reserveMonths", "offerBonusBp", "offerSeasons", "comparesContracted", "valuesPotential"]


## Recebe os payloads lógicos dos catálogos, já validados pelo leitor, e os
## recortes dos outros módulos.
static func build(teams: Dictionary, world: Dictionary, investors: Dictionary, investor_profiles: Dictionary, facilities: Dictionary,
		decisions: Dictionary, rules: Dictionary) -> Result:
	var policy: Dictionary = world["items"][0]
	var rows := _by_order(teams["items"])
	var monthly: Dictionary = decisions["items"][0]
	for rule: Dictionary in [policy, monthly] + rows:
		if rule["status"] != ACTIVE:
			return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "rival_rules_unsupported", "field": rule["id"]})
	var by_id := {}
	for t: Dictionary in rows:
		by_id[t["id"]] = t
	var capital := {}
	for p: Dictionary in investor_profiles["items"]:
		capital[p["id"]] = {}
		for ref: Dictionary in p["categoryReferences"]:
			capital[p["id"]][ref["categoryId"]] = ref["capitalCents"]
	var investor_ids := {}
	for i: Dictionary in investors["items"]:
		investor_ids[i["id"]] = true
	var weights := {}
	for row: Dictionary in policy["bandWeights"]:
		weights[row["categoryId"]] = {"staff": row["staffBp"], "titular": row["titularBp"].map(func(w: Dictionary) -> int: return w["weightBp"])}
	var band_index := {}
	for band: Dictionary in rules["market"]["drivers"]["bands"]:
		band_index[band["bandId"]] = band_index.size()
	var slice := {"teams": rows, "byId": by_id, "investorIds": investor_ids, "capital": capital, "world": _world(policy, facilities["items"]),
			"weights": weights, "driverBands": rules["market"]["drivers"]["bands"], "bandIndex": band_index, "decisions": _decisions(monthly, facilities["items"]), "reserveBandsBelow": policy["reserveBandsBelow"],
			"rules": rules}
	slice = slice.duplicate(true)
	PlainData.seal(slice)
	return Result.success(slice)


## O que cada perfil de administração tem ao nascer: a ocupação das vagas e as
## instalações, na ordem do catálogo.
static func _world(policy: Dictionary, facilities: Array) -> Dictionary:
	var out := {}
	for row: Dictionary in policy["occupancyByProfile"]:
		var profile: String = row["managementProfileId"]
		var ids := _by_order(facilities.filter(func(f: Dictionary) -> bool:
			return f["mandatoryCore"] or policy["initialFacilityIds"].has(f["id"]) \
					or (f["id"] == FacilityCapacity.TRAINING_CENTER and policy["trainingCenterProfileIds"].has(profile))))
		out[profile] = {"occupancyBp": row["occupancyBp"], "facilityIds": ids.map(func(f: Dictionary) -> String: return f["id"])}
	return out


static func _decisions(policy: Dictionary, facilities: Array) -> Dictionary:
	var out := {"profiles": {}}
	for key in _DECISION_LIMITS:
		out[key] = policy[key]
	for p: Dictionary in policy["profiles"]:
		var weights := {}
		for f: Dictionary in _by_order(facilities):
			weights[f["id"]] = p["workWeights"].filter(func(w: Dictionary) -> bool: return w["facilityId"] == f["id"])[0]["weight"]
		out["profiles"][p["managementProfileId"]] = {"workWeights": weights}
		for key in _PROFILE_RULES:
			out["profiles"][p["managementProfileId"]][key] = p[key]
	return out


static func _by_order(items: Array) -> Array:
	var out := items.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	return out
