extends RefCounted
## DEV-027B T10 — camadas e escopo: a tela só conhece consultas, comandos e componentes;
## nenhuma conta de preço, prazo ou limite; e jogar por ela dá o mesmo estado dos mesmos
## comandos sem ela (A12). M13, M29 e M34.

const Co := preload("res://tests/fixtures/ui/company_app.gd")
const Checker := preload("res://tools/dependency_checker.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const DIR := "res://ui/screens/company/"
const FILES := ["company_panel.gd", "contracts_view.gd", "facilities_view.gd", "finance_view.gd", "loans_view.gd", "movements_view.gd"]


static func _code() -> Dictionary:
	var sources := Checker.collect_project_sources()
	var out := {}
	for path: String in sources:
		if path.begins_with(DIR):
			out[path.trim_prefix(DIR)] = Checker.strip_comments(sources[path])
	return out


func test_layers(t) -> void:
	var code := _code()
	var names: Array = code.keys()
	names.sort()
	t.eq(names, FILES, "os seis arquivos da §3")
	for file: String in code:
		for m in RegEx.create_from_string("(?:pre)?load\\(\"res://([^\"]+)\"").search_all(code[file]):
			var path := m.get_string(1)
			t.is_true(path.begins_with("ui/") or path.begins_with("core/contracts/") or path.begins_with("core/application/"), "%s importa %s" % [file, path])
			t.is_false(path.begins_with("ui/composition/"), "%s importa a composição" % file)
		for word in ["career:get_state", "capture_snapshot", "get_state", "core/domain", "res://modules/", "persistence/"]:
			t.is_false(code[file].contains(word), "%s usa %s" % [file, word])
		t.eq(code[file].count(".execute("), 1 if file == "company_panel.gd" else 0, "%s: só o painel executa" % file)


## As regras vêm das consultas: nenhum número delas na tela, e só a troca de unidade
## (dólar inteiro e percentual do teto, já da DEV-030A) mexe em valores.
func test_no_rules_in_the_screen(t) -> void:
	var rules := RegEx.create_from_string("(?<![\\w.])(12|24|36|30|90|120|365|3000|5000|10000|1000000|600000)(?!\\w)")
	var math := RegEx.create_from_string("(Cents|Bp|Days|Months)\"\\]\\s*[*/%]|[*/%]\\s*\\w+\\[\"\\w*(Cents|Bp|Days|Months)\"")
	var allowed := {"rules": ["const MONTHS := 12"], "math": ["var most: int = limit[\"availableCents\"] - limit[\"availableCents\"] % DOLLAR",
			"if margin * 100 <= cap[\"capCents\"] * PendingItems.CAP_NEAR_PERCENT:"]}
	var code := _code()
	for file: String in code:
		for line: String in code[file].split("\n"):
			if line.contains("Text.t(") or line.contains(" % [") or line.contains(") % "):
				line = RegEx.create_from_string("% (\\[|Text|_date|View|Parts)").sub(line, "", true)
			if rules.search(line) != null and not allowed["rules"].has(line.strip_edges()) and not line.contains("\"month\": 12, \"day\": 31"):
				t.is_true(false, "%s: número de regra: %s" % [file, line.strip_edges()])
			if math.search(line) != null and not allowed["math"].has(line.strip_edges()):
				t.is_true(false, "%s: conta: %s" % [file, line.strip_edges()])
	t.is_true(code.size() == FILES.size(), "arquivos lidos")


func test_same_state_without_the_screen(t) -> void:
	var s := Co.career([L.AERO])
	K.take(s, 1000000)
	var plain := Co.copy(s)
	var c = await Co.open(s)
	var before := M.fingerprint(s)
	for section in ["movements", "loans", "summary"]:
		await c.section(section)
	for tab in ["facilities", "contracts", "finances"]:
		await c.tab(tab)
	await c.tab("facilities")
	await c.tap(L.AERO)
	await c.tab("contracts")
	await c.tap("sponsor_slot:main")
	t.eq(M.fingerprint(s), before, "consultar não muda o estado")
	await c.press("Accept")
	await c.confirm()
	await c.tab("facilities")
	await c.tap(L.TRAINING)
	await c.press("OrderWork")
	await c.tab("finances")
	await c.section("loans")
	await c.press("TakeLoan")
	await c.confirm()
	t.eq(c.commands.size(), 3, "três comandos")
	for command: Array in c.commands:
		t.ok(plain.execute(F.cmd(command[0], command[1])), command[0])
	t.is_true(plain.capture_snapshot().value == c.session().capture_snapshot().value, "mesmo save, sequência e RNG")
	c.close()
