extends RefCounted
## Recorte imutável do catálogo que o módulo `market` recebe no descritor
## (DEV-019+020 §4.6). Puro. Nenhum número da regra fica no código (029F.24).
##
## {functionIds: em `order`, countries: [{countryId, given, family}] em ordem do
##  texto, freePerBand, minAge, maxAge, minSeasons, maxSeasons, insideCap: {tipo: bool},
##  scoring: {ratioLimitBp, perRatioBp, perReputationTenth, perSeason, factorMinBp, factorSpan}}

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const CostCap := preload("res://core/domain/economy/cost_cap.gd")

const ACTIVE := "active"
const TENTHS_PER_POINT := 10
## Escala do escore: peso × 10, dividido pelo máximo da parcela (O-02).
const SCALE := 10


## `people` é o recorte do módulo `people`; `cost_cap`, o de CostCap.slice_from.
static func build(rules: Dictionary, names: Dictionary, reputation: Dictionary, people: Dictionary, cost_cap: Dictionary) -> Result:
	var r: Dictionary = rules["items"][0]
	if r["status"] != ACTIVE:
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "market_rules_unsupported", "field": r["id"]})
	var top: int = (reputation["items"] as Array).filter(func(i: Dictionary) -> bool:
		return i.has("commercialMultiplierPerPointBp"))[0]["maximum"] * TENTHS_PER_POINT
	var scoring := {"ratioLimitBp": r["offerRatioLimitBp"], "factorMinBp": r["factorMinBp"], "factorSpan": r["factorMaxBp"] - r["factorMinBp"] + 1}
	for part: Array in [["perRatioBp", "salaryWeightBp", r["offerRatioLimitBp"]], ["perReputationTenth", "reputationWeightBp", top],
			["perSeason", "durationWeightBp", people["maxSeasons"]]]:
		if r[part[1]] * SCALE % int(part[2]) != 0:
			return Result.failure(Result.INVALID_STATE, {"reason": "score_not_exact", "field": part[1]})
		scoring[part[0]] = r[part[1]] * SCALE / int(part[2])
	var countries := (names["items"] as Array).filter(func(n: Dictionary) -> bool: return n["status"] == ACTIVE).map(
			func(n: Dictionary) -> Dictionary:
				return {"countryId": n["countryId"], "given": n["givenNames"].duplicate(), "family": n["familyNames"].duplicate()})
	countries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["countryId"] < b["countryId"])
	var inside := {}
	for row: Dictionary in people["functions"].values():
		inside[row["kind"]] = CostCap.is_inside(cost_cap, row["kind"])
	var slice := {"functionIds": people["functionIds"].duplicate(), "countries": countries, "freePerBand": r["freePerBand"],
			"minAge": r["minAge"], "maxAge": r["maxAge"], "minSeasons": people["minSeasons"], "maxSeasons": people["maxSeasons"],
			"insideCap": inside, "scoring": scoring}
	PlainData.seal(slice)
	return Result.success(slice)
