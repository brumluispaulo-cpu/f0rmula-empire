extends SceneTree
## Runner de testes headless (sem addons).
## Uso: godot --headless --path . --script res://tests/run_tests.gd
## Descobre tests/unit/test_*.gd e tests/integration/test_*.gd e executa cada
## método test_* (tests/support/suite_runner.gd). Erros de execução do GDScript
## são capturados por teste e reprovam (DEV-002-C04); erros fora de qualquer
## teste também reprovam a execução. Saída 0 = tudo aprovado; 1 = falha.

const ErrorCapture := preload("res://tests/support/error_capture.gd")
const SuiteRunner := preload("res://tests/support/suite_runner.gd")
const SUITE_DIRS: Array[String] = ["res://tests/unit", "res://tests/integration"]


func _initialize() -> void:
	print("[tests] Godot ", Engine.get_version_info().string)
	var capture = ErrorCapture.install()
	var files := _discover()
	var total := 0
	var passed := 0
	var total_assertions := 0
	for path in files:
		for r: Dictionary in await SuiteRunner.run_script(path, capture):
			total += 1
			total_assertions += r["assertions"]
			if r["passed"]:
				passed += 1
				print("[tests] PASS %s (%d asserções)" % [r["name"], r["assertions"]])
			else:
				print("[tests] FAIL %s" % r["name"])
				for f in r["failures"]:
					print("        - ", f)
	var outside: Array = capture.global_errors()
	for e in outside:
		print("[tests] ERRO FORA DE TESTE: ", e)
	var warnings: int = capture.warnings
	capture.uninstall()
	print("[tests] RESUMO: %d arquivos, %d testes, %d aprovados, %d falhos, %d asserções, %d erros fora de testes, %d avisos" % [
		files.size(), total, passed, total - passed, total_assertions, outside.size(), warnings])
	if total > 0 and passed == total and outside.is_empty():
		print("[tests] RESULTADO: SUCESSO")
		quit(0)
	else:
		print("[tests] RESULTADO: FALHA")
		quit(1)


func _discover() -> Array[String]:
	var out: Array[String] = []
	for dir_path in SUITE_DIRS:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		for f in dir.get_files():
			if f.begins_with("test_") and f.ends_with(".gd"):
				out.append(dir_path.path_join(f))
	out.sort()
	return out
