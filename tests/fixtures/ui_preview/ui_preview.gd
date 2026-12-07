extends Control
## FIXTURE DE TESTE — "Fórmula 1000 — DEV-003 / Vitrine técnica — sem gameplay".
## Cena isolada para validação visual dos componentes reais UI01–UI11.
## Não é referenciada pelo runtime nem pela cena principal; fica fora dos APKs
## (exclude_filter dos presets: tests/*). Todo conteúdo é de demonstração.
##
## Execução desktop (ver docs/SISTEMA-VISUAL.md):
##   godot --path . --resolution 1600x720 res://tests/fixtures/ui_preview/ui_preview.tscn
##   argumentos opcionais após "--":
##     --profile=small|normal|large   --lang=pt|en   --insets=E,T,D,B (unidades lógicas)
##     --dialog   --scroll=table|chart   --focus=primary   --capture=/caminho.png   --frames=N
##     --base=LxA  (viewport lógico de referência só desta execução; ex.: 960x540)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const Shell := preload("res://ui/layout/ui_responsive_shell.gd")
const NavRail := preload("res://ui/layout/ui_nav_rail.gd")
const CardGrid := preload("res://ui/layout/ui_card_grid.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiProgress := preload("res://ui/components/ui_progress.gd")
const UiField := preload("res://ui/components/ui_field.gd")
const UiTable := preload("res://ui/components/ui_table.gd")
const UiDialog := preload("res://ui/components/ui_confirm_dialog.gd")
const UiChart := preload("res://ui/components/ui_simple_chart.gd")
const UiState := preload("res://ui/components/ui_content_state.gd")
const Data := preload("res://tests/fixtures/ui_preview/ui_preview_data.gd")

const TITLE_PT := "Fórmula 1000 — DEV-003 / Vitrine técnica — sem gameplay"

var shell: Shell
var dialog: UiDialog
var table: UiTable
var charts_section: Control
var env_label: Label
var primary_button: UiButton
var profile := Tokens.Profile.NORMAL
var lang := "pt"
var insets := SafeArea.zero()
var _args := {}
var _table_rows: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_args = _parse_args(OS.get_cmdline_user_args())
	lang = _args.get("lang", "pt") if _args.get("lang", "pt") in ["pt", "en"] else "pt"
	profile = {"small": Tokens.Profile.SMALL, "large": Tokens.Profile.LARGE}.get(_args.get("profile", ""), Tokens.Profile.NORMAL)
	if OS.has_feature("android"):
		insets = SafeArea.from_display()  # margens reais do aparelho (fallback documentado)
	if _args.has("insets"):
		var p: PackedStringArray = str(_args["insets"]).split(",")
		if p.size() == 4:
			insets = SafeArea.from_logical(p[0].to_float(), p[1].to_float(), p[2].to_float(), p[3].to_float())
	if _args.has("base"):
		# Somente vitrine: muda o viewport lógico de referência desta janela para
		# simular áreas lógicas (ex.: estresse 960x540). Não altera o projeto.
		var wh: PackedStringArray = str(_args["base"]).split("x")
		if wh.size() == 2:
			get_window().content_scale_size = Vector2i(wh[0].to_int(), wh[1].to_int())
	ThemeFactory.apply_profile(self, profile)
	_build()
	if _args.has("capture"):
		_capture.call_deferred(str(_args["capture"]), int(_args.get("frames", "8")))


func _parse_args(args: PackedStringArray) -> Dictionary:
	var out := {}
	for a in args:
		var kv := a.trim_prefix("--").split("=", true, 1)
		out[kv[0]] = kv[1] if kv.size() > 1 else "true"
	return out


func t(key: String) -> Variant:
	return Data.TEXT[lang][key]


func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	shell = Shell.new()
	add_child(shell)
	shell.set_insets(insets)
	shell.mode_changed.connect(func(_c: bool) -> void: _update_env())
	shell.resized.connect(_update_env)
	_build_header()
	_build_nav()
	_build_content()
	_build_footer()
	dialog = UiDialog.new()
	add_child(dialog)
	dialog.set_insets(insets)  # DEV-003-C03: diálogo respeita as margens seguras
	_update_env.call_deferred()
	if _args.has("dialog"):
		_open_dialog.call_deferred()
	if _args.get("focus", "") == "primary":
		primary_button.button.grab_focus.call_deferred()


func _section(title: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", Tokens.SPACE_M)
	var l := Label.new()
	l.theme_type_variation = ThemeFactory.LABEL_SECTION
	l.text = title
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	shell.content.add_child(box)
	return box


func _build_header() -> void:
	var title := Label.new()
	title.name = "PreviewTitle"
	title.theme_type_variation = ThemeFactory.LABEL_TITLE
	title.text = t("title")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shell.header.add_child(title)
	# Aviso, ambiente e controles da vitrine ficam no início do conteúdo rolável
	# (o cabeçalho fixo fica só com o título, preservando área útil).
	var notice := UiBadge.new()
	notice.status = UiBadge.Status.WARNING
	notice.text = t("notice")
	shell.content.add_child(notice)
	env_label = Label.new()
	env_label.theme_type_variation = ThemeFactory.LABEL_AUX
	env_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shell.content.add_child(env_label)
	var controls := HFlowContainer.new()
	controls.add_theme_constant_override(&"h_separation", Tokens.SPACE_S)
	controls.add_theme_constant_override(&"v_separation", Tokens.SPACE_S)
	shell.content.add_child(controls)
	var names: Array = t("profiles")
	for i in 3:
		var b := UiButton.new()
		b.primary_target = false
		b.text = "%s %s" % [t("profile"), names[i]]
		b.variant = UiButton.Variant.PRIMARY if i == profile else UiButton.Variant.SECONDARY
		b.activated.connect(_set_profile.bind(i))
		controls.add_child(b)
	var lang_b := UiButton.new()
	lang_b.primary_target = false
	lang_b.text = t("lang")
	lang_b.activated.connect(func() -> void:
		lang = "en" if lang == "pt" else "pt"
		_build())
	controls.add_child(lang_b)
	var insets_b := UiButton.new()
	insets_b.primary_target = false
	insets_b.text = t("insets")
	insets_b.activated.connect(func() -> void:
		var real := SafeArea.from_display()
		insets = SafeArea.from_logical(48, 16, 24, 16) if insets == real else real
		shell.set_insets(insets)
		dialog.set_insets(insets)
		_update_env())
	controls.add_child(insets_b)
	var dialog_b := UiButton.new()
	dialog_b.primary_target = false
	dialog_b.text = t("open_dialog")
	dialog_b.activated.connect(_open_dialog)
	controls.add_child(dialog_b)


func _build_nav() -> void:
	var rail := NavRail.new()
	var items: Array = []
	var kinds := [UiIcon.Kind.SLOT, UiIcon.Kind.INFO, UiIcon.Kind.DOT, UiIcon.Kind.DASH]
	var nav: Array = t("nav")
	for i in nav.size():
		items.append({"id": nav[i][0], "label": nav[i][1], "short_label": nav[i][2], "icon": kinds[i]})
	rail.set_items(items)
	rail.items()[0].button_pressed = true
	shell.navigation.add_child(rail)


func _build_content() -> void:
	# Botões
	var s := _section(t("sec_buttons"))
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", Tokens.SPACE_M)
	row.add_theme_constant_override(&"v_separation", Tokens.SPACE_M)
	s.add_child(row)
	primary_button = _btn(row, t("primary"), UiButton.Variant.PRIMARY)
	_btn(row, t("secondary"), UiButton.Variant.SECONDARY)
	_btn(row, t("critical"), UiButton.Variant.CRITICAL)
	var dis := _btn(row, t("disabled"), UiButton.Variant.PRIMARY)
	dis.disabled = true
	dis.disabled_reason = t("disabled_reason")
	dis.custom_minimum_size = Vector2(320, 0)
	var states := HFlowContainer.new()
	states.add_theme_constant_override(&"h_separation", Tokens.SPACE_M)
	states.add_theme_constant_override(&"v_separation", Tokens.SPACE_M)
	s.add_child(states)
	# Simulação visual de estados (somente vitrine): usa os StyleBox COMPARTILHADOS
	# do Theme como override local, sem alterar o Theme.
	for spec in [[t("hover"), &"hover"], [t("pressed"), &"pressed"]]:
		for v in [UiButton.Variant.PRIMARY, UiButton.Variant.SECONDARY, UiButton.Variant.CRITICAL]:
			var b := _btn(states, spec[0], v)
			_simulate_state.call_deferred(b.button, spec[1])
	var focus_demo := _btn(states, t("focused"), UiButton.Variant.SECONDARY)
	_simulate_state.call_deferred(focus_demo.button, &"focus")
	# Badges
	s = _section(t("sec_badges"))
	var badges := HFlowContainer.new()
	badges.add_theme_constant_override(&"h_separation", Tokens.SPACE_M)
	badges.add_theme_constant_override(&"v_separation", Tokens.SPACE_M)
	s.add_child(badges)
	var names: Array = t("badges")
	for i in 5:
		var b := UiBadge.new()
		b.status = i
		b.text = names[i]
		badges.add_child(b)
	# Cards + progresso
	s = _section(t("sec_cards"))
	var grid := CardGrid.new()
	s.add_child(grid)
	var progress_values := [[42, 100], [null, 100], [10, 0]]
	for i in 3:
		var spec: Array = t("card%d" % (i + 1))
		var card := UiCard.new()
		card.title = spec[0]
		card.body = spec[1]
		card.value_text = spec[2]
		var p := UiProgress.new()
		p.title = t("progress")
		p.no_data_text = t("no_data")
		p.invalid_text = t("invalid")
		p.unit = t("unit")
		p.set_values(progress_values[i][0], progress_values[i][1])
		card.content.add_child(p)
		grid.add_child(card)
	# Formulário
	s = _section(t("sec_form"))
	var form_grid := CardGrid.new()
	s.add_child(form_grid)
	var f1: Array = t("field1")
	var f := UiField.new()
	f.label_text = f1[0]
	f.help_text = f1[1]
	f.placeholder = f1[2]
	form_grid.add_child(f)
	var f2: Array = t("field2")
	f = UiField.new()
	f.label_text = f2[0]
	f.set_text("abc-123")
	f.set_error(f2[3])
	form_grid.add_child(f)
	var f3: Array = t("field3")
	f = UiField.new()
	f.label_text = f3[0]
	f.help_text = f3[1]
	f.set_text("—")
	f.disabled = true
	form_grid.add_child(f)
	# Tabela
	s = _section(t("sec_table"))
	table = UiTable.new()
	table.name = "PreviewTable"
	var cols: Array = t("cols")
	var columns := [
		{"id": "code", "title": cols[0], "sortable": true, "min_width": 110},
		{"id": "desc", "title": cols[1], "min_width": 420},
		{"id": "a", "title": cols[2], "align": "end", "sortable": true, "min_width": 130},
		{"id": "b", "title": cols[3], "align": "end", "min_width": 130},
		{"id": "obs", "title": cols[4], "min_width": 180},
	]
	_table_rows = Data.table_rows(lang)
	table.set_data(columns, _table_rows, t("empty_table"), t("empty_table_msg"))
	table.sort_requested.connect(func(col: String, asc: bool) -> void:
		# O CHAMADOR (vitrine) ordena seus próprios dados de demonstração.
		_table_rows.sort_custom(func(x, y) -> bool:
			var xv = x[col].to_float() if col == "a" else x[col]
			var yv = y[col].to_float() if col == "a" else y[col]
			return xv < yv if asc else xv > yv)
		table.set_data(columns, _table_rows, t("empty_table"), t("empty_table_msg"))
		table.set_sort_indicator(col, asc))
	table.set_sort_indicator("code", true)
	s.add_child(table)
	var empty_table := UiTable.new()
	empty_table.set_data(columns.slice(0, 3), [], t("empty_table"), t("empty_table_msg"))
	s.add_child(empty_table)
	# Gráficos
	s = _section(t("sec_chart"))
	charts_section = s
	var charts := CardGrid.new()
	s.add_child(charts)
	var line := UiChart.new()
	line.title = t("chart_line")
	line.unit = t("unit")
	line.legend = t("legend")
	line.set_series(Data.LINE_VALUES, ["1", "2", "3", "4", "5", "6", "7", "8"], UiChart.Style.LINE)
	charts.add_child(_wrap_card(line))
	var bars := UiChart.new()
	bars.title = t("chart_bars")
	bars.unit = t("unit")
	bars.legend = t("legend")
	bars.set_series(Data.BAR_VALUES, ["A", "B", "C", "D", "E", "F"], UiChart.Style.BARS)
	charts.add_child(_wrap_card(bars))
	var bad := UiChart.new()
	bad.title = t("chart_invalid")
	bad.set_series([1.0, NAN, 3.0], [], UiChart.Style.LINE, t("chart_empty"), t("invalid"))
	charts.add_child(_wrap_card(bad))
	# Estados de conteúdo
	s = _section(t("sec_states"))
	var st_grid := CardGrid.new()
	s.add_child(st_grid)
	var st: Array = t("states")
	for i in 4:
		var c := UiState.new()
		c.kind = i
		c.title = st[i][0]
		c.message = st[i][1]
		if i == UiState.Kind.ERROR:
			c.action_text = t("retry")
		st_grid.add_child(c)


func _build_footer() -> void:
	_btn(shell.footer, t("footer_secondary"), UiButton.Variant.SECONDARY)
	_btn(shell.footer, t("footer_primary"), UiButton.Variant.PRIMARY)


func _btn(parent: Control, text: String, v: int) -> UiButton:
	var b := UiButton.new()
	b.text = text
	b.variant = v
	parent.add_child(b)
	return b


func _wrap_card(c: Control) -> UiCard:
	var card := UiCard.new()
	card.content.add_child(c)
	return card


## Apenas vitrine: mostra estados hover/pressed/focus de forma estática usando os
## StyleBox COMPARTILHADOS do Theme como override local (o Theme não é alterado).
## "focus" combina o estilo normal com o anel de foco numa cópia local.
func _simulate_state(button: Button, state: StringName) -> void:
	if not is_instance_valid(button):
		return
	if state == &"focus":
		var b := (button.get_theme_stylebox(&"normal") as StyleBoxFlat).duplicate()
		var ring := button.get_theme_stylebox(&"focus") as StyleBoxFlat
		b.border_color = ring.border_color
		b.set_border_width_all(ring.border_width_left)
		button.add_theme_stylebox_override(&"normal", b)
	else:
		button.add_theme_stylebox_override(&"normal", button.get_theme_stylebox(state))
		button.add_theme_color_override(&"font_color", button.get_theme_color(&"font_" + str(state) + "_color"))


func _set_profile(p: int) -> void:
	profile = p
	ThemeFactory.apply_profile(self, profile)
	_build()


func _open_dialog() -> void:
	var d: Array = t("dialog")
	dialog.open(d[0], d[1], d[2], d[3], true)


func _update_env() -> void:
	if env_label == null or not is_instance_valid(env_label):
		return
	var vp := get_viewport().get_visible_rect().size
	var win := DisplayServer.window_get_size()
	env_label.text = "Viewport lógico %dx%d · janela %dx%d px · perfil %s · modo %s · idioma %s · margens seguras E%d/T%d/D%d/B%d%s · Godot %s · %s (%s, %s)" % [
		vp.x, vp.y, win.x, win.y, Tokens.PROFILE_IDS[profile], "compacto" if shell.is_compact() else "largo",
		"pt-BR" if lang == "pt" else "en", insets["left"], insets["top"], insets["right"], insets["bottom"],
		" (fallback)" if insets.get("fallback", false) else "",
		Engine.get_version_info().string, RenderingServer.get_current_rendering_method(),
		RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()]


func _capture(path: String, frames: int) -> void:
	for i in maxi(frames, 2):
		await get_tree().process_frame
	var target: Control = {"table": table.get_parent(), "chart": charts_section}.get(_args.get("scroll", ""), null)
	if target != null:
		# Alinha o início da seção ao topo da área de conteúdo.
		shell.content_scroll.scroll_vertical = int(target.position.y)
		for i in 4:
			await get_tree().process_frame
	_update_env()
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("[preview] captura ", path, " ", img.get_size(), " err=", err, " | ", env_label.text)
	get_tree().quit(0 if err == OK else 1)
