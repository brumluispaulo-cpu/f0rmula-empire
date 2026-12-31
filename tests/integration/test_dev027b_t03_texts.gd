extends RefCounted
## DEV-027B T03 — todo tipo do razão, de obrigação, linha do relatório e motivo tem texto
## nos dois idiomas; os fragmentos têm as mesmas chaves e os mesmos lugares; e nenhum
## texto novo manda pagar conta nem escreve prazo, percentual ou marco (§4.6, A09).

const Result := preload("res://core/contracts/result.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")
const Checker := preload("res://tools/dependency_checker.gd")
const Table := preload("res://tests/fixtures/ui/reason_table.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")
const Pt := preload("res://localization/modules/company/pt_br.gd")
const En := preload("res://localization/modules/company/en.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")

const COMMANDS := ["commercial:", "economy:", "facilities:"]


## Linhas de um relatório de verdade, com todos os tipos que outro módulo pode pedir.
static func _report_kinds() -> Array:
	var s := E.career()
	for kind: String in LedgerKinds.KINDS:
		if not LedgerKinds.INTERNAL.has(kind):
			var income: bool = LedgerKinds.KINDS[kind]["sign"] == LedgerKinds.INCOME
			E.emit(s, [["income_requested" if income else "charge_requested", E.charge(kind, 100, "um de cada")]])
	var r: Dictionary = s.query(F.qry("economy:monthly_report", {"season": 1, "month": 1})).value
	return (r["income"] + r["expenses"]).map(func(l: Dictionary) -> String: return l["kind"])


func test_every_kind_has_text(t) -> void:
	var tables := LocalizationSetup.tables()
	var kinds: Array = LedgerKinds.KINDS.keys() + ["loan_interest"]
	for language: String in tables:
		var texts: Dictionary = tables[language]["MODULES"]
		for kind: String in kinds + _report_kinds():
			t.is_true(str(texts.get("economy.ledger." + kind, "")) != "", "%s: %s" % [language, kind])
		for stage in ["alert", "crisis", "insolvent"]:
			t.is_true(texts.has("economy.stage." + stage) and (texts.has("company.stage_" + stage) or stage == "alert"), "%s: estágio %s" % [language, stage])


## Cada motivo dos oito comandos e das consultas de Empresa, pela tabela da DEV-027A.
func test_every_reason_has_text(t) -> void:
	var count := 0
	for language: String in Locale.languages():
		Locale.set_language(language)
		var generic: String = Reason.text("none:such")
		for code: String in Table.PLAYER:
			if (Table.PLAYER[code] as Array).any(func(c: String) -> bool: return COMMANDS.any(func(m: String) -> bool: return c.begins_with(m))):
				count += 1
				t.is_true(Reason.text(code) != generic and not Reason.text(code).is_empty(), "%s: %s" % [language, code])
		t.is_true(Reason.text("career_ended") != generic, "%s: encerrada" % language)
	Locale.set_language("pt_BR")
	t.is_true(count > 30, "motivos conferidos: %d" % count)


static func _slots(text: String) -> Array:
	var found: Array = []
	for m in RegEx.create_from_string("%[sd%]").search_all(text):
		found.append(m.get_string())
	found.sort()
	return found


func test_fragments_match(t) -> void:
	var pt: Dictionary = Pt.TEXTS
	var en: Dictionary = En.TEXTS
	t.eq(pt.keys().filter(func(k: String) -> bool: return not en.has(k)) + en.keys().filter(func(k: String) -> bool: return not pt.has(k)), [], "mesmas chaves")
	for key: String in pt:
		t.eq(_slots(pt[key]), _slots(en.get(key, "")), "%s: mesmos lugares" % key)
		t.is_true(key.begins_with("company."), "%s: dono" % key)


func test_texts_do_not_order_nor_count(t) -> void:
	for texts: Dictionary in [Pt.TEXTS, En.TEXTS]:
		for key: String in texts:
			var text: String = " " + texts[key].to_lower()
			for word in ["pague", " pay the", " pay your", " pay it"]:
				t.is_false(text.contains(word), "%s manda pagar: %s" % [key, text])
			for number in ["90", "120", "30%", "30 %", "15%", "50%", "600.000", "10.000", "10,000"]:
				t.is_false(text.contains(number), "%s escreve %s: %s" % [key, number, text])


## Toda chave escrita no código existe, e toda chave do fragmento é usada.
func test_keys_in_use(t) -> void:
	var code := ""
	var sources := Checker.collect_project_sources()
	for path: String in sources:
		if path.begins_with("res://ui/"):
			code += Checker.strip_comments(sources[path])
	for m in RegEx.create_from_string("\"(company\\.[a-z_]+[a-z])\"").search_all(code):
		t.is_true(Pt.TEXTS.has(m.get_string(1)), "chave sem texto: %s" % m.get_string(1))
	var built := RegEx.create_from_string("\"(company\\.[a-z_]*_|company\\.)\" \\+|\"(company\\.)%s_")
	var starts := built.search_all(code).map(func(m: RegExMatch) -> String: return m.get_string(1) + m.get_string(2))
	t.is_true(starts.size() > 3, "chaves montadas: %s" % [starts])
	for key: String in Pt.TEXTS:
		t.is_true(code.contains("\"%s\"" % key) or starts.any(func(s: String) -> bool: return s != "" and key.begins_with(s)), "chave sem uso: %s" % key)
