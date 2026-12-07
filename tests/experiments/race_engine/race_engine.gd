extends RefCounted
## LAB-001. Geometria, deslocamento e desempate são dados de teste sintéticos.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const LogicalClock := preload("res://simulation/logical_clock.gd")
const RandomSourcePort := preload("res://core/contracts/ports/random_source_port.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")

const MAX_CARS := 32
const TEST_LAP_MM := 4_000_000
const TEST_SECTOR_ENDS_MM: Array[int] = [
	650_000, 1_550_000, 2_300_000, 3_100_000, TEST_LAP_MM,
]
const TEST_MIN_STEP_MM := 25_000
const TEST_STEP_VARIANTS := 10_001
const TEST_MAX_STEP_MM := TEST_MIN_STEP_MM + TEST_STEP_VARIANTS - 1
@warning_ignore("integer_division")
const MAX_TICKS := Int64.MAX / TEST_MAX_STEP_MM
const SNAPSHOT_VERSION := 1

var _clock := LogicalClock.new()
var _rng: RandomSourcePort
# O índice estável identifica o carro e fixa a ordem de consumo do RNG.
var _distances_mm := PackedInt64Array()


static func create(car_count: int, seed_value: Variant) -> Result:
	if car_count < 1 or car_count > MAX_CARS:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_car_count"})
	var source := Rng.create(seed_value)
	if not source.is_ok:
		return source
	var race := new()
	race._rng = source.value
	race._distances_mm.resize(car_count)
	return Result.success(race)


func advance(count: int) -> Result:
	if count > MAX_TICKS - _clock.ticks():
		return Result.failure(Result.OVERFLOW, {"reason": "distance_overflow"})
	var advanced := _clock.advance(count)
	if not advanced.is_ok:
		return advanced
	for tick in range(count):
		for car in range(_distances_mm.size()):
			# O RNG concreto aceita sempre este limite constante.
			var draw := _rng.next_int(TEST_STEP_VARIANTS)
			_distances_mm[car] += TEST_MIN_STEP_MM + int(draw.value)
	return advanced


func classification() -> Array[Dictionary]:
	var order: Array[int] = []
	for car in range(_distances_mm.size()):
		order.append(car)
	order.sort_custom(_precedes)
	var rows: Array[Dictionary] = []
	for car in order:
		var row := progress_at(_distances_mm[car])
		row["car_id"] = car + 1
		row["position"] = rows.size() + 1
		rows.append(row)
	return rows


func _precedes(left: int, right: int) -> bool:
	if _distances_mm[left] == _distances_mm[right]:
		return left < right
	return _distances_mm[left] > _distances_mm[right]


## Um limite exato inicia o próximo setor. A linha completa uma volta.
static func progress_at(distance_mm: int) -> Dictionary:
	@warning_ignore("integer_division")
	var laps := distance_mm / TEST_LAP_MM
	var lap_mm := distance_mm % TEST_LAP_MM
	var sector_index := 0
	while lap_mm >= TEST_SECTOR_ENDS_MM[sector_index]:
		sector_index += 1
	return {
		"distance_mm": distance_mm,
		"completed_laps": laps,
		"lap_mm": lap_mm,
		"sector": sector_index + 1,
		"sector_crossings": laps * TEST_SECTOR_ENDS_MM.size() + sector_index,
	}


func capture_state() -> Dictionary:
	return {
		"schemaVersion": SNAPSHOT_VERSION,
		"clock": _clock.capture_state(),
		"rng": _rng.capture_state(),
		"distances_mm": Array(_distances_mm),
	}


func restore_state(snapshot: Dictionary) -> Result:
	if snapshot.size() != 4 or typeof(snapshot.get("schemaVersion")) != TYPE_INT \
			or typeof(snapshot.get("clock")) != TYPE_DICTIONARY \
			or typeof(snapshot.get("rng")) != TYPE_DICTIONARY \
			or typeof(snapshot.get("distances_mm")) != TYPE_ARRAY:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_race_snapshot"})
	if snapshot["schemaVersion"] != SNAPSHOT_VERSION:
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "unsupported_race_snapshot"})

	var clock := LogicalClock.new()
	var clock_result := clock.restore_state(snapshot["clock"])
	if not clock_result.is_ok:
		return clock_result
	if clock.ticks() > MAX_TICKS:
		return Result.failure(Result.OVERFLOW, {"reason": "distance_overflow"})
	var rng := Rng.new()
	var rng_result := rng.restore_state(snapshot["rng"])
	if not rng_result.is_ok:
		return rng_result

	var values: Array = snapshot["distances_mm"]
	if values.is_empty() or values.size() > MAX_CARS:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_car_count"})
	var min_distance := clock.ticks() * TEST_MIN_STEP_MM
	var max_distance := clock.ticks() * TEST_MAX_STEP_MM
	for distance in values:
		if typeof(distance) != TYPE_INT or distance < min_distance or distance > max_distance:
			return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_distance"})

	_clock = clock
	_rng = rng
	_distances_mm = PackedInt64Array(values)
	return Result.success()
