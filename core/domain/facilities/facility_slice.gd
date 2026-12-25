extends RefCounted
## Recorte imutável do catálogo que o módulo `facilities` recebe no descritor
## (DEV-018): só o que as regras leem. Puro.
##
## {types: {facilityId: {maxLevel, mandatoryCore, buildCents, maintenanceCents}},
##  levels: [{buildBp, days}], índice 0 = nível 1,
##  minimumLevel: {categoryId: nível das obrigatórias}, saleBp, cancelBp,
##  staffing: {headquarters, factory, garage, trainingCenter, trainingCenterMax: vagas},
##  byLevel: [{engineers, youths}], índice 0 = nível 1}

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")

const ACTIVE := "active"
const _CAPACITY := "facility_capacity:"
## Única política implementada (029B.05, 029B.09, 029B.12; F4).
const SUPPORTED_POLICY := {"maintenanceFormulaId": "base_times_operational_level_v1", "buildPaidUpfront": true,
		"previousLevelOperatesDuringUpgrade": true, "status": ACTIVE}
const _RECOVERIES: Array[String] = ["saleRecoveryBp", "cancelRecoveryBp"]


## Recebe os payloads lógicos dos catálogos, já validados pelo leitor.
static func build(facilities: Dictionary, levels: Dictionary, policy: Dictionary, capacities: Dictionary,
		categories: Dictionary) -> Result:
	var rules: Dictionary = policy["items"][0]
	for key: String in SUPPORTED_POLICY:
		if rules[key] != SUPPORTED_POLICY[key]:
			return _unsupported(key)
	for key in _RECOVERIES:
		if rules[key]["status"] != ACTIVE:
			return _unsupported(key)
	var types := {}
	for f: Dictionary in _by(facilities["items"], "order"):
		types[f["id"]] = {"maxLevel": f["maxLevel"], "mandatoryCore": f["mandatoryCore"], "buildCents": f["baseBuildCents"],
				"maintenanceCents": f["baseMonthlyMaintenanceCents"]}
	var minimum := {}
	for c: Dictionary in categories["items"]:
		minimum[c["id"]] = c["minimumCoreFacilityLevel"]
	var per_level: Array = (capacities["items"] as Array).filter(func(i: Dictionary) -> bool: return i["id"].begins_with(_CAPACITY))
	var staff: Dictionary = (capacities["items"] as Array).filter(func(i: Dictionary) -> bool: return not i["id"].begins_with(_CAPACITY))[0]
	var slice := {
		"types": types,
		"levels": _by(levels["items"], "level").map(func(l: Dictionary) -> Dictionary:
			return {"buildBp": l["incrementalBuildBp"], "days": l["buildDays"]}),
		"minimumLevel": minimum,
		"saleBp": rules["saleRecoveryBp"]["value"],
		"cancelBp": rules["cancelRecoveryBp"]["value"],
		"staffing": {"headquarters": staff["headquartersStaffPerLevel"], "factory": staff["factoryStaffPerLevel"],
				"garage": staff["garageStaffPerLevel"], "trainingCenter": staff["trainingCenterStaffPerLevel"],
				"trainingCenterMax": staff["trainingCenterMaxStaff"]},
		"byLevel": _by(per_level, "level").map(func(l: Dictionary) -> Dictionary:
			return {"engineers": l["engineersPerCenter"], "youths": mini(l["fundedYouths"], staff["maxFundedYouths"])}),
	}
	PlainData.seal(slice)
	return Result.success(slice)


static func _by(items: Array, field: String) -> Array:
	var out := items.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a[field] < b[field])
	return out


static func _unsupported(field: String) -> Result:
	return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "facility_policy_unsupported", "field": field})
