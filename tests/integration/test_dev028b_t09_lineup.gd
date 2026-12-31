extends RefCounted
## DEV-028B T09 — elenco (§4.2): vazio, parcial e cheio; prazos; folha; cada linha das
## tabelas de atalho; histórico com papel; e o detalhe sem nenhum valor interno (T03).

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const Text := preload("res://ui/screens/app_text.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const P := Lab.P
const C := Lab.C
const D := Lab.D
const GONE := "Este item não está mais disponível"


static func _titles(lab) -> Array:
	return lab.panel().lists.map(func(l) -> Array: return l.rows().map(func(r) -> String: return lab.lines(r)[0]))


static func _name(p: Dictionary) -> String:
	return "%s %s" % [p["name"]["given"], p["name"]["family"]]


func test_empty_partial_and_full(t) -> void:
	var s := Lab.rich()
	var lab = await Lab.open(s)
	await lab.go("people", "", "drivers")
	var titular := "Vaga de titular aberta"
	var reserve := "Vaga de reserva aberta"
	t.is_true(lab.text().contains("Você ainda não tem pilotos."), "vazio")
	t.eq(_titles(lab), [[titular, titular], [reserve, reserve]], "uma linha por vaga")
	t.is_true(lab.text().contains("Titulares: 0 de 2") and lab.text().contains("Reservas: 0 de 2"), "vagas")
	await lab.tap("vacancy:reserve:0")
	t.eq([lab.app.app._ctx.area_router.place()["area"], lab.panel().place], ["market", "drivers"], "a vaga leva aos pilotos livres")
	P.hire(s, P.MECHANIC)
	P.hire_driver(s, P.TITULAR)
	await lab.go("people", "", "drivers")
	var one: Dictionary = P.ask(s, "people:drivers").value[0]
	t.eq(_titles(lab), [[_name(one), titular], [reserve, reserve]], "1 + 0: funcionário não aparece")
	t.is_false(lab.text().contains("Você ainda não tem pilotos."), "não é mais vazio")
	var row: String = "\n".join(lab.lines(lab.row(one["personId"])))
	t.is_true(row.contains("%d anos" % one["age"]) and row.contains(Text.currency(one["monthlyCents"]) + " por mês") and row.contains("Até 31/12, temporada 1"), row)
	P.hire_driver(s, P.TITULAR, 1, P.ELITE)
	P.hire_driver(s, P.RESERVE, 2)
	await lab.go("people", "", "drivers")
	var team: Array = P.ask(s, "people:drivers").value
	t.eq(_titles(lab), [P.TITULAR, P.RESERVE].map(func(role: String) -> Array: return team.filter(func(p: Dictionary) -> bool: return p["role"] == role).map(_name)), "cheio, por papel, sem linha de vaga")
	var payroll: Dictionary = P.ask(s, "people:payroll").value
	var expected: int = team.reduce(func(sum: int, p: Dictionary) -> int: return sum + p["monthlyCents"], 0)
	t.is_true(payroll["monthlyCents"] > expected, "controle: há funcionário na folha")
	t.eq(lab.lines(lab.node("DriverPayrollCard")).slice(1), ["%s por mês" % Text.currency(expected), "Fora do teto de gastos."], "só os pilotos")
	lab.close()


func test_deadlines(t) -> void:
	var s := Lab.rich()
	P.hire_driver(s, P.TITULAR)
	var id: String = P.people(s)["contracts"][0]["personId"]
	for case: Array in [[D.at(10, 1), 91, UiBadge.Status.NEUTRAL], [D.at(10, 2), 90, UiBadge.Status.WARNING], [D.at(11, 30), 31, UiBadge.Status.WARNING], [D.at(12, 1), 30, UiBadge.Status.CRITICAL]]:
		C.go_to(s, case[0])
		var lab = await Lab.open(s)
		await lab.go("people", "", "drivers")
		var badge = Lab.Harness.find_all(lab.row(id), "PanelContainer").filter(func(c: Node) -> bool: return c is UiBadge)[0]
		t.eq([badge.status, badge.text], [case[2], "Até 31/12, temporada 1" if case[1] == 91 else "Termina em %d dias" % case[1]], "%d dias, na linha" % case[1])
		await lab.tap(id)
		t.eq(lab.text().contains("A renovação chega com a virada de temporada"), case[1] <= 90, "%d dias, no detalhe" % case[1])
		lab.close()


## Tabela da §4.2, com o seletor do Mercado antes em outra opção.
func test_shortcuts(t) -> void:
	var s := Lab.with_drivers()
	P.hire(s, P.MECHANIC)
	var driver: Dictionary = P.ask(s, "people:drivers").value[0]
	var staff: Dictionary = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["role"] == "")[0]
	var lab = await Lab.open(s)
	await lab.go("people", "", "drivers")
	await lab.pick("history")
	t.is_true(lab.panel().open_item("") and lab.panel().section == "roster", "\"\": o Elenco, seja qual for a última seção")
	await lab.go("people", driver["personId"], "drivers")
	t.is_true(lab.panel().person_id == driver["personId"] and lab.home.tabs.selected() == "drivers", "o piloto, na aba dele")
	await lab.back()
	await lab.tap(driver["personId"])
	await lab.back()
	t.eq([lab.panel().person_id, lab.row(driver["personId"]).has_focus()], ["", true], "voltar: ao elenco, na posição")
	t.is_false(lab.panel().open_item(staff["personId"]), "funcionário não é da aba Pilotos")
	t.is_true(lab.text().contains(GONE) and lab.panel().lists.size() == 2, "elenco com aviso")
	await lab.go("people")
	t.is_false(lab.panel().open_item(driver["personId"]), "nem piloto da aba Funcionários")
	# Cada aba lembra a própria seção.
	await lab.pick("history")
	await lab.go("people", "", "drivers")
	lab.home.tabs.tabs()[0].pressed.emit()
	await lab.settle()
	t.eq([lab.panel().tab, lab.panel().section], ["staff", "history"], "cada aba, a sua seção")
	var free_driver: String = P.drivers(s)[4]["personId"]
	var free_staff: String = P.available(s, P.MECHANIC)[0]["personId"]
	for before in ["staff", "drivers", "offers"]:
		for case: Array in [["", "staff"], ["staff", "staff"], ["drivers", "drivers"], ["offers", "offers"], [free_driver, "drivers"], [free_staff, "people"]]:
			await lab.go("market", before)
			await lab.go("market", case[0])
			var label := "de %s para '%s'" % [before, case[0]]
			if case[0].begins_with("person:"):
				t.eq([lab.panel().place, lab.panel().person_id, lab.panel().form != null], ["person", case[0], true], label)
				t.eq(lab.panel().detail != null, case[0] == free_driver, "%s: o detalhe certo" % label)
				await lab.back()
			t.eq(lab.panel().place, case[1], label)
		await lab.go("market", before)
		t.is_false(lab.panel().open_item("person:99999"), "de %s, código desconhecido" % before)
		t.eq([lab.panel().place, lab.text().contains(GONE)], [before, true], "a lista da opção que estava aberta")
	lab.close()


## "Contratos vencendo" do Início abre o piloto certo, na aba dele; vários, o elenco.
func test_from_the_notice(t) -> void:
	for count in [1, 2]:
		var s := Lab.rich()
		P.hire_driver(s, P.TITULAR, count)
		C.go_to(s, D.at(12, 2))
		var lab = await Lab.open(s)
		var pending: Dictionary = lab.panel().data["pending"].filter(func(p: Dictionary) -> bool: return p["kind"] == "driver_contracts")[0]
		var target: Dictionary = pending["target"]
		await lab.go(target["area"], target["itemId"], target["tab"])
		t.eq([lab.app.app._ctx.area_router.place(), lab.panel().person_id], [{"area": "people", "tab": "drivers"}, P.people(s)["contracts"][0]["personId"] if count == 1 else ""], "%d vencendo" % count)
		lab.close()


func test_history_and_answers(t) -> void:
	var s := Lab.with_drivers()
	P.hire(s, P.MECHANIC)
	var gone: Dictionary = P.ask(s, "people:drivers").value[0]
	P.terminate(s, gone["contractId"])
	var lab = await Lab.open(s)
	await lab.go("people", "", "drivers")
	await lab.pick("history")
	var rows: Array = P.ask(s, "people:history", {"kind": "driver"}).value
	var shown: Array = lab.lines(lab.node("HistoryCard"))
	t.eq(shown.filter(func(l: String) -> bool: return l.begins_with("Contratação: ") or l.begins_with("Rescisão: ")).size(), rows.size(), "só pilotos, com quem saiu")
	t.is_true(shown.any(func(l: String) -> bool: return l.contains("Titular")) and shown.any(func(l: String) -> bool: return l.contains("Reserva")), "com o papel: %s" % [shown])
	t.is_true("\n".join(shown).contains("Rescisão: " + _name(gone)), "quem saiu")
	lab.close()


## Detalhe do contratado e do livre: os 16 atributos na ordem do catálogo, só estimativas.
func test_detail(t) -> void:
	var s := Lab.with_drivers()
	var bound: int = P.payload(S.DRIVER_DEVELOPMENT)["items"][0]["potentialUncertaintyPoints"]
	var hired: Dictionary = P.ask(s, "people:drivers").value[0]
	var free: Dictionary = P.drivers(s, P.ELITE)[0]
	var lab = await Lab.open(s)
	for case: Array in [["people", hired], ["market", free]]:
		var p: Dictionary = case[1]
		lab.spy.replace = {} if case[0] == "people" else {"market:list": func(v: Array) -> Array: return v.map(func(r: Dictionary) -> Dictionary: return _with_gain(r) if r["personId"] == free["personId"] else r)}
		await lab.go(case[0], p["personId"], "drivers" if case[0] == "people" else "")
		var names: Array = p["attributes"].map(func(a: Dictionary) -> String: return lab.home._names.name_of(a["attributeId"]))
		var lines: Array = lab.lines(lab.node("AttributesCard"))
		t.eq(lines.filter(func(l: String) -> bool: return names.has(l)), names, "%s: ordem do catálogo" % case[0])
		t.is_true(lab.text().contains("O valor real pode ser até %d pontos maior ou menor." % bound), "%s: o erro é o do catálogo" % case[0])
		t.is_true("\n".join(lines).contains("potencial %d" % p["attributes"][0]["potential"]), "%s: potencial" % case[0])
		t.eq(lab.text().contains("nesta temporada"), case[0] == "market", "%s: ganho só quando há" % case[0])
		t.eq(lab.text().contains("Pilotos contratados não evoluem nesta versão."), case[0] == "people", "%s: aviso" % case[0])
		t.is_true(lab.text().contains("chegam na versão 0.4.0"), "%s: o que falta" % case[0])
		for banned in ["média", "nota", "geral", "estrela"]:
			t.is_false(lab.text().to_lower().contains(banned), "%s: sem '%s'" % [case[0], banned])
	for line in ["Faixa salarial: Elite", "Define o salário pedido", "Como titular: US$ 150.000", "Como reserva: US$ 60.000"]:
		t.is_true(lab.text().contains(line), line)
	# Nenhum valor interno à vista: o real difere da estimativa e não aparece.
	var inner: Dictionary = P.people(s)["drivers"].filter(func(d: Dictionary) -> bool: return d["personId"] == free["personId"])[0] if P.people(s).has("drivers") else {}
	for i in inner.get("values", []).size():
		if inner["values"][i] != free["attributes"][i]["value"]:
			t.is_false(lab.lines(lab.node("AttributesCard")).has(str(inner["values"][i])) and not free["attributes"].any(func(a: Dictionary) -> bool: return a["value"] == inner["values"][i]), "valor real %d à vista" % i)
	lab.close()


static func _with_gain(row: Dictionary) -> Dictionary:
	var out := row.duplicate(true)
	out["attributes"][3]["gain"] = 2
	return out
