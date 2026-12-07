extends Control
## Prévia 2D abstrata da identidade (DEV-006 §4): símbolo (geometria original
## simples, pela `geometryKey` do catálogo) e/ou faixa de pintura (pelo
## `patternKey`), nas cores escolhidas. Não é carro funcional nem copia marcas:
## só formas geométricas desenhadas por código, sem ativos de terceiros.
## Contorno neutro sempre visível, para a forma ser legível com qualquer cor.

const Tokens := preload("res://ui/theme/ui_tokens.gd")

enum Mode { SYMBOL, LIVERY }

var mode: Mode = Mode.SYMBOL:
	set(v):
		mode = v
		queue_redraw()
var key: String = "":
	set(v):
		key = v
		queue_redraw()
var primary: Color = Tokens.MUTED_TEXT:
	set(v):
		primary = v
		queue_redraw()
var secondary: Color = Tokens.SURFACE_ELEVATED:
	set(v):
		secondary = v
		queue_redraw()


func _init(preview_mode: Mode = Mode.SYMBOL, size_px: Vector2 = Vector2(72, 72)) -> void:
	mode = preview_mode
	custom_minimum_size = size_px
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Cor a partir de "#RRGGBB" válido; inválido/nulo -> cor neutra.
static func color_or(hex: Variant, fallback: Color) -> Color:
	if typeof(hex) == TYPE_STRING and (hex as String).length() == 7 and Color.html_is_valid(hex):
		return Color.html(hex)
	return fallback


func _draw() -> void:
	if mode == Mode.LIVERY:
		_draw_livery()
	else:
		_draw_symbol()


func _draw_symbol() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.42
	draw_circle(c, r * 1.12, secondary)
	var pts := _shape_points(key, c, r)
	if pts.size() >= 3:
		draw_colored_polygon(pts, primary)
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, Tokens.TEXT, 2.0, true)
	draw_arc(c, r * 1.12, 0, TAU, 48, Tokens.BORDER, 2.0, true)


func _shape_points(shape: String, c: Vector2, r: float) -> PackedVector2Array:
	match shape:
		"diamond":
			return PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.7, 0), c + Vector2(0, r), c + Vector2(-r * 0.7, 0)])
		"hexagon":
			return _regular(c, r * 0.9, 6, 0.0)
		"orbit":
			return _regular(c, r * 0.8, 20, 0.0)
		"chevron":
			return PackedVector2Array([c + Vector2(-r, -r * 0.4), c + Vector2(0, r * 0.3), c + Vector2(r, -r * 0.4),
					c + Vector2(r, r * 0.2), c + Vector2(0, r * 0.9), c + Vector2(-r, r * 0.2)])
		"wing":
			return PackedVector2Array([c + Vector2(-r, r * 0.3), c + Vector2(r * 0.9, -r * 0.6), c + Vector2(r * 0.4, r * 0.1),
					c + Vector2(r, r * 0.5), c + Vector2(-r * 0.3, r * 0.6)])
		"bolt":
			return PackedVector2Array([c + Vector2(r * 0.2, -r), c + Vector2(-r * 0.5, r * 0.15), c + Vector2(0, r * 0.15),
					c + Vector2(-r * 0.2, r), c + Vector2(r * 0.5, -r * 0.15), c + Vector2(0, -r * 0.15)])
		"shield":
			return PackedVector2Array([c + Vector2(-r * 0.8, -r * 0.8), c + Vector2(r * 0.8, -r * 0.8), c + Vector2(r * 0.8, 0),
					c + Vector2(0, r), c + Vector2(-r * 0.8, 0)])
		"apex":
			return _regular(c, r, 3, -PI / 2.0)
	return PackedVector2Array()


static func _regular(c: Vector2, r: float, n: int, start: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := start + TAU * i / n
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


## Faixa retangular abstrata com o padrão da pintura (não é um carro).
func _draw_livery() -> void:
	var rect := Rect2(Vector2(4, size.y * 0.2), Vector2(size.x - 8, size.y * 0.6))
	draw_rect(rect, primary)
	match key:
		"stripe":
			draw_rect(Rect2(rect.position + Vector2(0, rect.size.y * 0.4), Vector2(rect.size.x, rect.size.y * 0.2)), secondary)
		"diagonal":
			draw_colored_polygon(PackedVector2Array([rect.position + Vector2(rect.size.x * 0.35, 0),
					rect.position + Vector2(rect.size.x * 0.55, 0), rect.position + Vector2(rect.size.x * 0.4, rect.size.y),
					rect.position + Vector2(rect.size.x * 0.2, rect.size.y)]), secondary)
		"split":
			draw_rect(Rect2(rect.position + Vector2(rect.size.x / 2.0, 0), Vector2(rect.size.x / 2.0, rect.size.y)), secondary)
	draw_rect(rect, Tokens.TEXT, false, 2.0)
