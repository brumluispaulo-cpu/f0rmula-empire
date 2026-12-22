extends RefCounted
## UX-UI-04 (0.1.x) — a barra de rolagem vertical das telas era estreita demais
## para arrastar com o dedo (12 de largura). A rolagem de conteúdo do shell
## (usada por todas as telas) passa a ter área de toque de 48 (~48 dp) e um
## visual mais largo (16), centrado. A rolagem por arraste no conteúdo
## continua a do ScrollContainer. Cliques, arrastos e rodas reais pela fila de
## entrada da viewport.

const Harness := preload("res://tests/support/ui_harness.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Shell := preload("res://ui/layout/ui_responsive_shell.gd")
const Screen := preload("res://ui/screens/team_creation/team_creation_screen.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const SCREEN_SCRIPTS := [
	"res://ui/screens/credits/credits_screen.gd",
	"res://ui/screens/main_menu/main_menu_screen.gd",
	"res://ui/screens/manager_home/manager_home_screen.gd",
	"res://ui/screens/settings/settings_screen.gd",
	"res://ui/screens/slots/slots_screen.gd",
	"res://ui/screens/team_creation/team_creation_screen.gd",
]


## Shell com conteúdo mais alto que a área (a barra aparece). `dpi` 160 =
## 1 dp por pixel: com escala 1, a área de toque fica no piso de 48 locais.
func _tall_shell(h, rows: int = 60, dpi: int = 160) -> Shell:
	var shell := Shell.new()
	shell.dpi_override = dpi
	h.host.add_child(shell)
	for i in rows:
		var l := Label.new()
		l.text = "Linha %d" % i
		l.custom_minimum_size = Vector2(0, 40)
		shell.content.add_child(l)
	await h.settle(4)
	return shell


func _mouse(h, pos: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	if pressed:
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
	h.viewport.push_input(e)


func _motion(h, from: Vector2, to: Vector2, steps: int = 8) -> void:
	var prev := from
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / steps)
		var m := InputEventMouseMotion.new()
		m.position = p
		m.global_position = p
		m.relative = p - prev
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		h.viewport.push_input(m)
		prev = p
		await h.settle(1)


func test_theme_touch_bar_sizes(t) -> void:
	for profile in [Tokens.Profile.SMALL, Tokens.Profile.NORMAL, Tokens.Profile.LARGE]:
		var theme: Theme = ThemeFactory.get_theme(profile)
		t.eq(theme.get_type_variation_base(ThemeFactory.SCROLLBAR_TOUCH), &"VScrollBar", "variação da barra vertical")
		for style in [&"scroll", &"grabber", &"grabber_highlight", &"grabber_pressed"]:
			var b: StyleBoxFlat = theme.get_stylebox(style, ThemeFactory.SCROLLBAR_TOUCH)
			t.eq(b.get_minimum_size().x, float(Tokens.SCROLLBAR_TOUCH_WIDTH), "%s: largura de toque 48" % style)
			var visual := b.get_minimum_size().x + b.expand_margin_left + b.expand_margin_right
			t.eq(visual, float(Tokens.SCROLLBAR_TOUCH_VISUAL), "%s: visual de 16" % style)
		var grab: StyleBoxFlat = theme.get_stylebox(&"grabber", ThemeFactory.SCROLLBAR_TOUCH)
		t.is_true(grab.get_minimum_size().y >= Tokens.TOUCH_TARGET_SECONDARY, "puxador com comprimento mínimo de toque")
		# A barra comum (navegação, tabelas, diálogos) não muda.
		var plain: StyleBoxFlat = theme.get_stylebox(&"grabber", &"VScrollBar")
		t.eq(plain.get_minimum_size().x, float(Tokens.SCROLLBAR_THICKNESS), "barra comum mantida em 12")
	t.is_true(Tokens.SCROLLBAR_TOUCH_VISUAL > Tokens.SCROLLBAR_THICKNESS, "visual mais largo que antes")
	t.eq(Tokens.SCROLLBAR_TOUCH_WIDTH, Tokens.TOUCH_TARGET_SECONDARY, "área de toque = alvo secundário (48)")


func test_shell_bar_is_touch_sized(t) -> void:
	for size in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		for profile in [Tokens.Profile.NORMAL, Tokens.Profile.LARGE]:
			var h = Harness.create(size, profile)
			var shell := await _tall_shell(h)
			var bar := shell.content_scroll.get_v_scroll_bar()
			t.eq(bar.theme_type_variation, ThemeFactory.SCROLLBAR_TOUCH, "%s: barra de toque no conteúdo" % size)
			t.is_true(bar.is_visible_in_tree(), "%s: barra visível com conteúdo alto" % size)
			t.eq(bar.size.x, float(Tokens.SCROLLBAR_TOUCH_WIDTH), "%s perfil %d: área de toque de 48" % [size, profile])
			t.is_true(Harness.contains(Harness.rect(shell.content_scroll), Harness.rect(bar)), "%s: barra dentro da área de conteúdo" % size)
			t.is_false(Harness.overlaps(Harness.rect(bar), Harness.rect(shell.content)), "%s: barra não cobre o conteúdo" % size)
			t.eq(shell.nav_scroll.get_v_scroll_bar().theme_type_variation, &"", "%s: navegação sem mudança (barra reservada de 12)" % size)
			t.eq(Shell.nav_width_for(shell.mode), (Tokens.NAV_WIDTH_WIDE if shell.mode == Shell.Mode.WIDE else Tokens.NAV_WIDTH_COMPACT)
					+ Tokens.SCROLLBAR_THICKNESS, "%s: largura da navegação inalterada" % size)
			h.dispose()


## Toque fora da faixa visível, mas dentro dos 48 da borda direita da área de
## rolagem, ainda pega a barra. Os pontos são medidos a partir da borda da
## área de rolagem (não da barra): com a barra antiga de 12 eles caíam no
## conteúdo e não rolavam.
func test_tap_and_drag_on_touch_area(t) -> void:
	var h = Harness.create(Vector2i(960, 540), Tokens.Profile.NORMAL)
	var shell := await _tall_shell(h)
	var area := Harness.rect(shell.content_scroll)
	var edge := area.end.x
	var inset := (Tokens.SCROLLBAR_TOUCH_WIDTH - Tokens.SCROLLBAR_TOUCH_VISUAL) / 2.0
	# Toque na trilha, abaixo do puxador, a 44 da borda (fora da faixa visível de 16 e da barra antiga de 12).
	var track := Vector2(edge - Tokens.SCROLLBAR_TOUCH_WIDTH + 4.0, area.end.y - 8.0)
	t.is_true(track.x < edge - Tokens.SCROLLBAR_THICKNESS and track.x < edge - Tokens.SCROLLBAR_TOUCH_WIDTH + inset,
			"ponto fora da faixa visível e fora da largura antiga")
	_mouse(h, track, true)
	_mouse(h, track, false)
	await h.settle(2)
	t.is_true(shell.content_scroll.scroll_vertical > 0, "toque na margem da área de 48 avança a rolagem")
	# Arrastar o puxador pela borda esquerda da área de toque.
	shell.content_scroll.scroll_vertical = 0
	await h.settle(2)
	var start := Vector2(edge - Tokens.SCROLLBAR_TOUCH_WIDTH + 4.0, area.position.y + 12.0)
	_mouse(h, start, true)
	await h.settle(1)
	await _motion(h, start, start + Vector2(0, 120))
	_mouse(h, start + Vector2(0, 120), false)
	await h.settle(2)
	t.is_true(shell.content_scroll.scroll_vertical > 100, "arrastar o puxador pela área de toque rola o conteúdo (%d)" % shell.content_scroll.scroll_vertical)
	h.dispose()


## Arraste no conteúdo (toque) continua rolando: o ScrollContainer só arrasta
## com tela de toque; a emulação de toque pelo mouse a liga no teste.
func test_drag_on_content_still_scrolls(t) -> void:
	var h = Harness.create(Vector2i(960, 540), Tokens.Profile.NORMAL)
	var shell := await _tall_shell(h)
	var was := Input.is_emulating_touch_from_mouse()
	Input.emulate_touch_from_mouse = true
	t.is_true(DisplayServer.is_touchscreen_available(), "tela de toque disponível (emulada)")
	var c := Harness.rect(shell.content_scroll)
	var from := Vector2(c.position.x + c.size.x * 0.4, c.end.y - 40.0)
	var to := from - Vector2(0, 200)
	_mouse(h, from, true)
	await h.settle(1)
	await _motion(h, from, to, 10)
	_mouse(h, to, false)
	await h.settle(4)
	Input.emulate_touch_from_mouse = was
	t.is_true(shell.content_scroll.scroll_vertical >= 150, "arrastar o conteúdo para cima rola (%d)" % shell.content_scroll.scroll_vertical)
	# Roda do mouse no conteúdo também continua funcionando.
	var before := shell.content_scroll.scroll_vertical
	for pressed in [true, false]:
		var w := InputEventMouseButton.new()
		w.button_index = MOUSE_BUTTON_WHEEL_DOWN
		w.pressed = pressed
		w.factor = 1.0
		w.position = c.get_center()
		w.global_position = c.get_center()
		h.viewport.push_input(w)
	await h.settle(2)
	t.is_true(shell.content_scroll.scroll_vertical > before, "roda rola o conteúdo")
	h.dispose()


func test_real_team_creation_screen(t) -> void:
	var h = Harness.create(Vector2i(960, 540), Tokens.Profile.LARGE)
	var screen := Screen.new()
	h.host.add_child(screen)
	screen.setup(F.session())
	await h.settle(6)
	var bar := screen.shell.content_scroll.get_v_scroll_bar()
	t.is_true(bar.is_visible_in_tree(), "Criar equipe rola em 960×540")
	t.eq(bar.size.x, float(Tokens.SCROLLBAR_TOUCH_WIDTH), "Criar equipe: área de toque de 48")
	var content := Harness.rect(screen.shell.content)
	var out: Array = []
	for n in Harness.find_all(screen.shell.content, "Control"):
		var r := Harness.rect(n as Control)
		if r.size.x > 0.0 and r.end.x > content.end.x + 0.5:
			out.append(String(n.name))
	t.eq(out, [], "nada passa da largura do conteúdo com a barra mais larga")
	t.is_false(Harness.overlaps(Harness.rect(bar), content), "barra não cobre o conteúdo")
	h.dispose()


## Todas as telas usam o shell e nenhuma troca a barra do conteúdo.
func test_all_screens_share_the_shell_scroll(t) -> void:
	for path: String in SCREEN_SCRIPTS:
		var src := FileAccess.get_file_as_string(path)
		t.is_true(src.contains("Shell.new()"), "%s usa o shell" % path)
		t.is_false(src.contains("get_v_scroll_bar"), "%s não troca a barra do conteúdo" % path)
	var dir := DirAccess.open("res://ui/screens")
	var found: Array = []
	for sub in dir.get_directories():
		for f in DirAccess.get_files_at("res://ui/screens/" + sub):
			if f.ends_with("_screen.gd"):
				found.append("res://ui/screens/%s/%s" % [sub, f])
	found.sort()
	t.eq(found, SCREEN_SCRIPTS, "lista de telas completa")


# --- Correção do parecer AUD-UX-UI-04: ≥ 48 dp reais pela densidade e escala ---

## Harness com tela física `physical` e área lógica `logical`, como o stretch
## canvas_items do projeto (size_2d_override com stretch = escala efetiva).
func _stretched(physical: Vector2i, logical: Vector2i, profile: int = Tokens.Profile.NORMAL):
	var h = Harness.create(logical, profile)
	h.viewport.size = physical
	h.viewport.size_2d_override = logical
	h.viewport.size_2d_override_stretch = true
	await h.settle(2)
	return h


## Largura efetiva em pixels de tela de um controle (local × escala efetiva).
static func _px(c: Control) -> float:
	var t := c.get_viewport().get_final_transform() * c.get_global_transform_with_canvas()
	return c.size.x * absf(t.get_scale().x)


static func _scale(c: Control) -> float:
	return absf((c.get_viewport().get_final_transform() * c.get_global_transform_with_canvas()).get_scale().x)


func test_width_formula_pure(t) -> void:
	var cases := [
		# [dpi, escala, largura local esperada]
		[480, 1.5, 96],   # 1080p a 480 dpi: 144 px
		[480, 1.0, 144],
		[420, 1.5, 84],   # 126 px
		[640, 2.0, 96],   # 192 px
		[320, 1.5, 64],   # 96 px
		[160, 1.0, 48],
		[96, 1.0, 48],    # desktop: piso de 48 locais
		[480, 0.75, 192], # tela pequena: a escala reduz, a área local cresce
		[0, 1.0, 48], [480, 0.0, 48],
	]
	for c in cases:
		t.eq(Shell.touch_bar_width_for(c[0], c[1]), c[2], "dpi %d, escala %.2f" % [c[0], c[1]])
	for dpi in [120, 160, 213, 240, 320, 400, 420, 480, 560, 640]:
		for scale in [0.75, 1.0, 1.25, 1.5, 2.0, 2.25, 3.0]:
			var w := Shell.touch_bar_width_for(dpi, scale)
			t.is_true(w * scale * 160.0 / dpi >= 48.0 - 0.001 and w >= Tokens.SCROLLBAR_TOUCH_WIDTH,
					"dpi %d escala %.2f: %d locais = %.1f dp" % [dpi, scale, w, w * scale * 160.0 / dpi])


## Mesma resolução física, densidades diferentes: a largura EFETIVA (px de
## tela) cresce com a densidade e nunca fica abaixo de 48 dp; o visual fica em
## 16 locais e o puxador também tem pelo menos 48 dp de comprimento.
func test_same_resolution_different_densities(t) -> void:
	for screen: Array in [[Vector2i(1920, 1080), Vector2i(1280, 720)], [Vector2i(2400, 1080), Vector2i(1600, 720)],
			[Vector2i(1280, 720), Vector2i(1280, 720)]]:
		var widths: Array = []
		for dpi in [160, 320, 420, 480, 640]:
			var h = await _stretched(screen[0], screen[1])
			var shell := await _tall_shell(h, 60, dpi)
			var bar := shell.content_scroll.get_v_scroll_bar()
			var scale := _scale(bar)
			var px := _px(bar)
			var dp: float = px * 160.0 / dpi
			var where := "%s a %d dpi (escala %.2f)" % [screen[0], dpi, scale]
			t.is_true(bar.is_visible_in_tree(), "%s: barra visível" % where)
			t.eq(bar.size.x, float(Shell.touch_bar_width_for(dpi, scale)), "%s: largura local pela fórmula" % where)
			t.is_true(dp >= 48.0 - 0.01, "%s: área efetiva %.0f px = %.1f dp (≥ 48)" % [where, px, dp])
			var grab: StyleBox = bar.get_theme_stylebox(&"grabber")
			var grab_dp: float = grab.get_minimum_size().y * scale * 160.0 / dpi
			t.is_true(grab_dp >= 48.0 - 0.01, "%s: puxador com %.1f dp de comprimento mínimo" % [where, grab_dp])
			for key in [&"scroll", &"grabber", &"grabber_highlight", &"grabber_pressed"]:
				var b: StyleBoxFlat = bar.get_theme_stylebox(key)
				var visual := b.get_minimum_size().x + b.expand_margin_left + b.expand_margin_right
				t.eq(visual, float(Tokens.SCROLLBAR_TOUCH_VISUAL), "%s: visual %s de 16 locais, independente da área" % [where, key])
			t.is_false(Harness.overlaps(Harness.rect(bar), Harness.rect(shell.content)), "%s: barra não cobre o conteúdo" % where)
			widths.append(px)
			h.dispose()
		var sorted := widths.duplicate()
		sorted.sort()
		t.eq(widths, sorted, "%s: largura efetiva não diminui com a densidade %s" % [screen[0], str(widths)])
	# Exemplo do parecer: 1080p a 480 dpi → 144 px (96 locais a 1,5×).
	var h2 = await _stretched(Vector2i(1920, 1080), Vector2i(1280, 720))
	var s2 := await _tall_shell(h2, 60, 480)
	var b2 := s2.content_scroll.get_v_scroll_bar()
	t.eq([b2.size.x, _px(b2)], [96.0, 144.0], "1920×1080 a 480 dpi: 96 locais = 144 px = 48 dp")
	h2.dispose()


## A largura acompanha a troca de densidade e a mudança de escala da janela.
func test_width_follows_density_and_window_scale(t) -> void:
	var h = await _stretched(Vector2i(1920, 1080), Vector2i(1280, 720))
	var shell := await _tall_shell(h, 60, 160)
	var bar := shell.content_scroll.get_v_scroll_bar()
	t.eq(bar.size.x, 48.0, "160 dpi: piso de 48")
	shell.dpi_override = 480
	await h.settle(3)
	t.eq([bar.size.x, _px(bar)], [96.0, 144.0], "480 dpi: 96 locais")
	h.viewport.size = Vector2i(1280, 720)  # escala 1,0
	await h.settle(4)
	t.eq([bar.size.x, _px(bar)], [144.0, 144.0], "escala 1: 144 locais = 144 px")
	var n := shell.layout_count()
	await h.settle(10)
	t.eq(shell.layout_count(), n, "sem recálculo por quadro")
	h.dispose()


## Sem densidade simulada, usa a do sistema (no Android, densityDpi).
func test_system_density_used_by_default(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var shell := await _tall_shell(h, 60, 0)
	t.eq(shell.density_dpi(), DisplayServer.screen_get_dpi(), "densidade do DisplayServer")
	t.eq(shell.content_scroll.get_v_scroll_bar().size.x,
			float(Shell.touch_bar_width_for(DisplayServer.screen_get_dpi(), shell.effective_scale())), "largura pela densidade do sistema")
	h.dispose()


## Conteúdo estreito e texto grande com a área de toque mais larga.
func test_narrow_content_and_large_text_high_density(t) -> void:
	for cfg: Array in [[Vector2i(960, 540), Vector2i(960, 540), 480], [Vector2i(1920, 1080), Vector2i(1280, 720), 480],
			[Vector2i(2400, 1080), Vector2i(1600, 720), 560]]:
		for profile in [Tokens.Profile.NORMAL, Tokens.Profile.LARGE]:
			var h = await _stretched(cfg[0], cfg[1], profile)
			var screen := Screen.new()
			h.host.add_child(screen)
			screen.setup(F.session())
			screen.shell.dpi_override = cfg[2]
			await h.settle(8)
			var bar := screen.shell.content_scroll.get_v_scroll_bar()
			var where := "%s a %d dpi, perfil %d" % [cfg[0], cfg[2], profile]
			var dp: float = _px(bar) * 160.0 / cfg[2]
			t.is_true(bar.is_visible_in_tree() and dp >= 48.0 - 0.01, "%s: barra com %.1f dp" % [where, dp])
			var content := Harness.rect(screen.shell.content)
			t.is_true(content.size.x >= Tokens.CARD_MIN_WIDTH, "%s: conteúdo com %.0f de largura (≥ cartão mínimo)" % [where, content.size.x])
			var out: Array = []
			for n in Harness.find_all(screen.shell.content, "Control"):
				var r := Harness.rect(n as Control)
				if r.size.x > 0.0 and r.end.x > content.end.x + 0.5:
					out.append(String(n.name))
			t.eq(out, [], "%s: nada passa da largura do conteúdo" % where)
			t.is_false(Harness.overlaps(Harness.rect(bar), content), "%s: barra não cobre o conteúdo" % where)
			h.dispose()
