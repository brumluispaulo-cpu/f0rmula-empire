extends SceneTree
## Execute com --headless. Sem argumentos roda os testes. --benchmark N roda
## N corridas sintéticas sequenciais, com 1 <= N <= 100.

const Race := preload("res://tests/experiments/race_engine/race_engine.gd")
const Clock := preload("res://simulation/logical_clock.gd")
const ErrorCapture := preload("res://tests/support/error_capture.gd")
const SuiteRunner := preload("res://tests/support/suite_runner.gd")
const SUITE := "res://tests/experiments/race_engine/test_race_engine.gd"

const BENCHMARK_MINUTES := 90
const BENCHMARK_BATCH := 8
const BENCHMARK_FIRST_SEED := 1001
@warning_ignore("integer_division")
const BENCHMARK_TICKS := BENCHMARK_MINUTES * 60_000 / Clock.TICK_MS


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var capture = ErrorCapture.install()
	var args := OS.get_cmdline_user_args()
	var passed := false
	if args.is_empty():
		passed = await _tests(capture)
	elif args.size() == 2 and args[0] == "--benchmark" and args[1].is_valid_int() \
			and int(args[1]) >= 1 and int(args[1]) <= 100:
		passed = _benchmark(int(args[1]))
	else:
		printerr("Uso: sem argumentos ou -- --benchmark N (1–100)")
		capture.uninstall()
		quit(2)
		return
	var outside: Array = capture.global_errors()
	for error in outside:
		printerr(error)
	capture.uninstall()
	quit(0 if passed and outside.is_empty() else 1)


func _tests(capture) -> bool:
	var results := await SuiteRunner.run_script(SUITE, capture)
	var failed := 0
	var total_assertions := 0
	for result in results:
		total_assertions += result["assertions"]
		if not result["passed"]:
			failed += 1
		print("%s %s (%d asserções)" % [
			"PASS" if result["passed"] else "FAIL", result["name"], result["assertions"],
		])
		for failure in result["failures"]:
			printerr(failure)
	print("LAB-001: %d testes, %d falhas, %d asserções" % [results.size(), failed, total_assertions])
	return not results.is_empty() and failed == 0


func _benchmark(count: int) -> bool:
	print("BENCH Godot=%s cars=%d ticks=%d simulated_ms=%d batch=%d races=%d" % [
		Engine.get_version_info().string, Race.MAX_CARS, BENCHMARK_TICKS,
		BENCHMARK_TICKS * Clock.TICK_MS, BENCHMARK_BATCH, count,
	])
	var elapsed: Array[int] = []
	var total_us := 0
	var classification_us := 0
	var initial_bytes := OS.get_static_memory_usage()
	print("seed,advance_us,classification_us,winner_id,winner_distance_mm,winner_laps,rng_state")
	for race_index in range(count):
		var seed_value := BENCHMARK_FIRST_SEED + race_index
		var created := Race.create(Race.MAX_CARS, seed_value)
		if not created.is_ok:
			printerr(created)
			return false
		var race: Race = created.value
		var remaining := BENCHMARK_TICKS
		var start := Time.get_ticks_usec()
		while remaining > 0:
			var batch := mini(remaining, BENCHMARK_BATCH)
			var advanced := race.advance(batch)
			if not advanced.is_ok:
				printerr(advanced)
				return false
			remaining -= batch
		var advance_us := Time.get_ticks_usec() - start
		start = Time.get_ticks_usec()
		var rows := race.classification()
		var rank_us := Time.get_ticks_usec() - start
		var state := race.capture_state()
		if state["clock"]["ticks"] != BENCHMARK_TICKS or rows.size() != Race.MAX_CARS:
			printerr("Corrida incompleta para a semente ", seed_value)
			return false
		elapsed.append(advance_us)
		total_us += advance_us
		classification_us += rank_us
		var winner := rows[0]
		print("%d,%d,%d,%d,%d,%d,%d" % [
			seed_value, advance_us, rank_us, winner["car_id"], winner["distance_mm"],
			winner["completed_laps"], state["rng"]["state"],
		])
	elapsed.sort()
	print("SUMMARY races=%d advance_total_us=%d min_us=%d median_us=%.1f p95_us=%d max_us=%d classification_total_us=%d" % [
		count, total_us, elapsed[0], (elapsed[(count - 1) >> 1] + elapsed[count >> 1]) / 2.0,
		elapsed[ceili(count * 0.95) - 1], elapsed[-1], classification_us,
	])
	print("MEMORY godot_static_start_bytes=%d godot_static_end_bytes=%d godot_static_peak_bytes=%d" % [
		initial_bytes, OS.get_static_memory_usage(), OS.get_static_memory_peak_usage(),
	])
	return true
