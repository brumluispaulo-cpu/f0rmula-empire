extends Control
## VIS-LAB-003 — vista 2D superior, como o GDD descreve a corrida ("Corrida 2D
## superior, 5 setores, boxes e sentido, pontos coloridos/número, zoom"). Serve de
## LINHA DE BASE de custo e de legibilidade para as vistas 3D. Só lê o relógio.

const Assets := preload("res://tests/experiments/vis_race_rendering/race_assets.gd")
const RaceTrack := preload("res://tests/experiments/vis_race_rendering/race_track.gd")
const RaceClock := preload("res://tests/experiments/vis_race_rendering/race_clock.gd")
const RaceScenery := preload("res://tests/experiments/vis_race_rendering/race_scenery.gd")

const DOT_RADIUS := 9.0
const BG := Color("#111827")  # tema escuro do GDD

var track: RaceTrack
var clock: RaceClock
var count := 0
var data: Array[Vector4] = []
var leader := -1
var _poly := PackedVector2Array()
var _sector_polys: Array[PackedVector2Array] = []
var _font: Font


func setup(p_track: RaceTrack, p_clock: RaceClock, p_count: int) -> void:
	track = p_track
	clock = p_clock
	count = p_count
	data = Assets.car_data(count)
	_font = ThemeDB.fallback_font
	_sector_polys.clear()
	for i in RaceTrack.SECTOR_ENDS.size():
		_sector_polys.append(PackedVector2Array())
	for k in range(0, track.sample_count(), 4):
		var sec := track.sector_of(k * RaceTrack.DS)
		_sector_polys[sec].append(track.points[k])
	for i in _sector_polys.size():  # fecha cada trecho no início do seguinte
		_sector_polys[i].append(_sector_polys[(i + 1) % _sector_polys.size()][0])


func _xf() -> Transform2D:
	var r := track.bounds()
	var k := minf(size.x / r.size.x, size.y / r.size.y) * 0.96
	var off := size / 2.0 - r.get_center() * k
	return Transform2D(0.0, Vector2(k, k), 0.0, off)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	if track == null:
		return
	var xf := _xf()
	var w := maxf(RaceTrack.WIDTH * xf.get_scale().x, 4.0)
	draw_polyline(xf * track.pit_polyline(), Color(0.35, 0.37, 0.42), w * 0.6)
	for i in _sector_polys.size():
		draw_polyline(xf * _sector_polys[i], RaceScenery.SECTOR_COLORS[i].darkened(0.25), w, true)
	var start: Vector2 = xf * (track.frame_at(0.0, RaceTrack.WIDTH)["pos"] as Vector2)
	var start2: Vector2 = xf * (track.frame_at(0.0, -RaceTrack.WIDTH)["pos"] as Vector2)
	draw_line(start, start2, Color.WHITE, 3.0)
	if clock == null or clock.curr.is_empty():
		return
	for i in count:
		var st := clock.render_state(i)
		var p: Vector2 = xf * (track.frame_at(st.x, st.y)["pos"] as Vector2)
		var pal := Assets.team_palette(int(data[i].w))
		draw_circle(p, DOT_RADIUS, pal[0])
		draw_arc(p, DOT_RADIUS, 0.0, TAU, 20, Color.WHITE if i == leader else Color(0.05, 0.05, 0.05), 2.0)
		var txt := str(int(data[i].y))
		var tw := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 11).x
		draw_string_outline(_font, p + Vector2(-tw / 2.0, 4.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color.BLACK)
		draw_string(_font, p + Vector2(-tw / 2.0, 4.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
