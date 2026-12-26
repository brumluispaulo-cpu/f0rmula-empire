extends RefCounted
## LAB-007. Ganhos e declínios chegam prontos da fixture, em pontos inteiros.

const Self := preload("res://tests/experiments/driver_development/driver.gd")
const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const Int64 := preload("res://core/domain/values/int64.gd")

const ATTRIBUTES := ["velocidade", "classificacao", "consistencia", "ultrapassagem",
	"defesa", "frenagem", "reflexos", "controle_pneus", "gestao_combustivel", "gestao_energia",
	"chuva", "resistencia_fisica", "concentracao", "feedback_tecnico", "adaptabilidade", "aprendizado"]
const PHYSICAL := ["reflexos", "resistencia_fisica"]

var _id: String
var _age: int
var _year := 1
var _values := {}
var _potential := {}
var _used := {}


static func create(id: Variant, age: Variant, values: Variant, potential: Variant) -> Result:
	if not StableId.is_valid(id) or typeof(age) != TYPE_INT or age < 16 \
			or not _valid_map(values, ATTRIBUTES, 0, 100) or not _valid_map(potential, ATTRIBUTES, 0, 100):
		return Result.failure(Result.INVALID_ARGUMENT)
	for attribute in ATTRIBUTES:
		if values[attribute] > potential[attribute]:
			return Result.failure(Result.INVALID_ARGUMENT)
	var driver := Self.new()
	driver._id = id
	driver._age = age
	driver._values = values.duplicate()
	driver._potential = potential.duplicate()
	for attribute in ATTRIBUTES:
		driver._used[attribute] = 0
	return Result.success(driver)


func gain(year: Variant, requested: Variant) -> Result:
	if typeof(year) != TYPE_INT or not _valid_map(requested, ATTRIBUTES, 0, Int64.MAX, false):
		return Result.failure(Result.INVALID_ARGUMENT)
	if year != _year:
		return Result.failure(Result.INVALID_STATE)
	var limit := _yearly_limit(_age)
	var applied := {}
	for attribute in requested:
		var room: int = _potential[attribute] - _values[attribute]
		var budget: int = limit - _used[attribute]
		var points := mini(requested[attribute], mini(room, budget))
		_values[attribute] += points
		_used[attribute] += points
		applied[attribute] = points
	return Result.success(applied)


## A idade atingida no encerramento determina o declínio. A redução é validada
## mesmo quando a idade ainda não permite aplicá-la.
func close_year(year: Variant, reductions: Variant) -> Result:
	if typeof(year) != TYPE_INT or not _valid_map(reductions, PHYSICAL, 1, 3):
		return Result.failure(Result.INVALID_ARGUMENT)
	if year != _year:
		return Result.failure(Result.INVALID_STATE)
	var age := Int64.add(_age, 1)
	var next_year := Int64.add(_year, 1)
	if not age.is_ok:
		return age
	if not next_year.is_ok:
		return next_year
	if age.value >= 33:
		for attribute in PHYSICAL:
			_values[attribute] = maxi(0, _values[attribute] - reductions[attribute])
	for attribute in ATTRIBUTES:
		_used[attribute] = 0
	_age = age.value
	_year = next_year.value
	return Result.success()


func snapshot() -> Dictionary:
	return {"id": _id, "age": _age, "year": _year,
		"values": _values.duplicate(), "potential": _potential.duplicate(), "used": _used.duplicate()}


static func _yearly_limit(age: int) -> int:
	if age <= 20:
		return 6
	if age <= 25:
		return 4
	if age <= 30:
		return 3
	if age <= 35:
		return 2
	return 1


static func _valid_map(input: Variant, allowed: Array, minimum: int, maximum: int,
		complete: bool = true) -> bool:
	if typeof(input) != TYPE_DICTIONARY or (complete and input.size() != allowed.size()):
		return false
	for key in input:
		var value: Variant = input[key]
		if typeof(key) != TYPE_STRING or key not in allowed or typeof(value) != TYPE_INT \
				or value < minimum or value > maximum:
			return false
	return true
