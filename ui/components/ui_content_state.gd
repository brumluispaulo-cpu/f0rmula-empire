extends PanelContainer
## UI10 — Estados de conteúdo reutilizáveis: vazio, indisponível, erro e
## informação. Ícone + título + mensagem (fornecidos pelo chamador). Botão de
## ação só aparece se `action_text` for fornecido. Nada de carregamento fictício
## ou promessa de funcionalidade.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const UiButton := preload("res://ui/components/ui_button.gd")

signal action_requested

enum Kind { EMPTY, UNAVAILABLE, ERROR, INFO }

const ICONS := {
	Kind.EMPTY: [UiIcon.Kind.SLOT, Tokens.MUTED_TEXT],
	Kind.UNAVAILABLE: [UiIcon.Kind.DASH, Tokens.MUTED_TEXT],
	Kind.ERROR: [UiIcon.Kind.WARNING, Tokens.CRITICAL_TEXT],
	Kind.INFO: [UiIcon.Kind.INFO, Tokens.FOCUS],
}

var icon: UiIcon
var title_label: Label
var message_label: Label
var action_button: UiButton

var kind: Kind = Kind.EMPTY:
	set(value):
		kind = value
		_refresh()
var title: String = "":
	set(value):
		title = value
		_refresh()
var message: String = "":
	set(value):
		message = value
		_refresh()
var action_text: String = "":
	set(value):
		action_text = value
		_refresh()


func _init() -> void:
	theme_type_variation = ThemeFactory.PANEL_STATE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", Tokens.SPACE_M)
	add_child(row)
	icon = UiIcon.new(UiIcon.Kind.SLOT, Tokens.MUTED_TEXT, 28)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(icon)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	row.add_child(column)
	title_label = Label.new()
	title_label.theme_type_variation = ThemeFactory.LABEL_SECTION
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title_label)
	message_label = Label.new()
	message_label.theme_type_variation = ThemeFactory.LABEL_BODY
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(message_label)
	action_button = UiButton.new()
	action_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	action_button.activated.connect(func() -> void: action_requested.emit())
	column.add_child(action_button)
	_refresh()


func _refresh() -> void:
	if title_label == null:
		return
	var i: Array = ICONS.get(kind, ICONS[Kind.INFO])
	icon.kind = i[0]
	icon.color = i[1]
	title_label.text = title
	title_label.visible = not title.is_empty()
	message_label.text = message
	message_label.visible = not message.is_empty()
	action_button.text = action_text
	action_button.visible = not action_text.is_empty()
