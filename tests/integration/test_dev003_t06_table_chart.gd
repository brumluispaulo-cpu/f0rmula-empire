extends RefCounted
## DEV-003 T06 — tabela e gráfico: 0/1/muitas linhas, células extensas e
## rolagem contida, intenção de ordenação sem mutar dados; gráfico vazio, 1 ponto,
## constante, negativos e entrada inválida, sem divisão por zero.

const Harness := preload("res://tests/support/ui_harness.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const UiTable := preload("res://ui/components/ui_table.gd")
const UiChart := preload("res://ui/components/ui_simple_chart.gd")

const COLUMNS := [
	{"id": "code", "title": "Código", "sortable": true, "min_width": 110},
	{"id": "desc", "title": "Descrição", "min_width": 600},
	{"id": "v", "title": "Valor", "align": "end", "sortable": true, "min_width": 120},
]


func _rows(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append({"code": "C%02d" % i, "desc": "Descrição extensa de teste ".repeat(4), "v": str(i * 3)})
	return out


func test_zero_one_many_rows(t) -> void:
	var table := UiTable.new()
	table.set_data(COLUMNS, [], "Vazio", "Lista vazia")
	t.eq(table.row_count(), 0, "zero linhas")
	t.is_true(table.empty_state.visible and table.empty_state.title == "Vazio", "vazio explícito")
	table.set_data(COLUMNS, _rows(1))
	t.is_false(table.empty_state.visible, "uma linha sem estado vazio")
	t.eq(table.grid.get_child_count(), COLUMNS.size() * 2, "cabeçalho + 1 linha")
	table.set_data(COLUMNS, _rows(50))
	t.eq(table.grid.get_child_count(), COLUMNS.size() * 51, "cabeçalho + 50 linhas")
	t.eq((table.grid.get_child(COLUMNS.size() + 2) as Label).horizontal_alignment, HORIZONTAL_ALIGNMENT_RIGHT, "número à direita")
	table.free()


func test_contained_scroll(t) -> void:
	var h = Harness.create(Vector2i(800, 500))
	var table := UiTable.new()
	table.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	table.set_data(COLUMNS, _rows(30))
	h.host.add_child(table)
	await h.settle(6)
	var tr: Rect2 = Harness.rect(table)
	t.is_true(tr.size.x <= 800.5, "tabela não estoura a tela (%s)" % tr.size.x)
	t.is_true(table.grid.size.x > table.scroll.size.x, "conteúdo mais largo que a área: rolagem horizontal contida")
	t.is_true(table.grid.size.y > table.scroll.size.y, "rolagem vertical contida")
	t.is_true(table.scroll.get_h_scroll_bar().visible and table.scroll.get_v_scroll_bar().visible, "barras visíveis")
	t.is_true(table.scroll.get_v_scroll_bar().size.x >= 8.0, "barra com espessura visível (%s)" % table.scroll.get_v_scroll_bar().size.x)
	h.dispose()


func test_sort_is_intent_only(t) -> void:
	var rows := _rows(3)
	rows.reverse()
	var snapshot := rows.duplicate(true)
	var table := UiTable.new()
	table.set_data(COLUMNS, rows)
	var asked: Array = []
	table.sort_requested.connect(func(c: String, asc: bool) -> void: asked.append([c, asc]))
	var header: Button = table.grid.get_child(0)
	header.pressed.emit()
	t.eq(asked, [["code", true]], "intenção de ordenação emitida")
	t.eq(table.rows(), snapshot, "tabela não reordenou nem alterou os dados")
	t.eq(rows, snapshot, "dados do chamador intactos")
	table.set_sort_indicator("code", true)
	header.pressed.emit()
	t.eq(asked.back(), ["code", false], "segunda vez na mesma coluna pede ordem inversa")
	t.eq(table._header_icons["code"].kind, UiIcon.Kind.ARROW_UP, "indicador visual crescente")
	table.set_sort_indicator("v", false)
	t.eq(table._header_icons["v"].kind, UiIcon.Kind.ARROW_DOWN, "indicador decrescente em outra coluna")
	t.eq(table._header_icons["code"].kind, UiIcon.Kind.NONE, "indicador anterior removido")
	t.is_false(table.grid.get_child(1) is Button, "coluna não ordenável não é botão")
	table.free()


func test_chart_cases(t) -> void:
	var c := UiChart.new()
	t.eq(c.set_series([], [], UiChart.Style.LINE, "Vazio", "Inválido"), UiChart.State.EMPTY, "vazio")
	t.is_true(c.state_panel.visible and c.state_panel.title == "Vazio", "estado vazio explícito")
	t.eq(c.set_series([5]), UiChart.State.VALID, "1 ponto")
	t.eq(UiChart.value_range(PackedFloat64Array([5.0])), PackedFloat64Array([0.0, 5.0]), "faixa inclui base zero")
	t.eq(c.set_series([3, 3, 3]), UiChart.State.VALID, "constante")
	var flat := UiChart.value_range(PackedFloat64Array([0.0, 0.0]))
	t.is_true(flat[1] > flat[0], "amplitude nula expandida (sem divisão por zero): %s" % flat)
	t.eq(c.set_series([4, -2, 6, -5], [], UiChart.Style.BARS), UiChart.State.VALID, "negativos válidos")
	t.eq(UiChart.value_range(PackedFloat64Array([4.0, -2.0, 6.0, -5.0])), PackedFloat64Array([-5.0, 6.0]), "faixa com negativos")
	for bad in [[1.0, NAN], [INF], [-INF, 2], ["3"], [null]]:
		t.eq(c.set_series(bad, [], UiChart.Style.LINE, "Vazio", "Inválido"), UiChart.State.INVALID, "inválido: %s" % [bad])
		t.eq(c.canvas.values.size(), 0, "nada desenhado com dado inválido")
	t.is_true(c.state_panel.visible and c.state_panel.title == "Inválido", "estado de erro explícito")
	c.unit = "un."
	c.set_series([1, 2.5], ["a", "b"])
	t.eq(c.describe(), "a: 1 un. · b: 2.5 un.", "alternativa textual")
	var input := [1, 2, 3]
	c.set_series(input)
	input.append(99)
	t.eq(c.canvas.values.size(), 3, "série copiada do chamador")
	c.free()


func test_chart_draws_in_tree(t) -> void:
	var h = Harness.create(Vector2i(600, 400))
	var c := UiChart.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	c.title = "Série"
	h.host.add_child(c)
	for vals in [[3, 3, 3], [5], [4, -2, 6, 0, -5, 3]]:
		for style in [UiChart.Style.LINE, UiChart.Style.BARS]:
			c.set_series(vals, [], style)
			await h.settle(2)
	t.is_true(c.canvas.size.x > 0.0 and c.canvas.size.y > 0.0, "área de desenho dimensionada")
	t.is_true(c.text_alternative.visible and not c.text_alternative.text.is_empty(), "alternativa textual visível")
	h.dispose()
