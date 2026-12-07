extends VBoxContainer
## UI05 — Barra de progresso / indicador percentual.
## Recebe valor e limite do chamador. Estados explícitos:
##  - VALID: limite finito > 0 e valor finito em [0, limite];
##  - NO_DATA: valor ou limite ausente (null) — não inventa zero;
##  - INVALID: limite <= 0 (protege divisão por zero), NaN/Inf, valor fora da faixa
##    ou int não representável em float quando misturado com float (DEV-003-C01).
## Inteiros são comparados exatamente; os valores originais são preservados no texto.
## Não arredonda nem corrige o valor de domínio: o percentual é só apresentação.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")

enum State { NO_DATA, VALID, INVALID }

var title_label: Label
var bar: ProgressBar
var value_label: Label
var state_icon: UiIcon

var state: State = State.NO_DATA
var title: String = "":
	set(value):
		title = value
		_refresh()
## Texto exibido sem dados / com dado inválido (fornecido pelo chamador).
var no_data_text: String = "":
	set(value):
		no_data_text = value
		_refresh()
var invalid_text: String = "":
	set(value):
		invalid_text = value
		_refresh()
## Unidade opcional mostrada após os números (ex.: "km").
var unit: String = "":
	set(value):
		unit = value
		_refresh()

var _value: Variant = null
var _limit: Variant = null


func _init() -> void:
	add_theme_constant_override(&"separation", Tokens.SPACE_XS)
	title_label = Label.new()
	title_label.theme_type_variation = ThemeFactory.LABEL_BODY
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(title_label)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, Tokens.SPACE_L)
	bar.min_value = 0.0
	bar.max_value = 1.0
	add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", Tokens.SPACE_XS)
	state_icon = UiIcon.new(UiIcon.Kind.DASH, Tokens.MUTED_TEXT, 16)
	row.add_child(state_icon)
	value_label = Label.new()
	value_label.theme_type_variation = ThemeFactory.LABEL_AUX
	value_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(value_label)
	add_child(row)
	_refresh()


## Define valor e limite (int ou float; null = sem dados). Devolve o estado.
func set_values(value: Variant, limit: Variant) -> State:
	_value = value
	_limit = limit
	_refresh()
	return state


## Fração em [0, 1] quando VALID; -1.0 caso contrário. Sempre finita.
func fraction() -> float:
	if state != State.VALID:
		return -1.0
	return clampf(float(_value) / float(_limit), 0.0, 1.0)


## Maior inteiro com conversão exata para float de dupla precisão (2^53).
const MAX_EXACT_INT_IN_FLOAT := 9007199254740992


## Classificação sem perda de precisão (DEV-003-C01):
##  - int x int: comparação EXATA em int64 (antes de qualquer conversão);
##  - int x float: o int precisa ser exatamente representável em float
##    (|int| <= 2^53), senão a entrada é rejeitada como não representável;
##  - float x float: finitos.
static func classify(value: Variant, limit: Variant) -> State:
	if value == null or limit == null:
		return State.NO_DATA
	if not _is_number(value) or not _is_number(limit):
		return State.INVALID
	if typeof(value) == TYPE_INT and typeof(limit) == TYPE_INT:
		var vi: int = value
		var li: int = limit
		return State.VALID if li > 0 and vi >= 0 and vi <= li else State.INVALID
	for x in [value, limit]:
		if typeof(x) == TYPE_INT and absi(x) > MAX_EXACT_INT_IN_FLOAT:
			return State.INVALID
	var v := float(value)
	var l := float(limit)
	if not is_finite(v) or not is_finite(l):
		return State.INVALID
	if l <= 0.0 or v < 0.0 or v > l:
		return State.INVALID
	return State.VALID


static func _is_number(x: Variant) -> bool:
	return typeof(x) == TYPE_INT or typeof(x) == TYPE_FLOAT


func _refresh() -> void:
	if bar == null:
		return
	title_label.text = title
	title_label.visible = not title.is_empty()
	state = classify(_value, _limit)
	var suffix := "" if unit.is_empty() else " " + unit
	match state:
		State.VALID:
			var f := fraction()
			bar.value = f
			bar.modulate = Color.WHITE
			value_label.text = "%s / %s%s (%d%%)" % [_fmt(_value), _fmt(_limit), suffix, roundi(f * 100.0)]
			value_label.theme_type_variation = ThemeFactory.LABEL_AUX
			state_icon.visible = false
		State.NO_DATA:
			bar.value = 0.0
			bar.modulate = Color(1, 1, 1, Tokens.INACTIVE_ALPHA)
			value_label.text = no_data_text
			value_label.theme_type_variation = ThemeFactory.LABEL_AUX
			state_icon.kind = UiIcon.Kind.DASH
			state_icon.color = Tokens.MUTED_TEXT
			state_icon.visible = true
		State.INVALID:
			bar.value = 0.0
			bar.modulate = Color(1, 1, 1, Tokens.INACTIVE_ALPHA)
			value_label.text = invalid_text
			value_label.theme_type_variation = ThemeFactory.LABEL_CRITICAL
			state_icon.kind = UiIcon.Kind.WARNING
			state_icon.color = Tokens.CRITICAL_TEXT
			state_icon.visible = true
	bar.accessibility_name = title
	bar.accessibility_description = value_label.text


static func _fmt(x: Variant) -> String:
	if typeof(x) == TYPE_INT:
		return str(x)
	return String.num(float(x), 2)
