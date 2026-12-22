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


## Shell com conteúdo mais alto que a área (a barra aparece).
func _tall_shell(h, rows: int = 60) -> Shell:
	var shell := Shell.new()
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
