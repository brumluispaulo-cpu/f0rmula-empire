extends RefCounted
## Executa os métodos test_* de um script de teste e devolve o resultado de cada
## um. Cada teste é AGUARDADO (`await`): testes que esperam frames (layout de
## Containers, DEV-003) terminam antes do próximo começar — nada fica assíncrono
## em segundo plano. Testes síncronos continuam funcionando igual. Como
## `run_script` é uma corrotina, quem a chama deve usar `await`.
## Um teste é aprovado somente se: (1) executou ao menos uma asserção,
## (2) nenhuma asserção falhou e (3) nenhum erro de execução foi registrado
## durante ele (DEV-002-C04). Erros ao carregar/instanciar a suíte também reprovam.

const TestContext := preload("res://tests/support/test_context.gd")
const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")


## Retorna Array de {"name", "passed", "assertions", "failures": Array[String]}.
static func run_script(path: String, capture) -> Array:
	var results: Array = []
	var load_scope: int = capture.begin_scope()
	var script: GDScript = load(path)
	var load_errors: Array = capture.end_scope(load_scope)
	if script == null or not script.can_instantiate() or not load_errors.is_empty():
		var reasons: Array[String] = ["script não carregou"]
		for e in load_errors:
			reasons.append("erro ao carregar: %s" % e)
		results.append({"name": path.get_file().get_basename(), "passed": false, "assertions": 0, "failures": reasons})
		return results
	var methods: Array[String] = []
	for m in script.get_script_method_list():
		var n: String = m["name"]
		if n.begins_with("test_") and not methods.has(n):
			methods.append(n)
	methods.sort()
	for method in methods:
		results.append(await _run_one(script, path, method, capture))
	return results


static func _run_one(script: GDScript, path: String, method: String, capture) -> Dictionary:
	var ctx := TestContext.new()
	LocalizationSetup.install()  # DEV-009: cada teste começa em pt-BR (estado isolado)
	var engine_fps := Engine.max_fps
	var scope: int = capture.begin_scope()
	var suite: Object = script.new()
	await suite.call(method, ctx)
	var errors: Array = capture.end_scope(scope)
	var failures: Array[String] = ctx.failures.duplicate()
	if Engine.max_fps != engine_fps:
		failures.append("Engine.max_fps não restaurado pelo teste")
		Engine.max_fps = engine_fps
	LocalizationSetup.install()
	if ctx.assertions == 0:
		failures.append("nenhuma asserção executada")
	for e in errors:
		failures.append("erro de execução: %s" % e)
	return {
		"name": "%s::%s" % [path.get_file().get_basename(), method],
		"passed": failures.is_empty(),
		"assertions": ctx.assertions,
		"failures": failures,
	}
