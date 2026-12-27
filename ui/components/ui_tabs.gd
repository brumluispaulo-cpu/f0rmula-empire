extends VBoxContainer
## Abas de uma área (VISUAL-020 §4.2, DEV-027A §4.5): uma linha, que a tela põe
## acima do conteúdo que rola. As abas dividem a largura na proporção do próprio
## texto; se não couber, o texto quebra entre palavras, e a linha continua uma só.
##
## - Aba ativa: borda e ponto, não só cor.
## - Aba bloqueada: continua na linha, com traço, e ao toque mostra o motivo. Não
##   muda a aba ativa nem emite.
## - `tab_selected` só sai de ação do jogador; `select()` só ajusta a exibição.
## Rótulos e motivos vêm de quem usa. Não conhece área, sessão nem rota.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const TextFit := preload("res://ui/components/ui_text_fit.gd")

const ICON_SIDE := 16

signal tab_selected(id: String)


## Botão de escolha com ícone desenhado e texto que quebra; usado também pelo
## seletor de seção. A altura acompanha o texto; a largura mínima é de quem monta.
class ChoiceButton extends Button:
	var item_id: String
	var icon_view: UiIcon
	var caption: Label
	var min_width: float = 0.0:
		set(value):
			min_width = value
			_fit()
	var _margin: MarginContainer

	func _init(id: String, label: String) -> void:
		item_id = id
		toggle_mode = true
		focus_mode = Control.FOCUS_ALL
		accessibility_name = label
		_margin = MarginContainer.new()
		_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for side in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
			_margin.add_theme_constant_override(side, Tokens.SPACE_S)
		add_child(_margin)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override(&"separation", Tokens.SPACE_XS)
		_margin.add_child(row)
		icon_view = UiIcon.new(UiIcon.Kind.NONE, Tokens.TEXT, ICON_SIDE)
		row.add_child(icon_view)
		caption = Label.new()
		caption.text = label
		caption.theme_type_variation = ThemeFactory.LABEL_BODY
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(caption)
		_margin.minimum_size_changed.connect(_fit)

	## Ícone, margens e o texto inteiro numa linha.
	func natural_width() -> float:
		return _chrome() + TextFit.natural_width(caption, caption.text)

	## Ícone, margens e a palavra mais larga: abaixo disso, a palavra se partiria.
	func word_width() -> float:
		var widest := 0.0
		for word in caption.text.split(" ", false):
			widest = maxf(widest, TextFit.natural_width(caption, word))
		return _chrome() + widest

	func _chrome() -> float:
		return 2.0 * Tokens.SPACE_S + ICON_SIDE + Tokens.SPACE_XS

	func _fit() -> void:
		if _margin != null:
			custom_minimum_size = Vector2(maxf(min_width, Tokens.TOUCH_TARGET_SECONDARY),
					maxf(_margin.get_combined_minimum_size().y, Tokens.TOUCH_TARGET_SECONDARY))


var row: HBoxContainer
var reason_row: HBoxContainer
var reason_label: Label
var _tabs: Array[ChoiceButton] = []
var _blocked: Dictionary = {}  # id -> motivo
var _selected: String = ""
var _fit_pending: bool = false


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", Tokens.SPACE_XS)
	row = HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	add_child(row)
	reason_row = HBoxContainer.new()
	reason_row.name = "ReasonRow"
	reason_row.add_theme_constant_override(&"separation", Tokens.SPACE_XS)
	reason_row.visible = false
	reason_row.add_child(UiIcon.new(UiIcon.Kind.INFO, Tokens.MUTED_TEXT, ICON_SIDE))
	reason_label = Label.new()
	reason_label.theme_type_variation = ThemeFactory.LABEL_AUX
	reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reason_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reason_row.add_child(reason_label)
	add_child(reason_row)
	theme_changed.connect(_queue_fit)


## items: Array de {"id", "label", "blockedReason" ("" ou ausente = aberta)}. A
## aba ativa continua, se ainda existir e estiver aberta; senão, a primeira aberta.
func set_items(items: Array) -> void:
	for tab in _tabs:
		row.remove_child(tab)
		tab.queue_free()
	_tabs.clear()
	_blocked.clear()
	var open_ids: Array[String] = []
	for item: Dictionary in items:
		var tab := ChoiceButton.new(item["id"], item["label"])
		var reason: String = item.get("blockedReason", "")
		tab.theme_type_variation = ThemeFactory.BUTTON_NAV
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if reason.is_empty():
			open_ids.append(tab.item_id)
		else:
			_blocked[tab.item_id] = reason
			tab.accessibility_description = reason
			tab.caption.add_theme_color_override(&"font_color", Tokens.MUTED_TEXT)
		tab.pressed.connect(_on_pressed.bind(tab.item_id))
		_tabs.append(tab)
		row.add_child(tab)
	if not open_ids.has(_selected):
		_selected = "" if open_ids.is_empty() else open_ids[0]
	_refresh("")
	_queue_fit()


## Mostra a aba como ativa, sem emitir. Recusa a desconhecida e a bloqueada.
func select(id: String) -> bool:
	if _blocked.has(id) or not _tabs.any(func(tab: ChoiceButton) -> bool: return tab.item_id == id):
		return false
	_selected = id
	_refresh("")
	return true


func selected() -> String:
	return _selected


func tabs() -> Array[ChoiceButton]:
	return _tabs


func _on_pressed(id: String) -> void:
	if _blocked.has(id):
		_refresh(_blocked[id])
		return
	var changed := id != _selected
	_selected = id
	_refresh("")
	if changed:
		tab_selected.emit(id)


## O toque alterna o botão sozinho: o estado visível volta sempre ao da seleção.
func _refresh(reason: String) -> void:
	for tab in _tabs:
		var active := tab.item_id == _selected
		tab.set_pressed_no_signal(active)
		tab.icon_view.color = Tokens.MUTED_TEXT if _blocked.has(tab.item_id) else Tokens.TEXT
		tab.icon_view.kind = UiIcon.Kind.DASH if _blocked.has(tab.item_id) \
				else (UiIcon.Kind.DOT if active else UiIcon.Kind.NONE)
	reason_label.text = reason
	reason_row.visible = not reason.is_empty()


func _queue_fit() -> void:
	if _fit_pending:
		return
	_fit_pending = true
	_fit.call_deferred()


## Mede com a fonte efetiva, só quando os itens ou o tema mudam.
func _fit() -> void:
	_fit_pending = false
	for tab in _tabs:
		tab.min_width = tab.word_width()
		tab.size_flags_stretch_ratio = tab.natural_width()
