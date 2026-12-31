extends RefCounted
## DEV-028A T12 — os dois painéis nos tamanhos, idiomas, margens e textos longos da
## VISUAL-020 §8, e a primeira dobra em 960 × 540.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const Layout := preload("res://tests/integration/test_dev030a_t11_layout.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const P := Lab.P
const D := Lab.D
const BIG := 99999999900
const NAME := {"given": "Maximiliano Alexandre", "family": "Albuquerque Vasconcelos"}
const CODE := "[a-z0-9]+_[a-z0-9_]+|(person|facility|department|staff_function|country|market_offer|staff_contract):"


## Nome comprido e valores de nove dígitos em tudo o que as consultas devolvem.
static func _stretch(value: Variant) -> Variant:
	if value is Array:
		return value.map(_stretch)
	if value is Dictionary:
		var out := {}
		for key: Variant in value:
			if key == "name":
				out[key] = NAME
			elif str(key).ends_with("Cents") and typeof(value[key]) == TYPE_INT and not key in ["askingMonthlyCents", "topMonthlyCents", "monthlyCents"]:
				out[key] = BIG
			else:
				out[key] = _stretch(value[key])
		return out
	return value


static func _career() -> RefCounted:
	var s := Lab.rich()
	P.hire(s, P.MECHANIC, 2)
	P.hire(s, P.COMMERCIAL)
	P.propose(s, P.TECHNICIAN)
	var refused: Dictionary = P.available(s, P.RACE_ENGINEER)[0]
	P.offer(s, refused["personId"], refused["askingMonthlyCents"] - 100)
	Lab.C.go_to(s, D.at(1, 8))
	P.propose(s, P.TECHNICIAN)
	return s


func _walk(t, language: String) -> void:
	var layout := Layout.new()
	var code := RegEx.create_from_string(CODE)
	for size: Array in Layout.SIZES:
		var s := _career()
		var hired: String = P.people(s)["contracts"][0]["personId"]
		var answered: String = P.ask(s, "market:offers").value["answers"].filter(func(a: Dictionary) -> bool: return not a["accepted"])[0]["personId"]
		var lab = await Lab.open(s, size[0], size[1], language)
		lab.app.app.set_insets(SafeArea.from_logical(48, 8, 16, 24))
		for long in [false, true]:
			if long:
				for type in ["people:payroll", "people:staff", "people:history", "people:terminate_quote", "people:identify", "market:list", "market:quote"]:
					lab.spy.replace[type] = _stretch
				lab.spy.replace["people:terminate_quote"] = func(v: Dictionary) -> Dictionary: return _stretch(v).merged({"dueAt": {"season": 2, "month": 1, "day": 1, "hour": 0}}, true)
				lab.spy.replace["people:staff"] = func(v: Array) -> Array: return _stretch(v)
			var places: Array = [["people", ""], ["people", hired], ["market", ""], ["market", P.available(s, P.MECHANIC)[0]["personId"]], ["market", P.available(s, P.ENGINEER)[0]["personId"]], ["market", "offers"]]
			for place: Array in places:
				await lab.go(place[0], place[1])
				await _look(t, lab, layout, code, "%s, %s, %d, %s %s%s" % [language, size[0], size[1], place[0], place[1], ", longo" if long else ""])
			await lab.tap(answered)
			await _look(t, lab, layout, code, "%s, %s, %d, resposta" % [language, size[0], size[1]])
			await lab.go("market")
			await lab.tap(P.ENGINEER)
			await _look(t, lab, layout, code, "%s, %s, %d, livres" % [language, size[0], size[1]])
			await lab.go("people")
			await lab.pick("history")
			await _look(t, lab, layout, code, "%s, %s, %d, histórico" % [language, size[0], size[1]])
		lab.spy.failing_queries = ["people:staff"] as Array[String]
		lab.panel().open_item("")
		await _look(t, lab, layout, code, "%s, %s, %d, erro" % [language, size[0], size[1]])
		t.eq(lab.home._names.missing(), [] as Array[String], "%s: nenhum nome faltou" % language)
		lab.close()


func _look(t, lab, layout, code: RegEx, label: String) -> void:
	await lab.settle(4)
	layout._check(t, lab.home, label)
	for line: String in lab.lines():
		t.is_true(code.search(line) == null, "%s: código à vista em '%s'" % [label, line])


func test_portuguese(t) -> void:
	await _walk(t, "pt_BR")


func test_english(t) -> void:
	await _walk(t, "en")


## Encerrada, 31/12 e vazio, também sem corte.
func test_other_states(t) -> void:
	var layout := Layout.new()
	var code := RegEx.create_from_string(CODE)
	var last := Lab.rich()
	Lab.C.go_to(last, D.at(12, 31, 23))
	for language in ["pt_BR", "en"]:
		for career: Array in [["encerrada", Lab.ended()], ["31/12", last], ["vazio", Lab.rich()]]:
			var lab = await Lab.open(career[1], Vector2i(960, 540), Layout.LARGE, language)
			for place: Array in [["people", ""], ["market", ""], ["market", P.available(career[1], P.MECHANIC)[0]["personId"]], ["market", "offers"]]:
				await lab.go(place[0], place[1])
				await _look(t, lab, layout, code, "%s, %s, %s" % [language, career[0], place])
			lab.close()


## 960 × 540: folha e vagas; funções; e, no formulário, salário e cada motivo inteiro.
func test_first_fold(t) -> void:
	var layout := Layout.new()
	for language in ["pt_BR", "en"]:
		for profile in [Layout.NORMAL, Layout.LARGE]:
			var label := "%s, %d" % [language, profile]
			var s := _career()
			var lab = await Lab.open(s, Vector2i(960, 540), profile, language)
			await lab.go("people")
			var groups := [Text.t("people.payroll"), Text.t("people.vacancies"), Text.t("people.per_month") % Text.currency(P.ask(s, "people:payroll").value["staffMonthlyCents"]),
					"%s: %s" % [Text.t("people.research_centers"), Text.t("people.vacancies_none")]]
			t.eq(layout._in_first_fold(lab.home, groups), [], "%s: folha e vagas" % label)
			await lab.go("market")
			var names := CatalogNamesOf.first_two(lab)
			t.eq(layout._in_first_fold(lab.home, names), [], "%s: funções" % label)
			await lab.go("market", P.available(s, P.MECHANIC)[0]["personId"])
			var form = lab.panel().form
			for state: Array in [[{}, Text.t("market.can_send")], [{"freeVacancies": 0}, Reason.text("capacity_exceeded")], [{"blockedBy": "insufficient_free_cash"}, Reason.text("insufficient_free_cash")],
					[{"blockedBy": "cap_margin_exceeded"}, Reason.text("cap_margin_exceeded")], [{"freeVacanciesWithPending": 0}, Text.t("market.pending_places")],
					[{"blockedWithPending": "insufficient_free_cash"}, Text.t("market.pending_cash")], [{"blockedWithPending": "cap_margin_exceeded"}, Text.t("market.pending_margin")]]:
				form._show_quote((form.quote as Dictionary).merged({"freeVacancies": 2, "blockedBy": null, "freeVacanciesWithPending": 1, "blockedWithPending": null}, true).merged(state[0], true))
				await lab.settle(3)
				t.eq(layout._in_first_fold(lab.home, [form.salary.min_label.text, form.salary.max_label.text, state[1]]), [], "%s: %s" % [label, state[1]])
				t.is_true(Lab.Harness.contains(Lab.Harness.rect(lab.home.shell.content_scroll), Lab.Harness.rect(form.salary.input)), "%s: o salário inteiro" % label)
			lab.close()


## Nomes das duas primeiras funções, como a tela os escreve.
class CatalogNamesOf:
	static func first_two(lab) -> Array:
		return [P.ENGINEER, P.TECHNICIAN].map(func(id: String) -> String: return lab.home._names.name_of(id))
