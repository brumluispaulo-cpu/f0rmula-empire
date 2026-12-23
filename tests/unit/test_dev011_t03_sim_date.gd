extends RefCounted
## DEV-011 T03 — SimDate: limites de mês e dia, comparação, ordenação total e
## valores inválidos; porta de tempo base e fonte sobre o estado.

const SimDate := preload("res://core/domain/time/sim_date.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const TimePort := preload("res://core/contracts/ports/time_port.gd")
const TimeSource := preload("res://core/application/career/career_state_time_source.gd")
const Result := preload("res://core/contracts/result.gd")


func _d(season: Variant, month: Variant, day: Variant) -> Dictionary:
	return {"season": season, "month": month, "day": day}


func test_limits(t) -> void:
	for m in range(1, 13):
		var last: int = SimDate.DAYS_IN_MONTH[m - 1]
		t.ok(SimDate.validate(_d(1, m, 1)), "dia 1 do mês %d" % m)
		t.ok(SimDate.validate(_d(1, m, last)), "último dia do mês %d" % m)
		t.fails(SimDate.validate(_d(1, m, last + 1)), Result.INVALID_ARGUMENT, "dia além do mês %d" % m)
	t.eq(SimDate.DAYS_IN_MONTH.reduce(func(a: int, b: int) -> int: return a + b), 365, "tabela do DEV-005")
	t.is_true(is_same(CareerState.DAYS_IN_MONTH, SimDate.DAYS_IN_MONTH), "uma única fonte da tabela")


func test_invalid_values(t) -> void:
	for bad: Variant in [null, [], "1-1-1", _d(0, 1, 1), _d(-1, 1, 1), _d(1, 0, 1), _d(1, 13, 1), _d(1, 1, 0), _d(1.0, 1, 1),
			_d(1, "1", 1), _d(1, 1, null), {"season": 1, "month": 1}, {"season": 1, "month": 1, "day": 1, "hour": 0}]:
		t.fails(SimDate.validate(bad), Result.INVALID_ARGUMENT, "inválida: %s" % [bad])
	t.fails(SimDate.of({"season": 1}), Result.INVALID_ARGUMENT, "dicionário sem data")


func test_total_order(t) -> void:
	var ordered := [_d(1, 1, 1), _d(1, 1, 2), _d(1, 1, 31), _d(1, 2, 1), _d(1, 12, 31), _d(2, 1, 1), _d(10, 1, 1)]
	for i in ordered.size():
		for j in ordered.size():
			t.eq(SimDate.compare(ordered[i], ordered[j]), signi(i - j), "compare %d %d" % [i, j])
			t.eq([SimDate.is_before(ordered[i], ordered[j]), SimDate.equals(ordered[i], ordered[j])], [i < j, i == j], "derivadas")
	var shuffled := [ordered[5], ordered[0], ordered[6], ordered[3], ordered[2], ordered[4], ordered[1]]
	shuffled.sort_custom(SimDate.is_before)
	t.eq(shuffled, ordered, "ordenação")


func test_time_port(t) -> void:
	t.fails(TimePort.new().now(), Result.NOT_IMPLEMENTED, "porta base")
	var state := {"season": 3, "month": 2, "day": 28, "team": null}
	var source := TimeSource.from_state(state)
	state["day"] = 1
	var now: Result = source.now()
	t.eq(now.value, _d(3, 2, 28), "data do estado no momento da criação")
	now.value["day"] = 9
	t.eq(source.now().value["day"], 28, "devolve cópia")
	t.fails(TimeSource.from_state({}).now(), Result.INVALID_ARGUMENT, "estado sem data")
