extends VBoxContainer
## Lista tocável (VISUAL-020 §4.2, DEV-027A §4.5): a linha inteira abre o
## detalhe, com nome, até dois dados e um estado. Não rola por conta própria: vive
## dentro do ScrollContainer da tela e usa o mais próximo.
##
## - Rolar arrastando sobre as linhas não ativa nenhuma: a linha deixa o arraste
##   chegar ao ScrollContainer, que cancela o toque ao passar da folga. A folga
##   padrão do Godot é zero, e um dedo que treme 1 px perderia o toque; por isso
##   a lista garante ao menos TAP_SLOP no ScrollContainer em que entra.
## - Foco por teclado leva a linha para a parte visível.
## - `position_state()` e `restore_position()` servem à volta do detalhe.
## Lista vazia é do UiContentState. Textos vêm prontos de quem usa.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")

const MAX_DETAILS := 2
const DETAIL_SEPARATOR := " · "
const ICON_SIDE := 24
const TAP_SLOP := Tokens.SPACE_M
## Quadros que o layout leva para assentar as alturas depois de montar.
const SETTLE_FRAMES := 4

signal item_activated(id: String)


class Row extends Button:
	var item_id: String
	var title_label: Label
	var details_label: Label = null
	var badge: UiBadge = null
	var _margin: MarginContainer

	func _init(item: Dictionary) -> void:
		item_id = item["id"]
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_PASS  # o arraste chega ao ScrollContainer
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_margin = MarginContainer.new()
		_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for side in [&"margin_left", &"margin_right"]:
			_margin.add_theme_constant_override(side, Tokens.SPACE_M)
		for side in [&"margin_top", &"margin_bottom"]:
			_margin.add_theme_constant_override(side, Tokens.SPACE_S)
		add_child(_margin)
		var box := HBoxContainer.new()
		box.add_theme_constant_override(&"separation", Tokens.SPACE_M)
		_margin.add_child(box)
		var icon_kind: UiIcon.Kind = item.get("icon", UiIcon.Kind.NONE)
		if icon_kind != UiIcon.Kind.NONE:
			box.add_child(UiIcon.new(icon_kind, Tokens.TEXT, ICON_SIDE))
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		column.add_theme_constant_override(&"separation", 0)
		box.add_child(column)
		title_label = _label(column, ThemeFactory.LABEL_BODY, item["title"])
		var spoken: Array = (item.get("details", []) as Array).slice(0, MAX_DETAILS)
		if not spoken.is_empty():
			details_label = _label(column, ThemeFactory.LABEL_AUX, DETAIL_SEPARATOR.join(spoken))
		var status: Dictionary = item.get("status", {})
		if not status.is_empty():
			badge = UiBadge.new()
			badge.status = status["kind"]
			badge.text = status["text"]
			badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			box.add_child(badge)
			spoken.append(status["text"])
		accessibility_name = item["title"]
		accessibility_description = DETAIL_SEPARATOR.join(spoken)
		_ignore_mouse(_margin)
		_margin.minimum_size_changed.connect(_fit)

	func _label(parent: Control, variation: StringName, value: String) -> Label:
		var l := Label.new()
		l.theme_type_variation = variation
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.text = value
		parent.add_child(l)
		return l

	## Só a linha recebe o toque.
	func _ignore_mouse(node: Control) -> void:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for child in node.get_children():
			_ignore_mouse(child)

	func _fit() -> void:
		custom_minimum_size.y = maxf(_margin.get_combined_minimum_size().y, Tokens.TOUCH_TARGET_PRIMARY)


var _rows: Array[Row] = []
var _restore_serial: int = 0


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", Tokens.SPACE_XS)


func _enter_tree() -> void:
	var scroll := scroll_container()
	if scroll != null:
		scroll.scroll_deadzone = maxi(scroll.scroll_deadzone, TAP_SLOP)


## items: Array de {"id", "title", "details" (até dois textos), "status"
## ({"kind": UiBadge.Status, "text"} ou ausente), "icon" (UiIcon.Kind ou ausente)}.
func set_items(items: Array) -> void:
	for r in _rows:
		remove_child(r)
		r.queue_free()
	_rows.clear()
	for item: Dictionary in items:
		var r := Row.new(item)
		r.pressed.connect(func() -> void: item_activated.emit(r.item_id))
		r.focus_entered.connect(_show_focused.bind(r), CONNECT_DEFERRED)
		add_child(r)
		# O Godot não procura vizinho fora da parte visível: sem o caminho escrito,
		# a seta para baixo pararia na última linha à vista.
		if not _rows.is_empty():
			var above: Row = _rows[-1]
			above.focus_neighbor_bottom = above.get_path_to(r)
			r.focus_neighbor_top = r.get_path_to(above)
		_rows.append(r)


func rows() -> Array[Row]:
	return _rows


## O ScrollContainer mais próximo acima da lista, ou null.
func scroll_container() -> ScrollContainer:
	var node := get_parent()
	while node != null and not node is ScrollContainer:
		node = node.get_parent()
	return node as ScrollContainer


## Posição para devolver depois: rolagem e linha com foco ("" = nenhuma).
func position_state() -> Dictionary:
	var scroll := scroll_container()
	var state := {"scroll": scroll.scroll_vertical if scroll != null else 0, "focus": "", "index": -1}
	for i in _rows.size():
		if _rows[i].has_focus():
			state["focus"] = _rows[i].item_id
			state["index"] = i
	return state


## Devolve a posição, também numa lista recém-montada: reaplica a rolagem até as
## alturas assentarem. Se a linha focada saiu da lista, o foco vai à que ficou no
## lugar dela.
func restore_position(state: Dictionary) -> void:
	_restore_serial += 1
	var serial := _restore_serial
	var target: Row = null
	for r in _rows:
		if r.item_id == state["focus"]:
			target = r
	if target == null and state["index"] >= 0 and not _rows.is_empty():
		target = _rows[mini(state["index"], _rows.size() - 1)]
	if target != null:
		target.grab_focus()
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
		if not is_inside_tree() or serial != _restore_serial:
			return
		var scroll := scroll_container()
		if scroll != null:
			scroll.scroll_vertical = state["scroll"]


## Só o foco que não veio de toque rola: a linha tocada não pode fugir do dedo.
func _show_focused(r: Row) -> void:
	if not is_instance_valid(r) or not r.is_inside_tree() or not r.has_focus() or r.is_pressed():
		return
	var scroll := scroll_container()
	if scroll != null:
		scroll.ensure_control_visible(r)
