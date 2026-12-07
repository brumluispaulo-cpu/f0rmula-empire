extends SceneTree

const ErrorCapture := preload("res://tests/support/error_capture.gd")
const SuiteRunner := preload("res://tests/support/suite_runner.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var capture = ErrorCapture.install()
	var results := await SuiteRunner.run_script("res://tests/experiments/personnel_contracts/test_contracts.gd", capture)
	var errors: Array = capture.global_errors()
	capture.uninstall()
	var failures := 0
	var assertions := 0
	for row in results:
		print("%s %s (%d asserções)" % ["PASS" if row["passed"] else "FAIL", row["name"], row["assertions"]])
		assertions += row["assertions"]
		failures += int(not row["passed"])
		for failure in row["failures"]:
			printerr(failure)
	for error in errors:
		printerr(error)
	print("%d testes, %d falhas, %d asserções" % [results.size(), failures, assertions])
	quit(0 if results.size() == 4 and failures == 0 and errors.is_empty() else 1)
