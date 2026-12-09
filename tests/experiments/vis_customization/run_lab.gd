extends SceneTree
## VIS-LAB-001 — testes de CPU, headless.
## godot --headless --path . --script res://tests/experiments/vis_customization/run_lab.gd
## A verificação na GPU, as capturas e as medições usam a cena proto.tscn
## (ver docs/labs/VIS-LAB-001-RELATORIO.md).

const ErrorCapture := preload("res://tests/support/error_capture.gd")
const SuiteRunner := preload("res://tests/support/suite_runner.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var capture = ErrorCapture.install()
	print("VIS-LAB-001 | Godot ", Engine.get_version_info().string)
	var results := await SuiteRunner.run_script("res://tests/experiments/vis_customization/test_vis_lab.gd", capture)
	var assertions := 0
	var failures := 0
	for r in results:
		print("%s %s (%d asserções)" % ["PASS" if r["passed"] else "FAIL", r["name"], r["assertions"]])
		assertions += r["assertions"]
		failures += int(not r["passed"])
		for f in r["failures"]:
			printerr("   - ", f)
	var outside: Array = capture.global_errors()
	for e in outside:
		printerr("ERRO FORA DE TESTE: ", e)
	capture.uninstall()
	print("%d testes, %d falhas, %d asserções, %d erros fora de testes" % [results.size(), failures, assertions, outside.size()])
	quit(0 if not results.is_empty() and failures == 0 and outside.is_empty() else 1)
