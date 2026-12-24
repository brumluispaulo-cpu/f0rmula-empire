extends RefCounted
## DEV-013 T01 — SimInstant: validação, ordem, soma de horas em dia, mês e
## temporada, dia da semana, fim de temporada e posição.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const TimePort := preload("res://core/contracts/ports/time_port.gd")
const TimeSource := preload("res://core/application/career/career_state_time_source.gd")

const HOURS_PER_SEASON := 8760


func _i(season: Variant, month: Variant, day: Variant, hour: Variant) -> Dictionary:
	return {"season": season, "month": month, "day": day, "hour": hour}


func test_validation(t) -> void:
	for good in [_i(1, 1, 1, 0), _i(1, 2, 28, 23), _i(9, 12, 31, 23)]:
		t.ok_value(SimInstant.validate(good), good, "válido: %s" % [good])
	for bad: Variant in [null, [], "1-1-1-0", {}, {"season": 1, "month": 1, "day": 1}, _i(1, 1, 1, 24), _i(1, 1, 1, -1),
			_i(1, 1, 1, 0.0), _i(1, 1, 1, null), _i(1, 2, 29, 0), _i(0, 1, 1, 0), _i(1, 13, 1, 0),
			{"season": 1, "month": 1, "day": 1, "minute": 0}, {"season": 1, "month": 1, "day": 1, "hour": 0, "minute": 0}]:
		t.fails(SimInstant.validate(bad), Result.INVALID_ARGUMENT, "inválido: %s" % [bad])
	var source := _i(1, 1, 1, 0)
	SimInstant.validate(source).value["hour"] = 9
	t.eq(source["hour"], 0, "devolve cópia")
	t.eq(SimInstant.date_of(_i(2, 3, 4, 5)), {"season": 2, "month": 3, "day": 4}, "data do instante")


func test_total_order(t) -> void:
	var ordered := [_i(1, 1, 1, 0), _i(1, 1, 1, 23), _i(1, 1, 2, 0), _i(1, 2, 1, 0), _i(1, 12, 31, 23), _i(2, 1, 1, 0)]
	for a in ordered.size():
		for b in ordered.size():
			t.eq(SimInstant.compare(ordered[a], ordered[b]), signi(a - b), "compare %d %d" % [a, b])
			t.eq([SimInstant.is_before(ordered[a], ordered[b]), SimInstant.equals(ordered[a], ordered[b])], [a < b, a == b], "derivadas")


func test_add_hours(t) -> void:
	for c in [
		[_i(1, 1, 1, 0), 0, _i(1, 1, 1, 0)], [_i(1, 1, 1, 0), 23, _i(1, 1, 1, 23)], [_i(1, 1, 1, 23), 1, _i(1, 1, 2, 0)],
		[_i(1, 1, 31, 12), 72, _i(1, 2, 3, 12)], [_i(1, 2, 28, 23), 1, _i(1, 3, 1, 0)], [_i(1, 2, 26, 0), 72, _i(1, 3, 1, 0)],
		[_i(1, 12, 31, 23), 1, _i(2, 1, 1, 0)], [_i(1, 12, 30, 12), 72, _i(2, 1, 2, 12)],
		[_i(1, 1, 1, 0), HOURS_PER_SEASON, _i(2, 1, 1, 0)], [_i(3, 5, 9, 7), 2 * HOURS_PER_SEASON, _i(5, 5, 9, 7)],
	]:
		t.eq(SimInstant.add_hours(c[0], c[1]), c[2], "%s + %d h" % [c[0], c[1]])


## Uma temporada inteira, hora a hora: toda hora existe uma vez, em ordem, e a
## contagem é a inversa da soma.
func test_every_hour_of_a_season(t) -> void:
	var start := _i(1, 1, 1, 0)
	var previous := start
	var wrong := 0
	for h in range(1, HOURS_PER_SEASON + 1):
		var next := SimInstant.add_hours(previous, 1)
		if not SimInstant.validate(next).is_ok or not SimInstant.is_before(previous, next) \
				or SimInstant.hours_between(start, next) != h or SimInstant.add_hours(start, h) != next:
			wrong += 1
		previous = next
	t.eq(wrong, 0, "8.760 horas coerentes")
	t.eq(previous, _i(2, 1, 1, 0), "e a seguinte abre a temporada 2")
	t.eq(SimInstant.hours_between(_i(1, 1, 2, 0), _i(1, 1, 1, 0)), -24, "negativo para trás")


func test_weekday_and_season_end(t) -> void:
	t.eq(SimInstant.weekday(_i(1, 1, 1, 0)), 0, "1/1 da temporada 1 é segunda (DP-01)")
	t.eq(SimInstant.weekday(_i(1, 1, 7, 23)), 6, "domingo")
	t.eq(SimInstant.weekday(_i(1, 1, 8, 0)), 0, "segunda de novo")
	t.eq(SimInstant.weekday(_i(1, 12, 31, 0)), 0, "31/12 da temporada 1")
	t.eq(SimInstant.weekday(_i(2, 1, 1, 0)), 1, "semana contínua: 1/1 da temporada 2 é terça")
	t.eq(SimInstant.season_end(3), _i(3, 12, 31, 23), "fim da temporada")


func test_positions(t) -> void:
	t.eq(SimInstant.PHASES, ["income", "payroll", "maintenance", "installment", "construction", "monthly_decision", "notice"]
			as Array[String], "ordem aprovada (DP-03 e decisão de 23/12/2026)")
	var ordered: Array = []
	for hour in [0, 1]:
		for phase in [SimInstant.NO_PHASE] + SimInstant.PHASES:
			ordered.append(SimInstant.position(_i(1, 1, 1, hour), phase))
	for a in ordered.size():
		t.ok_value(SimInstant.validate_position(ordered[a]), ordered[a], "posição válida")
		for b in ordered.size():
			t.eq(SimInstant.compare_positions(ordered[a], ordered[b]), signi(a - b), "posições %d %d" % [a, b])
	for bad: Variant in [null, {}, {"instant": _i(1, 1, 1, 0)}, {"instant": _i(1, 1, 1, 24), "phase": ""},
			{"instant": _i(1, 1, 1, 0), "phase": "race_weekend"}, {"instant": _i(1, 1, 1, 0), "phase": 0},
			{"instant": _i(1, 1, 1, 0), "phase": "", "extra": 1}]:
		t.fails(SimInstant.validate_position(bad), Result.INVALID_ARGUMENT, "posição inválida: %s" % [bad])


func test_check_schedule(t) -> void:
	var current := SimInstant.position(_i(1, 1, 2, 5), "payroll")
	for good in [[_i(1, 1, 2, 5), "maintenance"], [_i(1, 1, 2, 6), "income"], [_i(2, 1, 1, 0), "notice"]]:
		t.ok(SimInstant.check_schedule(current, SimInstant.position(good[0], good[1])), "posterior: %s" % [good])
	for late in [[_i(1, 1, 2, 5), "payroll"], [_i(1, 1, 2, 5), "income"], [_i(1, 1, 2, 4), "notice"]]:
		var r := SimInstant.check_schedule(current, SimInstant.position(late[0], late[1]))
		t.fails(r, Result.INVALID_STATE, "igual ou anterior: %s" % [late])
		t.eq(r.context.get("reason"), "schedule_in_past", "motivo")
	for phase in ["", "session", "outra"]:
		t.fails(SimInstant.check_schedule(current, SimInstant.position(_i(1, 2, 1, 0), phase)), Result.INVALID_ARGUMENT, "fase '%s'" % phase)


func test_time_port_with_hour(t) -> void:
	for r: Result in [TimePort.new().now_instant(), TimePort.new().position()]:
		t.fails(r, Result.NOT_IMPLEMENTED, "porta base")
	var state := {"season": 1, "month": 2, "day": 28}
	var plain := TimeSource.from_state(state)
	t.ok_value(plain.now_instant(), _i(1, 2, 28, 0), "sem calendário: 0h da data")
	t.ok_value(plain.position(), {"instant": _i(1, 2, 28, 0), "phase": ""}, "e nenhuma fase")
	var given := SimInstant.position(_i(1, 2, 28, 7), "notice")
	var source := TimeSource.from_state(state, given)
	given["instant"]["hour"] = 1
	source.position().value["phase"] = "income"
	source.now_instant().value["hour"] = 2
	t.ok_value(source.position(), {"instant": _i(1, 2, 28, 7), "phase": "notice"}, "cópias na entrada e na saída")
	t.ok_value(source.now(), {"season": 1, "month": 2, "day": 28}, "now() continua SimDate")
	for r: Result in [TimeSource.from_state({}).now_instant(), TimeSource.from_state({}).position()]:
		t.fails(r, Result.INVALID_ARGUMENT, "estado sem data")
	t.eq(SimDate.days_from_origin({"season": 2, "month": 1, "day": 1}), 365, "dias desde a origem")
