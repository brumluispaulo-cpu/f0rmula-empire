extends RefCounted
## LAB-012. Núcleo puro, energia em µJ e tempo em ms.

const Result := preload("res://core/contracts/result.gd")
const UJ_PER_WH := 3_600_000_000
const LIMITS := {"F2000": [100_000, 5000], "F1000": [200_000, 10000]}
const MODES := [0, 25, 50, 75, 100]
const FIELDS := ["category", "capacity_wh", "nominal_w", "recovery_w", "discharge_eff", "recovery_eff"]
const MAX_MS := 60_000
const MAX_RECOVERY_W := 200_000


static func initial_charge(unit: Variant) -> Result:
	var capacity := _capacity(unit)
	return Result.success(capacity) if capacity > 0 else Result.failure(Result.INVALID_ARGUMENT)


@warning_ignore("integer_division")
static func discharge(unit: Variant, charge: Variant, mode: Variant, availability: Variant, ms: Variant) -> Result:
	var capacity := _capacity(unit)
	if capacity == 0 or not _integer(charge, 0, capacity) or not _integer(mode, 1, 5) \
			or not _integer(availability, 0, 100) or not _integer(ms, 0, MAX_MS):
		return Result.failure(Result.INVALID_ARGUMENT)
	var request_tenths: int = unit["nominal_w"] * MODES[mode - 1] * availability * ms
	var requested := request_tenths / 10
	var efficiency: int = unit["discharge_eff"]
	var useful := mini(requested, int(charge) * efficiency / 100)
	var withdrawn := (useful * 100 + efficiency - 1) / efficiency
	var remaining: int = charge - withdrawn
	return Result.success({"charge_uj": remaining, "requested_uj": requested,
		"requested_remainder_tenths_uj": request_tenths % 10,
		"useful_uj": useful, "withdrawn_uj": withdrawn, "loss_uj": withdrawn - useful,
		"charge_limited": useful < requested, "empty": remaining == 0,
		"unusable_residual_uj": remaining if remaining * efficiency < 100 else 0})


@warning_ignore("integer_division")
static func recover(unit: Variant, charge: Variant, braking: Variant, ms: Variant) -> Result:
	var capacity := _capacity(unit)
	if capacity == 0 or not _integer(charge, 0, capacity) or not _integer(braking, 0, 100) \
			or not _integer(ms, 0, MAX_MS):
		return Result.failure(Result.INVALID_ARGUMENT)
	var capturable: int = unit["recovery_w"] * braking * ms * 10
	var scaled: int = capturable * unit["recovery_eff"]
	var stored := mini(capacity - charge, scaled / 100)
	return Result.success({"charge_uj": charge + stored, "capturable_uj": capturable,
		"stored_uj": stored, "not_stored_uj": capturable - stored,
		"efficiency_remainder_hundredths_uj": scaled % 100})


static func assessment(unit: Variant, charge: Variant) -> Result:
	var capacity := _capacity(unit)
	if capacity == 0 or not _integer(charge, 0, capacity):
		return Result.failure(Result.INVALID_ARGUMENT)
	var alert := "normal"
	if charge * 100 <= capacity * 5:
		alert = "critico"
	elif charge * 100 <= capacity * 20:
		alert = "atencao"
	return Result.success({"alert": alert, "empty": charge == 0})


static func _capacity(unit: Variant) -> int:
	if typeof(unit) != TYPE_DICTIONARY or unit.size() != FIELDS.size():
		return 0
	for key in unit:
		if typeof(key) != TYPE_STRING or key not in FIELDS:
			return 0
	var category: Variant = unit["category"]
	if typeof(category) != TYPE_STRING or not LIMITS.has(category):
		return 0
	var limits: Array = LIMITS[category]
	if not _integer(unit["capacity_wh"], 1, limits[1]) or not _integer(unit["nominal_w"], 1, limits[0]) \
			or not _integer(unit["recovery_w"], 0, MAX_RECOVERY_W) \
			or not _integer(unit["discharge_eff"], 1, 100) or not _integer(unit["recovery_eff"], 0, 100):
		return 0
	return unit["capacity_wh"] * UJ_PER_WH


static func _integer(value: Variant, minimum: int, maximum: int) -> bool:
	return typeof(value) == TYPE_INT and value >= minimum and value <= maximum
