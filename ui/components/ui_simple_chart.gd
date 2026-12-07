extends VBoxContainer
## UI11 — Gráfico simples reutilizável: uma série (linha ou barras) fornecida pelo
## chamador, com título, unidade, legenda e alternativa textual legível.
## Sem lógica de negócio nem indicadores derivados (026.02–03). Trata:
## vazio, 1 ponto, valores constantes (amplitude zero, sem divisão por zero),
## negativos válidos (linha de base em zero) e NaN/Inf (estado de erro explícito,
## nada é desenhado com dados inválidos). Redesenha só quando dados/tamanho mudam.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiContentState := preload("res://ui/components/ui_content_state.gd")

enum Style { LINE, BARS }
enum State { EMPTY, VALID, INVALID }

class ChartCanvas extends Control:
	var values: PackedFloat64Array = PackedFloat64Array()
	var style: int = 0
	var lo: float = 0.0
	var hi: float = 1.0

	func _draw() -> void:
		var n := values.size()
		if n == 0 or size.x <= 0.0 or size.y <= 0.0:
			return
		# Área de plotagem própria sobre BACKGROUND: série ACCENT >= 3:1 e base BORDER >= 3:1
		# em qualquer contêiner (card SURFACE incluído).
		draw_rect(Rect2(Vector2.ZERO, size), Tokens.BACKGROUND)
		var pad := float(Tokens.SPACE_S)
		var area := Rect2(Vector2(pad, pad), size - Vector2(pad, pad) * 2.0)
		var span := hi - lo  # garantido > 0 por _range()
		var to_y := func(v: float) -> float: return area.position.y + area.size.y * (1.0 - (v - lo) / span)
		var base_y: float = to_y.call(clampf(0.0, lo, hi))
		draw_line(Vector2(area.position.x, base_y), Vector2(area.end.x, base_y), Tokens.BORDER, Tokens.BORDER_WIDTH)
		if style == 1:  # barras
			var slot := area.size.x / float(n)
			var bar_w := maxf(slot * 0.6, 2.0)
			for i in n:
				var x := area.position.x + slot * (float(i) + 0.5) - bar_w * 0.5
				var y: float = to_y.call(values[i])
				draw_rect(Rect2(x, minf(y, base_y), bar_w, maxf(absf(base_y - y), 1.0)), Tokens.ACCENT)
		else:
			var pts := PackedVector2Array()
			for i in n:
				var x := area.position.x + (area.size.x * 0.5 if n == 1 else area.size.x * float(i) / float(n - 1))
				pts.append(Vector2(x, to_y.call(values[i])))
			if n > 1:
				draw_polyline(pts, Tokens.ACCENT, 3.0, true)
			for pt in pts:
				draw_circle(pt, 5.0, Tokens.ACCENT)

var title_label: Label
var legend_label: Label
var canvas: ChartCanvas
var text_alternative: Label
var state_panel: UiContentState

var state: State = State.EMPTY
var title: String = "":
	set(value):
		title = value
		_refresh_labels()
var unit: String = "":
	set(value):
		unit = value
		_refresh_labels()
var legend: String = "":
	set(value):
		legend = value
		_refresh_labels()

var _values: Array = []
var _labels: Array = []


func _init() -> void:
	add_theme_constant_override(&"separation", Tokens.SPACE_S)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label = Label.new()
	title_label.theme_type_variation = ThemeFactory.LABEL_SECTION
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(title_label)
	legend_label = Label.new()
	legend_label.theme_type_variation = ThemeFactory.LABEL_AUX
	legend_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(legend_label)
	canvas = ChartCanvas.new()
	canvas.custom_minimum_size = Vector2(0, 180)
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.resized.connect(canvas.queue_redraw)
	add_child(canvas)
	text_alternative = Label.new()
	text_alternative.theme_type_variation = ThemeFactory.LABEL_AUX
	text_alternative.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(text_alternative)
	state_panel = UiContentState.new()
	state_panel.visible = false
	add_child(state_panel)
	_refresh_labels()


## Define a série. `labels` (opcional) nomeia cada ponto na alternativa textual.
## Textos de vazio/erro vêm do chamador. Devolve o estado resultante.
func set_series(values: Array, labels: Array = [], style: Style = Style.LINE,
		empty_title: String = "", invalid_title: String = "") -> State:
	_values = values.duplicate()
	_labels = labels.duplicate()
	canvas.style = style
	state = classify(_values)
	match state:
		State.VALID:
			canvas.values = PackedFloat64Array(_values.map(func(v) -> float: return float(v)))
			var r := value_range(canvas.values)
			canvas.lo = r.x
			canvas.hi = r.y
			canvas.visible = true
			state_panel.visible = false
		State.EMPTY:
			canvas.values = PackedFloat64Array()
			canvas.visible = false
			state_panel.kind = UiContentState.Kind.EMPTY
			state_panel.title = empty_title
			state_panel.visible = true
		State.INVALID:
			canvas.values = PackedFloat64Array()
			canvas.visible = false
			state_panel.kind = UiContentState.Kind.ERROR
			state_panel.title = invalid_title
			state_panel.visible = true
	text_alternative.text = describe()
	text_alternative.visible = state == State.VALID
	canvas.queue_redraw()
	return state


static func classify(values: Array) -> State:
	if values.is_empty():
		return State.EMPTY
	for v in values:
		var t := typeof(v)
		if t != TYPE_INT and t != TYPE_FLOAT:
			return State.INVALID
		if is_nan(float(v)) or is_inf(float(v)):
			return State.INVALID
	return State.VALID


## Faixa de desenho [lo, hi] sempre com hi > lo: inclui zero (base) e expande
## amplitude nula (valores constantes ou 1 ponto) sem dividir por zero.
static func value_range(values: PackedFloat64Array) -> Vector2:
	var lo := 0.0
	var hi := 0.0
	for v in values:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	if hi - lo <= 0.0:
		hi = lo + 1.0
	return Vector2(lo, hi)


## Alternativa textual: "rótulo: valor unidade" por ponto.
func describe() -> String:
	if state != State.VALID:
		return ""
	var parts: PackedStringArray = []
	var suffix := "" if unit.is_empty() else " " + unit
	for i in _values.size():
		var name := str(_labels[i]) if i < _labels.size() else str(i + 1)
		parts.append("%s: %s%s" % [name, _fmt(_values[i]), suffix])
	return " · ".join(parts)


static func _fmt(v: Variant) -> String:
	if typeof(v) == TYPE_INT:
		return str(v)
	return String.num(float(v), 2)


func _refresh_labels() -> void:
	if title_label == null:
		return
	title_label.text = title if unit.is_empty() else "%s (%s)" % [title, unit]
	title_label.visible = not title.is_empty()
	legend_label.text = legend
	legend_label.visible = not legend.is_empty()
	canvas.accessibility_name = title
	if state == State.VALID:
		text_alternative.text = describe()
