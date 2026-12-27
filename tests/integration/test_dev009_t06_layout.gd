extends RefCounted
## DEV-009 T06 — layout da tela de Configurações na matriz do DEV-003
## (1280x720, 1440x720, 1600x720, 1920x1080, 960x540), nos dois idiomas e nos
## três tamanhos de texto, com avisos de situação, insets assimétricos, foco,
## rolagem até o fim e modais na área segura. Telas existentes em inglês com
## texto grande na menor resolução.

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const Spy := preload("res://tests/fixtures/prefs/spy_effects.gd")
const Store := preload("res://persistence/preferences/preferences_store.gd")
const Prefs := preload("res://core/contracts/preferences.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const T08 := preload("res://tests/integration/test_dev008_t08_layout.gd")

const MATRIX := [
	[Vector2i(1280, 720), "normal", "pt_BR"],
	[Vector2i(1440, 720), "small", "en"],
	[Vector2i(1600, 720), "large", "pt_BR"],
	[Vector2i(1920, 1080), "normal", "en"],
	[Vector2i(960, 540), "large", "en"],
	[Vector2i(960, 540), "large", "pt_BR"],
	[Vector2i(960, 540), "small", "pt_BR"],
]


func _check(t, screen: Control, label: String) -> void:
	var shell = screen.shell
	var area := Harness.rect(shell.safe_margin)
	var content_w: float = shell.content_scroll.size.x
	var overflow := 0
	for l in Harness.find_all(shell.content, "Label"):
		if (l as Label).size.x > content_w + 1.0:
			overflow += 1
	for b in Harness.find_all(shell.content, "Button"):
		if (b as Control).size.x > content_w + 1.0:
			overflow += 1
	t.eq(overflow, 0, "%s: nada mais largo que o conteúdo" % label)
	for b in Harness.find_all(shell.footer, "Button"):
		t.is_true(Harness.contains(area, Harness.rect(b)), "%s: rodapé na área segura" % label)
	t.eq(shell.content_scroll.horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED, "%s: só rolagem vertical" % label)


func _open(size: Vector2i, text_size: String, lang: String, corrupt: bool) -> Array:
	var root := SF.new_root()
	var dir := root + "/preferences"
	var p := Prefs.defaults()
	p["language"] = lang
	p["textSize"] = text_size
	var st := Store.new(Faulty.new(), dir)
	st.save_prefs(p)
	st.save_prefs(p)  # anterior válido com os mesmos valores
	if corrupt:  # anterior válido + atual danificado: aviso longo de recuperação
		SF.write_bytes(dir + "/settings.json", "{".to_ascii_buffer())
	var o: Array = await Fx.open_with_prefs(Store.new(Faulty.new(), dir), Spy.new(), size, Tokens.Profile.NORMAL)
	o.append(root)
	return o


func test_settings_matrix(t) -> void:
	for spec in MATRIX:
		var o: Array = await _open(spec[0], spec[1], spec[2], true)
		var h = o[0]
		var fx = o[1]
		var label := "%s/%s/%s" % [spec[0], spec[1], spec[2]]
		await fx.menu_press(h, "settings")
		var s = fx.app.screen
		t.eq(fx.app.ThemeFactory.profile_of(s), fx.app.SettingsFlow.PROFILE_OF[spec[1]], "%s: perfil aplicado" % label)
		t.is_true(s.buttons["language|" + spec[2]].button.has_focus(), "%s: foco inicial no idioma atual" % label)
		t.is_true(s.status_badges.size() >= 1 and s.status_badges[0].visible, "%s: situação visível" % label)
		_check(t, s, label)
		s.buttons["volume_down|volumeAlerts"].activated.emit()
		await h.settle(2)
		t.is_true(s.buttons["volume_down|volumeAlerts"].button.has_focus() or s.buttons["volume_up|volumeAlerts"].button.has_focus()
				or s.focused_key() != "", "%s: foco mantido após editar" % label)
		var sc: ScrollContainer = s.shell.content_scroll
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
		await h.settle(2)
		var last: Control = s.shell.content.get_child(s.shell.content.get_child_count() - 1)
		t.is_true(Harness.contains(Harness.rect(sc), Harness.rect(last)) or sc.get_v_scroll_bar().max_value <= sc.size.y,
				"%s: último bloco alcançável por rolagem" % label)
		h.dispose()
		SF.wipe(o[2])


func test_insets_and_modals(t) -> void:
	var o: Array = await _open(Vector2i(960, 540), "large", "en", false)
	var h = o[0]
	var fx = o[1]
	fx.app.set_insets(SafeArea.from_logical(48, 8, 16, 32))
	await fx.menu_press(h, "settings")
	_check(t, fx.app.screen, "insets assimétricos")
	fx.app.screen.buttons["maxFps|60"].activated.emit()
	await h.settle(2)
	fx.app.screen.back_button.activated.emit()
	await h.settle(2)
	t.is_true(Harness.contains(fx.app.dialog.usable_rect(), Harness.rect(fx.app.dialog.panel)), "modal de descarte na área segura")
	t.is_true(fx.app.dialog.cancel_button.button.has_focus() or fx.app.dialog.confirm_button.button.has_focus(), "foco preso no modal")
	fx.app.dialog.cancel_button.activated.emit()
	await h.settle(2)
	fx.app.screen.buttons["language|pt_BR"].activated.emit()
	await h.settle(2)
	fx.app.screen.apply_button.activated.emit()
	await h.settle(3)
	t.is_false(fx.app.dialog.is_open(), "trocar idioma não deixa modal obsoleto aberto")
	_check(t, fx.app.screen, "reconstruída em pt-BR com insets")
	h.dispose()
	SF.wipe(o[2])


func test_existing_screens_in_english_large(t) -> void:
	var o: Array = await _open(Vector2i(960, 540), "large", "en", false)
	var h = o[0]
	var fx = o[1]
	var root: String = o[2]
	h.dispose()
	T08.populate(root)
	var o2: Array = await Fx.open_with_prefs(Store.new(Faulty.new(), root + "/preferences"), Spy.new(), Vector2i(960, 540),
			Tokens.Profile.NORMAL, null, SF.store(root))
	h = o2[0]
	fx = o2[1]
	await fx.menu_press(h, "load")
	T08.new()._check(t, fx.app.screen, "slots en/grande/960x540")
	fx.app.navigate(fx.app.Router.Route.MAIN_MENU)
	await h.settle(3)
	await fx.menu_press(h, "new")
	fx.app.screen.buttons["use|slot:5"].activated.emit()
	await h.settle(3)
	T08.new()._check(t, fx.app.screen, "criação en/grande/960x540")
	h.dispose()
	SF.wipe(root)
