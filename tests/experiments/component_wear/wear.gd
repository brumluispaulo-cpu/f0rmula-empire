extends RefCounted
## LAB-015. Estado puro, com saldo de condição exato.

const Result := preload("res://core/contracts/result.gd")
const SCALE := 100_000_000
const MAX_TRAVEL := 1_000_000_000
const BASE_KM := {"asa_dianteira": 2000, "asa_traseira": 2500, "assoalho": 2500,
	"sidepods": 3000, "cobertura_motor": 3000, "motor": 2500, "ers": 3000,
	"turbo": 2500, "cambio": 3500, "escapamento": 2000, "chassi": 6000,
	"suspensao_dianteira": 2500, "suspensao_traseira": 2500, "freios": 1500, "radiador": 3000}
const REPAIRABLE := ["motor", "turbo", "cambio", "suspensao_dianteira", "suspensao_traseira", "radiador"]
const FIELDS := ["type", "durability", "reliability", "repairs", "metres", "balance"]


static func fresh(type: Variant, durability: Variant, reliability: Variant) -> Result:
	if not _known(type) or not _integer(durability, 0, 100) or not _integer(reliability, 0, 100):
		return Result.failure(Result.INVALID_ARGUMENT)
	return Result.success({"type": type, "durability": durability, "reliability": reliability,
		"repairs": 0, "metres": 0, "balance": _maximum(type, durability)})


static func advance(state: Variant, metres: Variant, conditions_pct: Variant) -> Result:
	if _validated_maximum(state) == 0 or not _integer(metres, 0, 1_000_000) \
			or not _integer(conditions_pct, 50, 150):
		return Result.failure(Result.INVALID_ARGUMENT)
	if metres > 0 and state["balance"] == 0:
		return Result.failure(Result.INVALID_STATE)
	if metres > MAX_TRAVEL - state["metres"]:
		return Result.failure(Result.OVERFLOW)
	var next: Dictionary = state.duplicate()
	next["metres"] += metres
	next["balance"] = maxi(0, state["balance"] - metres * SCALE * conditions_pct)
	return Result.success(next)


@warning_ignore("integer_division")
static func repair(state: Variant, recovery_pct: Variant) -> Result:
	var maximum := _validated_maximum(state)
	if maximum == 0 or not _integer(recovery_pct, 15, 20):
		return Result.failure(Result.INVALID_ARGUMENT)
	if state["type"] not in REPAIRABLE or state["repairs"] == 2 \
			or state["balance"] == 0 or state["balance"] == maximum:
		return Result.failure(Result.INVALID_STATE)
	var next: Dictionary = state.duplicate()
	next["balance"] += (maximum - int(state["balance"])) * int(recovery_pct) / 100
	next["reliability"] = maxi(0, state["reliability"] - 5)
	next["repairs"] += 1
	return Result.success(next)


@warning_ignore("integer_division")
static func assessment(state: Variant) -> Result:
	var maximum := _validated_maximum(state)
	if maximum == 0:
		return Result.failure(Result.INVALID_ARGUMENT)
	var balance: int = state["balance"]
	var alert := "normal"
	if balance <= (maximum / 100) * 10:
		alert = "critico"
	elif balance <= (maximum / 100) * 30:
		alert = "atencao"
	return Result.success({"condition_bps": balance / (maximum / 10000), "alert": alert,
		"usable": balance > 0, "theoretical_life_m": maximum / (SCALE * 100)})


static func _validated_maximum(state: Variant) -> int:
	if typeof(state) != TYPE_DICTIONARY or state.size() != FIELDS.size():
		return 0
	for key in state:
		if typeof(key) != TYPE_STRING or key not in FIELDS:
			return 0
	if not _known(state["type"]) or not _integer(state["durability"], 0, 100) \
			or not _integer(state["reliability"], 0, 100) or not _integer(state["repairs"], 0, 2) \
			or not _integer(state["metres"], 0, MAX_TRAVEL):
		return 0
	var maximum := _maximum(state["type"], state["durability"])
	return maximum if _integer(state["balance"], 0, maximum) else 0


static func _maximum(type: String, durability: int) -> int:
	return int(BASE_KM[type]) * 1000 * (50 + durability) * SCALE


static func _known(type: Variant) -> bool:
	return typeof(type) == TYPE_STRING and BASE_KM.has(type)


static func _integer(value: Variant, minimum: int, maximum: int) -> bool:
	return typeof(value) == TYPE_INT and value >= minimum and value <= maximum
