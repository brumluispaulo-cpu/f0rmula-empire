extends Control
## Ícone geométrico original desenhado com primitivas do Godot (sem fontes,
## imagens ou marcas de terceiros). A fonte padrão embutida não tem glifos como
## ✓ ✕ ▲ (verificado no 4.7.2), por isso os símbolos são desenhados.
## Redesenha somente quando o tipo, a cor ou o tamanho mudam (sem trabalho por frame).

const Tokens := preload("res://ui/theme/ui_tokens.gd")

enum Kind { NONE, INFO, CHECK, WARNING, CROSS, DASH, ARROW_UP, ARROW_DOWN, SLOT, DOT }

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
