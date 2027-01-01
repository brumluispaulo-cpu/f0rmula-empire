extends RefCounted
## DEV-028C T11 — as telas da academia nos tamanhos, idiomas, margens e nomes longos da
## VISUAL-020 §8; a primeira dobra em 960 × 540; e a marca opcional dos atributos (§4.3).
## Alvo de M27.

const Y := preload("res://tests/fixtures/ui/youth_lab.gd")
const Layout := preload("res://tests/integration/test_dev030a_t11_layout.gd")
const StaffLayout := preload("res://tests/integration/test_dev028a_t12_layout.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const Text := preload("res://ui/screens/app_text.gd")
const UiAttributes := preload("res://ui/components/ui_attributes.gd")
const Harness := Y.Lab.Harness
const A := Y.A
const D := Y.D
const P := Y.P
const CODE := StaffLayout.CODE + "|(driver_salary_band|driver_attribute|academy_funding):"


## Um financiado de 18 com vencida, um menor observado, filtro de três e proposta a outro.
static func _career() -> Array:
	var s := A.career(4)
	var adult: String = A.birthdays(s)[0][0]
	A.fund(s, adult)
	var minor: String = A.birthdays(s)[-1][0]
	A.run(s, "watch", {"personId": minor})
	Y.set_filter(s, [[0, 5], [3, 5], [7, 5]])
	Y.adults(s)
	var month: int = D.now(s)["month"] + 1
	Y.miss_fee(s, month)
	return [s, adult, minor]


func _walk(t, language: String, half: int) -> void:
	var layout := Layout.new()
	var code := RegEx.create_from_string(CODE)
	var made := _career()
	var s: RefCounted = made[0]
	for size_index in range(half, Layout.SIZES.size(), 2):
		var size: Array = Layout.SIZES[size_index]
		var lab = await Y.open(s, size[0], size[1], language)
		lab.app.app.set_insets(SafeArea.from_logical(48, 8, 16, 24))
		for long in [false, true]:
			if long:
				for type in ["academy:list", "academy:quote", "people:drivers"]:
					lab.spy.replace[type] = StaffLayout._stretch
			var label := "%s, %s, %d%s" % [language, size[0], size[1], ", longo" if long else ""]
			for item: String in ["", "funded", "watched", made[1], made[2]]:
				await Y.go(lab, item)
				await _look(t, lab, layout, code, "%s, '%s'" % [label, item])
			await lab.press("Priorities")
			await _look(t, lab, layout, code, "%s, escolha" % label)
			await Y.go(lab)
			await lab.tap("filter")
			await _look(t, lab, layout, code, "%s, filtro" % label)
			await Y.go(lab, made[1])
			await lab.press("Compare")
			await _look(t, lab, layout, code, "%s, com quem" % label)
			await lab.tap(made[2])
			await _look(t, lab, layout, code, "%s, comparação" % label)
			await lab.press("See0")
			await _look(t, lab, layout, code, "%s, ver" % label)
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


## 960 × 540: o primeiro jovem inteiro abaixo do filtro; no detalhe, quem é e a ação.
func test_first_fold(t) -> void:
	for filtered in [false, true]:
		var s := A.career()
		if filtered:
			Y.set_filter(s, [[0, 5]])
		for language in ["pt_BR", "en"]:
			for profile in [Layout.NORMAL, Layout.LARGE]:
				var label := "%s, %d, filtro %s" % [language, profile, filtered]
				var lab = await Y.open(s, Vector2i(960, 540), profile, language)
				await Y.go(lab)
				await lab.settle(4)
				var fold := Harness.rect(lab.home.shell.content_scroll)
				var first := Harness.rect(lab.panel().lists[1].rows()[0])
				t.is_true(Harness.contains(fold, first), "%s: o primeiro jovem (%s em %s)" % [label, first, fold])
				await Y.go(lab, A.youth_ids(s)[0])
				await lab.settle(4)
				t.is_true(Harness.contains(fold, Harness.rect(lab.node("GoToAction").button)), "%s: a ação" % label)
				await lab.press("GoToAction")
				await lab.settle(3)
				t.is_true(absf(Harness.rect(lab.node("FundingCard")).position.y - fold.position.y) <= 1.0 and lab.node("Priorities").button.has_focus(), "%s: e leva ao bloco, no alto" % label)
				lab.close()


func test_ended_last_day_and_error(t) -> void:
	var layout := Layout.new()
	var code := RegEx.create_from_string(CODE)
	var last := A.career()
	Y.C.go_to(last, D.at(12, 31, 23))
	for language in ["pt_BR", "en"]:
		for career: Array in [["31/12", last], ["sem centro", P.career()]]:
			var lab = await Y.open(career[1], Vector2i(960, 540), Layout.LARGE, language)
			for item: String in ["", "funded", "watched", A.youth_ids(career[1])[0]]:
				await Y.go(lab, item)
				await _look(t, lab, layout, code, "%s, %s, '%s'" % [language, career[0], item])
			lab.spy.failing_queries = ["academy:list"] as Array[String]
			lab.panel().reload()
			await _look(t, lab, layout, code, "%s, erro" % language)
			lab.close()


## Só marca, só ganho, os dois e nenhum: a segunda linha só existe com um deles, e quem não
## passa `mark` (a tela de pilotos) fica igual.
func test_mark(t) -> void:
	for case: Array in [["Prioritário", "+2 nesta temporada", "potencial 90"], ["Priority", "+2 this season", "potential 90"]]:
		for profile in [Layout.NORMAL, Layout.LARGE]:
			var h = Harness.create(Vector2i(772, 900), profile)
			var list := UiAttributes.new()
			var base := {"name": "Curvas de baixa velocidade", "value": "72", "potential": case[2]}
			list.set_items([base, base.merged({"mark": case[0]}), base.merged({"gain": case[1]}), base.merged({"mark": case[0], "gain": case[1]}), base.merged({"mark": "", "gain": ""})])
			list.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
			h.host.add_child(list)
			await h.settle(6)
			var rows := list.rows()
			t.eq(rows.map(func(r) -> String: return "" if r.gain_label == null else r.gain_label.text), ["", case[0], case[1], "%s · %s" % [case[0], case[1]], ""], "segunda linha")
			t.eq([rows[0], rows[4]].map(func(r) -> bool: return r.gain_label == null), [true, true], "sem os dois, a linha não existe")
			t.eq([rows[3].accessibility_description, rows[2].accessibility_description], ["72, %s, %s, %s" % [case[2], case[0], case[1]], "72, %s, %s" % [case[2], case[1]]], "leitor de tela")
			t.is_true(Harness.rect(rows[0]).size.y == Harness.rect(rows[4]).size.y and Harness.rect(rows[1]).size.y == Harness.rect(rows[2]).size.y, "alturas iguais às de antes")
			var both: Label = rows[3].gain_label
			t.is_true(both.get_visible_line_count() == both.get_line_count() and Harness.rect(both).end.x <= Harness.rect(rows[3]).end.x + 0.5, "inteiro")
			h.dispose()
