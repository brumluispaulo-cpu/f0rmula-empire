extends RefCounted
## DEV-028C T12 — comparação de dois jovens (§4.6, A09). Alvos de M16, M17, M18 e M31.

const Y := preload("res://tests/fixtures/ui/youth_lab.gd")
const Text := preload("res://ui/screens/app_text.gd")
const A := Y.A
const C := Y.C
const D := Y.D
const P := Y.P
const ACTIONS := ["GoToAction", "Fund", "Priorities", "EndFunding", "Watch", "Compare", "Send", "SeeFinances", "SeeCentre", "SeeDrivers"]


## Um de 18 financiado, que treinou, e um menor; com filtro que esconde todos e um piloto.
static func _career() -> Array:
	var s := A.career()
	var adult: String = A.birthdays(s)[0][0]
	A.fund(s, adult)
	P.hire_driver(s, "titular")
	Y.adults(s)
	C.go_to(s, D.at(10, 2))
	Y.set_filter(s, [[0, 100]])
	var minor: String = A.ask(s, "list").value.filter(func(y: Dictionary) -> bool: return y["band"] == null)[0]["personId"]
	return [s, adult, minor]


static func _cards(lab) -> Array:
	return ["Situation", "Salaries", "Attributes"].map(func(n: String) -> Array: return lab.lines(lab.node(n)))


func test_side_by_side(t) -> void:
	var made := _career()
	var s: RefCounted = made[0]
	var adult := A.row(s, made[1])
	var minor := A.row(s, made[2])
	t.is_true(adult["attributes"].any(func(a: Dictionary) -> bool: return a["gain"] > 0), "controle: treinou")
	var lab = await Y.open(s)
	await Y.go(lab, made[1])
	await lab.press("Compare")
	t.eq(Y.shown(lab), A.youth_ids(s).filter(func(id: String) -> bool: return id != made[1]), "todos os outros jovens, sem o filtro e sem piloto")
	await lab.tap(made[2])
	var cards := _cards(lab)
	t.is_true(cards[0].has("Financiado") and cards[0].has("Não financiado"), "situação")
	t.eq(cards[1].count("A partir dos 18 anos"), 3, "o menor sem faixa nem pedido")
	t.is_true(cards[1].has(Text.currency(adult["titularMonthlyCents"])) and cards[1].has("Faixa salarial"), "o de 18 com os dele")
	var values: Array = cards[2].filter(func(l: String) -> bool: return l.contains("potencial"))
	for i in 16:
		for side in 2:
			var a: Dictionary = [adult, minor][side]["attributes"][i]
			t.eq(values[i * 2 + side], "%d, potencial %d" % [a["value"], a["potential"]], "atributo %d" % i)
	t.eq(cards[2].filter(func(l: String) -> bool: return l in [Y.name_of(adult), Y.name_of(minor)]).size(), 4, "os nomes no começo e no meio")
	var shown: String = lab.text()
	for banned in ["nesta temporada", "melhor", "vencedor", "média", "total", "soma", "nota", "recomend", "+"]:
		t.is_false(shown.to_lower().contains(banned), "sem '%s'" % banned)
	# A mesma aparência em toda célula.
	var looks := {}
	for table in Y.academy(lab).compare_view.comparisons:
		for r in table.rows():
			for c: Label in r.cells:
				looks[str([c.theme_type_variation, c.get_theme_color(&"font_color"), c.get_theme_font_size(&"font_size"), c.modulate, c.get_child_count()])] = true
	t.eq(looks.size(), 1, "nenhum valor se destaca")
	# Na outra ordem, só as colunas trocam.
	await Y.go(lab, made[2])
	await lab.press("Compare")
	await lab.tap(made[1])
	var swapped: Array = _cards(lab)[2].filter(func(l: String) -> bool: return l.contains("potencial"))
	t.eq(range(16).map(func(i: int) -> Array: return [swapped[i * 2 + 1], swapped[i * 2]]), range(16).map(func(i: int) -> Array: return [values[i * 2], values[i * 2 + 1]]), "os mesmos dados")
	lab.close()


func test_see_swap_and_back(t) -> void:
	var made := _career()
	var s: RefCounted = made[0]
	var lab = await Y.open(s)
	var view = await Y.go(lab, made[1])
	await lab.press("Compare")
	await lab.tap(made[2])
	for side in 2:
		await lab.press("See%d" % side)
		t.is_true(view.detail != null and lab.text().contains(Y.name_of(A.row(s, made[1 + side]))), "ver %d" % side)
		t.eq(ACTIONS.filter(func(n: String) -> bool: return lab.node(n) != null), [], "nenhuma ação nem atalho")
		t.eq(lab.h.find_all(view, "Button").filter(func(b: Button) -> bool: return b.is_visible_in_tree()).size(), 1, "só Voltar")
		if side == 0:
			t.is_true(lab.text().contains("Financiado desde") and lab.text().contains("Como titular"), "ficam os dados")
		await lab.back()
		t.is_true(view.compare_view != null and lab.node("See%d" % side).button.has_focus(), "volta à comparação, no lugar")
	var third: String = A.youth_ids(s).filter(func(id: String) -> bool: return not id in [made[1], made[2]])[0]
	await lab.press("Swap0")
	await lab.tap(third)
	t.eq(view.flow.ids, [third, made[2]] as Array[String], "trocado o primeiro")
	await lab.back()
	t.eq(view.flow.place, "choose", "à escolha")
	await lab.back()
	t.eq([view.flow, view.person_id, lab.node("Compare").button.has_focus()], [null, made[1], true], "ao detalhe de onde se partiu")
	lab.close()


## Um assina com a comparação aberta: volta à escolha, com o aviso.
func test_one_signs(t) -> void:
	var made := _career()
	var s: RefCounted = made[0]
	t.ok(P.offer_driver(s, made[1], "reserve", A.row(s, made[1])["reserveMonthlyCents"]), "proposta")
	var lab = await Y.open(s)
	var view = await Y.go(lab, made[2])
	await lab.press("Compare")
	await lab.tap(made[1])
	C.go_to(s, D.at(10, 3, 1))
	lab.home.reload()
	await lab.settle()
	t.is_true(view.flow.place == "choose" and lab.text().contains("Este item não está mais disponível") and lab.row(made[1]) == null, "à escolha, sem ele")
	lab.close()


func test_nobody_else(t) -> void:
	var s := A.career()
	var lab = await Y.open(s)
	lab.spy.replace["academy:list"] = func(v: Array) -> Array: return v.slice(0, 1)
	await Y.go(lab, A.youth_ids(s)[0])
	t.eq((lab.node("Compare") as Variant).disabled_reason, "Não há outro jovem para comparar.", "sozinho")
	lab.close()
