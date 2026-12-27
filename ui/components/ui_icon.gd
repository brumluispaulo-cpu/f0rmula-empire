extends Control
## Ícone geométrico original desenhado com primitivas do Godot (sem fontes,
## imagens ou marcas de terceiros). A fonte padrão embutida não tem glifos como
## ✓ ✕ ▲ (verificado no 4.7.2), por isso os símbolos são desenhados.
## HOME a ANALYSIS são os oito menus gerenciais (VISUAL-020 V-07, DEV-027A §4.5):
## aqui só são desenhados; quem os mostra é a DEV-030A.
## Redesenha somente quando o tipo, a cor ou o tamanho mudam (sem trabalho por frame).

const Tokens := preload("res://ui/theme/ui_tokens.gd")

enum Kind { NONE, INFO, CHECK, WARNING, CROSS, DASH, ARROW_UP, ARROW_DOWN, SLOT, DOT,
		HOME, COMPANY, PEOPLE, ENGINEERING, GARAGE, MARKET, COMPETITION, ANALYSIS }

var kind: Kind = Kind.NONE:
	set(value):
		kind = value
		queue_redraw()

var color: Color = Tokens.TEXT:
	set(value):
		color = value
		queue_redraw()


func _init(icon_kind: Kind = Kind.NONE, icon_color: Color = Tokens.TEXT, side: int = 20) -> void:
	kind = icon_kind
	color = icon_color
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	var s := minf(size.x, size.y)
	if s <= 0.0 or kind == Kind.NONE:
		return
	var o := (size - Vector2(s, s)) * 0.5
	var w := maxf(2.0, s * 0.12)
	var p := func(x: float, y: float) -> Vector2: return o + Vector2(x * s, y * s)
	match kind:
		Kind.INFO:
			draw_arc(p.call(0.5, 0.5), s * 0.42, 0.0, TAU, 32, color, w, true)
			draw_line(p.call(0.5, 0.45), p.call(0.5, 0.75), color, w, true)
			draw_circle(p.call(0.5, 0.28), w * 0.7, color)
		Kind.CHECK:
			draw_polyline(PackedVector2Array([p.call(0.15, 0.52), p.call(0.4, 0.78), p.call(0.85, 0.25)]), color, w * 1.2, true)
		Kind.WARNING:
			draw_polyline(PackedVector2Array([p.call(0.5, 0.1), p.call(0.92, 0.88), p.call(0.08, 0.88), p.call(0.5, 0.1)]), color, w, true)
			draw_line(p.call(0.5, 0.38), p.call(0.5, 0.62), color, w, true)
			draw_circle(p.call(0.5, 0.75), w * 0.6, color)
		Kind.CROSS:
			draw_line(p.call(0.2, 0.2), p.call(0.8, 0.8), color, w * 1.2, true)
			draw_line(p.call(0.8, 0.2), p.call(0.2, 0.8), color, w * 1.2, true)
		Kind.DASH:
			draw_line(p.call(0.2, 0.5), p.call(0.8, 0.5), color, w * 1.2, true)
		Kind.ARROW_UP:
			draw_colored_polygon(PackedVector2Array([p.call(0.5, 0.2), p.call(0.85, 0.75), p.call(0.15, 0.75)]), color)
		Kind.ARROW_DOWN:
			draw_colored_polygon(PackedVector2Array([p.call(0.15, 0.25), p.call(0.85, 0.25), p.call(0.5, 0.8)]), color)
		Kind.SLOT:
			draw_rect(Rect2(p.call(0.18, 0.18), Vector2(s * 0.64, s * 0.64)), color, false, w)
		Kind.DOT:
			draw_circle(p.call(0.5, 0.5), s * 0.28, color)
		Kind.HOME:  # casa
			draw_polyline(PackedVector2Array([p.call(0.08, 0.5), p.call(0.5, 0.12), p.call(0.92, 0.5)]), color, w, true)
			draw_polyline(PackedVector2Array([p.call(0.2, 0.44), p.call(0.2, 0.88), p.call(0.8, 0.88), p.call(0.8, 0.44)]), color, w, true)
			draw_line(p.call(0.5, 0.88), p.call(0.5, 0.62), color, w * 1.4, true)
		Kind.COMPANY:  # maleta
			draw_rect(Rect2(p.call(0.1, 0.34), Vector2(s * 0.8, s * 0.5)), color, false, w)
			draw_polyline(PackedVector2Array([p.call(0.34, 0.34), p.call(0.34, 0.16), p.call(0.66, 0.16), p.call(0.66, 0.34)]), color, w, true)
			draw_line(p.call(0.1, 0.56), p.call(0.9, 0.56), color, w, true)
		Kind.PEOPLE:  # duas pessoas
			draw_circle(p.call(0.36, 0.3), s * 0.16, color)
			draw_arc(p.call(0.36, 0.88), s * 0.27, PI, TAU, 24, color, w * 1.2, true)
			draw_arc(p.call(0.7, 0.36), s * 0.12, 0.0, TAU, 24, color, w * 0.8, true)
			draw_arc(p.call(0.72, 0.88), s * 0.22, PI * 1.35, TAU, 24, color, w, true)
		Kind.ENGINEERING:  # engrenagem
			draw_arc(p.call(0.5, 0.5), s * 0.26, 0.0, TAU, 32, color, w * 1.2, true)
			for i in 8:
				var ray := Vector2.from_angle(TAU * i / 8.0) * s
				draw_line(p.call(0.5, 0.5) + ray * 0.3, p.call(0.5, 0.5) + ray * 0.44, color, w * 1.2, true)
		Kind.GARAGE:  # portão
			draw_polyline(PackedVector2Array([p.call(0.1, 0.9), p.call(0.1, 0.36), p.call(0.5, 0.12), p.call(0.9, 0.36), p.call(0.9, 0.9)]), color, w, true)
			for y: float in [0.5, 0.68, 0.86]:
				draw_line(p.call(0.26, y), p.call(0.74, y), color, w, true)
		Kind.MARKET:  # etiqueta de preço
			draw_polyline(PackedVector2Array([p.call(0.12, 0.12), p.call(0.52, 0.12), p.call(0.9, 0.5), p.call(0.5, 0.9), p.call(0.12, 0.52), p.call(0.12, 0.12)]), color, w, true)
			draw_circle(p.call(0.33, 0.33), w * 0.9, color)
		Kind.COMPETITION:  # bandeira quadriculada
			draw_line(p.call(0.16, 0.08), p.call(0.16, 0.94), color, w, true)
			draw_rect(Rect2(p.call(0.16, 0.12), Vector2(s * 0.72, s * 0.48)), color, false, w * 0.7)
			for i in 6:
				if (i + i / 3) % 2 == 0:
					draw_rect(Rect2(p.call(0.16 + 0.24 * (i % 3), 0.12 + 0.24 * (i / 3)), Vector2(s, s) * 0.24), color)
		Kind.ANALYSIS:  # barras
			draw_line(p.call(0.08, 0.9), p.call(0.92, 0.9), color, w, true)
			for bar: Array in [[0.16, 0.56], [0.42, 0.34], [0.68, 0.14]]:
				draw_rect(Rect2(p.call(bar[0], bar[1]), Vector2(s * 0.16, s * (0.9 - bar[1]))), color)
