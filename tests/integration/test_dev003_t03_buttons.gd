extends RefCounted
## DEV-003 T03 — botões: variantes, estados, foco, sinal uma vez por ativação,
## desabilitado sem emissão e com motivo legível; entrada REAL (eventos de mouse e
## teclado injetados na SubViewport), além do sinal. Toque físico: DEV-010.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const UiButton := preload("res://ui/components/ui_button.gd")


func _make(h, text: String, v: int) -> UiButton:
	var b := UiButton.new()
	b.text = text
	b.variant = v
	h.host.add_child(b)
	b.position = Vector2(100, 100)
	return b


func test_variants_map_to_theme(t) -> void:
	var b := UiButton.new()
	b.variant = UiButton.Variant.PRIMARY
	t.eq(b.button.theme_type_variation, ThemeFactory.BUTTON_PRIMARY, "principal")
	b.variant = UiButton.Variant.SECONDARY
	t.eq(b.button.theme_type_variation, ThemeFactory.BUTTON_SECONDARY, "secundário")
	b.variant = UiButton.Variant.CRITICAL
	t.eq(b.button.theme_type_variation, ThemeFactory.BUTTON_CRITICAL, "crítico")
	b.free()


func test_real_mouse_click_emits_once(t) -> void:
	var h = Harness.create(Vector2i(800, 400))
	var b := _make(h, "Ação", UiButton.Variant.PRIMARY)
	var count := [0]
	b.activated.connect(func() -> void: count[0] += 1)
	await h.settle()
	h.click(b.button)
	await h.settle(2)
	t.eq(count[0], 1, "um clique real => uma emissão")
	h.click(b.button)
	await h.settle(2)
	t.eq(count[0], 2, "segundo clique em outro frame => segunda emissão")
	h.dispose()


func test_same_frame_double_activation_guard(t) -> void:
	var h = Harness.create(Vector2i(800, 400))
	var b := _make(h, "Ação", UiButton.Variant.PRIMARY)
	var count := [0]
	b.activated.connect(func() -> void: count[0] += 1)
	await h.settle()
	b.button.pressed.emit()
	b.button.pressed.emit()  # duplo disparo no mesmo frame (ex.: toque emulado + clique)
	t.eq(count[0], 1, "duplo disparo no mesmo frame => uma emissão")
	h.dispose()


func test_keyboard_activation_with_focus(t) -> void:
	var h = Harness.create(Vector2i(800, 400))
	var b := _make(h, "Ação", UiButton.Variant.SECONDARY)
	var count := [0]
	b.activated.connect(func() -> void: count[0] += 1)
	await h.settle()
	b.button.grab_focus()
	await h.settle(1)
	t.is_true(b.button.has_focus(), "botão recebe foco")
	t.is_true(b.button.get_theme_stylebox(&"focus") is StyleBoxFlat, "estilo de foco visível definido")
	h.key_action(&"ui_accept")
	await h.settle(2)
	t.eq(count[0], 1, "Enter/Espaço (ui_accept) com foco => uma emissão")
	h.dispose()


func test_disabled_never_emits_and_shows_reason(t) -> void:
	var h = Harness.create(Vector2i(800, 400))
	var b := _make(h, "Ação", UiButton.Variant.PRIMARY)
	b.disabled = true
	b.disabled_reason = "Indisponível: dado ausente nesta demonstração."
	var count := [0]
	b.activated.connect(func() -> void: count[0] += 1)
	await h.settle()
	h.click(b.button)
	await h.settle(2)
	h.key_action(&"ui_accept")
	await h.settle(2)
	b.button.pressed.emit()
	t.eq(count[0], 0, "desabilitado não emite (clique, teclado ou sinal)")
	t.is_true(b.button.disabled, "estado visual desabilitado (estilo disabled do Theme)")
	t.eq(b.button.get_theme_color(&"font_disabled_color"), Tokens.DISABLED_TEXT, "texto desabilitado legível")
	t.eq(b.button.focus_mode, Control.FOCUS_NONE, "desabilitado fora da ordem de foco")
	t.is_false(b.button.has_focus(), "desabilitado sem foco")
	t.is_true(b.is_reason_visible(), "motivo visível sem hover")
	t.eq(b.reason_text(), "Indisponível: dado ausente nesta demonstração.", "motivo legível")
	t.eq(b.button.accessibility_description, b.disabled_reason, "motivo também como descrição acessível")
	b.disabled = false
	t.is_false(b.is_reason_visible(), "motivo some ao reabilitar")
	h.dispose()


func test_touch_target_and_text_not_collapsed(t) -> void:
	var h = Harness.create(Vector2i(1280, 720))
	var flow := HFlowContainer.new()
	flow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.host.add_child(flow)
	var b := UiButton.new()
	b.text = "Ação secundária"
	flow.add_child(b)
	var small := UiButton.new()
	small.text = "OK"
	small.primary_target = false
	flow.add_child(small)
	await h.settle()
	var r: Rect2 = Harness.rect(b.button)
	t.is_true(r.size.y >= Tokens.TOUCH_TARGET_PRIMARY and r.size.x >= Tokens.TOUCH_TARGET_PRIMARY, "alvo principal >= 64x64 (%s)" % r.size)
	t.is_true(r.size.y < Tokens.TOUCH_TARGET_PRIMARY * 1.5, "texto não colapsou em várias linhas (altura %s)" % r.size.y)
	var rs: Rect2 = Harness.rect(small.button)
	t.is_true(rs.size.y >= Tokens.TOUCH_TARGET_SECONDARY and rs.size.x >= Tokens.TOUCH_TARGET_SECONDARY, "alvo secundário >= 48")
	t.is_false(Harness.overlaps(r, rs), "alvos não se sobrepõem")
	h.dispose()
