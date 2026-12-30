extends RefCounted
## DEV-027A parte 1 — arquitetura e escopo (A08, A10, A11): nenhum componente conhece
## sessão, regra ou texto, e só quem já foi entregue os usa.

const Checker := preload("res://tools/dependency_checker.gd")
const T10 := preload("res://tests/integration/test_dev003_t10_scope.gd")

const COMPONENTS: Array[String] = ["ui_tabs", "ui_touch_list", "ui_section_picker", "ui_stepper", "ui_loading",
		"ui_attributes", "ui_comparison"]
const NAMES_FACADE := "res://ui/screens/catalog_names.gd"
const ALLOWED_REFS: Array[String] = ["res://ui/theme/", "res://ui/components/", "res://ui/layout/safe_area.gd"]


func _path(component: String) -> String:
	return "res://ui/components/%s.gd" % component


func test_components_know_nothing_of_the_game(t) -> void:
	var sources := Checker.collect_project_sources()
	for component in COMPONENTS:
		var src: String = sources[_path(component)]
		t.eq(T10.ui_component_problems(_path(component), src), [] as Array[String], "%s: regras de componente" % component)
		for ref: String in Checker.references(src):
			t.is_true(ALLOWED_REFS.any(func(prefix: String) -> bool: return ref.begins_with(prefix)), "%s não depende de %s" % [component, ref])
		t.is_false(Checker.strip_comments(src).contains("Color("), "%s: cores só pelos tokens" % component)
	for ref: String in Checker.references(sources[NAMES_FACADE]):
		t.is_true(T10._ref_allowed(ref), "fachada de nomes não depende de %s" % ref)


## Vale para esta parte: as próximas entregas tiram daqui o que passarem a usar. O seletor
## de seções e o de quantidade são só de Empresa, desde a DEV-027B.
func test_nothing_new_is_used_by_the_game(t) -> void:
	var sources := Checker.collect_project_sources()
	# A fachada de nomes saiu daqui na parte 2: a moldura a entrega aos painéis. As abas,
	# a lista, o painel de carregamento e os ícones saíram na DEV-030A: Início e avanço.
	var new_files: Array = ["ui_section_picker", "ui_stepper"].map(_path)
	for path: String in sources:
		if path.begins_with("res://ui/screens/company/"):
			continue
		if not path.begins_with("res://ui/") or new_files.has(path) or path == "res://ui/components/ui_icon.gd":
			continue
		for ref: String in Checker.references(sources[path]):
			t.is_false(new_files.has(ref), "%s ainda não usa %s" % [path, ref])
