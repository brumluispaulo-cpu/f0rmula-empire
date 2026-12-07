extends SceneTree

const Geometry := preload("res://tests/experiments/circuit_designer/circuit_geometry.gd")
const Fixtures := preload("res://tests/experiments/circuit_designer/circuit_fixtures.gd")
const CircuitMap := preload("res://tests/experiments/circuit_designer/circuit_map.gd")
const Result := preload("res://core/contracts/result.gd")

const ROOT := "res://tests/experiments/circuit_designer/"
const BACKGROUND := Color("#0b1119")
const PANEL := Color("#141e29")
const BORDER := Color("#283747")
const TEXT := Color("#edf4fc")
const MUTED := Color("#9dafc3")
const ACCENT := Color("#62e5bd")

var _track: Geometry
var _profile := 0
var _map: CircuitMap
var _tabs: Array[Button] = []
var _title: Label
var _kind: Label
var _distance: Label
var _markers: Label
var _status: Label
var _sector_values: Array[Label] = []
var _phase: HSlider
var _zoom: HSlider
var _editor: Window
var _code: TextEdit
var _message: Label
var _seed: LineEdit
var _file: FileDialog


func _initialize() -> void:
	call_deferred("_start")


func _start() -> void:
	root.title = "Fórmula 1000 • Laboratório de circuitos"
	root.min_size = Vector2i(960, 660)
	var background := ColorRect.new()
	background.color = BACKGROUND
	root.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	background.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	margin.theme = _theme()
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	margin.add_child(layout)
	_make_toolbar(layout)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	layout.add_child(body)
	_map = CircuitMap.new()
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_map)
	_make_inspector(body)
	_make_editor()
	_make_file_dialog()
	_select_profile(0)
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "--capture":
		await _capture(args[1])


func _make_toolbar(parent: VBoxContainer) -> void:
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	top.add_theme_constant_override("separation", 8)
	parent.add_child(top)
	var title := _label("Laboratório de circuitos", 26, TEXT, top)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button("Editar geometria", top, _open_editor)
	_button("Importar JSON", top, _file_action.bind(false))
	_button("Exportar JSON", top, _file_action.bind(true))
	var profiles := HBoxContainer.new()
	profiles.add_theme_constant_override("separation", 8)
	parent.add_child(profiles)
	for i in range(Fixtures.IDS.size()):
		var tab := _button(Fixtures.PROFILES[i], profiles, _select_profile.bind(i))
		tab.toggle_mode = true
		_tabs.append(tab)
	_status = _label("", 14, MUTED, profiles)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _make_inspector(parent: HBoxContainer) -> void:
	var plate := PanelContainer.new()
	plate.custom_minimum_size.x = 298
	parent.add_child(plate)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	plate.add_child(column)
	_kind = _label("", 14, ACCENT, column)
	_title = _label("", 23, TEXT, column)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_distance = _label("", 42, TEXT, column)
	_label("Extensão de uma volta", 13, MUTED, column)
	column.add_child(HSeparator.new())
	_label("Limites dos setores", 17, TEXT, column)
	for i in range(Geometry.SECTOR_COUNT):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		column.add_child(row)
		_label("●", 16, CircuitMap.SECTOR_COLORS[i], row)
		var sector := _label("Setor %d" % (i + 1), 14, TEXT, row)
		sector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_sector_values.append(_label("", 14, MUTED, row))
	column.add_child(HSeparator.new())
	_label("···  Trajeto dos boxes", 14, CircuitMap.PIT_COLOR, column)
	_label("▸  Sentido da corrida", 14, MUTED, column)
	column.add_child(HSeparator.new())
	_markers = _label("", 16, TEXT, column)
	_phase = HSlider.new()
	_phase.max_value = 1000
	_phase.value = 13
	_phase.tooltip_text = "Desloca os 32 carros pela volta de demonstração"
	_phase.value_changed.connect(func(_value: float) -> void: _update_cars())
	column.add_child(_phase)
	var controls := CheckButton.new()
	controls.text = "Pontos de controle"
	controls.toggled.connect(_map.show_controls)
	column.add_child(controls)
	var zoom_row := HBoxContainer.new()
	zoom_row.add_theme_constant_override("separation", 10)
	column.add_child(zoom_row)
	_label("Zoom", 14, TEXT, zoom_row)
	_zoom = HSlider.new()
	_zoom.min_value = 0.6
	_zoom.max_value = 2.5
	_zoom.step = 0.05
	_zoom.value = 1
	_zoom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zoom.value_changed.connect(_map.set_zoom)
	zoom_row.add_child(_zoom)
	_button("Enquadrar", zoom_row, func() -> void: _zoom.value = 1.0)


func _select_profile(index: int) -> bool:
	var loaded := Geometry.load_json(ROOT + "circuits/" + Fixtures.IDS[index] + ".json")
	if not loaded.is_ok:
		_status.text = loaded.context["reason"]
		return false
	if not _accept(Geometry.build(loaded.value), Fixtures.PROFILES[index]):
		return false
	_profile = index
	for i in range(_tabs.size()):
		_tabs[i].set_pressed_no_signal(i == index)
	_status.text = "Traçado experimental"
	return true


func _accept(result: Result, profile_name: String) -> bool:
	if not result.is_ok:
		_status.text = result.context["reason"]
		_status.add_theme_color_override("font_color", Color("#ff9c9c"))
		return false
	_track = result.value
	_title.text = _track.document()["name"]
	_kind.text = profile_name
	_distance.text = ("%.3f km" % (_track.length_mm() / 1_000_000.0)).replace(".", ",")
	var ends := _track.sector_ends_mm()
	for i in range(ends.size()):
		_sector_values[i].text = "%d mm" % ends[i]
	_zoom.value = 1
	_map.update_track(_track)
	_update_cars()
	_status.add_theme_color_override("font_color", MUTED)
	_status.text = "Geometria validada"
	return true


func _update_cars() -> void:
	if _track == null:
		return
	var distances := PackedInt64Array()
	for car in range(CircuitMap.CAR_COUNT):
		distances.append(roundi(_track.length_mm() * (car / float(CircuitMap.CAR_COUNT) + _phase.value / 1000.0)))
	_map.set_distances(distances)
	_markers.text = ("%d carros · %.1f%% da volta" % [distances.size(), _phase.value / 10.0]).replace(".", ",")


func _make_editor() -> void:
	_editor = Window.new()
	_editor.title = "Editar geometria experimental"
	_editor.min_size = Vector2i(650, 475)
	_editor.size = Vector2i(780, 640)
	_editor.visible = false
	_editor.exclusive = true
	_editor.transient = true
	_editor.close_requested.connect(_editor.hide)
	root.add_child(_editor)
	var panel := PanelContainer.new()
	panel.theme = _theme()
	_editor.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	var guidance := _label("Edite as coordenadas X/Y em metros. Repita o primeiro ponto para fechar o percurso.", 14, TEXT, column)
	guidance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_code = TextEdit.new()
	_code.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_code)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	column.add_child(actions)
	_button("Validar e aplicar", actions, _apply_edit.bind(false))
	_button("Recalcular 5 setores", actions, _apply_edit.bind(true))
	_seed = LineEdit.new()
	_seed.placeholder_text = "Semente"
	_seed.text = str(Fixtures.DEFAULT_SEED)
	_seed.custom_minimum_size.x = 104
	actions.add_child(_seed)
	_button("Gerar do perfil", actions, _generate)
	_message = _label("", 14, MUTED, column)


func _open_editor() -> void:
	if _track == null:
		return
	_code.text = _track.json_text()
	_message.text = "Os limites acumulados dos setores usam milímetros."
	_editor.popup_centered()


func _apply_edit(equal_sectors: bool) -> void:
	var parsed := Geometry.parse(_code.text)
	var result := Geometry.build(parsed.value, 32, equal_sectors) if parsed.is_ok else parsed
	if _accept(result, "Circuito editado"):
		_code.text = _track.json_text()
		_message.text = "Geometria validada e aplicada."
	else:
		_message.text = result.context["reason"]


func _generate() -> void:
	var value := _seed.text.strip_edges()
	if not value.is_valid_int():
		_message.text = "Use uma semente inteira."
		return
	var generated := Fixtures.make(_profile, int(value))
	if _accept(generated, Fixtures.PROFILES[_profile]):
		_code.text = _track.json_text()
		_message.text = "Geometria gerada com a semente " + value
	else:
		_message.text = generated.context["reason"]


func _make_file_dialog() -> void:
	_file = FileDialog.new()
	_file.access = FileDialog.ACCESS_FILESYSTEM
	_file.filters = PackedStringArray(["*.json ; Geometria JSON"])
	_file.file_selected.connect(_select_file)
	root.add_child(_file)


func _file_action(save: bool) -> void:
	if save and _track == null:
		return
	_file.file_mode = FileDialog.FILE_MODE_SAVE_FILE if save else FileDialog.FILE_MODE_OPEN_FILE
	_file.current_file = "circuito-lab002.json" if save else ""
	_file.popup_centered(Vector2i(720, 490))


func _select_file(path: String) -> void:
	if _file.file_mode == FileDialog.FILE_MODE_SAVE_FILE:
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null or not file.store_string(_track.json_text()):
			_status.text = "Falha ao exportar o JSON"
			return
		file.close()
		_status.text = "JSON exportado"
	else:
		var parsed := Geometry.load_json(path)
		if _accept(Geometry.build(parsed.value) if parsed.is_ok else parsed, "Circuito importado"):
			for tab in _tabs:
				tab.set_pressed_no_signal(false)


func _capture(output: String) -> void:
	if DisplayServer.get_name() == "headless":
		printerr("As capturas exigem um display gráfico")
		quit(1)
		return
	for i in range(Fixtures.IDS.size()):
		if not _select_profile(i):
			printerr(_status.text)
			quit(1)
			return
		await process_frame
		await RenderingServer.frame_post_draw
		var path: String = output.path_join(Fixtures.IDS[i] + ".png")
		var pixels := root.get_texture().get_image()
		if pixels == null or pixels.save_png(path) != OK:
			printerr("Falha ao capturar ", path)
			quit(1)
			return
		print("Captura ", path, " ", pixels.get_size())
	quit(0)


func _label(text: String, font_size: int, color: Color, into: Container) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	into.add_child(label)
	return label


func _button(text: String, into: Container, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	into.add_child(button)
	return button


func _theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 14
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_pressed_color", "Button", ACCENT)
	theme.set_stylebox("normal", "Button", _style(PANEL, BORDER, 10, 8))
	theme.set_stylebox("hover", "Button", _style(Color("#213141"), MUTED, 10, 8))
	theme.set_stylebox("pressed", "Button", _style(Color("#18332f"), ACCENT, 10, 8))
	theme.set_stylebox("panel", "PanelContainer", _style(PANEL, BORDER, 18, 16))
	return theme


func _style(fill: Color, border: Color, horizontal: int, vertical: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = horizontal
	style.content_margin_right = horizontal
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	return style
