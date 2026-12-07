extends SceneTree

const Geometry := preload("res://tests/experiments/circuit_designer/circuit_geometry.gd")
const Fixtures := preload("res://tests/experiments/circuit_designer/circuit_fixtures.gd")
const Clock := preload("res://simulation/logical_clock.gd")
const ErrorCapture := preload("res://tests/support/error_capture.gd")
const SuiteRunner := preload("res://tests/support/suite_runner.gd")

const ROOT := "res://tests/experiments/circuit_designer/"
const CARS := 32
@warning_ignore("integer_division")
const TICKS := 90 * 60_000 / Clock.TICK_MS
const TIMED_DENSITIES := [8, 32, 128]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var capture = ErrorCapture.install()
	var passed := false
	if args.is_empty():
		passed = await _test(capture)
	elif args == PackedStringArray(["--generate"]):
		passed = _generate()
	elif args.size() == 2 and args[0] == "--benchmark":
		passed = _benchmark(args[1])
	else:
		printerr("Uso: sem argumentos, -- --generate ou -- --benchmark DIRETÓRIO")
	for error in capture.global_errors():
		printerr(error)
	passed = passed and capture.global_errors().is_empty()
	capture.uninstall()
	quit(0 if passed else 1)


func _test(capture) -> bool:
	print("LAB-002 | Godot ", Engine.get_version_info().string)
	var results := await SuiteRunner.run_script(ROOT + "test_circuit.gd", capture)
	var assertions := 0
	var failures := 0
	for result in results:
		print("%s %s (%d asserções)" % [
			"PASS" if result["passed"] else "FAIL", result["name"], result["assertions"],
		])
		assertions += result["assertions"]
		failures += int(not result["passed"])
		for failure in result["failures"]:
			printerr(failure)
	print("%d testes, %d falhas, %d asserções" % [results.size(), failures, assertions])
	return not results.is_empty() and failures == 0


func _generate() -> bool:
	for i in range(Fixtures.IDS.size()):
		var created := Fixtures.make(i, Fixtures.DEFAULT_SEED)
		if not created.is_ok:
			printerr(Fixtures.IDS[i], ": ", created)
			return false
		var path: String = ROOT + "circuits/" + Fixtures.IDS[i] + ".json"
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			printerr("Não foi possível gravar ", path)
			return false
		file.store_string(created.value.json_text())
		file.close()
		print(path)
	return true


func _benchmark(output: String) -> bool:
	var summary := FileAccess.open(output.path_join("benchmark.csv"), FileAccess.WRITE)
	var raw := FileAccess.open(output.path_join("benchmark_ticks.csv"), FileAccess.WRITE)
	if summary == null or raw == null:
		printerr("Diretório de saída inacessível")
		return false
	summary.store_line("circuit,density,cars,ticks,simulated_ms,build_us,queries_us,tick_p95_us,tick_p99_us,lookup_bytes,godot_build_delta_bytes,godot_run_delta_bytes,godot_peak_bytes,length_mm,polyline_m,reference_2048_m,max_pose_delta_m,checksum")
	raw.store_line("circuit,density,tick,queries,time_us")
	print("LAB-002 | Godot ", Engine.get_version_info().string, " | ", TICKS, " ticks por cenário")
	for id in Fixtures.IDS:
		var decoded := Geometry.load_json(ROOT + "circuits/" + id + ".json")
		if not decoded.is_ok:
			printerr(decoded)
			return false
		var reference_result := Geometry.build(decoded.value, Geometry.REFERENCE_STEPS)
		if not reference_result.is_ok:
			printerr(reference_result)
			return false
		var reference: Geometry = reference_result.value
		var fine_m := reference.sampled_length_m(2048)
		for density in TIMED_DENSITIES:
			if not _measure(id, density, decoded.value, reference, fine_m, summary, raw):
				return false
	return summary.get_error() == OK and raw.get_error() == OK


func _measure(id: String, density: int, document: Dictionary, reference: Geometry,
		fine_m: float, summary: FileAccess, raw: FileAccess) -> bool:
	var memory_before := OS.get_static_memory_usage()
	var start := Time.get_ticks_usec()
	var built := Geometry.build(document, density)
	var build_us := Time.get_ticks_usec() - start
	if not built.is_ok:
		printerr(built)
		return false
	var track: Geometry = built.value
	var memory_built := OS.get_static_memory_usage()
	var lookup_bytes := track.lookup_payload_bytes()
	var elapsed := PackedInt64Array()
	elapsed.resize(TICKS)
	var distances := PackedInt64Array()
	distances.resize(CARS)
	for car in range(CARS):
		distances[car] = roundi(float(track.length_mm()) * car / CARS)
	var checksum := Vector3.ZERO
	var total_us := 0
	# Atualização sintética em mm. O cronômetro por tick cobre 32 consultas
	# e sua soma de controle. Atualização, CSV e renderização ficam de fora.
	for tick in range(TICKS):
		for car in range(CARS):
			distances[car] += 25_000 + car * 313
		start = Time.get_ticks_usec()
		for distance in distances:
			checksum += track.pose_at(distance)
		var duration := Time.get_ticks_usec() - start
		elapsed[tick] = duration
		total_us += duration
	var memory_run := OS.get_static_memory_usage()
	var peak := OS.get_static_memory_peak_usage()
	if not checksum.is_finite():
		return false
	for tick in range(TICKS):
		raw.store_line("%s,%d,%d,%d,%d" % [id, density, tick + 1, CARS, elapsed[tick]])
	elapsed.sort()
	var max_delta := 0.0
	for i in range(512):
		@warning_ignore("integer_division")
		var distance := track.length_mm() * i / 512
		var a := track.pose_at(distance)
		var b := reference.pose_at(distance)
		max_delta = maxf(max_delta, Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)))
	summary.store_line("%s,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%.6f,%.6f,%.6f,%.5f" % [
		id, density, CARS, TICKS, TICKS * Clock.TICK_MS, build_us, total_us,
		elapsed[ceili(TICKS * 0.95) - 1], elapsed[ceili(TICKS * 0.99) - 1], lookup_bytes,
		memory_built - memory_before, memory_run - memory_built, peak, track.length_mm(),
		track.sampled_length_m(density), fine_m, max_delta, checksum.x + checksum.y + checksum.z,
	])
	print("%s / %d | construção %d µs | consultas %d µs" % [id, density, build_us, total_us])
	return true
