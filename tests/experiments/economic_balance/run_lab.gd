extends SceneTree

const ROOT := "res://tests/experiments/economic_balance/"
const Ledger := preload("res://tests/experiments/economic_balance/ledger.gd")
const Inputs := preload("res://tests/experiments/economic_balance/economic_inputs.gd")
const H := preload("res://tests/experiments/economic_balance/hypotheses.gd")
const Trajectory := preload("res://tests/experiments/economic_balance/trajectory.gd")
const ErrorCapture := preload("res://tests/support/error_capture.gd")
const SuiteRunner := preload("res://tests/support/suite_runner.gd")

const ID_FIELDS := ["scenario", "category", "investor_profile", "initial_investor", "strategy", "seed"]
const FRAME_FIELDS := ["year", "month", "day", "opening_cash", "cash", "cap", "cap_used", "cap_reserved",
	"facility_assets", "debt", "overdue", "oldest_due_day", "expired_day", "cash_capacity", "project_capacity",
	"guaranteed_revenue", "price_index", "real_cash", "demand", "blocked", "races", "constructors_position", "investor_target", "goal_state", "reputation"]
const CHECKPOINT_FIELDS := ["horizon", "year_reached", "month_reached", "status", "cash", "debt", "overdue",
	"facility_assets", "cash_capacity", "project_capacity", "goals_evaluated", "goals_met", "expired_day", "price_index", "real_cash", "cap", "cap_used", "peak_cap_bp", "cumulative_blocked"]
const SENSITIVITY_YEARS := 10

var _data: Dictionary
var _monthly: FileAccess
var _annual: FileAccess
var _checkpoints: FileAccess
var _capture
var _peak_cap_bp := 0
var _cumulative_blocked := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var capture = ErrorCapture.install()
	_capture = capture
	var args := OS.get_cmdline_user_args()
	var passed := false
	print("LAB-003 | Godot ", Engine.get_version_info().string)
	if args.is_empty():
		passed = await _tests(capture)
	elif args.size() == 2 and args[0] == "--run":
		passed = _batch(args[1])
	else:
		printerr("Uso: sem argumentos ou -- --run DIRETÓRIO")
	var errors: Array = capture.global_errors()
	for error in errors:
		printerr(error)
	capture.uninstall()
	quit(0 if passed and errors.is_empty() else 1)


func _tests(capture) -> bool:
	var results := await SuiteRunner.run_script(ROOT + "test_balance.gd", capture)
	var assertions := 0
	var failures := 0
	for result in results:
		print("%s %s (%d asserções)" % [
			"PASS" if result["passed"] else "FAIL", result["name"], result["assertions"]])
		assertions += result["assertions"]
		failures += int(not result["passed"])
		for failure in result["failures"]:
			printerr(failure)
	print("%d testes, %d falhas, %d asserções" % [results.size(), failures, assertions])
	return not results.is_empty() and failures == 0


func _batch(output: String) -> bool:
	var opened := Inputs.catalog_data()
	if not opened.is_ok:
		printerr(opened)
		return false
	_data = opened.value
	_monthly = FileAccess.open(output.path_join("monthly.csv.partial"), FileAccess.WRITE)
	_annual = FileAccess.open(output.path_join("annual.csv.partial"), FileAccess.WRITE)
	_checkpoints = FileAccess.open(output.path_join("checkpoints.csv.partial"), FileAccess.WRITE)
	if _monthly == null or _annual == null or _checkpoints == null:
		printerr("Diretório de saída inacessível")
		return false
	var heading := PackedStringArray(ID_FIELDS + FRAME_FIELDS + Ledger.COLUMNS)
	_monthly.store_csv_line(heading)
	_annual.store_csv_line(heading)
	_checkpoints.store_csv_line(PackedStringArray(ID_FIELDS + CHECKPOINT_FIELDS))
	var start := Time.get_ticks_msec()
	var scenarios := {"base": {}}
	scenarios.merge(H.SENSITIVITY)
	scenarios.merge(H.COST_CASES)
	scenarios["choque_comercial"] = H.STRESS
	var count := 0
	var ok := true
	for name in scenarios:
		var values := H.BASE.duplicate()
		values.merge(scenarios[name], true)
		var horizons: Array = H.HORIZONS if name == "base" else (
			[SENSITIVITY_YEARS, H.STRESS_YEARS] if name == "choque_comercial" else [SENSITIVITY_YEARS])
		var ran := _scenario(name, values, horizons)
		if ran < 0 or not _capture.global_errors().is_empty():
			ok = false
			break
		count += ran
	ok = ok and _monthly.get_error() == OK and _annual.get_error() == OK and _checkpoints.get_error() == OK
	_monthly.close()
	_annual.close()
	_checkpoints.close()
	for name in ["monthly", "annual", "checkpoints"]:
		var path: String = output.path_join(name + ".csv")
		if ok and DirAccess.rename_absolute(path + ".partial", path) != OK:
			return false
		if not ok:
			DirAccess.remove_absolute(path + ".partial")
	if ok:
		print("Trajetórias: %d | tempo de processamento e saída: %d ms" % [count, Time.get_ticks_msec() - start])
	return ok


func _scenario(scenario: String, assumptions: Dictionary, horizons: Array) -> int:
	var ran := 0
	for category in range(_data["categories"].size()):
		for profile in range(_data["investor_profiles"].size()):
			for strategy in H.STRATEGIES:
				for repeat in range(H.REPLICATES):
					var seed_value := H.FIRST_SEED + ran * 1049
					var trajectory := Trajectory.new()
					var initialized := trajectory.configure(_data, category, profile, strategy, assumptions, seed_value)
					if not initialized.is_ok:
						printerr(initialized)
						return -1
					var id := [scenario, trajectory.category["id"], trajectory.profile["id"], trajectory.investor_id, strategy["id"], seed_value]
					if not _trajectory(trajectory, id, horizons, scenario == "base"):
						return -1
					ran += 1
	print("%s: %d trajetórias, horizonte máximo %d" % [scenario, ran, horizons[-1]])
	return ran


func _trajectory(track: Trajectory, id: Array, horizons: Array, record_monthly: bool) -> bool:
	_peak_cap_bp = 0
	_cumulative_blocked = 0
	for year in range(1, int(horizons[-1]) + 1):
		var annual := {}
		var opening := track.book.cash
		for month in range(1, 13):
			var month_opening := track.book.cash
			var survived := track.month(year, month)
			if track.failure != null:
				printerr(id, " ", year, "/", month, " ", track.failure)
				return false
			@warning_ignore("integer_division")
			_peak_cap_bp = maxi(_peak_cap_bp, track.book.consumed * 10_000 / track.cap)
			_cumulative_blocked += track.blocked
			annual["demand"] = annual.get("demand", 0) + track.demand
			annual["blocked"] = annual.get("blocked", 0) + track.blocked
			for key in track.book.flows:
				annual[key] = annual.get(key, 0) + track.book.flows[key]
			if record_monthly:
				_frame(_monthly, id, track, year, month, month_opening, track.book.flows, track.demand, track.blocked)
			if not survived or month == 12:
				_frame(_annual, id, track, year, month, opening, annual, annual["demand"], annual["blocked"])
				if not survived:
					for horizon in horizons:
						if horizon >= year:
							_checkpoint(id, track, horizon, year, month, "insolvente_90d")
					return true
				if year in horizons:
					var status := "recuperacao" if track.book.oldest() >= 0 else "regular"
					_checkpoint(id, track, year, year, month, status)

	return true


func _frame(file: FileAccess, id: Array, track: Trajectory, year: int, month: int, opening: int, flows: Dictionary, demand: int, blocked: int) -> void:
	var row := id + [year, month, track.current_day(), opening, track.book.cash, track.cap, track.book.consumed,
		track.reserve_cap, track.gross_assets, track.debt(), track.book.overdue(), track.book.oldest(),
		track.expired_day, track.cash_capacity, track.project_capacity, track.guaranteed, track.price_index(), track.real_cash(), demand, blocked, track.races,
		track.position if month == 12 and track.expired_day < 0 else 0, track.target(), track.goal_state, track.reputation]
	for column in Ledger.COLUMNS:
		row.append(flows.get(column, 0))
	_write(file, row)


func _checkpoint(id: Array, track: Trajectory, horizon: int, year: int, month: int, status: String) -> void:
	_write(_checkpoints, id + [horizon, year, month, status, track.book.cash, track.debt(),
		track.book.overdue(), track.gross_assets, track.cash_capacity, track.project_capacity,
		track.goals_evaluated, track.goals_met, track.expired_day, track.price_index(), track.real_cash(),
		track.cap, track.book.consumed, _peak_cap_bp, _cumulative_blocked])


func _write(file: FileAccess, values: Array) -> void:
	var fields := PackedStringArray()
	for value in values:
		fields.append(str(value))
	file.store_csv_line(fields)
