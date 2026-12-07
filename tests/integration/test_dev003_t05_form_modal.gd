extends RefCounted
## DEV-003 T05 — campo de formulário e diálogo de confirmação: edição, erro
## visual, desabilitado, mensagem longa; Cancelar/Escape não confirmam; toque fora
## não confirma; confirmação explícita uma vez; foco inicial seguro e restaurado.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const UiField := preload("res://ui/components/ui_field.gd")
const UiDialog := preload("res://ui/components/ui_confirm_dialog.gd")
const UiButton := preload("res://ui/components/ui_button.gd")


func test_field_edit_error_disabled(t) -> void:
	var h = Harness.create(Vector2i(600, 400))
	var f := UiField.new()
	f.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	f.label_text = "Rótulo persistente"
	f.help_text = "Ajuda"
	h.host.add_child(f)
	var edits: Array = []
	f.edited.connect(func(x: String) -> void: edits.append(x))
	await h.settle()
	f.input.grab_focus()
	await h.settle(1)
	h.type_text("abc")  # entrada real de teclado
	await h.settle(2)
	t.eq(f.text(), "abc", "texto editado")
	t.is_true(edits.size() >= 1 and edits.back() == "abc", "sinal de edição")
	t.is_true(f.label.visible and f.label.text == "Rótulo persistente", "rótulo continua visível ao digitar")
	f.set_error("Erro técnico de formato com mensagem longa que deve quebrar linha sem cortar o campo nem as ações.")
	await h.settle()
	t.is_true(f.error_row.visible, "erro visível")
	t.eq(f.input.theme_type_variation, ThemeFactory.LINE_EDIT_ERROR, "borda de erro")
	t.is_true(f.error_label.get_line_count() >= 1 and Harness.contains(Harness.rect(f), Harness.rect(f.error_label)), "erro contido")
	f.set_error("")
	t.is_false(f.error_row.visible, "erro limpo")
	f.disabled = true
	t.is_false(f.input.editable, "desabilitado não edita")
	t.eq(f.input.focus_mode, Control.FOCUS_NONE, "desabilitado fora do foco")
	h.dispose()


func _open(h) -> UiDialog:
	var opener := UiButton.new()
	opener.text = "Abrir"
	h.host.add_child(opener)
	var d := UiDialog.new()
	h.host.add_child(d)
	await h.settle()
	opener.button.grab_focus()
	d.set_meta(&"opener", opener)
	d.open("Confirmar?", "Mensagem de teste.", "Confirmar", "Cancelar", true)
	await h.settle()
	return d


func test_initial_focus_is_cancel_and_escape_cancels(t) -> void:
	var h = Harness.create(Vector2i(1280, 720))
	var d: UiDialog = await _open(h)
	var counts := {"c": 0, "x": 0}
	d.confirmed.connect(func() -> void: counts["c"] += 1)
	d.cancelled.connect(func() -> void: counts["x"] += 1)
	t.is_true(d.cancel_button.button.has_focus(), "foco inicial em Cancelar (opção segura)")
	h.key_action(&"ui_cancel")
	await h.settle(2)
	t.eq(counts, {"c": 0, "x": 1}, "Escape cancela, não confirma")
	t.is_false(d.is_open(), "fechou")
	var opener: UiButton = d.get_meta(&"opener")
	t.is_true(opener.button.has_focus(), "foco restaurado ao controle de origem")
	h.dispose()


func test_keyboard_focus_is_trapped_in_dialog(t) -> void:
	var h = Harness.create(Vector2i(1280, 720))
	var d: UiDialog = await _open(h)
	var opener: UiButton = d.get_meta(&"opener")
	var seen: Array = []
	for action in [&"ui_focus_next", &"ui_focus_next", &"ui_focus_next", &"ui_focus_prev", &"ui_right", &"ui_down"]:
		h.key_action(action)
		await h.settle(1)
		var f: Control = h.viewport.gui_get_focus_owner()
		seen.append("cancel" if f == d.cancel_button.button else ("confirm" if f == d.confirm_button.button else str(f)))
	t.eq(seen, ["confirm", "cancel", "confirm", "cancel", "confirm", "confirm"], "Tab/Shift+Tab/setas só circulam dentro do diálogo")
	t.is_false(opener.button.has_focus(), "controle atrás da sobreposição não recebe foco")
	h.dispose()


func test_enter_on_initial_focus_cancels(t) -> void:
	var h = Harness.create(Vector2i(1280, 720))
	var d: UiDialog = await _open(h)
	var counts := {"c": 0, "x": 0}
	d.confirmed.connect(func() -> void: counts["c"] += 1)
	d.cancelled.connect(func() -> void: counts["x"] += 1)
	h.key_action(&"ui_accept")
	await h.settle(2)
	t.eq(counts, {"c": 0, "x": 1}, "Enter com foco inicial aciona Cancelar (nunca confirma por padrão)")
	h.dispose()


func test_click_outside_does_not_confirm(t) -> void:
	var h = Harness.create(Vector2i(1280, 720))
	var d: UiDialog = await _open(h)
	var counts := {"c": 0, "x": 0}
	d.confirmed.connect(func() -> void: counts["c"] += 1)
	d.cancelled.connect(func() -> void: counts["x"] += 1)
	var outside := Vector2(5, 5)
	t.is_false(Harness.rect(d.panel).has_point(outside), "ponto fora do painel")
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = outside
		e.global_position = outside
		h.viewport.push_input(e)
	await h.settle(2)
	t.eq(counts, {"c": 0, "x": 0}, "toque/clique fora não confirma nem cancela")
	t.is_true(d.is_open(), "continua aberto")
	h.dispose()


func test_explicit_confirm_once(t) -> void:
	var h = Harness.create(Vector2i(1280, 720))
	var d: UiDialog = await _open(h)
	var counts := {"c": 0, "x": 0}
	d.confirmed.connect(func() -> void: counts["c"] += 1)
	d.cancelled.connect(func() -> void: counts["x"] += 1)
	h.click(d.confirm_button.button)
	await h.settle(2)
	d.confirm_button.button.pressed.emit()
	d.cancel()
	t.eq(counts, {"c": 1, "x": 0}, "confirmação explícita uma única vez; nada depois de resolvido")
	t.is_false(d.is_open(), "fechou após confirmar")
	h.dispose()


func test_long_message_fits_or_scrolls(t) -> void:
	var h = Harness.create(Vector2i(960, 540), Tokens.Profile.LARGE)
	var d := UiDialog.new()
	h.host.add_child(d)
	await h.settle()
	d.open("Título", "Mensagem extensa. ".repeat(80), "Confirmar", "Cancelar")
	await h.settle(6)
	var vp := Rect2(Vector2.ZERO, Vector2(960, 540))
	t.is_true(Harness.contains(vp, Harness.rect(d.panel)), "painel cabe na tela (%s)" % Harness.rect(d.panel))
	t.is_true(Harness.contains(vp, Harness.rect(d.confirm_button.button)), "Confirmar acessível")
	t.is_true(Harness.contains(vp, Harness.rect(d.cancel_button.button)), "Cancelar acessível")
	t.is_true(d.message_scroll.size.y <= 540 * UiDialog.MESSAGE_MAX_HEIGHT_RATIO + 1.0, "mensagem limitada e rolável")
	h.dispose()
