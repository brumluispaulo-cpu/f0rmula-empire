extends VBoxContainer
## Região de navegação genérica para a estrutura responsiva (UI09).
## Recebe itens do chamador ({"id", "label", "short_label", "icon"}) e emite
## `item_selected(id)`. Não define destinos nem rotas reais (DEV-007).
## Modo largo: ícone + rótulo completo em linha. Modo compacto: ícone com o
## rótulo curto visível abaixo (sem depender de hover); o rótulo completo é o
## nome acessível do item.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")

signal item_selected(id: String)


## Item: Button nativo (foco, toque, estados do Theme) com conteúdo composto.
class NavItem extends Button:
	var item_id: String = ""
	var full_label: String = ""
	var short_label: String = ""
	var icon_view: UiIcon
	var caption: Label
	var _box: BoxContainer
	var _margin: MarginContainer

	func _init(id: String, label: String, short: String, icon_kind: int) -> void:
		item_id = id
		full_label = label
		short_label = short if not short.is_empty() else label
		toggle_mode = true
		focus_mode = Control.FOCUS_ALL
		theme_type_variation = ThemeFactory.BUTTON_NAV
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		accessibility_name = full_label
		_margin = MarginContainer.new()
		_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
			_margin.add_theme_constant_override(side, Tokens.SPACE_S)
		add_child(_margin)
		icon_view = UiIcon.new(icon_kind, Tokens.TEXT, 22)
		caption = Label.new()
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_margin.minimum_size_changed.connect(_fit)

	func set_compact(compact: bool) -> void:
		if _box != null:
			_box.remove_child(icon_view)
			_box.remove_child(caption)
			_margin.remove_child(_box)
			_box.queue_free()
		_box = VBoxContainer.new() if compact else HBoxContainer.new()
		_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_theme_constant_override(&"separation", Tokens.SPACE_XS if compact else Tokens.SPACE_M)
		_box.alignment = BoxContainer.ALIGNMENT_CENTER
		_margin.add_child(_box)
		icon_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_box.add_child(icon_view)
		_box.add_child(caption)
		caption.text = short_label if compact else full_label
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if compact else HORIZONTAL_ALIGNMENT_LEFT
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.theme_type_variation = ThemeFactory.LABEL_AUX if compact else ThemeFactory.LABEL_BODY
		_fit()

	func _fit() -> void:
		var inner := _margin.get_combined_minimum_size()
		custom_minimum_size = Vector2(
			maxf(inner.x, Tokens.TOUCH_TARGET_PRIMARY), maxf(inner.y, Tokens.TOUCH_TARGET_PRIMARY))


var compact: bool = false:
	set(value):
		compact = value
		_apply_mode()

var _items: Array[NavItem] = []
var _group := ButtonGroup.new()


func _init() -> void:
	add_theme_constant_override(&"separation", Tokens.SPACE_XS)


## items: Array de {"id", "label", "short_label", "icon" (UiIcon.Kind)}.
func set_items(items: Array) -> void:
	for b in _items:
		remove_child(b)
		b.queue_free()
	_items.clear()
	for item: Dictionary in items:
		var b := NavItem.new(item.get("id", ""), item.get("label", ""), item.get("short_label", ""),
				item.get("icon", UiIcon.Kind.SLOT))
		b.button_group = _group
		b.pressed.connect(func() -> void: item_selected.emit(b.item_id))
		_items.append(b)
		add_child(b)
	_apply_mode()


func items() -> Array[NavItem]:
	return _items


func _apply_mode() -> void:
	for b in _items:
		b.set_compact(compact)
