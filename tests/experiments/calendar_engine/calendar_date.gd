extends RefCounted

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const DAY := 86400
const YEAR := 365 * DAY
const TURN := 72 * 3600
const DAYS := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]


static func encode(season: Variant, month: Variant, day: Variant, hour: Variant = 0,
		minute: Variant = 0, second: Variant = 0) -> Result:
	for value in [season, month, day, hour, minute, second]:
		if typeof(value) != TYPE_INT:
			return Result.failure(Result.INVALID_ARGUMENT)
	if season < 1 or month < 1 or month > 12 or day < 1 or day > DAYS[month - 1] \
			or hour < 0 or hour >= 24 or minute < 0 or minute >= 60 or second < 0 or second >= 60:
		return Result.failure(Result.INVALID_ARGUMENT)
	var year := Int64.multiply(season - 1, YEAR)
	if not year.is_ok:
		return year
	var offset: int = day - 1
	for index in range(month - 1):
		offset += DAYS[index]
	return Int64.add(year.value, offset * DAY + hour * 3600 + minute * 60 + second)


@warning_ignore("integer_division")
static func decode(instant: Variant) -> Result:
	if typeof(instant) != TYPE_INT or instant < 0:
		return Result.failure(Result.INVALID_ARGUMENT)
	var season: int = instant / YEAR + 1
	var days: int = (instant % YEAR) / DAY
	var month := 0
	while days >= DAYS[month]:
		days -= DAYS[month]
		month += 1
	var rest: int = instant % DAY
	return Result.success([season, month + 1, days + 1, rest / 3600, rest % 3600 / 60, rest % 60])
