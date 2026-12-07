extends RefCounted
## DEV-002-C04 — erros de execução do GDScript não podem produzir falso positivo.
## Executa a suíte de prova (tests/fixtures/runner_probe_suite.gd) por meio do
## mesmo SuiteRunner usado pelo runner real, num escopo de captura aninhado: os
## erros intencionais da suíte interna são atribuídos aos testes internos e não
## reprovam este teste. O teste negativo de ponta a ponta (exit != 0) está no
## relatório (procedimento com alteração temporária e restauração).

const ErrorCapture := preload("res://tests/support/error_capture.gd")
const SuiteRunner := preload("res://tests/support/suite_runner.gd")
const PROBE := "res://tests/fixtures/runner_probe_suite.gd"


func _by_name(results: Array) -> Dictionary:
	var out := {}
	for r: Dictionary in results:
		out[(r["name"] as String).get_slice("::", 1)] = r
	return out


func test_runtime_errors_fail_the_test(t) -> void:
	t.is_true(ErrorCapture.active != null, "captura de erros instalada pelo runner")
	if ErrorCapture.active == null:
		return
	print("[tests] (os SCRIPT ERROR a seguir são intencionais: autoteste do runner, C04)")
	var results: Array = await SuiteRunner.run_script(PROBE, ErrorCapture.active)
	var r := _by_name(results)
	t.eq(r.size(), 4, "quatro testes de prova executados")
	t.is_false(r["test_error_after_passing_assertion"]["passed"], "erro após asserção aprovada => FAIL")
	t.eq(r["test_error_after_passing_assertion"]["assertions"], 1, "só a asserção anterior ao erro contou")
	t.is_false(r["test_error_before_any_assertion"]["passed"], "erro antes de asserções => FAIL")
	t.is_false(r["test_push_error_after_assertion"]["passed"], "push_error => FAIL")
	t.is_true(r["test_clean"]["passed"], "teste limpo => PASS")
	var reason: String = str(r["test_error_after_passing_assertion"]["failures"])
	t.is_true(reason.contains("erro de execução") and reason.contains("chave_inexistente_intencional"),
			"falha cita o erro de execução")


func test_errors_do_not_leak_between_tests(t) -> void:
	if ErrorCapture.active == null:
		t.is_true(false, "captura não instalada")
		return
	var results: Array = await SuiteRunner.run_script(PROBE, ErrorCapture.active)
	t.is_true(_by_name(results)["test_clean"]["passed"], "erro de um teste não contamina o seguinte")


func test_missing_suite_fails(t) -> void:
	if ErrorCapture.active == null:
		t.is_true(false, "captura não instalada")
		return
	var results: Array = await SuiteRunner.run_script("res://tests/fixtures/" + "__inexistente__.gd", ErrorCapture.active)
	t.eq(results.size(), 1, "um resultado")
	t.is_false(results[0]["passed"], "suíte inexistente => FAIL")
