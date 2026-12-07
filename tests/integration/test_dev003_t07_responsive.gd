extends RefCounted
## DEV-003 T07 — responsividade com a árvore Control/Container REAL (vitrine
## completa com componentes reais em SubViewport do tamanho lógico pedido).
## Matriz §4, limiar ±1 (largura e altura), margens seguras assimétricas, sem
## sobreposição de regiões, ações acessíveis, sem estouro horizontal da página,
## troca de modo/tamanho sem duplicar nós e sem trabalho por frame.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const Shell := preload("res://ui/layout/ui_responsive_shell.gd")
const CardGrid := preload("res://ui/layout/ui_card_grid.gd")
const PREVIEW := "res://tests/fixtures/ui_preview/ui_preview.tscn"

## Margens externas do shell (SPACE_L de cada lado) entram no cálculo da área útil.
const OUTER := 32


static func mount(h, insets: Dictionary = {}) -> Control:
	var p: Control = load(PREVIEW).instantiate()
	if not insets.is_empty():
		p.insets = insets
	h.host.add_child(p)
	return p


static func expected_compact(size: Vector2i, insets: Dictionary) -> bool:
	var w: float = size.x - insets.get("left", 0) - insets.get("right", 0) - OUTER
	var hh: float = size.y - insets.get("top", 0) - insets.get("bottom", 0) - OUTER
	return not (w >= Tokens.WIDE_MIN_WIDTH and hh >= Tokens.WIDE_MIN_HEIGHT)


## Verificações geométricas comuns. Devolve o número de botões verificados.
static func check_layout(t, p: Control, size: Vector2i, label: String) -> int:
	var shell: Shell = p.shell
	var vp := Rect2(Vector2.ZERO, Vector2(size))
	var regions := {"header": shell.header, "nav": shell.nav_scroll, "content": shell.content_scroll, "footer": shell.footer}
	for k: String in regions:
		t.is_true(Harness.contains(vp, Harness.rect(regions[k])), "%s: região %s dentro da tela %s" % [label, k, Harness.rect(regions[k])])
	var keys: Array = regions.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			t.is_false(Harness.overlaps(Harness.rect(regions[keys[i]]), Harness.rect(regions[keys[j]])),
					"%s: %s x %s sem sobreposição" % [label, keys[i], keys[j]])
	t.is_true(Harness.rect(shell.content_scroll).size.y >= 120.0, "%s: área de conteúdo útil (%s)" % [label, Harness.rect(shell.content_scroll).size])
	t.is_true(shell.content.size.x <= shell.content_scroll.size.x + 0.5,
			"%s: sem estouro horizontal da página (%s <= %s)" % [label, shell.content.size.x, shell.content_scroll.size.x])
	var nav_w := Harness.rect(shell.nav_scroll).size.x
	var want := Shell.nav_width_for(Shell.Mode.COMPACT if shell.is_compact() else Shell.Mode.WIDE)
	t.is_true(absf(nav_w - want) <= 1.0, "%s: navegação %s (%s)" % [label, want, nav_w])
	for b: Button in Harness.find_all(shell.footer, "Button"):
		t.is_true(Harness.contains(vp, Harness.rect(b)), "%s: ação do rodapé acessível" % label)
	# Todos os botões visíveis do conteúdo: alvo mínimo, dentro da faixa horizontal
	# da área de conteúdo e sem sobreposição entre si.
	var content_rect := Harness.rect(shell.content_scroll)
	var buttons: Array = []
	for b: Button in Harness.find_all(shell.content, "Button"):
		if b.get_parent() is GridContainer:
			continue  # cabeçalhos de tabela: rolagem horizontal contida na própria tabela
		buttons.append(b)
	var ok_size := true
	var ok_x := true
	for b: Button in buttons:
		var r: Rect2 = Harness.rect(b)
		ok_size = ok_size and r.size.y >= Tokens.TOUCH_TARGET_SECONDARY - 0.5 and r.size.x >= Tokens.TOUCH_TARGET_SECONDARY - 0.5
		ok_x = ok_x and r.position.x >= content_rect.position.x - 0.5 and r.end.x <= content_rect.end.x + 0.5
	t.is_true(ok_size, "%s: %d botões com alvo >= 48" % [label, buttons.size()])
	t.is_true(ok_x, "%s: nenhum botão cortado na horizontal" % label)
	var overlap := ""
	for i in buttons.size():
		for j in range(i + 1, buttons.size()):
			if Harness.overlaps(Harness.rect(buttons[i]), Harness.rect(buttons[j])):
				overlap = "%s x %s" % [buttons[i].text, buttons[j].text]
	t.eq(overlap, "", "%s: botões sem sobreposição" % label)
	return buttons.size()


func test_matrix_normal_profile(t) -> void:
	var matrix := [Vector2i(1280, 720), Vector2i(1440, 720), Vector2i(1600, 720), Vector2i(1920, 1080), Vector2i(960, 540)]
	for size in matrix:
		var h = Harness.create(size)
		var p := mount(h)
		await h.settle(8)
		t.eq(p.shell.is_compact(), expected_compact(size, {}), "%s: modo esperado" % size)
		check_layout(t, p, size, str(size))
		h.dispose()


func test_threshold_plus_minus_one(t) -> void:
	var edge_w := Tokens.WIDE_MIN_WIDTH + OUTER  # 1472: primeira largura larga
	var edge_h := Tokens.WIDE_MIN_HEIGHT + OUTER  # 672: primeira altura larga
	var cases := [
		[Vector2i(edge_w - 1, 800), true], [Vector2i(edge_w, 800), false], [Vector2i(edge_w + 1, 800), false],
		[Vector2i(1700, edge_h - 1), true], [Vector2i(1700, edge_h), false],
	]
	for c in cases:
		var h = Harness.create(c[0])
		var p := mount(h)
		await h.settle(8)
		t.eq(p.shell.is_compact(), c[1], "limiar %s => %s" % [c[0], "compacto" if c[1] else "largo"])
		check_layout(t, p, c[0], "limiar %s" % c[0])
		h.dispose()


func test_asymmetric_safe_area(t) -> void:
	var insets := SafeArea.from_logical(48, 16, 24, 16)
	for size in [Vector2i(1600, 720), Vector2i(1280, 720), Vector2i(1528, 720)]:
		var h = Harness.create(size)
		var p := mount(h, insets)
		await h.settle(8)
		t.eq(p.shell.is_compact(), expected_compact(size, insets), "%s com margens: modo" % size)
		var inner := Rect2(Vector2(48, 16), Vector2(size) - Vector2(48 + 24, 16 + 16))
		for k in ["header", "footer"]:
			t.is_true(Harness.contains(inner, Harness.rect(p.shell.get(k))), "%s: %s dentro da área segura" % [size, k])
		t.is_true(Harness.contains(inner, Harness.rect(p.shell.nav_scroll)), "%s: navegação dentro da área segura" % size)
		t.is_true(Harness.contains(inner, Harness.rect(p.shell.content_scroll)), "%s: conteúdo dentro da área segura" % size)
		check_layout(t, p, size, "%s+margens" % size)
		h.dispose()


func _count_nodes(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _count_nodes(ch)
	return c


func test_resize_switches_mode_without_duplication_or_per_frame_work(t) -> void:
	var h = Harness.create(Vector2i(1280, 720))
	var p := mount(h)
	await h.settle(8)
	var nodes := _count_nodes(p)
	var changes: Array = []
	p.shell.mode_changed.connect(func(c: bool) -> void: changes.append(c))
	t.is_true(p.shell.is_compact(), "começa compacto")
	h.resize(Vector2i(1600, 720))
	await h.settle(6)
	t.is_false(p.shell.is_compact(), "vira largo")
	h.resize(Vector2i(1280, 720))
	await h.settle(6)
	t.is_true(p.shell.is_compact(), "volta a compacto")
	t.eq(changes, [false, true], "mode_changed emitido uma vez por troca")
	t.eq(_count_nodes(p), nodes, "sem duplicação de nós ao trocar de modo")
	var before: int = p.shell.layout_count()
	await h.settle(10)
	t.eq(p.shell.layout_count(), before, "sem recálculo de layout por frame")
	h.dispose()


func test_safe_area_conversion(t) -> void:
	t.eq(SafeArea.stretch_scale(Vector2(2560, 1440)), 2.0, "escala 2x")
	var m := SafeArea.from_pixels(Vector2(2560, 1440), Rect2(96, 32, 2560 - 96 - 48, 1440 - 32 - 32))
	t.eq([m["left"], m["top"], m["right"], m["bottom"]], [48.0, 16.0, 24.0, 16.0], "px -> unidades lógicas")
	t.is_false(m["fallback"], "sem fallback com área válida")
	t.is_true(SafeArea.from_pixels(Vector2(2560, 1440), Rect2()).get("fallback"), "área vazia => fallback")
	t.is_true(SafeArea.from_pixels(Vector2(2560, 1440), Rect2(-10, 0, 2600, 1440)).get("fallback"), "fora da janela => fallback")
	t.is_true(SafeArea.from_pixels(Vector2.ZERO, Rect2(0, 0, 10, 10)).get("fallback"), "janela sem tamanho => fallback")
	t.eq(SafeArea.fallback()["left"], float(SafeArea.FALLBACK_MARGIN), "fallback conservador documentado")
	t.eq(SafeArea.from_logical(-5, 0, 0, 0)["left"], 0.0, "negativo vira zero")
	t.eq(SafeArea.from_display()["left"], 0.0, "desktop/headless: sem margens")


func test_card_grid_columns(t) -> void:
	t.eq(CardGrid.columns_for(0), 1, "largura zero => 1")
	t.eq(CardGrid.columns_for(320), 1, "uma coluna")
	t.eq(CardGrid.columns_for(656), 2, "duas colunas")
	t.eq(CardGrid.columns_for(992), 3, "três colunas")
	t.eq(CardGrid.columns_for(5000), 3, "máximo 3")
