extends RefCounted
## FIXTURE DE TESTE (DEV-002-C04) — suíte de prova para o autoteste do runner.
## NÃO é descoberta pelo runner (nome não começa por test_ e fica em fixtures).
## Os erros de execução abaixo são INTENCIONAIS e aparecem no log como
## "SCRIPT ERROR" durante tests/unit/test_c04_runner_errors.gd.


func test_error_after_passing_assertion(t) -> void:
	t.is_true(true, "asserção aprovada antes do erro")
	var d: Dictionary = {}
	var _x: int = d["chave_inexistente_intencional"]  # erro de execução intencional
	t.is_true(true, "não deve ser alcançada")


func test_error_before_any_assertion(t) -> void:
	var arr: Array = []
	var _y: int = arr[5]  # erro de execução intencional
	t.is_true(true, "não deve ser alcançada")


func test_push_error_after_assertion(t) -> void:
	t.is_true(true, "asserção aprovada")
	push_error("push_error intencional do autoteste do runner")


func test_clean(t) -> void:
	t.is_true(true, "teste limpo")
