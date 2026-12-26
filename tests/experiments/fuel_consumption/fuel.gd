extends RefCounted
## LAB-011. A carga parte de µL inteiros. Décimos explícitos preservam F3000/118%.

const Result := preload("res://core/contracts/result.gd")
const CAPACITY_UL := {"F3000": 90_000_000, "F2000": 110_000_000, "F1000": 130_000_000}
const BASE := {"F3000": 24, "F2000": 30, "F1000": 35}
const MODES := [80, 90, 100, 110, 118]
const MAX_METRES := 1_000_000
const RESERVE := 30_000_000 # Décimos de µL.


static func advance(category: Variant, remaining_ul: Variant, mode: Variant, metres: Variant,
		tenths: Variant = 0) -> Result:
	if not _valid(category, remaining_ul, mode, tenths) or not _distance_valid(metres):
		return Result.failure(Result.INVALID_ARGUMENT)
	var rate: int = BASE[category] * MODES[mode - 1]
	var available: int = remaining_ul * 10 + tenths
	var consumed := mini(available, metres * rate)
	return Result.success({"remaining": _volume(available - consumed), "consumed": _volume(consumed),
		"distance": _distance(consumed, rate), "exhausted": consumed == available})


static func autonomy(category: Variant, remaining_ul: Variant, mode: Variant, tenths: Variant = 0) -> Result:
	if not _valid(category, remaining_ul, mode, tenths):
		return Result.failure(Result.INVALID_ARGUMENT)
	return Result.success(_distance(remaining_ul * 10 + tenths, BASE[category] * MODES[mode - 1]))


static func mass_ug(category: Variant, remaining_ul: Variant, tenths: Variant = 0) -> Result:
	if not _valid(category, remaining_ul, 1, tenths):
		return Result.failure(Result.INVALID_ARGUMENT)
	return Result.success((remaining_ul * 10 + tenths) * 75)


static func project(category: Variant, remaining_ul: Variant, mode: Variant, metres: Variant,
		tenths: Variant = 0) -> Result:
	if not _valid(category, remaining_ul, mode, tenths) or not _distance_valid(metres):
		return Result.failure(Result.INVALID_ARGUMENT)
	var residual: int = remaining_ul * 10 + tenths - metres * BASE[category] * MODES[mode - 1]
	var alert := "normal"
	if residual < 0:
		alert = "critico"
	elif residual < RESERVE:
		alert = "reserva"
	return Result.success({"alert": alert, "reserve": _volume(maxi(0, residual))})


static func _valid(category: Variant, ul: Variant, mode: Variant, tenths: Variant) -> bool:
	return typeof(category) == TYPE_STRING and CAPACITY_UL.has(category) \
		and typeof(ul) == TYPE_INT and ul >= 0 and ul <= CAPACITY_UL[category] \
		and typeof(mode) == TYPE_INT and mode >= 1 and mode <= 5 \
		and typeof(tenths) == TYPE_INT and tenths >= 0 and tenths < 10 \
		and (ul < CAPACITY_UL[category] or tenths == 0)


static func _distance_valid(metres: Variant) -> bool:
	return typeof(metres) == TYPE_INT and metres >= 0 and metres <= MAX_METRES


@warning_ignore("integer_division")
static func _volume(amount: int) -> Dictionary:
	return {"ul": amount / 10, "tenths": amount % 10}


@warning_ignore("integer_division")
static func _distance(amount: int, rate: int) -> Dictionary:
	return {"metres": amount / rate, "remainder": _volume(amount % rate), "rate_tenths_ul_per_m": rate}
