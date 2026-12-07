extends Control

const Geometry := preload("res://tests/experiments/circuit_designer/circuit_geometry.gd")
const SECTOR_COLORS := [Color("#62e5bd"), Color("#5cb8ff"), Color("#a491ff"), Color("#ffac7c"), Color("#f3df79")]
const PIT_COLOR := Color("#ff8db7")
const INK := Color("#101720")
const PAPER := Color("#edf4fc")
const MUTED := Color("#a3b5c9")
const CAR_COUNT := 32
const GRAPHIC_STEPS_PER_SECTOR := 120

var _track: Geometry
var _bounds: Rect2
var _lines: Array[PackedVector2Array]
var _distances := PackedInt64Array()
var _zoom := 1.0
var _show_controls := false


func _ready() -> void:
	clip_contents = true
	resized.connect(queue_redraw)


func update_track(track: Geometry) -> void:
	_track = track
	_lines.clear()
	var ends := track.sector_ends_mm()
	_bounds = Rect2(_xy(track.pose_at(0)), Vector2.ZERO)
	var start := 0
	for end in ends:
		var line := PackedVector2Array()
		for j in range(GRAPHIC_STEPS_PER_SECTOR + 1):
			@warning_ignore("integer_division")
			var xy := _xy(track.pose_at(start + (end - start) * j / GRAPHIC_STEPS_PER_SECTOR))
			line.append(xy)
			_bounds = _bounds.expand(xy)
		_lines.append(line)
		start = end
	for point in track.pit_line():
		_bounds = _bounds.expand(point)
	queue_redraw()


func set_distances(distances_mm: PackedInt64Array) -> void:
	_distances = distances_mm.slice(0, CAR_COUNT)
	queue_redraw()


func set_zoom(value: float) -> void:
	_zoom = value
	queue_redraw()


func show_controls(enabled: bool) -> void:
	_show_controls = enabled
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#111922"))
	for x in range(0, int(size.x), 32):
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color("#1b2632"))
	for y in range(0, int(size.y), 32):
		draw_line(Vector2(0, y), Vector2(size.x, y), Color("#1b2632"))
	if _track == null:
		return

	var available := (size - Vector2(140, 165)).max(Vector2.ONE)
	var scale_m := minf(available.x / maxf(_bounds.size.x, 1.0),
		available.y / maxf(_bounds.size.y, 1.0)) * _zoom
	var transform := Transform2D(Vector2(scale_m, 0), Vector2(0, scale_m),
		size * Vector2(0.5, 0.52) - _bounds.get_center() * scale_m)
	_draw_track(transform)
	_draw_cars(transform)
	if _show_controls:
		var controls := _track.controls()
		for i in range(controls.size()):
			var pixel := transform * controls[i]
			draw_circle(pixel, 4.0, PAPER)
			_tag(pixel + Vector2(11, -16), "P%d" % i, PAPER, 10)
	_draw_scale(scale_m)


func _draw_track(transform: Transform2D) -> void:
	for line in _lines:
		draw_polyline(transform * line, Color("#324153"), 22, true)
	for i in range(_lines.size()):
		draw_polyline(transform * _lines[i], SECTOR_COLORS[i], 13, true)

	var pit := transform * _track.pit_line()
	for i in range(pit.size() - 1):
		draw_dashed_line(pit[i], pit[i + 1], PIT_COLOR, 3, 7, true, true)
	draw_circle(pit[0], 4, PIT_COLOR)
	draw_circle(pit[-1], 4, PIT_COLOR)
	_tag(pit[0] + Vector2(-8, -45), "ENTRADA", PIT_COLOR, 10)
	_tag(pit[-1] + Vector2(8, -45), "SAÍDA", PIT_COLOR, 10)
	_tag((pit[1] + pit[-2]) * 0.5 + Vector2(0, 15), "BOXES", PIT_COLOR, 11)

	var ends := _track.sector_ends_mm()
	var start := 0
	for i in range(ends.size()):
		var finish := ends[i]
		var edge := _track.pose_at(start)
		var normal := Vector2.from_angle(edge.z).orthogonal()
		var pixel := transform * _xy(edge)
		if i == 0:
			for square in range(8):
				var direction := Vector2.from_angle(edge.z)
				draw_set_transform(pixel + normal * (square - 3.5) * 3.0, direction.angle())
				draw_rect(Rect2(-4, -1.5, 4, 3), PAPER if square % 2 == 0 else INK)
				draw_rect(Rect2(0, -1.5, 4, 3), INK if square % 2 == 0 else PAPER)
			draw_set_transform(Vector2.ZERO)
			_tag(pixel + normal * 43, "LARGADA / CHEGADA", PAPER, 11)
		else:
			draw_line(pixel - normal * 11, pixel + normal * 11, PAPER, 2, true)
		@warning_ignore("integer_division")
		var middle := _track.pose_at(start + (finish - start) / 2)
		var along := Vector2.from_angle(middle.z)
		pixel = transform * _xy(middle)
		var arrow := pixel + along.orthogonal() * 14
		draw_polyline(PackedVector2Array([
			arrow - along * 5 - along.orthogonal() * 4, arrow + along * 4,
			arrow - along * 5 + along.orthogonal() * 4,
		]), SECTOR_COLORS[i], 2, true)
		_tag(pixel + along.orthogonal() * 30, "S%d" % (i + 1), SECTOR_COLORS[i], 12)
		start = finish


func _draw_cars(transform: Transform2D) -> void:
	for i in range(_distances.size()):
		var pose := _track.pose_at(_distances[i])
		var pixel := transform * _xy(pose)
		draw_set_transform(pixel, pose.z)
		var silhouette := PackedVector2Array([Vector2(8, 0), Vector2(1, 5), Vector2(-7, 5),
			Vector2(-9, 0), Vector2(-7, -5), Vector2(1, -5)])
		draw_colored_polygon(silhouette, PAPER)
		draw_line(Vector2(0, -4), Vector2(0, 4), INK, 2, true)
		draw_set_transform(Vector2.ZERO)
		_tag(pixel - Vector2.from_angle(pose.z).orthogonal() * 18, "%02d" % (i + 1), PAPER, 10)


func _draw_scale(scale_m: float) -> void:
	var length := 100.0 * scale_m
	var origin := Vector2(24, size.y - 24)
	draw_line(origin, origin + Vector2(length, 0), MUTED, 2)
	for x in [0.0, length]:
		draw_line(origin + Vector2(x, -4), origin + Vector2(x, 4), MUTED, 2)
	draw_string(ThemeDB.fallback_font, origin + Vector2(0, -10), "100 m",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)


func _tag(at: Vector2, text: String, color: Color, font_size: int) -> void:
	var font := ThemeDB.fallback_font
	var dimensions := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var corner := at - Vector2(dimensions.x * 0.5, dimensions.y * 0.5)
	draw_rect(Rect2(corner - Vector2(5, 2), dimensions + Vector2(10, 4)), INK)
	draw_string(font, corner + Vector2(0, font.get_ascent(font_size)), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func _xy(pose: Vector3) -> Vector2:
	return Vector2(pose.x, pose.y)
