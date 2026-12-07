extends SceneTree
## Runner de testes headless (sem addons).
## Uso: godot --headless --path . --script res://tests/run_tests.gd
## Descobre tests/unit/test_*.gd e tests/integration/test_*.gd; executa cada
## método test_* com um TestContext novo. Saída 0 = tudo aprovado; 1 = falha.

const TestContext := preload("res://tests/support/test_context.gd")
const SUITE_DIRS: Array[String] = ["res://tests/unit", "res://tests/integration"]


func _initialize() -> void:
	print("[tests] Godot ", Engine.get_version_info().string)
	var files := _discover()
	var total := 0
	var passed := 0
	var total_assertions := 0
	var failed_names: Array[String] = []
	for path in files:
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			failed_names.append("%s (não carregou)" % path)
			print("[tests] FAIL ", path, " — script não carregou")
			total += 1
			continue
		var methods: Array[String] = []
		for m in script.get_script_method_list():
			var n: String = m["name"]
			if n.begins_with("test_") and not methods.has(n):
				methods.append(n)
		methods.sort()
		for method in methods:
			var suite: Object = script.new()
			var ctx := TestContext.new()
			suite.call(method, ctx)
			total += 1
			total_assertions += ctx.assertions
			var name := "%s::%s" % [path.get_file().get_basename(), method]
			if ctx.failures.is_empty() and ctx.assertions > 0:
				passed += 1
				print("[tests] PASS %s (%d asserções)" % [name, ctx.assertions])
			else:
				failed_names.append(name)
				print("[tests] FAIL %s" % name)
				if ctx.assertions == 0:
					print("        - nenhuma asserção executada")
				for f in ctx.failures:
					print("        - ", f)
	print("[tests] RESUMO: %d arquivos, %d testes, %d aprovados, %d falhos, %d asserções" % [
		files.size(), total, passed, total - passed, total_assertions])
	if failed_names.is_empty() and total > 0:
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
