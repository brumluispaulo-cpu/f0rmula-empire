extends RefCounted
## LAB-017. Temperatura geral em m°C, sobrecarga abstrata em milésimos de ponto.

const Result := preload("res://core/contracts/result.gd")
const STATE_FIELDS := ["power_temp_mc", "brake_load_milli"]
const INPUT_FIELDS := ["effort", "ambient_mc", "opening", "efficiency", "radiator", "demand", "resistance"]


static func initial(power_temp_mc: Variant, brake_load_milli: Variant) -> Result:
	if not _integer(power_temp_mc, -20_000, 180_000) or not _integer(brake_load_milli, 0, 100_000):
		return Result.failure(Result.INVALID_ARGUMENT)
	return Result.success({"power_temp_mc": power_temp_mc, "brake_load_milli": brake_load_milli})


@warning_ignore("integer_division")
static func targets(inputs: Variant) -> Result:
	if not _exact_fields(inputs, INPUT_FIELDS) or not _integer(inputs["effort"], 1, 5) \
			or not _integer(inputs["ambient_mc"], -20_000, 50_000) or not _integer(inputs["opening"], 0, 100) \
			or inputs["opening"] % 5 != 0:
		return Result.failure(Result.INVALID_ARGUMENT)
	for name in ["efficiency", "radiator", "demand", "resistance"]:
		if not _integer(inputs[name], 0, 100):
			return Result.failure(Result.INVALID_ARGUMENT)
	var power: int = 100_000 + (inputs["effort"] - 3) * 8000 \
		+ (int(inputs["ambient_mc"]) - 25_000) / 2 + (50 - inputs["efficiency"]) * 200 \
		- (inputs["opening"] - 50) * 150 + (100 - inputs["radiator"]) * 250
	var brake: int = inputs["demand"] * 1200 - inputs["resistance"] * 500
	return Result.success({"power_temp_mc": clampi(power, -20_000, 180_000),
		"brake_load_milli": clampi(brake, 0, 100_000)})


static func advance(state: Variant, ticks: Variant, inputs: Variant) -> Result:
	if not _valid_state(state) or not _integer(ticks, 0, 7200):
		return Result.failure(Result.INVALID_ARGUMENT)
	var target := targets(inputs)
	if not target.is_ok:
		return target
	return Result.success({
		"power_temp_mc": _move(state["power_temp_mc"], target.value["power_temp_mc"], int(ticks) * 25),
		"brake_load_milli": _move(state["brake_load_milli"], target.value["brake_load_milli"], int(ticks) * 100),
	})


@warning_ignore("integer_division")
static func assessment(state: Variant) -> Result:
	if not _valid_state(state):
		return Result.failure(Result.INVALID_ARGUMENT)
	var temperature: int = state["power_temp_mc"]
	var load: int = state["brake_load_milli"]
	var alert := "normal"
	if temperature > 120_000:
		alert = "critico"
	elif temperature > 110_000:
		alert = "atencao"
	var band := "referencia"
	if temperature < 90_000:
		band = "abaixo"
	elif temperature > 110_000:
		band = "acima"
	return Result.success({"power_temp_mc": temperature, "brake_load": load / 1000,
		"power_loss_bps": mini(2000, maxi(0, temperature - 110_000) / 25),
		"brake_loss_bps": mini(1500, maxi(0, load - 60_000) * 1500 / 40_000),
		"power_alert": alert, "power_band": band})


static func _move(current: int, target: int, limit: int) -> int:
	return current + clampi(target - current, -limit, limit)


static func _valid_state(state: Variant) -> bool:
	return _exact_fields(state, STATE_FIELDS) and _integer(state["power_temp_mc"], -20_000, 180_000) \
		and _integer(state["brake_load_milli"], 0, 100_000)


static func _exact_fields(value: Variant, keys: Array) -> bool:
	if typeof(value) != TYPE_DICTIONARY or value.size() != keys.size():
		return false
	for key in value:
		if typeof(key) != TYPE_STRING or key not in keys:
			return false
	return true


static func _integer(value: Variant, minimum: int, maximum: int) -> bool:
	return typeof(value) == TYPE_INT and value >= minimum and value <= maximum
