extends VBoxContainer
## UI06 — Campo de formulário: rótulo persistente (não some ao digitar),
## entrada, ajuda e erro (ícone + texto, não só cor). Validação apenas visual/
## técnica fornecida pelo chamador (`set_error`); não contém regras de criação
## de equipe nem de domínio. Emite `edited` a cada alteração e `submitted` no Enter.
##
## TEC-002-P05 (cursor voltando ao início a cada letra): no Godot 4.7.2,
## atribuir `LineEdit.max_length` — mesmo com o valor igual — reaplica o texto
## e leva o cursor à coluna 0, desfazendo seleção. Como `set_error` é chamado
## a cada tecla, "Brum" virava "murB". Por isso a configuração estática
## (rótulo, placeholder, habilitado, limite) só é reaplicada quando o valor
## muda, e `set_error` atualiza apenas a apresentação do erro. Nenhum setter
## de texto, cursor ou seleção é chamado durante a digitação; o cursor não é
## forçado para o fim.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")

signal edited(new_text: String)
signal submitted(text: String)

var label: Label
var input: LineEdit
var help_label: Label
var error_row: HBoxContainer
var error_label: Label

var label_text: String = "":
	set(value):
		label_text = value
		_refresh()
var help_text: String = "":
	set(value):
		help_text = value
		_refresh_error()
var placeholder: String = "":
	set(value):
		placeholder = value
		_refresh()
var disabled: bool = false:
	set(value):
		disabled = value
		_refresh()
var max_length: int = 0:
	set(value):
		max_length = maxi(value, 0)
		_refresh()

var _error: String = ""


func _init() -> void:
	add_theme_constant_override(&"separation", Tokens.SPACE_XS)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label = Label.new()
	label.theme_type_variation = ThemeFactory.LABEL_BODY
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	input = LineEdit.new()
	input.custom_minimum_size = Vector2(0, Tokens.TOUCH_TARGET_SECONDARY)
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.text_changed.connect(func(t: String) -> void: edited.emit(t))
	input.text_submitted.connect(func(t: String) -> void: submitted.emit(t))
	add_child(input)
	help_label = Label.new()
	help_label.theme_type_variation = ThemeFactory.LABEL_AUX
	help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(help_label)
	error_row = HBoxContainer.new()
	error_row.add_theme_constant_override(&"separation", Tokens.SPACE_XS)
	error_row.add_child(UiIcon.new(UiIcon.Kind.WARNING, Tokens.CRITICAL_TEXT, 18))
	error_label = Label.new()
	error_label.theme_type_variation = ThemeFactory.LABEL_CRITICAL
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	error_row.add_child(error_label)
	add_child(error_row)
	_refresh()


func text() -> String:
	return input.text


func set_text(value: String) -> void:
	input.text = value


## Mensagem de erro técnica/visual fornecida pelo chamador ("" limpa).
## Só altera a apresentação do erro: não toca texto, cursor, seleção, foco,
## limite nem composição IME do LineEdit (TEC-002-P05).
func set_error(message: String) -> void:
	if message == _error:
		return
	_error = message
	_refresh_error()


func error() -> String:
	return _error


## Configuração estática: cada propriedade do LineEdit só é atribuída quando
## muda (atribuir `max_length` reposiciona o cursor — TEC-002-P05).
func _refresh() -> void:
	if input == null:
		return
	label.text = label_text
	if input.placeholder_text != placeholder:
		input.placeholder_text = placeholder
	if input.editable == disabled:
		input.editable = not disabled
	var focus := Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	if input.focus_mode != focus:
		input.focus_mode = focus
	if input.max_length != max_length:
		input.max_length = max_length
	if input.accessibility_name != label_text:
		input.accessibility_name = label_text
	_refresh_error()


## Apresentação do erro e da ajuda; nunca reatribui texto, cursor ou limite.
func _refresh_error() -> void:
	if input == null:
		return
	var variation: StringName = ThemeFactory.LINE_EDIT_ERROR if not _error.is_empty() else &""
	if input.theme_type_variation != variation:
		input.theme_type_variation = variation
	var description := _error if not _error.is_empty() else help_text
	if input.accessibility_description != description:
		input.accessibility_description = description
	help_label.text = help_text
	help_label.visible = not help_text.is_empty()
	error_label.text = _error
	error_row.visible = not _error.is_empty()
