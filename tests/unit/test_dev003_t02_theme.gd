extends RefCounted
## DEV-003 T02 — paleta, tema, perfis de texto e contraste dos pares reais.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiField := preload("res://ui/components/ui_field.gd")
const UiTable := preload("res://ui/components/ui_table.gd")
const UiChart := preload("res://ui/components/ui_simple_chart.gd")

## Pares realmente usados: [frente, fundo, mínimo, descrição].
const TEXT_PAIRS := [
	["TEXT", "BACKGROUND", 4.5, "texto principal na tela"],
	["TEXT", "SURFACE", 4.5, "texto em card/diálogo"],
	["TEXT", "SURFACE_ELEVATED", 4.5, "botão secundário, cabeçalho de tabela"],
	["TEXT", "SURFACE_HOVER", 4.5, "botão secundário em hover"],
	["MUTED_TEXT", "BACKGROUND", 4.5, "texto auxiliar na tela"],
	["MUTED_TEXT", "SURFACE", 4.5, "auxiliar em card; texto desabilitado"],
	["MUTED_TEXT", "SURFACE_ELEVATED", 4.5, "auxiliar em superfície elevada"],
	["ON_ACCENT", "ACCENT", 4.5, "botão principal"],
	["ON_ACCENT", "ACCENT_HOVER", 4.5, "botão principal hover"],
	["ON_ACCENT", "ACCENT_PRESSED", 4.5, "botão principal pressionado"],
	["ON_ACCENT", "CRITICAL", 4.5, "botão crítico"],
	["ON_ACCENT", "CRITICAL_HOVER", 4.5, "botão crítico hover"],
	["ON_ACCENT", "CRITICAL_PRESSED", 4.5, "botão crítico pressionado"],
	["POSITIVE_TEXT", "BACKGROUND", 4.5, "badge positivo"],
	["POSITIVE_TEXT", "SURFACE", 4.5, "texto positivo em card"],
	["CRITICAL_TEXT", "BACKGROUND", 4.5, "badge crítico, campo com erro"],
	["CRITICAL_TEXT", "SURFACE", 4.5, "erro em card"],
	["WARNING", "BACKGROUND", 4.5, "badge de atenção"],
	["WARNING", "SURFACE", 4.5, "atenção em card"],
	["FOCUS", "BACKGROUND", 4.5, "ícone informativo"],
]
const NON_TEXT_PAIRS := [
	["FOCUS", "BACKGROUND", 3.0, "anel de foco sobre a tela"],
	["FOCUS", "SURFACE", 3.0, "anel de foco em card/diálogo"],
	["FOCUS", "SURFACE_ELEVATED", 3.0, "anel de foco em superfície elevada"],
	["BORDER", "BACKGROUND", 3.0, "limite de campo/botão/card na tela"],
	["BORDER", "SURFACE", 3.0, "limite de botão/campo dentro de card ou diálogo"],
	["POSITIVE", "BACKGROUND", 3.0, "borda do badge positivo"],
	["CRITICAL", "BACKGROUND", 3.0, "borda do badge crítico; botão crítico na tela"],
	["CRITICAL", "SURFACE", 3.0, "botão crítico em card/diálogo"],
	["WARNING", "BACKGROUND", 3.0, "borda do badge de atenção"],
	["MUTED_TEXT", "BACKGROUND", 3.0, "borda do badge indisponível"],
	["ACCENT", "BACKGROUND", 3.0, "progresso; série do gráfico (área própria); borda do item de navegação selecionado"],
	["CRITICAL_TEXT", "BACKGROUND", 3.0, "borda de campo com erro"],
	["CRITICAL_TEXT", "SURFACE", 3.0, "borda de campo com erro em card"],
]


func _c(name: String) -> Color:
	return (Tokens as Script).get_script_constant_map()[name]


func test_normative_palette_exact(t) -> void:
	var expected := {"BACKGROUND": "111827", "SURFACE": "1f2937", "ACCENT": "2563eb",
		"TEXT": "e2e8f0", "POSITIVE": "16a34a", "CRITICAL": "dc2626"}
	for k: String in expected:
		t.eq(_c(k).to_html(false), expected[k], "cor normativa 027.03 %s" % k)


func test_theme_uses_palette(t) -> void:
	var th := ThemeFactory.get_theme(Tokens.Profile.NORMAL)
	t.eq((th.get_stylebox(&"panel", ThemeFactory.PANEL_CARD) as StyleBoxFlat).bg_color, Tokens.SURFACE, "card = SURFACE")
	t.eq((th.get_stylebox(&"panel", ThemeFactory.PANEL_SCREEN) as StyleBoxFlat).bg_color, Tokens.BACKGROUND, "tela = BACKGROUND")
	t.eq((th.get_stylebox(&"normal", ThemeFactory.BUTTON_PRIMARY) as StyleBoxFlat).bg_color, Tokens.ACCENT, "principal = ACCENT")
	t.eq((th.get_stylebox(&"normal", ThemeFactory.BUTTON_CRITICAL) as StyleBoxFlat).bg_color, Tokens.CRITICAL, "crítico = CRITICAL")
	t.eq(th.get_color(&"font_color", ThemeFactory.BUTTON_PRIMARY), Tokens.ON_ACCENT, "texto branco no principal (não #E2E8F0)")
	t.eq(th.get_color(&"font_color", &"Label"), Tokens.TEXT, "texto = TEXT")
	t.eq(th.get_color(&"font_disabled_color", &"Button"), Tokens.DISABLED_TEXT, "desabilitado legível")
	for state in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		t.is_true(th.has_stylebox(state, ThemeFactory.BUTTON_PRIMARY), "estado %s definido" % state)
	var focus := th.get_stylebox(&"focus", &"Button") as StyleBoxFlat
	t.is_true(focus.border_color == Tokens.FOCUS and focus.border_width_left >= 2 and not focus.draw_center, "anel de foco visível")


func test_font_profiles(t) -> void:
	var expected := {
		Tokens.Profile.SMALL: [27, 22, 18, 14, 25],
		Tokens.Profile.NORMAL: [30, 24, 20, 16, 28],
		Tokens.Profile.LARGE: [36, 29, 24, 19, 34],
	}
	var roles := [Tokens.Role.TITLE, Tokens.Role.SECTION, Tokens.Role.BODY, Tokens.Role.AUX, Tokens.Role.VALUE]
	for p: int in expected:
		var got: Array = []
		for r in roles:
			got.append(Tokens.font_size(r, p))
		t.eq(got, expected[p], "tamanhos do perfil %s" % Tokens.PROFILE_IDS[p])
		var th := ThemeFactory.get_theme(p)
		t.eq(th.default_font_size, expected[p][2], "fonte padrão do Theme (%s)" % Tokens.PROFILE_IDS[p])
		t.eq(th.get_font_size(&"font_size", ThemeFactory.LABEL_TITLE), expected[p][0], "título no Theme")
	for p in [Tokens.Profile.SMALL, Tokens.Profile.NORMAL, Tokens.Profile.LARGE]:
		for r in roles:
			t.is_true(Tokens.font_size(r, p) >= Tokens.MIN_FONT_SIZE, "mínimo técnico 14")
	t.is_true(ThemeFactory.get_theme(Tokens.Profile.LARGE).get_stylebox(&"panel", ThemeFactory.PANEL_CARD).content_margin_left
			> ThemeFactory.get_theme(Tokens.Profile.SMALL).get_stylebox(&"panel", ThemeFactory.PANEL_CARD).content_margin_left,
			"padding acompanha o perfil")


func test_theme_cache_and_invalid_profile(t) -> void:
	t.is_true(ThemeFactory.get_theme(Tokens.Profile.NORMAL) == ThemeFactory.get_theme(Tokens.Profile.NORMAL), "cache por perfil")
	t.is_true(ThemeFactory.get_theme(Tokens.Profile.LARGE) != ThemeFactory.get_theme(Tokens.Profile.SMALL), "perfis distintos")
	t.is_true(ThemeFactory.get_theme(99) == ThemeFactory.get_theme(Tokens.Profile.NORMAL), "perfil inválido => normal")


func test_contrast_formula_and_spec_values(t) -> void:
	t.is_true(absf(Tokens.contrast_ratio(Tokens.TEXT, Tokens.ACCENT) - 4.19) < 0.01, "#E2E8F0/#2563EB ~4,19 (não usado)")
	t.is_true(absf(Tokens.contrast_ratio(Tokens.ON_ACCENT, Tokens.ACCENT) - 5.17) < 0.01, "#FFFFFF/#2563EB ~5,17")
	t.is_true(absf(Tokens.contrast_ratio(Tokens.TEXT, Tokens.SURFACE) - 11.91) < 0.01, "#E2E8F0/#1F2937 ~11,91")
	t.is_true(absf(Tokens.contrast_ratio(Tokens.POSITIVE, Tokens.SURFACE) - 4.45) < 0.01, "#16A34A/#1F2937 ~4,45")
	t.is_true(absf(Tokens.contrast_ratio(Tokens.CRITICAL, Tokens.SURFACE) - 3.04) < 0.01, "#DC2626/#1F2937 ~3,04")
	t.is_true(absf(Tokens.contrast_ratio(Color.WHITE, Color.BLACK) - 21.0) < 0.001, "branco/preto = 21:1")


func test_real_pairs_meet_thresholds(t) -> void:
	for pair in TEXT_PAIRS + NON_TEXT_PAIRS:
		var r := Tokens.contrast_ratio(_c(pair[0]), _c(pair[1]))
		t.is_true(r >= pair[2], "%s sobre %s = %.2f:1 (mín. %.1f) — %s" % [pair[0], pair[1], r, pair[2], pair[3]])


func _fingerprint(th: Theme) -> String:
	var parts: PackedStringArray = []
	for type in th.get_stylebox_type_list():
		for name in th.get_stylebox_list(type):
			var sb := th.get_stylebox(name, type)
			if sb is StyleBoxFlat:
				parts.append("%s/%s:%s:%s:%d:%d" % [type, name, sb.bg_color.to_html(), sb.border_color.to_html(),
					sb.border_width_left, sb.content_margin_left])
	for type in th.get_font_size_type_list():
		for name in th.get_font_size_list(type):
			parts.append("%s/%s=%d" % [type, name, th.get_font_size(name, type)])
	for type in th.get_color_type_list():
		for name in th.get_color_list(type):
			parts.append("%s/%s=%s" % [type, name, th.get_color(name, type).to_html()])
	parts.sort()
	return "|".join(parts)


func test_components_do_not_mutate_shared_theme(t) -> void:
	var before := {}
	for p in [Tokens.Profile.SMALL, Tokens.Profile.NORMAL, Tokens.Profile.LARGE]:
		before[p] = _fingerprint(ThemeFactory.get_theme(p))
	var h = Harness.create(Vector2i(1280, 720))
	var box := VBoxContainer.new()
	h.host.add_child(box)
	for v in [UiButton.Variant.PRIMARY, UiButton.Variant.SECONDARY, UiButton.Variant.CRITICAL]:
		var b := UiButton.new()
		b.text = "Teste"
		b.variant = v
		b.disabled = v == UiButton.Variant.CRITICAL
		b.disabled_reason = "motivo"
		box.add_child(b)
	for s in 5:
		var badge := UiBadge.new()
		badge.status = s
		badge.text = "Estado"
		box.add_child(badge)
	var f := UiField.new()
	f.set_error("erro")
	box.add_child(f)
	var table := UiTable.new()
	table.set_data([{"id": "a", "title": "A", "sortable": true}], [{"a": "1"}])
	table.set_sort_indicator("a", false)
	box.add_child(table)
	var chart := UiChart.new()
	chart.set_series([1, 2, 3])
	box.add_child(chart)
	await h.settle()
	# Mudanças de estado JÁ NA ÁRVORE (caminho real de uso).
	for child in box.get_children():
		if child is UiBadge:
			for s in 5:
				child.status = s
		elif child is UiButton:
			for v in [UiButton.Variant.PRIMARY, UiButton.Variant.SECONDARY, UiButton.Variant.CRITICAL]:
				child.variant = v
			child.disabled = not child.disabled
	f.set_error("outro erro")
	table.set_sort_indicator("a", true)
	chart.set_series([3, -1])
	await h.settle()
	h.set_profile(Tokens.Profile.LARGE)
	await h.settle()
	for child in box.get_children():
		if child is UiBadge:
			child.status = UiBadge.Status.CRITICAL
	f.set_error("")
	for p in [Tokens.Profile.SMALL, Tokens.Profile.NORMAL, Tokens.Profile.LARGE]:
		t.eq(_fingerprint(ThemeFactory.get_theme(p)), before[p], "Theme compartilhado inalterado (%s)" % Tokens.PROFILE_IDS[p])
	h.dispose()


func test_profile_change_is_local_and_inherited(t) -> void:
	var a = Harness.create(Vector2i(800, 600), Tokens.Profile.NORMAL)
	var b = Harness.create(Vector2i(800, 600), Tokens.Profile.NORMAL)
	var la := Label.new()
	la.theme_type_variation = ThemeFactory.LABEL_BODY
	a.host.add_child(la)
	var lb := Label.new()
	lb.theme_type_variation = ThemeFactory.LABEL_BODY
	b.host.add_child(lb)
	await a.settle(2)
	t.eq(la.get_theme_font_size(&"font_size"), 20, "herança: corpo 20 no perfil normal")
	a.set_profile(Tokens.Profile.LARGE)
	await a.settle(2)
	t.eq(la.get_theme_font_size(&"font_size"), 24, "root A no perfil grande => 24")
	t.eq(lb.get_theme_font_size(&"font_size"), 20, "root B não muda (sem vazamento global)")
	t.eq(ThemeFactory.profile_of(la), Tokens.Profile.LARGE, "perfil efetivo consultável")
	a.dispose()
	b.dispose()
