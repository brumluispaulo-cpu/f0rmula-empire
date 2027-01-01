extends RefCounted
## DEV-027A parte 1 — arquitetura e escopo (A08, A10, A11): nenhum componente conhece
## sessão, regra ou texto, e só as telas já entregues usam os seletores.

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


## O seletor de seções e o de quantidade só entram nas telas desta lista: Empresa
## (DEV-027B), Pessoas e Mercado (DEV-028A). Tela nova que os use entra aqui, à mão.
const USERS := {
	"ui_section_picker": ["company/finance_view", "market/hiring_view", "market/market_panel", "market/offer_form", "people/academy_view", "people/people_panel", "people/staff_view"],
	"ui_stepper": ["company/loans_view", "company/movements_view", "market/offer_form", "people/youth_filter_form"],
}


func test_selectors_are_used_only_where_delivered(t) -> void:
	var sources := Checker.collect_project_sources()
	for component: String in USERS:
		var users: Array = sources.keys().filter(func(path: String) -> bool:
			return path.begins_with("res://ui/") and Checker.references(sources[path]).has(_path(component)))
		users.sort()
		t.eq(users, USERS[component].map(func(name: String) -> String: return "res://ui/screens/%s.gd" % name), component)
