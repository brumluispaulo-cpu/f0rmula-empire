extends RefCounted
## DEV-003-C01 a C04 — regressões da 1ª auditoria do DEV-003.
## C01 segurança numérica (gráfico/progresso); C02 indicador de ordenação;
## C03 diálogo × área segura; C04 navegação sem reconstrução.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const UiProgress := preload("res://ui/components/ui_progress.gd")
const UiChart := preload("res://ui/components/ui_simple_chart.gd")
const UiTable := preload("res://ui/components/ui_table.gd")
const UiDialog := preload("res://ui/components/ui_confirm_dialog.gd")
const Shell := preload("res://ui/layout/ui_responsive_shell.gd")
const NavRail := preload("res://ui/layout/ui_nav_rail.gd")
const TextFit := preload("res://ui/components/ui_text_fit.gd")
const PREVIEW := "res://tests/fixtures/ui_preview/ui_preview.tscn"

const INT64_MAX := 9223372036854775807
const TWO_53 := 9007199254740992
const DBL_MAX := 1.7976931348623157e308


# ---------------------------------------------------------------- C01 progresso

func test_c01_progress_compares_ints_exactly(t) -> void:
	t.eq(UiProgress.classify(TWO_53 + 1, TWO_53), UiProgress.State.INVALID, "2^53+1 > 2^53 (int exato): fora da faixa")
	t.eq(UiProgress.classify(TWO_53, TWO_53 + 1), UiProgress.State.VALID, "2^53 <= 2^53+1: válido")
	t.eq(UiProgress.classify(INT64_MAX, INT64_MAX), UiProgress.State.VALID, "INT64_MAX/INT64_MAX válido")
	t.eq(UiProgress.classify(INT64_MAX, INT64_MAX - 1), UiProgress.State.INVALID, "INT64_MAX > INT64_MAX-1")
	t.eq(UiProgress.classify(0, INT64_MAX), UiProgress.State.VALID, "0/INT64_MAX válido")
	t.eq(UiProgress.classify(-1, INT64_MAX), UiProgress.State.INVALID, "negativo")


func test_c01_progress_mixed_non_representable_rejected(t) -> void:
	t.eq(UiProgress.classify(TWO_53 + 1, float(TWO_53)), UiProgress.State.INVALID, "int não representável em float x float: rejeitado")
	t.eq(UiProgress.classify(10, 20.0), UiProgress.State.VALID, "int pequeno x float: válido")
	t.eq(UiProgress.classify(1.0e308, DBL_MAX), UiProgress.State.VALID, "floats finitos extremos")
	var p := UiProgress.new()
	p.set_values(DBL_MAX, DBL_MAX)
	t.is_true(is_finite(p.fraction()) and p.fraction() == 1.0, "fração finita no extremo")
	p.set_values(TWO_53, TWO_53 + 1)
	t.is_true(p.fraction() >= 0.0 and p.fraction() <= 1.0, "fração em [0,1]")
	t.is_true(p.value_label.text.begins_with("9007199254740992 / 9007199254740993"), "valores originais preservados no texto: %s" % p.value_label.text)
	p.set_values(TWO_53 + 1, TWO_53)
	t.eq(p.state, UiProgress.State.INVALID, "componente rejeita fora da faixa (int exato)")
	t.eq(p.bar.value, 0.0, "nada desenhado com valor inválido")
	p.free()


# ---------------------------------------------------------------- C01 gráfico

func test_c01_chart_range_keeps_double_precision(t) -> void:
	var r = UiChart.value_range(PackedFloat64Array([16777217.0]))
	t.eq(typeof(r), TYPE_PACKED_FLOAT64_ARRAY, "faixa em dupla precisão (não Vector2/float32)")
	t.eq(r[1], 16777217.0, "16777217 preservado (float32 arredondaria para 16777216)")
	var r2 = UiChart.value_range(PackedFloat64Array([1.0e-300, 2.0e-300]))
	t.is_true(r2[1] > r2[0], "amplitude minúscula não vira zero")
	var r3 = UiChart.value_range(PackedFloat64Array([0.0, 0.0]))
	t.is_true(r3[1] > r3[0], "amplitude nula expandida")


func test_c01_chart_rejects_non_representable_range(t) -> void:
	var c := UiChart.new()
	t.eq(c.set_series([DBL_MAX, -DBL_MAX], [], UiChart.Style.BARS, "v", "i"), UiChart.State.INVALID, "amplitude que transborda (inf): rejeitada")
	t.eq(c.canvas.values.size(), 0, "nada desenhado")
	t.eq(c.set_series([DBL_MAX]), UiChart.State.VALID, "DBL_MAX sozinho: amplitude finita")
	t.eq(c.set_series([-DBL_MAX, 0.0], [], UiChart.Style.LINE), UiChart.State.VALID, "-DBL_MAX..0: amplitude finita")
	c.free()


func test_c01_chart_normalized_coordinates_finite(t) -> void:
	var cases := [[1.0e-300, 2.0e-300], [5.0e-324], [DBL_MAX], [-DBL_MAX, 0.0], [3.0, 3.0, 3.0],
		[-4.0, -4.0], [4.0, -2.0, 6.0, -5.0], [1.0e15, 1.0e15 + 1.0], [0.0, 0.0]]
	var normalized := Callable(UiChart, "normalized")
	t.is_true(normalized.is_valid(), "função de normalização disponível")
	if not normalized.is_valid():
		return
	for vals in cases:
		var data := PackedFloat64Array(vals)
		var r = UiChart.value_range(data)
		var n: PackedFloat64Array = normalized.call(data, r[0], r[1])
		var ok: bool = n.size() == data.size()
		for x in n:
			ok = ok and is_finite(x) and x >= 0.0 and x <= 1.0
		t.is_true(ok, "coordenadas normalizadas finitas em [0,1] para %s => %s" % [vals, n])


func test_c01_chart_preserves_original_values(t) -> void:
	var c := UiChart.new()
	var input := [TWO_53 + 1, 2]
	c.set_series(input, ["a", "b"])
	t.eq(c.state, UiChart.State.VALID, "int grande aceito para exibição")
	t.is_true(c.describe().contains("9007199254740993"), "alternativa textual com o valor original exato: %s" % c.describe())
	t.eq(input, [TWO_53 + 1, 2], "entrada do chamador intacta")
	c.free()


# ---------------------------------------------------------------- C02 ordenação

func _header_buttons(table: UiTable) -> Array:
	var out: Array = []
	for ch in table.grid.get_children():
		if ch is Button:
			out.append(ch)
	return out


func test_c02_sort_icon_has_reserved_space(t) -> void:
	var long_title := "Título de coluna extenso para ordenação"
	var columns := [
		{"id": "a", "title": long_title, "sortable": true, "min_width": 110},
		{"id": "b", "title": "Código", "sortable": true, "min_width": 110},
		{"id": "c", "title": long_title, "align": "end", "sortable": true, "min_width": 120},
		{"id": "d", "title": "Valor", "align": "end", "sortable": true, "min_width": 110},
	]
	for profile in [Tokens.Profile.SMALL, Tokens.Profile.NORMAL, Tokens.Profile.LARGE]:
		for asc in [true, false]:
			var h = Harness.create(Vector2i(960, 540), profile)
			var table := UiTable.new()
			table.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
			table.set_data(columns, [{"a": "1", "b": "2", "c": "3", "d": "4"}])
			h.host.add_child(table)
			await h.settle(4)
			for col in ["a", "b", "c", "d"]:
				table.set_sort_indicator(col, asc)
				await h.settle(2)
				var b: Button = _header_buttons(table)[["a", "b", "c", "d"].find(col)]
				var icon: Control = table._header_icons[col]
				var label := "%s/%s/%s" % [Tokens.PROFILE_IDS[profile], "asc" if asc else "desc", col]
				var br: Rect2 = Harness.rect(b)
				var ir: Rect2 = Harness.rect(icon)
				t.is_true(icon.kind != UiIcon.Kind.NONE and ir.size.x >= 12.0 and ir.size.y >= 12.0, "%s: ícone visível (%s)" % [label, ir])
				t.is_true(Harness.contains(br, ir), "%s: ícone inteiro dentro do cabeçalho %s %s" % [label, br, ir])
				var sb := b.get_theme_stylebox(&"normal")
				var text_area := Rect2(br.position.x + sb.get_margin(SIDE_LEFT), br.position.y,
						br.size.x - sb.get_margin(SIDE_LEFT) - sb.get_margin(SIDE_RIGHT), br.size.y)
				t.is_false(Harness.overlaps(text_area, ir), "%s: ícone fora da área do texto" % label)
				t.is_true(b.get_minimum_size().x <= br.size.x + 0.5, "%s: título não cortado" % label)
			h.dispose()


# ---------------------------------------------------------------- C03 diálogo

func _safe_rect(size: Vector2i, insets: Dictionary) -> Rect2:
	return Rect2(Vector2(insets["left"], insets["top"]),
			Vector2(size) - Vector2(insets["left"] + insets["right"], insets["top"] + insets["bottom"]))


func test_c03_dialog_respects_safe_area_and_resizing(t) -> void:
	var insets := SafeArea.from_logical(48, 16, 24, 16)
	var h = Harness.create(Vector2i(960, 540), Tokens.Profile.LARGE)
	var d := UiDialog.new()
	h.host.add_child(d)
	t.is_true(d.has_method(&"set_insets"), "diálogo aceita margens seguras")
	if not d.has_method(&"set_insets"):
		h.dispose()
		return
	d.set_insets(insets)
	await h.settle()
	var cancelled := [0]
	var confirmed := [0]
	d.cancelled.connect(func() -> void: cancelled[0] += 1)
	d.confirmed.connect(func() -> void: confirmed[0] += 1)
	d.open("Título de confirmação extremamente longo para demonstração ".repeat(4),
			"Mensagem muito extensa de demonstração. ".repeat(60),
			"Confirmar esta ação de demonstração com rótulo bem longo",
			"Cancelar e voltar com segurança para a tela anterior", true)
	for size in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(800, 480), Vector2i(960, 540)]:
		h.resize(size)
		await h.settle(6)
		var safe := _safe_rect(size, insets)
		t.is_true(Harness.contains(safe, Harness.rect(d.panel)), "%s: painel dentro da área segura %s ⊂ %s" % [size, Harness.rect(d.panel), safe])
		for b in [d.cancel_button.button, d.confirm_button.button]:
			t.is_true(Harness.contains(safe, Harness.rect(b)), "%s: ação acessível dentro da área segura (%s)" % [size, Harness.rect(b)])
		t.is_false(Harness.overlaps(Harness.rect(d.cancel_button.button), Harness.rect(d.confirm_button.button)), "%s: ações sem sobreposição" % size)
		t.is_true(d.cancel_button.button.has_focus(), "%s: foco permanece em Cancelar" % size)
	h.key_action(&"ui_focus_next")
	await h.settle(1)
	t.is_true(d.confirm_button.button.has_focus(), "ciclo de foco interno preservado")
	h.key_action(&"ui_cancel")
	await h.settle(2)
	t.eq([cancelled[0], confirmed[0]], [1, 0], "cancelamento único, sem confirmação")
	h.dispose()


func test_c03_dialog_in_shell_uses_shell_insets(t) -> void:
	var insets := SafeArea.from_logical(48, 16, 24, 16)
	var h = Harness.create(Vector2i(960, 540))
	var d := UiDialog.new()
	h.host.add_child(d)
	await h.settle()
	t.is_true(d.has_method(&"set_insets"), "API de margens seguras")
	if not d.has_method(&"set_insets"):
		h.dispose()
		return
	d.set_insets(insets)
	d.open("T", "M", "Confirmar", "Cancelar")
	h.click(d.confirm_button.button)
	await h.settle(2)
	t.is_false(d.is_open(), "confirmação única fecha o diálogo")
	h.dispose()


# ---------------------------------------------------------------- C04 navegação

func _ids(n: Node, out: Array) -> void:
	out.append(n.get_instance_id())
	for c in n.get_children():
		_ids(c, out)


func test_c04_nav_not_rebuilt_without_mode_change(t) -> void:
	var h = Harness.create(Vector2i(1280, 720))
	var shell := Shell.new()
	h.host.add_child(shell)
	var rail := NavRail.new()
	rail.set_items([{"id": "a", "label": "Área A", "short_label": "A"}, {"id": "b", "label": "Área B", "short_label": "B"},
		{"id": "c", "label": "Área C", "short_label": "C"}])
	shell.navigation.add_child(rail)
	await h.settle(6)
	var items := rail.items()
	items[1].button_pressed = true
	items[1].grab_focus()
	await h.settle(2)
	var before: Array = []
	_ids(rail, before)
	t.is_true(shell.is_compact(), "compacto em 1280")
	for size in [Vector2i(1300, 720), Vector2i(1360, 700), Vector2i(1280, 720)]:
		h.resize(size)
		await h.settle(4)
	var after: Array = []
	_ids(rail, after)
	t.is_true(shell.is_compact(), "continua compacto")
	t.eq(after, before, "nenhum nó da navegação recriado sem mudança de modo")
	t.is_true(items[1].button_pressed and items[1].has_focus(), "seleção e foco preservados")
	h.resize(Vector2i(1600, 720))
	await h.settle(6)
	t.is_false(shell.is_compact(), "muda para largo")
	var wide: Array = []
	_ids(rail, wide)
	t.eq(wide, before, "mudança de modo preserva a identidade dos nós")
	t.is_true(items[1].button_pressed and items[1].has_focus(), "seleção e foco preservados após mudar o modo")
	t.eq(items[0].caption.text, "Área A", "rótulo completo no largo")
	h.resize(Vector2i(1280, 720))
	await h.settle(6)
	t.eq(items[0].caption.text, "A", "rótulo curto ao voltar ao compacto")
	h.dispose()


func test_c04_compact_nav_words_fit_when_nav_scrolls(t) -> void:
	# 960x540 + texto grande + margens: a navegação rola; nenhuma palavra da legenda
	# pode ficar mais larga que a área do item (quebra no meio da palavra).
	# 960x540 é o cenário da evidência 08; 960x400 força a rolagem da navegação
	# para provar que a barra não reduz a área dos itens.
	for case in [["pt", Vector2i(960, 540), false], ["en", Vector2i(960, 540), false], ["pt", Vector2i(960, 400), true], ["en", Vector2i(960, 400), true]]:
		var lang: String = case[0]
		var h = Harness.create(case[1], Tokens.Profile.LARGE)
		var p: Control = load(PREVIEW).instantiate()
		h.host.add_child(p)
		p.lang = lang
		p.insets = SafeArea.from_logical(48, 16, 24, 16)
		p._build()
		await h.settle(8)
		t.is_true(p.shell.is_compact(), "%s: compacto" % lang)
		var area: Control = p.shell.navigation
		var nav: Control = area.get_child(0)
		var vbar: ScrollBar = p.shell.nav_scroll.get_v_scroll_bar()
		if case[2]:
			t.is_true(area.get_combined_minimum_size().y > p.shell.nav_scroll.size.y, "%s: navegação rola (%s > %s)" % [lang, area.get_combined_minimum_size().y, p.shell.nav_scroll.size.y])
			t.is_true(vbar.visible, "%s: barra visível" % lang)
		t.is_true(absf(area.size.x - Tokens.NAV_WIDTH_COMPACT) <= 1.0, "%s: área dos itens estável (%s)" % [lang, area.size.x])
		for item in nav.items():
			var widest := 0.0
			for word in item.caption.text.split(" "):
				widest = maxf(widest, TextFit.natural_width(item.caption, word))
			t.is_true(widest <= item.caption.size.x + 0.5, "%s: '%s' cabe sem quebrar palavra (%s <= %s)" % [lang, item.caption.text, widest, item.caption.size.x])
		h.dispose()

