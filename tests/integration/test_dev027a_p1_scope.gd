extends RefCounted
## DEV-027A parte 1 — arquitetura e escopo (A08, A10, A11): nenhum componente conhece
## sessão, regra ou texto.

const Checker := preload("res://tools/dependency_checker.gd")
const T10 := preload("res://tests/integration/test_dev003_t10_scope.gd")

const COMPONENTS: Array[String] = ["ui_tabs", "ui_touch_list", "ui_section_picker", "ui_stepper", "ui_loading"]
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


## Os componentes sem uso no jogo tinham aqui uma trava. O último dela, o seletor de
## valor, passou a ser usado na DEV-028A, junto com o seletor de seções.
