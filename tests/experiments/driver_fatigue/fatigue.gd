extends RefCounted
## LAB-010. Transições puras em milionésimos de ponto.

const Result := preload("res://core/contracts/result.gd")
const POINT := 1_000_000
const CAP := 100 * POINT
const MAX_METRES := 1_000_000
const MAX_REST_SECONDS := 604_800
const DRIVE_BASE := [20, 60, 100, 140]
const BAND_WIDTH := 20 * POINT
const LOSS_ANCHORS := [0, 0, 50, 150, 300, 500]


@warning_ignore("integer_division")
static func drive(state: Variant, metres: Variant, aggression: Variant, resistance: Variant,
		weather: Variant, track: Variant) -> Result:
	if not _in_range(state, CAP) or not _in_range(metres, MAX_METRES) \
			or not _in_range(aggression, 5) or aggression == 0 or not _in_range(resistance, 100) \
			or not _in_range(weather, 100) or not _in_range(track, 100):
		return Result.failure(Result.INVALID_ARGUMENT)
	var r: int = resistance
	var c: int = weather
	var p: int = track
	var rate: int
	if aggression == 1:
		rate = -(50 + r) + (c + p) / 10
	else:
		rate = DRIVE_BASE[aggression - 2] + (100 - r) / 2 + c / 4 + p / 4
	return Result.success(clampi(state + metres * rate, 0, CAP))


static func rest(state: Variant, seconds: Variant, resistance: Variant) -> Result:
	if not _in_range(state, CAP) or not _in_range(seconds, MAX_REST_SECONDS) or not _in_range(resistance, 100):
		return Result.failure(Result.INVALID_ARGUMENT)
	return Result.success(maxi(0, state - seconds * (300 + 3 * resistance)))


@warning_ignore("integer_division")
static func assessment(state: Variant) -> Result:
	if not _in_range(state, CAP):
		return Result.failure(Result.INVALID_ARGUMENT)
	var band := mini(4, int(state) / BAND_WIDTH)
	var offset: int = state - band * BAND_WIDTH
	var low: int = LOSS_ANCHORS[band]
	var high: int = LOSS_ANCHORS[band + 1]
	var loss := low + (high - low) * offset / BAND_WIDTH
	var alert := "normal"
	if state >= 80 * POINT:
		alert = "critico"
	elif state >= 60 * POINT:
		alert = "atencao"
	return Result.success({"loss_bps": loss, "alert": alert})


static func _in_range(value: Variant, maximum: int) -> bool:
	return typeof(value) == TYPE_INT and value >= 0 and value <= maximum
