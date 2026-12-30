extends RefCounted
## DEV-027A T03 — donos do controlador raiz dividido: cada estado compartilhado em um
## só arquivo, sessão trocada só pelas funções do contexto, partes sem ciclo e toda
## ação de diálogo com dono.

const Checker := preload("res://tools/dependency_checker.gd")
const AppRoot := preload("res://ui/composition/app_root.gd")
const T10 := preload("res://tests/integration/test_dev003_t10_scope.gd")

const DIR := "res://ui/composition/"
const PARTS := ["app_context.gd", "career_flow.gd", "slots_flow.gd", "settings_flow.gd", "time_flow.gd", "confirmations.gd", "screen_factory.gd"]
## Estado que só o contexto guarda, e os nomes que ele tinha no controlador.
const SHARED := ["session", "career_id", "saves", "prefs", "router", "area_router", "areas", "slots_mode", "creating", "advancing", "last_advance", "mount_serial", "settings_draft",
		"settings_focus", "_creating", "_mount_serial", "_settings_draft", "_session_career_id", "_slots_mode"]


static func _code() -> Dictionary:
	var out := {}
	for name: String in PARTS + ["app_root.gd"]:
		out[name] = Checker.strip_comments(FileAccess.get_file_as_string(DIR + name))
	return out


func _found(pattern: String, text: String) -> bool:
	return RegEx.create_from_string(pattern).search(text) != null


func test_single_owner(t) -> void:
	var code := _code()
	for field: String in SHARED:
		for name: String in code:
			if name == "app_context.gd":
				continue
			var declared := RegEx.create_from_string("(?m)^(?:static )?var %s\\b([^\\n]*)(\\n\\tget: return _ctx\\.%s)?" % [field, field]).search(code[name])
			t.is_true(declared == null or not declared.get_string(2).is_empty(), "%s: segunda cópia de %s" % [name, field])
	for field in ["_dialog_action", "_dialog_payload", "_dialog_binding"]:
		t.eq(code.keys().filter(func(n: String) -> bool: return (code[n] as String).contains(field)), ["confirmations.gd"], "%s só nas confirmações" % field)
	for name: String in code:
		if name != "app_context.gd":
			t.is_false(_found("_ctx\\.(session|career_id)\\s*=(?!=)", code[name]), "%s não troca a sessão por fora do contexto" % name)
			t.is_false(_found("area_router\\.(reset|restore)\\(", code[name]), "%s não reinicia a posição por fora do contexto" % name)
	t.eq(code.keys().filter(func(n: String) -> bool: return _found("_ctx\\.(advancing|last_advance)\\s*=(?!=)", code[n])), ["time_flow.gd"], "só o fluxo do tempo liga a trava e grava o resultado")
	for call: Array in [["swap_session", ["career_flow.gd"]], ["restore_session", ["career_flow.gd"]], ["end_session", ["slots_flow.gd"]]]:
		t.eq(code.keys().filter(func(n: String) -> bool: return (code[n] as String).contains("_ctx.%s(" % call[0])), call[1], "quem chama %s" % call[0])


func test_no_cycles(t) -> void:
	var sources := Checker.collect_project_sources()
	var graph := {}
	for path: String in sources:
		if path.begins_with(DIR):
			graph[path] = Checker.references(sources[path]).filter(func(r: String) -> bool: return r.begins_with(DIR))
			t.is_true(T10.is_composition_exempt(path), "%s autorizado, um a um" % path)
	for part: String in PARTS:
		t.is_true(graph.has(DIR + part), "%s existe" % part)
		t.is_false((graph[DIR + part] as Array).has(DIR + "app_root.gd"), "%s não importa o controlador" % part)
	for start: String in graph:
		var reached := {}
		var queue: Array = (graph[start] as Array).duplicate()
		while not queue.is_empty():
			var next: String = queue.pop_back()
			if not reached.has(next):
				reached[next] = true
				queue.append_array(graph.get(next, []))
		t.is_false(reached.has(start), "%s num ciclo" % start)


func test_every_dialog_action_has_an_owner(t) -> void:
	var app := AppRoot.new()
	var asked := {}
	var code := _code()
	for name: String in code:
		for m in RegEx.create_from_string("(?:confirmations\\.|(?<![\\w.]))open(?:_text)?\\(\"(\\w+)\"").search_all(code[name]):
			asked[m.get_string(1)] = name
	t.is_true(asked.size() >= 9, "ações achadas: %s" % [asked.keys()])
	for action: String in asked:
		t.is_true(app.confirmations.has_owner(action), "%s, pedida em %s, tem dono" % [action, asked[action]])
	var owners := {}
	for part in [AppRoot, AppRoot.CareerFlow, AppRoot.SlotsFlow, AppRoot.SettingsFlow]:
		for action: String in part.ACTIONS:
			t.is_false(owners.has(action), "%s com um só dono" % action)
			owners[action] = true
			t.is_true(asked.has(action), "%s é pedida por alguém" % action)
	app.free()
