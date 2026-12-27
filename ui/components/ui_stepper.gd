extends VBoxContainer
## Seletor de valor inteiro (VISUAL-020 §4.2, DEV-027A §4.5): − e + de 64, os dois
## limites sempre à vista, toque longo que repete e digitação opcional.
##
## - O valor nunca sai dos limites. Os botões param nos múltiplos do passo a partir
##   do mínimo, e no próprio máximo. O número digitado vale exato, ajustado só ao
##   limite: o passo é dos botões.
## - Com `values`, a escolha fica restrita àquela lista (prazos de empréstimo), e
##   não há digitação.
## - Todo texto vem pronto da tela: `format` escreve o valor, e `parse` lê o que foi
##   digitado. O componente não sabe que o inteiro são centavos.
## - `value_changed` só sai de ação do jogador e só quando o valor muda.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")

## Toque longo: espera antes da primeira repetição e intervalo entre elas (s).
const REPEAT_DELAY := 0.5
const REPEAT_INTERVAL := 0.1
const LESS := "−"
const MORE := "+"

signal value_changed(value: int)

var less_button: Button
var more_button: Button
var value_label: Label
var input: LineEdit
var min_label: Label
var max_label: Label
var error_label: Label

var _min: int = 0
var _max: int = 0
var _step: int = 1
var _values: Array[int] = []
var _value: int = 0
var _format: Callable
var _parse: Callable
var _invalid_text: String = ""
var _enabled: bool = false
var _timer: Timer
var _held: Button = null
var _repeated: bool = false


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", Tokens.SPACE_XS)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	add_child(row)
	less_button = _button(LESS)
	row.add_child(less_button)
	value_label = _label(ThemeFactory.LABEL_SECTION, HORIZONTAL_ALIGNMENT_CENTER)
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(value_label)
	input = LineEdit.new()
	input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.custom_minimum_size = Vector2(0, Tokens.TOUCH_TARGET_PRIMARY)
	input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	# A cada nova edição o texto fica selecionado: digitar substitui o valor. Só
	# `select_all_on_focus` não basta, porque depois do Enter o campo mantém o foco.
	input.editing_toggled.connect(func(editing: bool) -> void:
		if editing:
			input.select_all.call_deferred())
	input.text_submitted.connect(func(_text: String) -> void: commit())
	input.focus_exited.connect(commit)
	row.add_child(input)
	more_button = _button(MORE)
	row.add_child(more_button)
	var limits := HBoxContainer.new()
	limits.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	add_child(limits)
	min_label = _label(ThemeFactory.LABEL_AUX, HORIZONTAL_ALIGNMENT_LEFT)
	limits.add_child(min_label)
	max_label = _label(ThemeFactory.LABEL_AUX, HORIZONTAL_ALIGNMENT_RIGHT)
	limits.add_child(max_label)
	error_label = _label(ThemeFactory.LABEL_CRITICAL, HORIZONTAL_ALIGNMENT_LEFT)
	add_child(error_label)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_repeat)
	add_child(_timer)
	_refresh()


## config:
##   "min", "max", "step"  limites e passo; ou "values", lista crescente de opções
##   "value"               valor inicial, ajustado aos limites (ou à lista)
##   "format"              Callable(int) -> String: texto do valor
##   "texts"               {"name", "decrease", "increase", "min", "max", "invalid"};
##                         "min" e "max" levam um %s, onde entra o limite escrito
##   "parse"               opcional: Callable(String) -> int, ou null se o texto não
##                         serve. Sem ela, não há digitação
## Devolve false, e fica bloqueado, se não houver valor possível.
func configure(config: Dictionary) -> bool:
	_stop_repeat()
	_values.assign(config.get("values", []))
	_min = _values[0] if not _values.is_empty() else config.get("min", 0)
	_max = _values[-1] if not _values.is_empty() else config.get("max", -1)
	_step = config.get("step", 1)
	_format = config["format"]
	_parse = config.get("parse", Callable()) if _values.is_empty() else Callable()
	_enabled = _min <= _max and _step >= 1
	_value = _fit_value(config.get("value", _min)) if _enabled else _min
	var texts: Dictionary = config["texts"]
	_invalid_text = texts.get("invalid", "")
	min_label.text = texts["min"] % _format.call(_min) if _enabled else ""
	max_label.text = texts["max"] % _format.call(_max) if _enabled else ""
	less_button.accessibility_name = texts["decrease"]
	more_button.accessibility_name = texts["increase"]
	input.accessibility_name = texts["name"]
	value_label.accessibility_name = texts["name"]
	error_label.text = ""
	_refresh()
	return _enabled


func value() -> int:
	return _value


## Lê o que está digitado (Enter, saída do campo ou antes de usar o valor). Texto
## que não serve mantém o valor anterior e mostra o aviso.
func commit() -> void:
	if not _enabled or not _parse.is_valid() or input.text == str(_format.call(_value)):
		return
	var typed: Variant = _parse.call(input.text)
	if typeof(typed) != TYPE_INT:
		input.text = _format.call(_value)
		error_label.text = _invalid_text
		error_label.visible = not _invalid_text.is_empty()
		return
	_set_value(typed)


func _button(symbol: String) -> Button:
	var b := Button.new()
	b.text = symbol
	b.theme_type_variation = ThemeFactory.BUTTON_SECONDARY
	b.custom_minimum_size = Vector2(Tokens.TOUCH_TARGET_PRIMARY, Tokens.TOUCH_TARGET_PRIMARY)
	b.button_down.connect(_on_down.bind(b))
	b.button_up.connect(_stop_repeat)
	b.pressed.connect(_on_pressed.bind(b))
	return b


func _label(variation: StringName, alignment: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.horizontal_alignment = alignment
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _on_down(b: Button) -> void:
	_held = b
	_repeated = false
	_timer.start(REPEAT_DELAY)


## O toque curto conta ao soltar; depois de repetir, soltar não soma mais um.
func _on_pressed(b: Button) -> void:
	if not _repeated:
		_move(b)


func _on_repeat() -> void:
	if _held == null or not _held.is_pressed() or not is_visible_in_tree():
		_held = null
		return
	# Com o dedo fora do botão, espera: não soma nem encerra.
	if _held.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]:
		_repeated = true
		_move(_held)
	if _held != null:
		_timer.start(REPEAT_INTERVAL)


func _stop_repeat() -> void:
	_held = null
	_timer.stop()


## No Android, sair do aplicativo com o dedo na tela pode não mandar o "soltar".
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		if _timer != null:
			_stop_repeat()


## O que estava sendo digitado já valeu: apertar o botão tirou o foco do campo.
func _move(b: Button) -> void:
	_set_value(_next(1 if b == more_button else -1))


## Próxima parada na direção dada; sem mais nenhuma, o próprio limite.
func _next(direction: int) -> int:
	if not _values.is_empty():
		return _values[clampi(_values.find(_value) + direction, 0, _values.size() - 1)]
	var past := (_value - _min) % _step  # quanto passou da última parada
	if direction > 0:
		return _max if _max - _value <= _step - past else _value + _step - past
	return maxi(_value - (past if past > 0 else _step), _min)


func _fit_value(wanted: int) -> int:
	if _values.is_empty():
		return clampi(wanted, _min, _max)
	var best := _values[0]
	for v in _values:
		if v <= wanted:
			best = v
	return best


func _set_value(wanted: int) -> void:
	var fitted := _fit_value(wanted)
	var changed := fitted != _value
	_value = fitted
	error_label.text = ""
	_refresh()
	if changed:
		value_changed.emit(_value)


func _refresh() -> void:
	var text: String = _format.call(_value) if _enabled else ""
	var typing := _enabled and _parse.is_valid()
	value_label.text = text
	value_label.visible = not typing
	input.visible = typing
	if input.text != text:
		input.text = text
	error_label.visible = not error_label.text.is_empty()
	_set_open(less_button, more_button, _enabled and _value > _min)
	_set_open(more_button, less_button, _enabled and _value < _max)


## No limite, o botão se bloqueia; se tinha o foco, ele passa ao outro, para o
## teclado não perder o lugar.
func _set_open(b: Button, other: Button, open: bool) -> void:
	if b.disabled == not open:
		return
	var focused := b.has_focus()
	b.disabled = not open
	b.focus_mode = Control.FOCUS_ALL if open else Control.FOCUS_NONE
	if focused and not open:
		_stop_repeat()
		if not other.disabled:
			other.grab_focus.call_deferred()
