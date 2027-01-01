extends RefCounted
## DEV-028B T06 — lista de atributos e comparação (§§4.3 e 4.6, A06): largura, ordem,
## nomes longos e nenhuma diferença de aparência entre valores.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const UiAttributes := preload("res://ui/components/ui_attributes.gd")
const UiComparison := preload("res://ui/components/ui_comparison.gd")

const NORMAL := Tokens.Profile.NORMAL
const LARGE := Tokens.Profile.LARGE
const NAMES := ["Velocidade em reta", "Curvas de baixa velocidade", "Curvas de média velocidade", "Curvas de alta velocidade"]
const LONG_NAME := "Maximiliano Bartholomeu Albuquerque Montgomery dos Santos"
## Largura do conteúdo em 960 × 540 (§4.3).
const NARROW := 772


func _attributes(extra: Dictionary = {}) -> Array:
	return range(16).map(func(i: int) -> Dictionary:
		return {"name": "%s %d" % [NAMES[i % 4], i], "value": str([0, 100, 50, 72][i % 4]), "potential": "potencial 100"}.merged(extra.get(i, {}), true))


func _mount(h, c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	h.host.add_child(c)
	await h.settle(6)


## O que o olho vê de uma célula, fora o texto: papel do tema, fonte, cor e filhos.
func _look(l: Label) -> Array:
	return [l.theme_type_variation, l.get_theme_font_size(&"font_size"), l.get_theme_color(&"font_color"), l.modulate, l.self_modulate,
			l.label_settings, l.horizontal_alignment, l.get_child_count()]


func test_attributes_one_or_two_blocks(t) -> void:
	for case: Array in [[1400, NORMAL, 2], [1400, LARGE, 2], [360, NORMAL, 1]]:
		var h = Harness.create(Vector2i(case[0], 900), case[1])
		var list := UiAttributes.new()
		list.set_items(_attributes())
		await _mount(h, list)
		t.eq(list.block_count(), case[2], "largura %d" % case[0])
		var rows := list.rows()
		t.eq(rows.map(func(r) -> String: return r.name_label.text), _attributes().map(func(a: Dictionary) -> String: return a["name"]), "na ordem recebida")
		for i in range(1, rows.size()):
			var above := Harness.rect(rows[i - 1])
			var here := Harness.rect(rows[i])
			if case[2] == 2 and i == 8:
				t.is_true(here.position.x >= above.end.x and is_equal_approx(here.position.y, Harness.rect(rows[0]).position.y), "o nono abre o segundo bloco")
			else:
				t.is_true(is_equal_approx(here.position.x, above.position.x) and here.position.y >= above.end.y, "de cima para baixo")
		_check_fit(t, list, case[0])
		h.dispose()


## Em 772, dois blocos com os nomes reais, nos dois idiomas; ao mudar de largura, refaz.
func test_attributes_follow_the_width(t) -> void:
	var h = Harness.create(Vector2i(NARROW, 900))
	var list := UiAttributes.new()
	list.set_items(_catalog("nameEn", "potential 80"))
	await _mount(h, list)
	t.eq(list.block_count(), 2, "inglês: dois blocos de oito")
	list.set_items(_catalog("namePtBr", "potencial 80"))
	await h.settle(2)
	t.eq(list.block_count(), 2, "português: dois blocos de oito")
	h.resize(Vector2i(400, 900))
	await h.settle(6)
	t.eq(list.block_count(), 1, "estreito: um")
	h.resize(Vector2i(NARROW, 900))
	await h.settle(6)
	t.eq([list.block_count(), list.rows()[8].get_index(), list.rows()[7].get_index()], [2, 0, 7], "volta a dois, na ordem")
	list.set_items(_attributes().slice(0, 1))
	await h.settle(2)
	t.eq([list.rows().size(), list.block_count()], [1, 1], "uma linha, um bloco")
	h.dispose()


func _catalog(name_key: String, potential: String) -> Array:
	return P.payload("catalog:driver_attributes")["items"].map(func(a: Dictionary) -> Dictionary: return {"name": a[name_key], "value": "72", "potential": potential})


func _check_fit(t, root: Control, width: float) -> void:
	t.is_true(root.get_combined_minimum_size().x <= width, "sem rolagem horizontal")
	for l: Label in Harness.find_all(root, "Label"):
		var r := Harness.rect(l)
		t.is_true(r.position.x >= -0.5 and r.end.x <= width + 0.5 and l.get_visible_line_count() == l.get_line_count(), "inteiro: %s" % l.text)


func test_attributes_gain_potential_and_bar(t) -> void:
	var h = Harness.create(Vector2i(NARROW, 900))
	var list := UiAttributes.new()
	list.set_items(_attributes({1: {"gain": "+2 nesta temporada"}, 2: {"potential": ""}, 3: {"level": 72, "maxLevel": 100}}))
	await _mount(h, list)
	var rows := list.rows()
	t.is_true(rows[1].gain_label.text == "+2 nesta temporada" and Harness.rect(rows[1].gain_label).position.y >= Harness.rect(rows[1].name_label).end.y - 0.5,
			"o ganho fica embaixo")
	t.eq([rows[0].gain_label, rows[0].bar], [null, null], "quem não ganhou não mostra nada")
	t.eq([rows[2].potential_label.text, Harness.rect(rows[2].value_label).position.x], ["", Harness.rect(rows[1].value_label).position.x],
			"sem potencial: espaço vazio e número alinhado")
	t.eq([rows[3].bar.value, rows[3].bar.max_value, rows[3].value_label.text], [72.0, 100.0, "72"], "barra sempre com o número")
	t.eq([rows[1].accessibility_name, rows[1].accessibility_description, rows[2].accessibility_description],
			["Curvas de baixa velocidade 1", "100, potencial 100, +2 nesta temporada", "50"], "leitor de tela")
	h.dispose()


## M6: 0, 100, iguais ou opostos, toda célula tem a mesma aparência.
func test_no_value_stands_out(t) -> void:
	var h = Harness.create(Vector2i(NARROW, 900))
	var list := UiAttributes.new()
	list.set_items(_attributes())
	await _mount(h, list)
	t.eq(_distinct(list.rows().map(func(r) -> Array: return _look(r.value_label))), 1, "atributos: uma aparência só")
	var cmp := UiComparison.new()
	cmp.set_data(["Ana", "Bruno"], [["0", "100"], ["100", "0"], ["50", "50"], ["72", "71"]].map(
			func(v: Array) -> Dictionary: return {"name": "Ritmo", "values": v}))
	await _mount(h, cmp)
	var cells: Array = []
	for r in cmp.rows():
		t.eq(r.get_child_count(), 3, "três colunas: nenhuma de diferença")
		cells.append_array(r.cells)
	t.eq([cells.size(), _distinct(cells.map(_look))], [8, 1], "comparação: uma aparência só")
	h.dispose()


func _distinct(looks: Array) -> int:
	var out := {}
	for l: Array in looks:
		out[str(l)] = true
	return out.size()


func test_comparison_titles_and_owners(t) -> void:
	for size: Array in [[NARROW, NORMAL], [NARROW, LARGE], [500, LARGE]]:
		var h = Harness.create(Vector2i(size[0], 1600), size[1])
		var cmp := UiComparison.new()
		var rows: Array = range(16).map(func(i: int) -> Dictionary:
			return {"name": NAMES[i % 4], "values": ["%d · potencial 90" % i, "%d · potencial 80" % (100 - i)]})
		cmp.set_data([LONG_NAME, "Bruno"], rows, [0, 8])
		await _mount(h, cmp)
		t.eq(cmp.title_rows().map(func(r) -> int: return r.get_index()), [0, 9], "os nomes no começo e antes da nona linha")
		for heading in cmp.title_rows():
			t.eq(heading.cells.map(func(l: Label) -> String: return l.text), [LONG_NAME, "Bruno"], "os dois nomes")
			for r in cmp.rows():
				for side in 2:
					t.is_true(is_equal_approx(Harness.rect(r.cells[side]).position.x, Harness.rect(heading.cells[side]).position.x), "sob o dono")
		t.eq(cmp.rows()[3].cells.map(func(l: Label) -> String: return l.text), ["3 · potencial 90", "97 · potencial 80"], "cada um com o seu")
		t.eq(cmp.rows()[3].accessibility_description, "%s: 3 · potencial 90; Bruno: 97 · potencial 80" % LONG_NAME, "leitor de tela diz de quem é")
		_check_fit(t, cmp, size[0])
		h.dispose()


## A07: trocar a ordem só inverte as colunas. E refazer não deixa linha antiga.
func test_comparison_swapped(t) -> void:
	var h = Harness.create(Vector2i(NARROW, 900))
	var cmp := UiComparison.new()
	var data := [["1", "2"], ["3", "4"]]
	cmp.set_data(["A", "B"], data.map(func(v: Array) -> Dictionary: return {"name": "x", "values": v}))
	await _mount(h, cmp)
	var before := _texts(cmp)
	cmp.set_data(["B", "A"], data.map(func(v: Array) -> Dictionary: return {"name": "x", "values": [v[1], v[0]]}))
	await h.settle(2)
	t.eq(_texts(cmp), before.map(func(v: Array) -> Array: return [v[1], v[0]]), "mesmos dados, invertidos")
	t.eq(cmp.get_child_count(), 3, "sem sobra da anterior")
	h.dispose()


func _texts(cmp: UiComparison) -> Array:
	return (cmp.title_rows() + cmp.rows()).map(func(r) -> Array: return r.cells.map(func(l: Label) -> String: return l.text))
