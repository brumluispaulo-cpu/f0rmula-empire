extends Button
## Amostra de cor tocável (UX-COR-01 / BUG-COR-02). Um botão quadrado do
## tamanho de alvo de toque secundário, preenchido com a cor que representa.
## A cor da amostra é conteúdo escolhido pelo jogador, não cor da interface.
## A seleção não é indicada só pela cor: a amostra escolhida ganha um anel
## e uma marca desenhada (a fonte padrão não tem o glifo ✓, ver ui_icon.gd),
## e o nome acessível diz "(escolhida)". O foco usa o estilo do tema.

const Tokens := preload("res://ui/theme/ui_tokens.gd")

## Valor gravado ao tocar (#RRGGBB canônico).
var hex: String = ""
var swatch_color: Color = Color.BLACK:
	set(value):
		swatch_color = value
		queue_redraw()
var selected: bool = false:
	set(value):
		selected = value
		queue_redraw()


func _init(color_hex: String = "#000000", side: int = Tokens.TOUCH_TARGET_SECONDARY) -> void:
	hex = color_hex
	swatch_color = Color(color_hex)
	flat = true
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(side, side)


## Cor da marca de seleção com contraste sobre a amostra.
func mark_color() -> Color:
	return Color.BLACK if swatch_color.get_luminance() > 0.45 else Color.WHITE


func _draw() -> void:
	var s := minf(size.x, size.y)
	if s <= 0.0:
		return
	var inset := 4.0 if selected else 2.0
	var rect := Rect2((size - Vector2(s, s)) * 0.5 + Vector2(inset, inset), Vector2(s, s) - Vector2(inset, inset) * 2.0)
	var fill := StyleBoxFlat.new()
	fill.bg_color = swatch_color
	fill.set_corner_radius_all(Tokens.RADIUS / 2)
	fill.set_border_width_all(Tokens.BORDER_WIDTH)
	fill.border_color = Tokens.BORDER
	draw_style_box(fill, rect)
	if not selected:
		return
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_corner_radius_all(Tokens.RADIUS)
	ring.set_border_width_all(Tokens.FOCUS_WIDTH)
	ring.border_color = Tokens.TEXT
	draw_style_box(ring, Rect2((size - Vector2(s, s)) * 0.5, Vector2(s, s)))
	var o := rect.position
	var w := rect.size.x
	var points := PackedVector2Array([o + Vector2(0.25, 0.52) * w, o + Vector2(0.43, 0.70) * w, o + Vector2(0.76, 0.32) * w])
	draw_polyline(points, mark_color(), maxf(2.0, w * 0.12), true)
