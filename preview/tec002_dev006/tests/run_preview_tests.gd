extends SceneTree
## TEC-002 — runner dos testes da entrada experimental (fora de tests/, para não
## alterar a suíte oficial nem o verificador de arquitetura da main).
## Uso: godot --headless --path . --script res://preview/tec002_dev006/tests/run_preview_tests.gd
## Reaproveita o executor de suítes oficial (captura de erros por teste).

const ErrorCapture := preload("res://tests/support/error_capture.gd")
const SuiteRunner := preload("res://tests/support/suite_runner.gd")
const FILES: Array[String] = ["res://preview/tec002_dev006/tests/test_tec002_preview.gd",
		"res://preview/tec002_dev006/tests/test_tec002_diagnostics.gd"]


func _initialize() -> void:
	var capture = ErrorCapture.install()
	var total := 0
	var passed := 0
	var assertions := 0
	for path in FILES:
		for r: Dictionary in await SuiteRunner.run_script(path, capture):
			total += 1
			assertions += r["assertions"]
			if r["passed"]:
				passed += 1
				print("[tec002] PASS %s (%d asserções)" % [r["name"], r["assertions"]])
			else:
				print("[tec002] FAIL %s" % r["name"])
				for f in r["failures"]:
					print("        - ", f)
	var outside: Array = capture.global_errors()
	for e in outside:
		print("[tec002] ERRO FORA DE TESTE: ", e)
	capture.uninstall()
	print("[tec002] RESUMO: %d testes, %d aprovados, %d falhos, %d asserções, %d erros fora de testes" % [
			total, passed, total - passed, assertions, outside.size()])
	var ok := total > 0 and passed == total and outside.is_empty()
	print("[tec002] RESULTADO: %s" % ("SUCESSO" if ok else "FALHA"))
	quit(0 if ok else 1)
