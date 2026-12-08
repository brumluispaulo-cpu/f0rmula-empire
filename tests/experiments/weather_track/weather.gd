extends RefCounted
## LAB-014. Transições puras em milionésimos de água (%) e milésimos de °C.

const Result := preload("res://core/contracts/result.gd")
const POINT := 1_000_000
const MAX_WATER := 100 * POINT
const MAX_HORIZON := 86400
const GROUPS := ["seco", "intermediario", "chuva_intensa"]
const ANCHORS := [[0, 10000, 2000, 1000], [20, 8000, 8000, 3000],
	[42, 4000, 10000, 6000], [65, 2000, 8000, 8000], [100, 1000, 3000, 10000]]


@warning_ignore("integer_division")
static func advance(state: Variant, seconds: Variant, rain: Variant, target_mc: Variant, traffic: Variant) -> Result:
	if not _exact_fields(state, ["water", "temp_mc"]) or not _integer(state["water"], 0, MAX_WATER) \
			or not _temperature_valid(state["temp_mc"]) or not _integer(seconds, 0, 3600) \
			or not _climate_valid(rain, target_mc) or not _integer(traffic, 0, 100):
		return Result.failure(Result.INVALID_ARGUMENT)
	var drying := 1000 + 50 * maxi(0, int(target_mc) / 1000) + 100 * int(traffic)
	var net := 1000 * int(rain) - drying
	var water := clampi(state["water"] + seconds * net, 0, MAX_WATER)
	var max_step: int = seconds * 10
	var temp: int = state["temp_mc"] + clampi(target_mc - state["temp_mc"], -max_step, max_step)
	return Result.success({"water": water, "temp_mc": temp})


@warning_ignore("integer_division")
static func suitability(water: Variant) -> Result:
	if not _integer(water, 0, MAX_WATER):
		return Result.failure(Result.INVALID_ARGUMENT)
	var reference := "intermediario"
	if water < 20 * POINT:
		reference = "seco"
	elif water > 65 * POINT:
		reference = "chuva_intensa"
	for index in range(1, ANCHORS.size()):
		var hi: Array = ANCHORS[index]
		var end: int = hi[0] * POINT
		if water > end:
			continue
		var lo: Array = ANCHORS[index - 1]
		var start: int = lo[0] * POINT
		var scores := {}
		for group in range(GROUPS.size()):
			var numerator: int = lo[group + 1] * (end - water) + hi[group + 1] * (water - start)
			scores[GROUPS[group]] = numerator / (end - start)
		return Result.success({"reference": reference, "suitability_bps": scores})
	return Result.failure(Result.INTERNAL_ERROR)


static func weather_at(agenda: Variant, seconds: Variant) -> Result:
	if not _integer(seconds, 0, MAX_HORIZON):
		return Result.failure(Result.INVALID_ARGUMENT)
	return _lookup(agenda, seconds)


static func forecast(agenda: Variant, seconds: Variant, minutes: Variant) -> Result:
	if not _integer(seconds, 0, MAX_HORIZON) or typeof(minutes) != TYPE_INT or minutes not in [15, 30, 60]:
		return Result.failure(Result.INVALID_ARGUMENT)
	return _lookup(agenda, seconds + minutes * 60)


static func _lookup(agenda: Variant, second: int) -> Result:
	if typeof(agenda) != TYPE_ARRAY or agenda.is_empty() or agenda.size() > 64:
		return Result.failure(Result.INVALID_ARGUMENT)
	var end := 0
	var selected := {}
	for block in agenda:
		if not _exact_fields(block, ["start", "duration", "rain", "target_mc"]) \
				or not _integer(block["start"], end, end) or not _integer(block["duration"], 1, MAX_HORIZON - end) \
				or not _climate_valid(block["rain"], block["target_mc"]):
			return Result.failure(Result.INVALID_ARGUMENT)
		end += block["duration"]
		if second >= block["start"] and second < end:
			selected = {"rain": block["rain"], "target_mc": block["target_mc"]}
	return Result.failure(Result.NOT_FOUND) if selected.is_empty() else Result.success(selected)


static func _exact_fields(value: Variant, keys: Array) -> bool:
	if typeof(value) != TYPE_DICTIONARY or value.size() != keys.size():
		return false
	for key in value:
		if typeof(key) != TYPE_STRING or key not in keys:
			return false
	return true


static func _climate_valid(rain: Variant, target_mc: Variant) -> bool:
	return _integer(rain, 0, 100) and _temperature_valid(target_mc)


static func _temperature_valid(value: Variant) -> bool:
	return _integer(value, -20000, 80000)


static func _integer(value: Variant, low: int, high: int) -> bool:
	return typeof(value) == TYPE_INT and value >= low and value <= high
