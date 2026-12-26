extends RefCounted
## LAB-009. Valores e coeficientes experimentais em milésimos inteiros.

const Self := preload("res://tests/experiments/car_adaptation/adaptation.gd")
const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const CAP := 100000
const MAX_LAPS := 1000
const MAX_COMPONENTS := 16

var _pilots := {}
var _cars := {}
var _setups := {}
var _components := {}
var _states := {}


static func create(pilots: Variant, cars: Variant, setups: Variant, components: Variant) -> Result:
	var lab := Self.new()
	if not _register(pilots, lab._pilots) or not _register(cars, lab._cars) or not _register(setups, lab._setups) \
			or not _register(components, lab._components):
		return Result.failure(Result.INVALID_ARGUMENT)
	return Result.success(lab)


func record_session(pilot: Variant, car: Variant, event: Variant, setup: Variant,
		laps: Variant, adaptability: Variant, feedback: Variant, completed: Variant) -> Result:
	if not StableId.is_valid(setup) or not _in_range(laps, MAX_LAPS) or not _in_range(adaptability, 100) \
			or not _in_range(feedback, 100) or typeof(completed) != TYPE_BOOL or not completed:
		return Result.failure(Result.INVALID_ARGUMENT)
	if not _setups.has(setup):
		return Result.failure(Result.NOT_FOUND)
	var target := _target(pilot, car, event)
	if not target.is_ok:
		return target
	var state: Dictionary = target.value
	var applied := {"adaptation": 0, "knowledge": 0}
	if laps > 0:
		var before: int = state["adaptation"]
		var known: int = state["knowledge"].get(setup, 0)
		applied["adaptation"] = mini(CAP - before, 1000 + 10 * int(adaptability))
		applied["knowledge"] = mini(CAP - known, int(laps) * (50 + int(feedback)))
		state["adaptation"] = before + applied["adaptation"]
		state["knowledge"][setup] = known + applied["knowledge"]
	state["setup"] = setup
	_commit(pilot, car, event, state)
	return Result.success(applied)


func select_setup(pilot: Variant, car: Variant, event: Variant, setup: Variant) -> Result:
	if not StableId.is_valid(setup):
		return Result.failure(Result.INVALID_ARGUMENT)
	if not _setups.has(setup):
		return Result.failure(Result.NOT_FOUND)
	var target := _target(pilot, car, event)
	if not target.is_ok:
		return target
	var state: Dictionary = target.value
	state["setup"] = setup
	_commit(pilot, car, event, state)
	return Result.success(_metrics(state, setup))


@warning_ignore("integer_division")
func change_components(pilot: Variant, car: Variant, event: Variant, changes: Variant) -> Result:
	if typeof(changes) != TYPE_ARRAY or changes.size() > MAX_COMPONENTS:
		return Result.failure(Result.INVALID_ARGUMENT)
	var seen := {}
	var relevance := 0
	for entry in changes:
		if typeof(entry) != TYPE_DICTIONARY or entry.size() != 2:
			return Result.failure(Result.INVALID_ARGUMENT)
		for key in entry:
			if typeof(key) != TYPE_STRING or key not in ["id", "relevance"]:
				return Result.failure(Result.INVALID_ARGUMENT)
		var id: Variant = entry["id"]
		if not StableId.is_valid(id) or seen.has(id) or not _in_range(entry["relevance"], 100):
			return Result.failure(Result.INVALID_ARGUMENT)
		if not _components.has(id):
			return Result.failure(Result.NOT_FOUND)
		seen[id] = true
		relevance += int(entry["relevance"])
	var target := _target(pilot, car, event)
	if not target.is_ok:
		return target
	var state: Dictionary = target.value
	var loss: int = int(state["adaptation"]) * mini(5000, relevance * 10) / 10000
	state["adaptation"] -= loss
	_commit(pilot, car, event, state)
	return Result.success(loss)


func metrics(pilot: Variant, car: Variant, setup: Variant) -> Result:
	if not StableId.is_valid(pilot) or not StableId.is_valid(car) or not StableId.is_valid(setup):
		return Result.failure(Result.INVALID_ARGUMENT)
	if not _pilots.has(pilot) or not _cars.has(car) or not _setups.has(setup):
		return Result.failure(Result.NOT_FOUND)
	return Result.success(_metrics(_states.get(pilot, {}).get(car, {}), setup))


func snapshot() -> Dictionary:
	return {"pilots": _pilots.duplicate(), "cars": _cars.duplicate(), "setups": _setups.duplicate(),
		"components": _components.duplicate(), "states": _states.duplicate(true)}


func _target(pilot: Variant, car: Variant, event: Variant) -> Result:
	if not StableId.is_valid(pilot) or not StableId.is_valid(car) or not StableId.is_valid(event):
		return Result.failure(Result.INVALID_ARGUMENT)
	if not _pilots.has(pilot) or not _cars.has(car):
		return Result.failure(Result.NOT_FOUND)
	var state: Dictionary = _states.get(pilot, {}).get(car,
		{"adaptation": 0, "knowledge": {}, "setup": "", "accepted": {}})
	if state["accepted"].has(event):
		return Result.failure(Result.CONFLICT)
	return Result.success(state)


func _commit(pilot: String, car: String, event: String, state: Dictionary) -> void:
	var by_car: Dictionary = _states.get(pilot, {})
	state["accepted"][event] = true
	by_car[car] = state
	_states[pilot] = by_car


static func _metrics(state: Dictionary, setup: String) -> Dictionary:
	return {"adaptation": state.get("adaptation", 0), "knowledge": state.get("knowledge", {}).get(setup, 0),
		"selected_setup": state.get("setup", "")}


static func _register(source: Variant, target: Dictionary) -> bool:
	if typeof(source) != TYPE_ARRAY or source.is_empty():
		return false
	for id in source:
		if not StableId.is_valid(id) or target.has(id):
			return false
		target[id] = true
	return true


static func _in_range(value: Variant, high: int) -> bool:
	return typeof(value) == TYPE_INT and value >= 0 and value <= high
