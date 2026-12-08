extends RefCounted
## DEV-007 T08 — UI: matriz do DEV-003 (1280x720, 1440x720, 1600x720,
## 1920x1080 e 960x540 de estresse), limiar largo/compacto, insets
## assimétricos e três perfis de texto para menu, Início, créditos e modal de
## perda. Sem recorte horizontal, rodapé e conteúdo dentro da área segura,
## rolagem vertical quando necessário, foco visível nos controles ativos.

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const Harness := preload("res://tests/support/ui_harness.gd")

const MATRIX := [
	[Vector2i(1280, 720), Tokens.Profile.NORMAL, true],
	[Vector2i(1440, 720), Tokens.Profile.NORMAL, null],
	[Vector2i(1439, 720), Tokens.Profile.NORMAL, true],
	[Vector2i(1600, 720), Tokens.Profile.SMALL, false],
	[Vector2i(1920, 1080), Tokens.Profile.LARGE, false],
	[Vector2i(960, 540), Tokens.Profile.LARGE, true],
]


func _check_screen(t, screen: Control, label: String) -> void:
	var shell = screen.shell
	var area := Harness.rect(shell.safe_margin)
	var content_w: float = shell.content_scroll.size.x
	for b in Harness.find_all(shell.footer, "Button"):
		if (b as Control).is_visible_in_tree():
			t.is_true(Harness.contains(area, Harness.rect(b)), "%s: rodapé dentro da área segura" % label)
	var overflow := 0
	for l in Harness.find_all(shell.content, "Label"):
		var lab := l as Label
		if lab.is_visible_in_tree() and lab.size.x > content_w + 1.0:
			overflow += 1
	t.eq(overflow, 0, "%s: nenhum texto mais largo que o conteúdo (sem recorte horizontal)" % label)
	t.eq(shell.content_scroll.horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED, "%s: só rolagem vertical" % label)


func test_matrix_menu_home_credits(t) -> void:
	for spec in MATRIX:
		var o: Array = await Fx.open(spec[0], spec[1])
		var h = o[0]
		var fx = o[1]
		var label := "%s/%d" % [spec[0], spec[1]]
		var shell = fx.app.screen.shell
		t.eq(shell.is_compact(), shell.mode_for(shell.usable_size()) == shell.Mode.COMPACT, "%s: modo coerente com o limiar do DEV-003" % label)
		if spec[2] != null:
			t.eq(shell.is_compact(), spec[2], "%s: modo %s" % [label, "compacto" if spec[2] else "largo"])
		_check_screen(t, fx.app.screen, label + " menu vazio")
		await fx.create_team(h)
		await h.settle(2)
		_check_screen(t, fx.app.screen, label + " Início")
		var nav_w: float = fx.app.screen.shell.nav_scroll.size.x
		for item in fx.app.screen.rail.items():
			t.is_true(item.is_visible_in_tree() and item.size.x <= nav_w + 1.0, "%s: destino %s visível e sem recorte" % [label, item.item_id])
		fx.app.screen.main_menu_requested.emit()
		await h.settle(3)
		_check_screen(t, fx.app.screen, label + " menu com sessão")
		await fx.menu_press(h, "credits")
		_check_screen(t, fx.app.screen, label + " créditos")
		h.dispose()


func test_asymmetric_insets_and_modal(t) -> void:
	var o: Array = await Fx.open(Vector2i(1280, 720), Tokens.Profile.LARGE)
	var h = o[0]
	var fx = o[1]
	var insets := SafeArea.from_logical(48, 8, 16, 32)
	fx.app.set_insets(insets)
	await fx.new_career(h)
	fx.app.screen.main_menu_requested.emit()
	await h.settle(3)
	t.eq(fx.app.screen.shell.insets(), insets, "insets repassados à tela nova")
	await fx.menu_press(h, "new")
	t.is_true(fx.app.dialog.is_open(), "modal de perda aberto")
	var usable: Rect2 = fx.app.dialog.usable_rect()
	t.is_true(Harness.contains(usable, Harness.rect(fx.app.dialog.panel)), "modal dentro da área segura")
	t.is_true(fx.app.dialog.cancel_button.button.has_focus() or fx.app.dialog.confirm_button.button.has_focus(), "foco preso no modal")
	_check_screen(t, fx.app.screen, "insets assimétricos")
	var inner := Harness.rect(fx.app.screen.shell.content_scroll)
	var outer := Harness.rect(fx.app.screen.shell)
	t.is_true(inner.position.x - outer.position.x >= 48 - 0.5 and inner.position.y - outer.position.y >= 8 - 0.5,
			"margens esquerda/superior aplicadas: %s em %s" % [inner, outer])
	t.is_true(outer.end.x - inner.end.x >= 16 - 0.5, "margem direita aplicada")
	h.dispose()


func test_long_team_name_on_dashboard(t) -> void:
	var o: Array = await Fx.open(Vector2i(960, 540), Tokens.Profile.LARGE)
	var h = o[0]
	var fx = o[1]
	await fx.new_career(h)
	var long_name := ("Equipe Internacional de Competição Automobilística " .repeat(3)).strip_edges()
	var patch: Dictionary = Fx.F.ready_patch(Fx.F.options(fx.app.session), 2)
	patch["name"] = long_name
	Fx.F.set_draft(fx.app.session, patch)
	await fx.confirm_current(h)
	t.eq(fx.app.current_route_id(), "manager_home", "Início com nome longo")
	t.eq(fx.app.screen.title_label.text, long_name, "nome completo, sem truncar")
	t.eq(fx.app.screen.title_label.autowrap_mode, TextServer.AUTOWRAP_WORD_SMART, "quebra de linha no título")
	_check_screen(t, fx.app.screen, "nome longo 960x540 grande")
	h.dispose()
