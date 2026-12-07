extends RefCounted
## DEV-003 T04 — cards, badges, progresso e estados de conteúdo: rótulo + texto +
## símbolo, conteúdo longo, progresso válido/limites, ausência, divisor zero,
## NaN/Inf e valores inválidos sem crash.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiProgress := preload("res://ui/components/ui_progress.gd")
const UiState := preload("res://ui/components/ui_content_state.gd")

const LONG := "Texto de teste muito longo que precisa quebrar linha em vez de ser cortado dentro do card, mesmo em larguras estreitas e com o perfil de texto grande aplicado."


func test_badge_never_color_only(t) -> void:
	var expected_icons := {
		UiBadge.Status.NEUTRAL: UiIcon.Kind.DOT, UiBadge.Status.POSITIVE: UiIcon.Kind.CHECK,
		UiBadge.Status.WARNING: UiIcon.Kind.WARNING, UiBadge.Status.CRITICAL: UiIcon.Kind.CROSS,
		UiBadge.Status.UNAVAILABLE: UiIcon.Kind.DASH,
	}
	var kinds := {}
	for s: int in expected_icons:
		var b := UiBadge.new()
		b.status = s
		b.text = "Estado %d" % s
		t.eq(b.icon.kind, expected_icons[s], "símbolo do estado %d" % s)
		t.eq(b.label.text, "Estado %d" % s, "texto do estado %d" % s)
		kinds[b.icon.kind] = true
		b.free()
	t.eq(kinds.size(), 5, "cinco símbolos distintos (não depende só de cor)")


func test_card_texts_and_slots(t) -> void:
	var h = Harness.create(Vector2i(400, 600))
	var c := UiCard.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	c.title = "Título"
	c.body = LONG
	c.value_text = "1.234,56"
	var extra := Label.new()
	extra.text = "slot"
	c.content.add_child(extra)
	h.host.add_child(c)
	await h.settle()
	t.is_true(c.body_label.get_line_count() > 1, "texto longo quebra linha (%d linhas)" % c.body_label.get_line_count())
	t.is_true(Harness.contains(Harness.rect(c), Harness.rect(c.body_label)), "texto contido no card")
	t.is_true(Harness.rect(c).size.x <= 400.5, "card não estoura a largura (%s)" % Harness.rect(c).size.x)
	t.eq(c.value_label.horizontal_alignment, HORIZONTAL_ALIGNMENT_RIGHT, "valor alinhado à direita")
	t.is_true(extra.is_inside_tree() and c.content.get_child_count() == 1, "slot de conteúdo")
	c.value_text = ""
	t.is_false(c.value_label.visible, "valor vazio oculto (nada inventado)")
	h.dispose()


func test_progress_states(t) -> void:
	var p := UiProgress.new()
	p.no_data_text = "sem dados"
	p.invalid_text = "inválido"
	var cases := [
		[0, 100, UiProgress.State.VALID, 0.0],
		[100, 100, UiProgress.State.VALID, 1.0],
		[42, 100, UiProgress.State.VALID, 0.42],
		[0.5, 2.0, UiProgress.State.VALID, 0.25],
		[null, 100, UiProgress.State.NO_DATA, -1.0],
		[10, null, UiProgress.State.NO_DATA, -1.0],
		[10, 0, UiProgress.State.INVALID, -1.0],
		[0, 0, UiProgress.State.INVALID, -1.0],
		[10, -5, UiProgress.State.INVALID, -1.0],
		[-1, 100, UiProgress.State.INVALID, -1.0],
		[101, 100, UiProgress.State.INVALID, -1.0],
		[NAN, 100, UiProgress.State.INVALID, -1.0],
		[10, NAN, UiProgress.State.INVALID, -1.0],
		[INF, 100, UiProgress.State.INVALID, -1.0],
		[10, INF, UiProgress.State.INVALID, -1.0],
		["10", 100, UiProgress.State.INVALID, -1.0],
	]
	for c in cases:
		var st := p.set_values(c[0], c[1])
		t.eq(st, c[2], "estado de (%s, %s)" % [c[0], c[1]])
		t.is_true(absf(p.fraction() - c[3]) < 0.0001, "fração de (%s, %s) = %s" % [c[0], c[1], p.fraction()])
	p.set_values(null, 100)
	t.eq(p.value_label.text, "sem dados", "sem dados não vira zero")
	t.eq(p.bar.value, 0.0, "barra vazia sem dado")
	p.set_values(10, 0)
	t.eq(p.value_label.text, "inválido", "divisor zero explícito")
	p.set_values(42, 100)
	t.is_true(p.value_label.text.begins_with("42 / 100") and p.value_label.text.ends_with("(42%)"), "texto do valor: %s" % p.value_label.text)
	p.free()


func test_content_states(t) -> void:
	var kinds := {UiState.Kind.EMPTY: UiIcon.Kind.SLOT, UiState.Kind.UNAVAILABLE: UiIcon.Kind.DASH,
		UiState.Kind.ERROR: UiIcon.Kind.WARNING, UiState.Kind.INFO: UiIcon.Kind.INFO}
	for k: int in kinds:
		var s := UiState.new()
		s.kind = k
		s.title = "T"
		s.message = "M"
		t.eq(s.icon.kind, kinds[k], "ícone do estado %d" % k)
		t.is_false(s.action_button.visible, "sem ação se não fornecida (%d)" % k)
		s.free()
	var s := UiState.new()
	s.kind = UiState.Kind.ERROR
	s.action_text = "Tentar"
	var fired := [0]
	s.action_requested.connect(func() -> void: fired[0] += 1)
	t.is_true(s.action_button.visible, "ação aparece quando fornecida")
	s.action_button.button.pressed.emit()
	t.eq(fired[0], 1, "ação emitida uma vez")
	s.free()
