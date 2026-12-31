extends RefCounted
## DEV-028B T07 — comparação (§4.6): elenco e livre nas quatro combinações, ordem trocada,
## "Ver", "Trocar", voltar passo a passo, e quem sai enquanto a tela está aberta.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const Text := preload("res://ui/screens/app_text.gd")
const P := Lab.P
const D := Lab.D
const GONE := "Este item não está mais disponível"


static func _open_detail(lab, id: String, hired: bool) -> void:
	await lab.go("people" if hired else "market", id, "drivers" if hired else "")


static func _choose(lab, id: String) -> void:
	for l in lab.panel().compare_view.lists:
		for r in l.rows():
			if r.item_id == id:
				r.pressed.emit()
	await lab.settle(6)


static func _choices(lab) -> Array:
	return lab.panel().compare_view.lists.map(func(l) -> Array: return l.rows().map(func(r) -> String: return r.item_id))


static func _name(p: Dictionary) -> String:
	return "%s %s" % [p["name"]["given"], p["name"]["family"]]


static func _cards(lab) -> Array:
	return ["Situation", "Salaries", "Attributes"].map(func(n: String) -> Array: return lab.lines(lab.node(n)))


## O que a tela deve escrever de um atributo, tirado da linha da consulta.
static func _expected(p: Dictionary) -> Array:
	return p["attributes"].map(func(a: Dictionary) -> String: return "%d, potencial %d" % [a["value"], a["potential"]])


func test_the_four_pairs(t) -> void:
	var s := Lab.with_drivers()
	var team: Array = P.ask(s, "people:drivers").value
	var free := P.drivers(s)
	var lab = await Lab.open(s)
	for case: Array in [[team[0], true, team[1]], [team[0], true, free[3]], [free[3], false, team[1]], [free[3], false, free[20]]]:
		var pair: Array = [case[0], case[2]]
		var label := "%s com %s" % [case[0]["personId"], case[2]["personId"]]
		await _open_detail(lab, case[0]["personId"], case[1])
		await lab.press("Compare")
		var ids := _choices(lab)
		t.eq([ids.size(), ids[0].size() + ids[1].size()], [2, team.size() + free.size() - 1], "%s: elenco e livres, sem o próprio" % label)
		t.is_false((ids[0] + ids[1]).has(case[0]["personId"]), "%s: ninguém contra si mesmo" % label)
		await _choose(lab, case[2]["personId"])
		var shown: String = lab.text()
		for line in ["Diferenças de até 10 pontos podem não ser reais.", "O valor real pode ser até 5 pontos maior ou menor."]:
			t.is_true(shown.contains(line), "%s: %s" % [label, line])
		var lines: Array = _cards(lab)[2].slice(1)
		var names := [_name(pair[0]), _name(pair[1])]
		t.eq(lines.filter(func(l: String) -> bool: return l in names).size(), 4, "%s: os nomes antes do primeiro e do nono" % label)
		var values: Array = lines.filter(func(l: String) -> bool: return l.contains("potencial"))
		t.eq(range(16).map(func(i: int) -> String: return values[i * 2]), _expected(pair[0]), "%s: coluna do primeiro" % label)
		t.eq(range(16).map(func(i: int) -> String: return values[i * 2 + 1]), _expected(pair[1]), "%s: coluna do segundo" % label)
		var money: String = "\n".join(_cards(lab)[1])
		for p: Dictionary in pair:
			for key in ["monthlyCents", "titularMonthlyCents", "reserveMonthlyCents"]:
				if p.has(key):
					t.is_true(money.contains(Text.currency(p[key])), "%s: %s" % [label, key])
		for banned in ["melhor", "vencedor", "média", "total", "soma", "nota", "estrela", "recomend"]:
			t.is_false(shown.to_lower().contains(banned), "%s: sem '%s'" % [label, banned])
	lab.close()


## Os mesmos dois, na outra ordem: os mesmos dados, só com as colunas trocadas (A07).
func test_swapped_order(t) -> void:
	var s := Lab.with_drivers()
	var team: Array = P.ask(s, "people:drivers").value
	var free: Dictionary = P.drivers(s)[5]
	var lab = await Lab.open(s)
	var seen: Array = []
	for pair: Array in [[team[0], true, free], [free, false, team[0]]]:
		await _open_detail(lab, pair[0]["personId"], pair[1])
		await lab.press("Compare")
		await _choose(lab, pair[2]["personId"])
		seen.append(lab.panel().compare_view.comparisons.map(func(c) -> Array: return _rows(c)))
	for table in 3:
		t.eq(seen[0][table].size(), seen[1][table].size(), "mesmas linhas")
		for i in seen[0][table].size():
			var a: Array = seen[0][table][i]
			var b: Array = seen[1][table][i]
			t.eq([a[0], a[1], a[2]], [b[0], b[2], b[1]], "tabela %d, linha %d" % [table, i])
	lab.close()


## Linhas de dados de uma tabela: [nome, esquerda, direita].
static func _rows(table) -> Array:
	return table.rows().map(func(r) -> Array: return [r.name_label.text, r.cells[0].text, r.cells[1].text])


func test_see_swap_and_back(t) -> void:
	var s := Lab.with_drivers()
	var team: Array = P.ask(s, "people:drivers").value
	var free: Dictionary = P.drivers(s)[2]
	for hired in [true, false]:
		var start: Dictionary = team[0] if hired else free
		var other: Dictionary = free if hired else team[0]
		var lab = await Lab.open(s)
		await _open_detail(lab, start["personId"], hired)
		var place: Dictionary = lab.app.app._ctx.area_router.place()
		await lab.press("Compare")
		await _choose(lab, other["personId"])
		for side in 2:
			await lab.press("See%d" % side)
			var seen: Dictionary = [start, other][side]
			t.is_true(lab.panel().compare_view.detail != null and lab.text().contains(_name(seen)), "vê o lado %d" % side)
			t.eq(lab.app.app._ctx.area_router.place(), place, "no próprio painel")
			t.is_true(["Terminate", "Send", "Compare"].all(func(n: String) -> bool: return lab.node(n) == null), "só leitura")
			await lab.back()
			t.eq(lab.panel().compare_view.comparisons.size(), 3, "e volta à comparação")
			t.is_true((lab.node("See%d" % side) as Variant).button.has_focus(), "com o foco onde estava")
		await lab.press("Swap0")
		t.is_false((_choices(lab)[0] + _choices(lab)[1]).has(other["personId"]), "trocar: sem o que ficou")
		await lab.back()
		t.eq(lab.panel().compare_view.comparisons.size(), 3, "desistir da troca volta à comparação")
		await lab.press("Swap0")
		await _choose(lab, team[1]["personId"])
		t.eq(lab.panel().flow.ids, [team[1]["personId"], other["personId"]] as Array[String], "troca só o lado pedido")
		await lab.press("Swap0")
		await _choose(lab, start["personId"])
		await lab.back()
		t.eq(lab.panel().compare_view.lists.size(), 2, "um passo: a escolha")
		await lab.back()
		t.eq([lab.panel().flow, lab.panel().person_id], [null, start["personId"]], "outro: o detalhe")
		t.is_true(lab.panel().detail.compare_button.button.has_focus(), "com o foco em Comparar")
		lab.close()


## Um dos dois sai, ou é contratado, com a tela aberta.
func test_changes_while_open(t) -> void:
	var s := Lab.with_drivers()
	var team: Array = P.ask(s, "people:drivers").value
	var free: Dictionary = P.drivers(s, P.PROSPECT)[0]
	var lab = await Lab.open(s)
	await _open_detail(lab, team[0]["personId"], true)
	await lab.press("Compare")
	await _choose(lab, free["personId"])
	P.offer_driver(s, free["personId"], P.RESERVE, free["reserveMonthlyCents"])
	Lab.C.go_to(s, D.at(1, 8))
	lab.home.reload()
	await lab.settle()
	t.is_true("\n".join(_cards(lab)[0]).contains("Reserva") and not "\n".join(_cards(lab)[0]).contains("Livre"), "contratado: continua, com os dados de agora")
	P.terminate(s, team[0]["contractId"])
	lab.home.reload()
	await lab.settle()
	t.is_true("\n".join(_cards(lab)[0]).contains("Livre"), "rescindido: continua, agora livre")
	# Sumiu das duas listas: a escolha, com o aviso e com quem ficou.
	lab.spy.replace["market:list"] = func(v: Array) -> Array: return v.filter(func(p: Dictionary) -> bool: return p["personId"] != team[0]["personId"])
	lab.home.reload()
	await lab.settle()
	t.is_true(lab.text().contains(GONE) and lab.text().contains("Comparar %s com quem?" % _name(free)), lab.text().left(120))
	lab.spy.replace["people:drivers"] = func(_v: Array) -> Array: return []
	lab.home.reload()
	await lab.settle()
	t.is_true(lab.panel().flow == null and lab.text().contains(GONE), "nenhum dos dois: a lista, com o aviso")
	lab.close()


func test_nobody_to_compare(t) -> void:
	var s := Lab.rich()
	var lab = await Lab.open(s)
	lab.spy.replace["market:list"] = func(v: Array) -> Array: return v.slice(0, 1)
	await lab.go("market", P.drivers(s)[0]["personId"])
	var button = lab.panel().detail.compare_button
	t.eq([button.disabled, button.disabled_reason], [true, "Não há outro piloto no elenco nem livre."], "bloqueado, com o motivo")
	lab.close()
