extends RefCounted
## Recorte imutável do catálogo que o módulo `market` recebe no descritor
## (DEV-019+020 §4.6). Puro. Nenhum número da regra fica no código (029F.24).
##
## {functionIds: em `order`, countries: [{countryId, given, family}] em ordem do
##  texto, freePerBand, minAge, maxAge, minSeasons, maxSeasons, insideCap: {tipo: bool},
##  drivers: {bands: [{bandId, minValue, maxValue}] em ordem, freePerBand, minAge, maxAge,
##   minPotentialGain, maxPotentialGain, uncertainty, attributes: quantos, asking: {bandId: {papel: centavos}}},
##  youths: {count, minAge, maxAge, minValue, maxValue, e os quatro de `drivers` que os atributos leem},
##  teamOrder: {teamId: posição no catálogo}, das rivais, replenish: {staffPerFunction,
##   drivers}, os totais em que a reposição para (DEV-025B §4.6),
##  scoring: {ratioLimitBp, perRatioBp, perReputationTenth, perSeason, factorMinBp, factorSpan}}

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const PersonNames := preload("res://core/domain/people/person_names.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const CostCap := preload("res://core/domain/economy/cost_cap.gd")

const _STAFF_RULES := "market_rules:"
const _DRIVER_RULES := "driver_market_rules:"
const _YOUTH_RULES := "youth_market_rules:"
const ACTIVE := "active"
const TENTHS_PER_POINT := 10
## Escala do escore: peso × 10, dividido pelo máximo da parcela (O-02).
const SCALE := 10


## `people` é o recorte do módulo `people`; `cost_cap`, o de CostCap.slice_from;
## `decisions`, o catálogo das decisões das rivais, que tem os totais da reposição.
static func build(rules: Dictionary, names: Dictionary, reputation: Dictionary, decisions: Dictionary, people: Dictionary, cost_cap: Dictionary) -> Result:
	var r := _of_kind(rules, _STAFF_RULES)
	var d := _of_kind(rules, _DRIVER_RULES)
	var y := _of_kind(rules, _YOUTH_RULES)
	var policy: Dictionary = decisions["items"][0]
	for rule: Dictionary in [r, d, y, policy]:
		if rule["status"] != ACTIVE:
			return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "market_rules_unsupported", "field": rule["id"]})
	var top: int = (reputation["items"] as Array).filter(func(i: Dictionary) -> bool:
		return i.has("commercialMultiplierPerPointBp"))[0]["maximum"] * TENTHS_PER_POINT
	var scoring := {"ratioLimitBp": r["offerRatioLimitBp"], "factorMinBp": r["factorMinBp"], "factorSpan": r["factorMaxBp"] - r["factorMinBp"] + 1}
	for part: Array in [["perRatioBp", "salaryWeightBp", r["offerRatioLimitBp"]], ["perReputationTenth", "reputationWeightBp", top],
			["perSeason", "durationWeightBp", people["maxSeasons"]]]:
		if r[part[1]] * SCALE % int(part[2]) != 0:
			return Result.failure(Result.INVALID_STATE, {"reason": "score_not_exact", "field": part[1]})
		scoring[part[0]] = r[part[1]] * SCALE / int(part[2])
	var inside := {PeopleSlice.KIND_DRIVER: CostCap.is_inside(cost_cap, PeopleSlice.KIND_DRIVER)}
	for row: Dictionary in people["functions"].values():
		inside[row["kind"]] = CostCap.is_inside(cost_cap, row["kind"])
	var order := {}
	for team_id: String in people["rivalCategories"]:
		order[team_id] = order.size()
	var common := {"uncertainty": people["drivers"]["uncertainty"], "attributes": people["drivers"]["attributeIds"].size()}
	var slice := {"functionIds": people["functionIds"].duplicate(), "countries": PersonNames.libraries(names), "freePerBand": r["freePerBand"],
			"minAge": r["minAge"], "maxAge": r["maxAge"], "minSeasons": people["minSeasons"], "maxSeasons": people["maxSeasons"],
			"insideCap": inside, "scoring": scoring, "teamOrder": order,
			"replenish": {"staffPerFunction": policy["replenishStaffPerFunction"], "drivers": policy["replenishDrivers"]}, "drivers": {"bands": d["attributeRanges"].duplicate(true), "freePerBand": d["freePerBand"],
			"minAge": people["drivers"]["minAge"], "maxAge": d["maxAge"], "minPotentialGain": 0,
			"maxPotentialGain": d["maxPotentialGain"], "asking": people["drivers"]["asking"].duplicate(true)}.merged(common),
			"youths": {"count": y["youths"], "minAge": y["minAge"], "maxAge": y["maxAge"], "minValue": y["minValue"], "maxValue": y["maxValue"],
			"minPotentialGain": y["minPotentialGain"], "maxPotentialGain": y["maxPotentialGain"]}.merged(common)}
	PlainData.seal(slice)
	return Result.success(slice)


static func _of_kind(rules: Dictionary, prefix: String) -> Dictionary:
	return rules["items"].filter(func(i: Dictionary) -> bool: return i["id"].begins_with(prefix))[0]
