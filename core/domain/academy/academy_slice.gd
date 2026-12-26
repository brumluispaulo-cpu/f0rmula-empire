extends RefCounted
## Recorte imutável do catálogo que o módulo `academy` recebe no descritor
## (DEV-023+024 §3). Puro.
##
## {feeCents, minAge, maxAge, maxPriorities, compensationBp, watchlistMax, filterMax,
##  attributeIds: em `order`, minEstimate, maxEstimate, capacity: {staffing, byLevel} do FacilitySlice,
##  maxFunded}

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const DriverEstimate := preload("res://core/domain/people/driver_estimate.gd")

const ACTIVE := "active"


## `academy` é o payload do catálogo; `people`, o recorte do módulo `people`.
static func build(academy: Dictionary, people: Dictionary) -> Result:
	var a: Dictionary = academy["items"][0]
	if a["status"] != ACTIVE:
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "academy_rules_unsupported", "field": a["id"]})
	var slice := {"feeCents": a["monthlyFeePerYouthCents"], "minAge": a["minAge"], "maxAge": a["maxAge"],
			"maxPriorities": a["maxPriorityAttributes"], "compensationBp": a["transferCompensationBp"], "watchlistMax": a["academyWatchlistMax"],
			"filterMax": a["academyFilterMaxMinimums"], "attributeIds": people["drivers"]["attributeIds"].duplicate(),
			"minEstimate": DriverEstimate.LOWEST, "maxEstimate": DriverEstimate.HIGHEST, "capacity": people["capacity"].duplicate(true),
			"maxFunded": a["maxFundedYouths"]}
	PlainData.seal(slice)
	return Result.success(slice)
