extends SceneTree

const ROOT := "res://tests/experiments/team_ai/"
const I := preload("res://tests/experiments/team_ai/inputs.gd")
const World := preload("res://tests/experiments/team_ai/world.gd")
const Team := preload("res://tests/experiments/team_ai/team.gd")
const ErrorCapture := preload("res://tests/support/error_capture.gd")
const EvidenceSet := preload("res://tests/experiments/team_ai/evidence_set.gd")
const SuiteRunner := preload("res://tests/support/suite_runner.gd")

var _channel: FileAccess
var _stats: FileAccess
var _timing: FileAccess
var _history: FileAccess
var _world: World
var _run_id := 0
var _scenario := ""
var _seed := 0
var _horizon := 0
var _error: bool = false
var _capture


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture = ErrorCapture.install()
	var args := OS.get_cmdline_user_args()
	var ok := false
	print("LAB-004 | Godot ", Engine.get_version_info().string)
	if args.is_empty():
		ok = await _tests()
	elif args.size() == 2 and args[0] == "--run":
		ok = _batch(args[1])
	else:
		printerr("Uso: sem argumentos, ou -- --run CAMINHO_NOVO")
	var errors: Array = _capture.global_errors()
	for error in errors:
		printerr(error)
	_capture.uninstall()
	quit(0 if ok and errors.is_empty() else 1)


func _tests() -> bool:
	var results := await SuiteRunner.run_script(ROOT + "test_team_ai.gd", _capture)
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
	var opened := I.load_data()
	if not opened.is_ok:
		printerr(opened)
		return false
	var stage := EvidenceSet.new()
	if not stage.begin(output):
		printerr("A saída deve ser um caminho novo em um diretório gravável")
		return false
	_channel = stage.files["decisions"]
	_stats = stage.files["monthly"]
	_timing = stage.files["timing"]
	_history = stage.files["history"]
	var completed := _simulate(opened.value)
	var published := stage.finish(completed and not _error and _capture.global_errors().is_empty())
	if not published:
		printerr("Bateria interrompida. Nenhum conjunto final publicado.")
	return published


func _simulate(data: Dictionary) -> bool:
	_error = not _channel.store_line("world,month,day,team,profile,action,status,reason,cents_or_indicator") or _error
	_error = not _stats.store_line("world,seed,scenario,horizon,active_tier,month,day,team,tier,profile,cash_open,credits,debits,cash,cap,used,reserved,investment,debt,overdue,supervised,recoveries,tech,materials,produced,pilots,engineers,youth,sponsors,rank,titles,initial_profile,debt_open,borrowed,principal_paid,overdue_open,billed,settled,cap_open,regulated_spent") or _error
	_error = not _timing.store_line("world,seed,scenario,horizon,month,cycle_us,active_tier") or _error
	_error = not _history.store_line("world,team,year,rank,titles,profile,pilots") or _error
	for scenario in I.SCENARIOS:
		for sample in range(I.SCENARIO_SAMPLES):
			var horizon := 30 if sample == 0 else 10
			_run_id += 1
			_seed = 40_127 + sample * 8191
			_scenario = scenario
			_horizon = horizon
			_world = World.new()
			var initialized := _world.setup(data, {"seed": _seed, "scenario": scenario,
				"active_tier": sample % 3}, _event)
			if not initialized.is_ok:
				printerr(initialized)
				return false
			for month in range(1, horizon * 12 + 1):
				var started := Time.get_ticks_usec()
				var valid := _world.cycle(month)
				var elapsed := Time.get_ticks_usec() - started
				if not valid:
					printerr("Falha no mundo %d, mês %d" % [_run_id, month])
					return false
				_write(_timing, [_run_id, _seed, scenario, horizon, month, elapsed, sample % 3 + 1])
				for team in _world.teams:
					_stats_row(team, month)
					if month % 12 == 0:
						var item: Dictionary = team.history[-1]
						_write(_history, [_run_id, team.id, item["year"], item["rank"], item["titles"],
							item["profile"], "|".join(item["pilots"])])
			if _error or not _capture.global_errors().is_empty():
				return false
		print("%s: %d mundos pareados concluídos" % [scenario, I.SCENARIO_SAMPLES])

	print("Total: %d mundos" % _run_id)
	_world = null
	return not _error


func _event(team: Team, date: int, action: String, status: String, reason: String, amount: int) -> void:
	_write(_channel, [_run_id, _world.month, date, team.id, team.profile, action, status, reason, amount])


func _stats_row(team: Team, current_month: int) -> void:
	_write(_stats, [_run_id, _seed, _scenario, _horizon, _world.player_tier + 1, current_month, _world.day,
		team.id, team.tier + 1, team.profile, team.month_open, team.credits, team.debits, team.cash,
		team.cap, team.used, team.cap_reserved(current_month), team.investment, team.debt(), team.overdue(),
		int(team.supervised), team.cleared, team.tech, team.material_purchased, team.produced,
		team.people("pilot"), team.people("engineer"), team.youth.size(), team.sponsor.size(), team.position, team.titles,
		team.initial_profile, team.debt_open, team.borrowed, team.principal_paid, team.overdue_open, team.billed,
		team.settled, team.cap_open, team.regulated_spent])


func _write(file: FileAccess, values: Array) -> void:
	var fields := PackedStringArray()
	for value in values:
		fields.append(str(value))
	# Os valores são inteiros ou IDs/labels técnicos internos sem vírgulas.
	_error = not file.store_line(",".join(fields)) or _error
