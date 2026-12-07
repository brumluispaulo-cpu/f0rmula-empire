extends SceneTree

const ROOT := "res://tests/experiments/calendar_engine/"
const Calendar := preload("res://tests/experiments/calendar_engine/calendar_engine.gd")
const Date := preload("res://tests/experiments/calendar_engine/calendar_date.gd")
const Fixtures := preload("res://tests/experiments/calendar_engine/fixtures.gd")
const Reference := preload("res://tests/experiments/calendar_engine/reference.gd")
const Evidence := preload("res://tests/experiments/calendar_engine/evidence_set.gd")
const ErrorCapture := preload("res://tests/support/error_capture.gd")
const SuiteRunner := preload("res://tests/support/suite_runner.gd")

var _capture
var _failed := false
var _files := {}
var _small := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture = ErrorCapture.install()
	var args := OS.get_cmdline_user_args()
	var passed := false
	print("LAB-005 | Godot ", Engine.get_version_info().string)
	if args.is_empty():
		passed = await _tests()
	elif args.size() == 2 and args[0] in ["--run", "--replay"]:
		_small = args[0] == "--replay"
		passed = _batch(args[1])
	else:
		printerr("Uso: sem argumentos, ou -- --run CAMINHO_NOVO, ou -- --replay CAMINHO_NOVO")
	var errors: Array = _capture.global_errors()
	for error in errors:
		printerr(error)
	_capture.uninstall()
	quit(0 if passed and errors.is_empty() else 1)


func _tests() -> bool:
	var results := await SuiteRunner.run_script(ROOT + "test_calendar.gd", _capture)
	var assertions := 0
	var failures := 0
	for r in results:
		print("%s %s (%d asserções)" % ["PASS" if r["passed"] else "FAIL", r["name"], r["assertions"]])
		assertions += r["assertions"]
		failures += int(not r["passed"])
		for failure in r["failures"]:
			printerr(failure)
	print("%d testes, %d falhas, %d asserções" % [results.size(), failures, assertions])
	return not results.is_empty() and failures == 0


func _batch(path: String) -> bool:
	var evidence := Evidence.new()
	if not evidence.begin(path):
		printerr("Destino indisponível. Use caminho novo com pai gravável.")
		return false
	_files = evidence.files
	_write("runs", ["seed", "category", "stress", "horizon", "turns", "events", "gates", "progress_s", "snapshot_bytes", "digest", "now", "phase", "saves"])
	_write("seasons", ["seed", "category", "stress", "season", "events", "gates", "gp1", "gp2", "gp3", "turns", "progress_s"])
	_write("timing", ["seed", "category", "stress", "season", "batches", "p50_us", "p95_us", "p99_us", "max_us"])
	_write("reference", ["engine", "seconds", "events", "scanned", "elapsed_us"])
	_write("events", ["seed", "category", "stress", "season", "id", "at", "kind", "gp_category", "gp", "track", "duration", "obligation"])
	var success := _compare_reference()
	for seed_index in range(1 if _small else Fixtures.SEEDS.size()):
		for stress in [false, true]:
			if success:
				success = _scenario(seed_index, stress)
	var published := evidence.finish(success and not _failed and _capture.global_errors().is_empty())
	if not published:
		printerr("Falha. Nenhum conjunto publicado.")
	return published


func _scenario(seed_index: int, stress: bool) -> bool:
	var engine := Calendar.new()
	var seed_value: int = Fixtures.SEEDS[seed_index]
	var category := seed_index % 3 + 1
	if not engine.start_calendar(category).is_ok:
		return false
	var total_turns := 0
	var total_events := 0
	var total_gates := 0
	var total_progress := 0
	for season in range(1, (5 if _small else 100) + 1):
		var rows := Fixtures.season_events(season, seed_value, stress)
		if rows.is_empty() or not engine.add_events(rows).is_ok:
			printerr("Agenda recusada, temporada ", season)
			return false
		var activities: Array[String] = []
		var durations: Array[int] = []
		for i in range(12 if stress else 2):
			var id := "%03d-a%02d" % [season, i]
			var duration := 49 * 3600 + 371 * i
			if not engine.start_activity(id, Calendar.ACTIVITY_KINDS[i % Calendar.ACTIVITY_KINDS.size()],
					"recurso-%02d" % i, duration).is_ok:
				return false
			activities.append(id)
			durations.append(duration)
		var cursor := engine.journal_size()
		var boundary := season * Date.YEAR
		var elapsed: Array[int] = []
		var turns := 0
		while engine.now < boundary:
			var start := Time.get_ticks_usec()
			var result := engine.advance_interval(mini(Date.TURN, boundary - engine.now))
			elapsed.append(Time.get_ticks_usec() - start)
			turns += 1
			if not result.is_ok:
				printerr("Avanço recusado: ", result)
				return false
			if engine.phase == "gate" and not _resolve(engine, elapsed):
				return false
		var progress := 0
		for i in range(activities.size()):
			var amount := engine.progress(activities[i])
			if amount != durations[i]:
				return false
			progress += amount
		var counts := _count(engine.journal_since(cursor), seed_value, category, int(stress), season)
		if counts["gp"] != [24, 24, 24] or counts["events"] != rows.size() + activities.size() \
				or counts["gates"] != 120 + int(stress) or counts["year_steps"] != Calendar.YEAR_STEPS:
			printerr("Cobertura incompleta: ", counts)
			return false
		_write("seasons", [seed_value, category, int(stress), season, counts["events"], counts["gates"],
			24, 24, 24, turns, progress])
		elapsed.sort()
		_write("timing", [seed_value, category, int(stress), season, elapsed.size(),
			_percentile(elapsed, 50), _percentile(elapsed, 95), _percentile(elapsed, 99), elapsed[-1]])
		total_turns += turns
		total_events += int(counts["events"])
		total_gates += int(counts["gates"])
		total_progress += progress
		if season in Fixtures.HORIZONS:
			var full := engine.snapshot()
			if full["signals"].size() != 24 * season:
				return false
			if season == (5 if _small else 100):
				var restored := Calendar.new()
				var checked := restored.restore(full)
				if not checked.is_ok or restored.snapshot() != full:
					printerr("Snapshot de horizonte final recusado: ", checked)
					return false
			var serialized := JSON.stringify(full, "", true)
			var packed := serialized.to_utf8_buffer()
			_write("runs", [seed_value, category, int(stress), season, total_turns, total_events, total_gates,
				total_progress, packed.size(), serialized.sha256_text(), full["now"], full["phase"], full["signals"].size()])
	print("seed=%d categoria=%d estresse=%d concluído" % [seed_value, category, int(stress)])
	return not _failed and _capture.global_errors().is_empty()


func _resolve(engine: Calendar, elapsed: Array[int]) -> bool:
	var start := Time.get_ticks_usec()
	var id: String = engine.current_gate()["id"]
	var duration: int = engine.current_gate()["data"].get("duration", 0)
	var result := engine.resolve_gate(id)
	if result.is_ok and engine.phase == "sessao":
		result = engine.finish_session(duration)
	elapsed.append(Time.get_ticks_usec() - start)
	if not result.is_ok:
		printerr("Gate/sessão recusado: ", result)
	return result.is_ok


func _count(trace: Array, seed_value: int, category: int, stress: int, season: int) -> Dictionary:
	var result := {"events": 0, "gates": 0, "gp": [0, 0, 0], "year_steps": []}
	var ids := {}
	for row in trace:
		if row[0] == "confirmacao":
			result["gates"] += 1
		elif row[0] == "evento":
			var event: Dictionary = row[2]
			var data: Dictionary = event["data"]
			_write("events", [seed_value, category, stress, season, event["id"], event["at"], event["kind"],
				data.get("category", ""), data.get("gp", ""), data.get("track", ""), data.get("duration", ""),
				data.get("obligation", "")])
			if ids.has(event["id"]):
				_failed = true
			ids[event["id"]] = true
			result["events"] += 1
			if event["kind"] == "corrida":
				result["gp"][event["data"]["category"] - 1] += 1
			if event["kind"] in Calendar.YEAR_STEPS:
				result["year_steps"].append(event["kind"])
	return result


func _compare_reference() -> bool:
	var rows := Fixtures.season_events(1, Fixtures.SEEDS[0], false)
	rows = rows.filter(func(row: Dictionary) -> bool: return row["kind"] not in ["vencimento", "recuperacao"])
	var oracle := Reference.new()
	var start := Time.get_ticks_usec()
	var expected := oracle.run(rows, Date.YEAR, 6 * 3600, 1)
	_write("reference", ["varredura", Date.YEAR, rows.size(), oracle.scanned, Time.get_ticks_usec() - start])
	var engine := Calendar.new()
	start = Time.get_ticks_usec()
	if not engine.start_calendar(1).is_ok or not engine.add_events(rows).is_ok:
		return false
	var times: Array[int] = []
	while engine.now < Date.YEAR:
		if not engine.advance_interval(mini(Date.TURN, Date.YEAR - engine.now)).is_ok \
				or (engine.phase == "gate" and not _resolve(engine, times)):
			return false
	_write("reference", ["cursor", Date.YEAR, rows.size(), rows.size(), Time.get_ticks_usec() - start])
	var actual := engine.snapshot()
	return not expected.is_empty() and actual["history"] == expected["history"] \
		and actual["signals"] == expected["signals"] and actual["now"] == expected["now"]


@warning_ignore("integer_division")
static func _percentile(samples: Array[int], p: int) -> int:
	return samples[(samples.size() * p + 99) / 100 - 1]


func _write(name: String, values: Array) -> void:
	var fields := PackedStringArray()
	for value in values:
		fields.append(str(value))
	_failed = not _files[name].store_line(",".join(fields)) or _failed
