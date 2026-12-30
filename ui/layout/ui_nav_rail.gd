extends VBoxContainer
## Região de navegação genérica para a estrutura responsiva (UI09).
## Recebe itens do chamador ({"id", "label", "short_label", "icon"}) e emite
## `item_selected(id)`. Não define destinos nem rotas reais (DEV-007).
## Modo largo: ícone + rótulo completo em linha. Modo compacto: ícone com o
## rótulo curto visível abaixo (sem depender de hover); o rótulo completo é o
## nome acessível do item. Mudanças de tamanho sem mudança de modo não alteram a
## árvore; mudança de modo preserva nós, seleção e foco (DEV-003-C04).
##
## Item com `"blocked": true` (DEV-030A §4.7; desligado por padrão): responde ao toque
## e ao teclado com `blocked_pressed(id)`, mas nunca fica selecionado. Leva o ✕ ao lado
## do ícone. `marks_active`: o item ativo leva um ponto, além da borda.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")

signal item_selected(id: String)
signal blocked_pressed(id: String)

const MARK_SIDE := 10


## Item: Button nativo (foco, toque, estados do Theme) com conteúdo composto.
## Estrutura fixa criada uma única vez (DEV-003-C04): Button > MarginContainer >
## BoxContainer > [ícone, legenda]. A troca de modo só alterna a orientação do
## BoxContainer e o texto da legenda — nenhum nó é recriado, e a seleção e o foco
## do Button permanecem.
class NavItem extends Button:
	var item_id: String = ""
	var full_label: String = ""
	var short_label: String = ""
	var icon_view: UiIcon
	var caption: Label
	var mark: UiIcon = null
	var _box: BoxContainer
	var _margin: MarginContainer
	var _mode_applied: bool = false
	var _compact: bool = false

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
		_box = BoxContainer.new()
		_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.alignment = BoxContainer.ALIGNMENT_CENTER
		_margin.add_child(_box)
		icon_view = UiIcon.new(icon_kind, Tokens.TEXT, 22)
		icon_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_box.add_child(icon_view)
		caption = Label.new()
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_box.add_child(caption)
		_margin.minimum_size_changed.connect(_fit)

	## Símbolo pequeno à direita do ícone, sem ocupar lugar no layout.
	func set_mark(kind: UiIcon.Kind, color: Color) -> void:
		if mark == null:
			mark = UiIcon.new(kind, color, MARK_SIDE)
			mark.position = Vector2(icon_view.custom_minimum_size.x, 0)
			mark.size = mark.custom_minimum_size
			icon_view.add_child(mark)
		mark.kind = kind
		mark.color = color

	func is_compact() -> bool:
		return _compact

	## Aplica o modo; sem efeito se o modo já estiver aplicado.
	func set_compact(compact: bool) -> void:
		if _mode_applied and compact == _compact:
			return
		_mode_applied = true
		_compact = compact
		_box.vertical = compact
		_box.add_theme_constant_override(&"separation", Tokens.SPACE_XS if compact else Tokens.SPACE_M)
		caption.text = short_label if compact else full_label
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if compact else HORIZONTAL_ALIGNMENT_LEFT
		caption.theme_type_variation = ThemeFactory.LABEL_AUX if compact else ThemeFactory.LABEL_BODY
		_fit()

	func _fit() -> void:
		var inner := _margin.get_combined_minimum_size()
		custom_minimum_size = Vector2(
			maxf(inner.x, Tokens.TOUCH_TARGET_PRIMARY), maxf(inner.y, Tokens.TOUCH_TARGET_PRIMARY))


## Sem efeito quando o valor não muda (o shell propaga o modo a cada recálculo).
var compact: bool = false:
	set(value):
		if compact == value:
			return
		compact = value
		_apply_mode()

## Antes de `set_items`.
var marks_active := false
var _items: Array[NavItem] = []
var _group := ButtonGroup.new()


func _init() -> void:
	add_theme_constant_override(&"separation", Tokens.SPACE_XS)


## items: Array de {"id", "label", "short_label", "icon" (UiIcon.Kind),
## "blocked" (opcional)}.
func set_items(items: Array) -> void:
	for b in _items:
		remove_child(b)
		b.queue_free()
	_items.clear()
	for item: Dictionary in items:
		var b := NavItem.new(item.get("id", ""), item.get("label", ""), item.get("short_label", ""),
				item.get("icon", UiIcon.Kind.SLOT))
		if item.get("blocked", false):
			b.toggle_mode = false
			b.icon_view.color = Tokens.MUTED_TEXT
			b.caption.add_theme_color_override(&"font_color", Tokens.MUTED_TEXT)
			b.set_mark(UiIcon.Kind.CROSS, Tokens.MUTED_TEXT)
			b.pressed.connect(func() -> void: blocked_pressed.emit(b.item_id))
		else:
			b.button_group = _group
			b.pressed.connect(func() -> void: item_selected.emit(b.item_id))
			if marks_active:
				b.set_mark(UiIcon.Kind.NONE, Tokens.TEXT)
				b.toggled.connect(func(on: bool) -> void: b.set_mark(UiIcon.Kind.DOT if on else UiIcon.Kind.NONE, Tokens.TEXT))
		_items.append(b)
		add_child(b)
	_apply_mode()


func items() -> Array[NavItem]:
	return _items


func _apply_mode() -> void:
	for b in _items:
		b.set_compact(compact)
