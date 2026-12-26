extends RefCounted
## LAB-016. Sorteios injetados e exposição inteira por janela de 1 km.

const Result := preload("res://core/contracts/result.gd")
const COMPONENTS := ["asa_dianteira", "asa_traseira", "assoalho", "sidepods", "cobertura_motor",
	"motor", "ers", "turbo", "cambio", "escapamento", "chassi", "suspensao_dianteira",
	"suspensao_traseira", "freios", "radiador"]
const POWERTRAIN := ["motor", "ers", "turbo", "cambio", "escapamento", "radiador"]
const WINDOW := 1000
const MAX_RATE := 100_000
const MAX_WINDOWS := 1_000_000
const PROFILE_FIELDS := ["component", "reliability", "condition_bps", "effort", "temp_mc", "brake_load"]
const STATE_FIELDS := ["metres_in_window", "exposure", "outcome", "windows"]


static func initial_state() -> Dictionary:
	return {"metres_in_window": 0, "exposure": 0, "outcome": "none", "windows": 0}


@warning_ignore("integer_division")
static func rate(profile: Variant) -> Result:
	if not _exact_fields(profile, PROFILE_FIELDS) or typeof(profile["component"]) != TYPE_STRING \
			or profile["component"] not in COMPONENTS or not _integer(profile["reliability"], 0, 100) \
			or not _integer(profile["condition_bps"], 0, 10000) or not _integer(profile["effort"], 1, 5):
		return Result.failure(Result.INVALID_ARGUMENT)
	var component: String = profile["component"]
	var thermal := 0
	if component in POWERTRAIN:
		if not _integer(profile["temp_mc"], -20000, 180000) or profile["brake_load"] != null:
			return Result.failure(Result.INVALID_ARGUMENT)
		thermal = 50 * (maxi(0, int(profile["temp_mc"]) - 110000) / 1000)
	elif component == "freios":
		if not _integer(profile["brake_load"], 0, 100) or profile["temp_mc"] != null:
			return Result.failure(Result.INVALID_ARGUMENT)
		thermal = 10 * int(profile["brake_load"])
	elif profile["temp_mc"] != null or profile["brake_load"] != null:
		return Result.failure(Result.INVALID_ARGUMENT)
	var risk: int = 10 + 10 * (100 - profile["reliability"]) \
		+ (10000 - int(profile["condition_bps"])) / 10 + 100 * (profile["effort"] - 1) + thermal
	return Result.success(mini(MAX_RATE, risk))


@warning_ignore("integer_division")
static func advance(state: Variant, profile: Variant, metres: Variant, rolls: Variant) -> Result:
	if not _valid_state(state) or not _integer(metres, 0, 100_000) or typeof(rolls) != TYPE_ARRAY:
		return Result.failure(Result.INVALID_ARGUMENT)
	var risk := rate(profile)
	if not risk.is_ok:
		return risk
	for roll in rolls:
		if not _integer(roll, 1, 1_000_000):
			return Result.failure(Result.INVALID_ARGUMENT)
	if metres > 0 and profile["condition_bps"] == 0:
		return Result.failure(Result.INVALID_STATE, {"reason": "condicao_zerada"})
	var next: Dictionary = state.duplicate()
	var processed := 0
	var used := 0
	while processed < metres and next["outcome"] == "none":
		var length := mini(metres - processed, WINDOW - int(next["metres_in_window"]))
		next["metres_in_window"] += length
		next["exposure"] += length * int(risk.value)
		processed += length
		if next["metres_in_window"] < WINDOW:
			continue
		if next["windows"] == MAX_WINDOWS:
			return Result.failure(Result.OVERFLOW, {"reason": "limite_de_janelas"})
		if used >= rolls.size():
			return Result.failure(Result.INVALID_ARGUMENT, {"reason": "sorteio_de_ocorrencia_ausente"})
		var incident: bool = rolls[used] <= int(next["exposure"]) / WINDOW
		used += 1
		next["metres_in_window"] = 0
		next["exposure"] = 0
		if incident:
			if used >= rolls.size():
				return Result.failure(Result.INVALID_ARGUMENT, {"reason": "sorteio_de_severidade_ausente"})
			next["outcome"] = "total" if rolls[used] <= 250000 else "partial"
			used += 1
		else:
			next["windows"] += 1
	return Result.success({"state": next, "processed_m": processed, "rolls_consumed": used})


static func _valid_state(state: Variant) -> bool:
	return _exact_fields(state, STATE_FIELDS) and _integer(state["metres_in_window"], 0, WINDOW - 1) \
		and _integer(state["exposure"], 0, MAX_RATE * int(state["metres_in_window"])) \
		and _integer(state["windows"], 0, MAX_WINDOWS) and typeof(state["outcome"]) == TYPE_STRING \
		and state["outcome"] in ["none", "partial", "total"] \
		and (state["outcome"] == "none" or state["metres_in_window"] == 0)


static func _exact_fields(value: Variant, keys: Array) -> bool:
	if typeof(value) != TYPE_DICTIONARY or value.size() != keys.size():
		return false
	for key in value:
		if typeof(key) != TYPE_STRING or key not in keys:
			return false
	return true


static func _integer(value: Variant, minimum: int, maximum: int) -> bool:
	return typeof(value) == TYPE_INT and value >= minimum and value <= maximum
