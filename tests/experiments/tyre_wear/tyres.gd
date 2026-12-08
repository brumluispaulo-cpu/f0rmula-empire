extends RefCounted
## LAB-013. Estado puro, temperatura em milésimos de °C e desgaste inteiro.

const Result := preload("res://core/contracts/result.gd")
const COMPOUNDS := {
	"macio": [75000, 90000, 105000, 10000, "vermelho"],
	"medio": [120000, 85000, 100000, 9850, "amarelo"],
	"duro": [170000, 80000, 95000, 9700, "branco"],
	"intermediario": [110000, 60000, 85000, null, "verde"],
	"chuva_intensa": [150000, 45000, 75000, null, "azul"],
}
const AGGRESSION := [75, 90, 100, 120, 145]
const USAGE := [70, 85, 100, 120, 145]
const AXLES := ["front", "rear"]
const WEAR_SCALE := 1_000_000
const BPS := 10_000


static func fresh(compound: Variant, front_mc: Variant, rear_mc: Variant) -> Result:
	if not _compound_valid(compound) or not _temperature_valid(front_mc) or not _temperature_valid(rear_mc):
		return Result.failure(Result.INVALID_ARGUMENT)
	return Result.success({"compound": compound,
		"front": {"wear": 0, "temp_mc": front_mc}, "rear": {"wear": 0, "temp_mc": rear_mc}})


## Cada eixo recebe {"conditions_pct": int, "target_mc": int}.
static func advance(state: Variant, metres: Variant, aggression: Variant, usage: Variant, inputs: Variant) -> Result:
	var limit := _validated_limit(state)
	if limit == 0 or not _integer(metres, 0, 1_000_000) or not _integer(aggression, 1, 5) \
			or not _integer(usage, 1, 5) or not _exact_fields(inputs, AXLES):
		return Result.failure(Result.INVALID_ARGUMENT)
	for axle in AXLES:
		var input: Variant = inputs[axle]
		if not _exact_fields(input, ["conditions_pct", "target_mc"]) \
				or not _integer(input["conditions_pct"], 50, 150) or not _temperature_valid(input["target_mc"]):
			return Result.failure(Result.INVALID_ARGUMENT)
	var next := {"compound": state["compound"]}
	var condition := {}
	var scaled_metres: int = metres * AGGRESSION[aggression - 1] * USAGE[usage - 1]
	var thermal_step: int = metres * 10
	for axle in AXLES:
		var current: Dictionary = state[axle]
		var input: Dictionary = inputs[axle]
		var wear := mini(limit, current["wear"] + scaled_metres * input["conditions_pct"])
		var temperature: int = current["temp_mc"]
		temperature += clampi(input["target_mc"] - temperature, -thermal_step, thermal_step)
		next[axle] = {"wear": wear, "temp_mc": temperature}
		condition[axle] = _condition(limit - wear, limit)
	return Result.success({"state": next, "condition_bps": condition})


@warning_ignore("integer_division")
static func assessment(state: Variant) -> Result:
	var limit := _validated_limit(state)
	if limit == 0:
		return Result.failure(Result.INVALID_ARGUMENT)
	var compound: Array = COMPOUNDS[state["compound"]]
	var output := {"dry_base_bps": compound[3], "color": compound[4]}
	var thirty := limit * 30 / 100
	for axle in AXLES:
		var temp: int = state[axle]["temp_mc"]
		var remaining: int = limit - state[axle]["wear"]
		var loss := (limit - remaining) * 500 / (limit - thirty)
		if remaining < thirty:
			loss = 500 + (thirty - remaining) * 1500 / thirty
		var deviation := maxi(0, maxi(compound[1] - temp, temp - compound[2]))
		var alert := "normal"
		if remaining * 100 <= limit * 15:
			alert = "critico"
		elif remaining <= thirty:
			alert = "atencao"
		output[axle] = {"condition_bps": _condition(remaining, limit), "temp_mc": temp,
			"wear_loss_bps": loss, "thermal_loss_bps": mini(1000, deviation / 100),
			"alert": alert, "puncture_risk_high": remaining * 100 < limit * 20}
	return Result.success(output)


@warning_ignore("integer_division")
static func _condition(remaining: int, limit: int) -> int:
	return remaining * BPS / limit


static func _validated_limit(state: Variant) -> int:
	if not _exact_fields(state, ["compound", "front", "rear"]) or not _compound_valid(state["compound"]):
		return 0
	var limit: int = COMPOUNDS[state["compound"]][0] * WEAR_SCALE
	for axle in AXLES:
		var shape: Variant = state[axle]
		if not _exact_fields(shape, ["wear", "temp_mc"]) or not _integer(shape["wear"], 0, limit) \
				or not _temperature_valid(shape["temp_mc"]):
			return 0
	return limit


static func _exact_fields(value: Variant, keys: Array) -> bool:
	if typeof(value) != TYPE_DICTIONARY or value.size() != keys.size():
		return false
	for key in value:
		if typeof(key) != TYPE_STRING or key not in keys:
			return false
	return true


static func _compound_valid(value: Variant) -> bool:
	return typeof(value) == TYPE_STRING and COMPOUNDS.has(value)


static func _temperature_valid(value: Variant) -> bool:
	return _integer(value, -20_000, 180_000)


static func _integer(value: Variant, minimum: int, maximum: int) -> bool:
	return typeof(value) == TYPE_INT and value >= minimum and value <= maximum
