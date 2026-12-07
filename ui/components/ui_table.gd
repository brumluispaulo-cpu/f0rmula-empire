extends PanelContainer
## UI07 — Tabela reutilizável com cabeçalhos e linhas fornecidos pelo chamador.
## Rolagem horizontal e vertical CONTIDA na própria tabela. Ordenação é apenas
## intenção: clicar em coluna ordenável emite `sort_requested`; o chamador decide
## e informa o indicador com `set_sort_indicator`. A tabela nunca ordena, calcula
## nem altera os dados recebidos (guarda cópia). Vazio é explícito (UI10).
##
## columns: Array de {"id": String, "title": String, "align": "begin"|"end",
##                    "sortable": bool, "min_width": int}
## rows:    Array de Dictionary {id_da_coluna: texto já formatado}

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const UiContentState := preload("res://ui/components/ui_content_state.gd")

signal sort_requested(column_id: String, ascending: bool)

const DEFAULT_MIN_WIDTH := 140
## Altura mínima da área rolável com linhas; vazia, só o cabeçalho.
const MIN_BODY_HEIGHT := 240

var scroll: ScrollContainer
var grid: GridContainer
var empty_state: UiContentState

var _columns: Array = []
var _rows: Array = []
var _sort_column: String = ""
var _sort_ascending: bool = true
var _header_icons: Dictionary = {}


func _init() -> void:
	theme_type_variation = ThemeFactory.PANEL_TABLE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	add_child(column)
	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, MIN_BODY_HEIGHT)
	column.add_child(scroll)
	grid = GridContainer.new()
	grid.name = "Grid"
	grid.add_theme_constant_override(&"h_separation", 0)
	grid.add_theme_constant_override(&"v_separation", 0)
	scroll.add_child(grid)
	empty_state = UiContentState.new()
	empty_state.kind = UiContentState.Kind.EMPTY
	empty_state.visible = false
	column.add_child(empty_state)


## Define colunas e linhas (copiados). Texto/título de vazio vem do chamador.
func set_data(columns: Array, rows: Array, empty_title: String = "", empty_message: String = "") -> void:
	_columns = columns.duplicate(true)
	_rows = rows.duplicate(true)
	empty_state.title = empty_title
	empty_state.message = empty_message
	_rebuild()


func row_count() -> int:
	return _rows.size()


## Cópia das linhas recebidas (a tabela não as altera).
func rows() -> Array:
	return _rows.duplicate(true)


func set_sort_indicator(column_id: String, ascending: bool) -> void:
	_sort_column = column_id
	_sort_ascending = ascending
	_update_sort_icons()


func _rebuild() -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	_header_icons.clear()
	grid.columns = maxi(_columns.size(), 1)
	var empty := _rows.is_empty()
	empty_state.visible = empty
	scroll.custom_minimum_size.y = Tokens.TOUCH_TARGET_SECONDARY if empty else MIN_BODY_HEIGHT
	scroll.visible = not _columns.is_empty()
	for c: Dictionary in _columns:
		grid.add_child(_header_cell(c))
	for r: Dictionary in _rows:
		for c: Dictionary in _columns:
			grid.add_child(_cell(str(r.get(c.get("id", ""), "")), c))
	_update_sort_icons()


func _header_cell(c: Dictionary) -> Control:
	var id: String = c.get("id", "")
	var align_end: bool = c.get("align", "begin") == "end"
	var min_size := Vector2(c.get("min_width", DEFAULT_MIN_WIDTH), Tokens.TOUCH_TARGET_SECONDARY)
	if not c.get("sortable", false):
		# Cabeçalho não ordenável: rótulo em painel (não parece controle desabilitado).
		var panel := PanelContainer.new()
		panel.theme_type_variation = ThemeFactory.PANEL_TABLE_HEADER
		panel.custom_minimum_size = min_size
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := Label.new()
		l.theme_type_variation = ThemeFactory.LABEL_TABLE_CELL
		l.text = c.get("title", "")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if align_end else HORIZONTAL_ALIGNMENT_LEFT
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_constant_override(&"line_spacing", 0)
		panel.add_child(l)
		return panel
	var b := Button.new()
	b.theme_type_variation = ThemeFactory.BUTTON_TABLE_HEADER_END if align_end else ThemeFactory.BUTTON_TABLE_HEADER
	b.text = c.get("title", "")
	b.alignment = HORIZONTAL_ALIGNMENT_RIGHT if align_end else HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = min_size
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	# Ícone dentro da margem reservada pelo Theme no lado oposto ao alinhamento do
	# título (DEV-003-C02): nunca sobrepõe o texto nem sai do cabeçalho.
	var icon := UiIcon.new(UiIcon.Kind.NONE, Tokens.TEXT, Tokens.TABLE_SORT_ICON)
	b.add_child(icon)
	var side := float(Tokens.SPACE_S)
	var half := Tokens.TABLE_SORT_ICON * 0.5
	if align_end:
		icon.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		icon.offset_left = side
		icon.offset_right = side + Tokens.TABLE_SORT_ICON
	else:
		icon.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		icon.offset_left = -side - Tokens.TABLE_SORT_ICON
		icon.offset_right = -side
	icon.offset_top = -half
	icon.offset_bottom = half
	_header_icons[id] = icon
	b.pressed.connect(_on_header_pressed.bind(id))
	b.accessibility_name = b.text
	return b


func _cell(text: String, c: Dictionary) -> Control:
	var l := Label.new()
	l.theme_type_variation = ThemeFactory.LABEL_TABLE_CELL
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if c.get("align", "begin") == "end" else HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(c.get("min_width", DEFAULT_MIN_WIDTH), Tokens.TOUCH_TARGET_SECONDARY)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _on_header_pressed(column_id: String) -> void:
	var ascending := not _sort_ascending if column_id == _sort_column else true
	sort_requested.emit(column_id, ascending)


func _update_sort_icons() -> void:
	for id: String in _header_icons:
		var icon: UiIcon = _header_icons[id]
		if id == _sort_column:
			icon.kind = UiIcon.Kind.ARROW_UP if _sort_ascending else UiIcon.Kind.ARROW_DOWN
		else:
			icon.kind = UiIcon.Kind.NONE
