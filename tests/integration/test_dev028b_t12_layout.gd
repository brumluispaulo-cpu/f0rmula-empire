extends RefCounted
## DEV-028B T12 — as telas de piloto e de rival nos tamanhos, idiomas, margens e textos
## longos da VISUAL-020 §8; a primeira dobra em 960 × 540; e os nomes da comparação
## sempre a no máximo oito linhas.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const Layout := preload("res://tests/integration/test_dev030a_t11_layout.gd")
const StaffLayout := preload("res://tests/integration/test_dev028a_t12_layout.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const Text := preload("res://ui/screens/app_text.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const P := Lab.P
const D := Lab.D
const CODE := StaffLayout.CODE + "|(driver_salary_band|driver_attribute|rival_team|symbol|livery|category|management_profile):"


## Elenco com vaga, proposta aguardando e rivais nascidas.
static func _career() -> RefCounted:
	var s := R.career()
	Lab.C.go_to(s, D.at(1, 3, 2))
	P.hire_driver(s, P.TITULAR)
	P.hire_driver(s, P.TITULAR, 1, P.ELITE)
	P.hire_driver(s, P.RESERVE)
	P.propose_driver(s, P.RESERVE)
	return s


## O nome da equipe é texto, e o dos pilotos dela, nome e sobrenome.
static func _long_team(team: Dictionary) -> Dictionary:
	return StaffLayout._stretch(team).merged({"name": "Albuquerque Vasconcelos Internacional Racing"}, true)


func _walk(t, language: String, half: int) -> void:
	var layout := Layout.new()
	var code := RegEx.create_from_string(CODE)
	var s := _career()
	var team: Array = P.ask(s, "people:drivers").value
	var pending: String = P.market(s)["offers"][0]["personId"]
	var free: String = P.drivers(s, P.ELITE)[0]["personId"]
	for size_index in range(half, Layout.SIZES.size(), 2):
		var size: Array = Layout.SIZES[size_index]
		var lab = await Lab.open(s, size[0], size[1], language)
		lab.app.app.set_insets(SafeArea.from_logical(48, 8, 16, 24))
		for long in [false, true]:
			if long:
				for type in ["people:payroll", "people:drivers", "people:history", "people:terminate_quote", "people:identify", "market:list", "market:quote"]:
					lab.spy.replace[type] = StaffLayout._stretch
				lab.spy.replace["rivals:teams"] = func(v: Array) -> Array: return v.map(_long_team)
				lab.spy.replace["rivals:team"] = _long_team
			var label := "%s, %s, %d%s" % [language, size[0], size[1], ", longo" if long else ""]
			for place: Array in [["people", "", "drivers"], ["people", team[0]["personId"], "drivers"], ["market", "drivers", ""], ["market", free, ""], ["market", pending, ""], ["market", "offers", ""]]:
				await lab.go(place[0], place[1], place[2])
				await _look(t, lab, layout, code, "%s, %s" % [label, place])
			await lab.go("people", team[0]["personId"], "drivers")
			await lab.press("Compare")
			await _look(t, lab, layout, code, "%s, escolha" % label)
			lab.panel().compare_view._on_chosen(free)
			await _look(t, lab, layout, code, "%s, comparação" % label)
			await lab.go("people", "", "drivers")
			await lab.pick("history")
			await _look(t, lab, layout, code, "%s, histórico" % label)
			await lab.go("market")
			await lab.tap("rivals")
			await _look(t, lab, layout, code, "%s, rivais" % label)
			await lab.tap(lab.panel().lists[0].rows()[0].item_id)
			await _look(t, lab, layout, code, "%s, rival" % label)
			await lab.tap(lab.panel().lists[0].rows()[0].item_id)
			await _look(t, lab, layout, code, "%s, piloto rival" % label)
		t.eq(lab.home._names.missing(), [] as Array[String], "%s: nenhum nome faltou" % language)
		lab.close()


func _look(t, lab, layout, code: RegEx, label: String) -> void:
	await lab.settle(3)
	layout._check(t, lab.home, label)
	for line: String in lab.lines():
		t.is_true(code.search(line) == null, "%s: código à vista em '%s'" % [label, line])


func test_portuguese(t) -> void:
	await _walk(t, "pt_BR", 0)


func test_portuguese_other_sizes(t) -> void:
	await _walk(t, "pt_BR", 1)


func test_english(t) -> void:
	await _walk(t, "en", 0)


func test_english_other_sizes(t) -> void:
	await _walk(t, "en", 1)


## 960 × 540: quem é, contrato ou pedidos e o botão que leva à ação; e a primeira linha de
## livres abaixo do filtro.
func test_first_fold(t) -> void:
	var layout := Layout.new()
	var s := _career()
	var hired: Dictionary = P.ask(s, "people:drivers").value[1]
	var free: Dictionary = P.drivers(s, P.ELITE)[0]
	for language in ["pt_BR", "en"]:
		for profile in [Layout.NORMAL, Layout.LARGE]:
			var label := "%s, %d" % [language, profile]
			var lab = await Lab.open(s, Vector2i(960, 540), profile, language)
			var fold: Rect2
			for case: Array in [["people", hired, Text.t("people.per_month") % Text.currency(hired["monthlyCents"])], ["market", free, Text.t("people.asks_reserve") % Text.currency(free["reserveMonthlyCents"])]]:
				await lab.go(case[0], case[1]["personId"], "drivers" if case[0] == "people" else "")
				fold = Lab.Harness.rect(lab.home.shell.content_scroll)
				t.eq(layout._in_first_fold(lab.home, ["%s %s" % [case[1]["name"]["given"], case[1]["name"]["family"]], case[2]]), [], "%s, %s: quem é e quanto" % [label, case[0]])
				t.is_true(Lab.Harness.contains(fold, Lab.Harness.rect((lab.node("GoToAction") as Variant).button)), "%s, %s: o botão da ação" % [label, case[0]])
				await lab.press("GoToAction")
				await lab.settle(3)
				var action: Control = lab.node("Terminate") if case[0] == "people" else lab.panel().form.roles
				t.is_true(fold.intersects(Lab.Harness.rect(action)), "%s, %s: e leva a ela" % [label, case[0]])
			await lab.go("market", "drivers")
			fold = Lab.Harness.rect(lab.home.shell.content_scroll)
			t.is_true(Lab.Harness.contains(fold, Lab.Harness.rect(lab.panel().lists[0].rows()[0])), "%s: a primeira linha inteira (%s em %s)" % [label, Lab.Harness.rect(lab.panel().lists[0].rows()[0]), fold])
			lab.close()


## Em cada bloco da comparação, uma linha com os dois nomes a no máximo oito linhas acima.
func test_names_near_every_value(t) -> void:
	var s := _career()
	var lab = await Lab.open(s, Vector2i(960, 540), Layout.LARGE)
	await lab.go("people", P.ask(s, "people:drivers").value[0]["personId"], "drivers")
	await lab.press("Compare")
	lab.panel().compare_view._on_chosen(P.drivers(s)[0]["personId"])
	await lab.settle(6)
	for table in lab.panel().compare_view.comparisons:
		var since := 99
		for child in table.get_children():
			since = 0 if table.title_rows().has(child) else since + 1
			t.is_true(since <= 8, "%d linhas sem os nomes" % since)
	t.eq(lab.panel().compare_view.comparisons.map(func(c) -> int: return c.title_rows().size()), [1, 1, 2], "situação, dinheiro e atributos")
	lab.close()


func test_ended_and_last_day(t) -> void:
	var layout := Layout.new()
	var code := RegEx.create_from_string(CODE)
	var last := Lab.with_drivers()
	Lab.C.go_to(last, D.at(12, 31, 23))
	for language in ["pt_BR", "en"]:
		for career: Array in [["encerrada", Lab.ended()], ["31/12", last], ["vazio", Lab.rich()]]:
			var lab = await Lab.open(career[1], Vector2i(960, 540), Layout.LARGE, language)
			for place: Array in [["people", "", "drivers"], ["market", "drivers", ""], ["market", P.drivers(career[1])[0]["personId"], ""]]:
				await lab.go(place[0], place[1], place[2])
				await _look(t, lab, layout, code, "%s, %s, %s" % [language, career[0], place])
			lab.close()
