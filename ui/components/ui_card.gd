extends PanelContainer
## UI03 — Painel/card com cabeçalho. Título, texto, valor em destaque e slots
## (`content` e `header_actions`) para composição. Sem valor de negócio fixo:
## todo texto vem do chamador. Textos longos quebram linha (sem cortar).

const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")

var title_label: Label
var body_label: Label
var value_label: Label
## Slot para conteúdo adicional (qualquer Control).
var content: VBoxContainer
## Slot para ações do cabeçalho (ex.: UiButton secundário).
var header_actions: HBoxContainer

var title: String = "":
	set(value):
		title = value
		_refresh()

var body: String = "":
	set(value):
		body = value
		_refresh()

## Valor em destaque já formatado pelo chamador (alinhado à direita).
var value_text: String = "":
	set(value):
		value_text = value
		_refresh()


func _init() -> void:
	theme_type_variation = ThemeFactory.PANEL_CARD
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	column.add_child(header)
	title_label = _make_label(ThemeFactory.LABEL_SECTION)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	header_actions = HBoxContainer.new()
	header_actions.name = "HeaderActions"
	header.add_child(header_actions)
	value_label = _make_label(ThemeFactory.LABEL_VALUE)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(value_label)
	body_label = _make_label(ThemeFactory.LABEL_BODY)
	column.add_child(body_label)
	content = VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	column.add_child(content)
	_refresh()


func _make_label(variation: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _refresh() -> void:
	if title_label == null:
		return
	title_label.text = title
	title_label.visible = not title.is_empty()
	body_label.text = body
	body_label.visible = not body.is_empty()
	value_label.text = value_text
	value_label.visible = not value_text.is_empty()
