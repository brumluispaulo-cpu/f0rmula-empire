extends RefCounted
## LAB-018. Pontuação interna relativa de um setor, sem unidade esportiva.

const Result := preload("res://core/contracts/result.gd")
const DIMENSIONS := ["power_speed", "acceleration", "aero", "braking", "mechanical_grip"]
const CONTROLS := ["setup", "strategy", "experience_adaptation"]
const MODIFIERS := ["tyres", "weather", "fuel", "fatigue", "damage"]
const SCALE := 10000


@warning_ignore("integer_division")
static func evaluate(weights: Variant, components: Variant, driver: Variant, controls: Variant,
		modifiers: Variant, gap_ms: Variant) -> Result:
	if not _valid_vector(weights, DIMENSIONS, 100) or not _valid_vector(components, DIMENSIONS, SCALE) \
			or not _valid_vector(driver, DIMENSIONS, SCALE) or not _valid_vector(controls, CONTROLS, SCALE) \
			or not _valid_vector(modifiers, MODIFIERS, SCALE) \
			or (gap_ms != null and not _integer(gap_ms, 3_600_000)):
		return Result.failure(Result.INVALID_ARGUMENT)
	var total := 0
	var component_num := 0
	var driver_num := 0
	for dimension in DIMENSIONS:
		var weight: int = weights[dimension]
		total += weight
		component_num += weight * int(components[dimension])
		driver_num += weight * int(driver[dimension])
	if total != 100:
		return Result.failure(Result.INVALID_ARGUMENT)
	var base_num: int = 50 * component_num + 25 * driver_num \
		+ 100 * (10 * controls["setup"] + 10 * controls["strategy"] + 5 * controls["experience_adaptation"])
	var base := base_num / SCALE
	var score := base
	var stages := {}
	for modifier in MODIFIERS:
		score = score * int(modifiers[modifier]) / SCALE
		stages[modifier] = score
	var dirty_air: bool = gap_ms != null and gap_ms <= 1000
	if dirty_air:
		score = score * 9800 / SCALE
	return Result.success({"component_num": component_num, "driver_num": driver_num,
		"base_num": base_num, "base_bps": base, "after_modifiers": stages,
		"dirty_air": dirty_air, "score_bps": score})


static func _valid_vector(vector: Variant, keys: Array, maximum: int) -> bool:
	if typeof(vector) != TYPE_DICTIONARY or vector.size() != keys.size():
		return false
	for key in vector:
		if typeof(key) != TYPE_STRING or key not in keys or not _integer(vector[key], maximum):
			return false
	return true


static func _integer(value: Variant, maximum: int) -> bool:
	return typeof(value) == TYPE_INT and value >= 0 and value <= maximum
