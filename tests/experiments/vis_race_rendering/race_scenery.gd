extends RefCounted
## VIS-LAB-003 — cenário EXPERIMENTAL da pista: gramado, asfalto, zebras, linhas
## de borda (a externa na cor do setor, como apoio de leitura do jogo manager),
## linha de largada, reta e garagens dos boxes e uma arquibancada. Tudo numa
## malha com cores por vértice e um material: uma chamada de desenho.

const RaceTrack := preload("res://tests/experiments/vis_race_rendering/race_track.gd")

const STEP := 3.0  # m entre seções do asfalto
const KERB_CURVATURE := 1.0 / 140.0
const KERB_WIDTH := 1.4
const LINE_WIDTH := 0.35
const Y_GROUND := 0.0
const Y_ASPHALT := 0.03
const Y_PAINT := 0.045
const ASPHALT := Color(0.24, 0.25, 0.27)
const PIT_ASPHALT := Color(0.30, 0.31, 0.33)
const GRASS := Color(0.27, 0.42, 0.22)
const WHITE := Color(0.92, 0.92, 0.92)
const KERB_RED := Color(0.78, 0.12, 0.10)
## Setores: cores de apoio (não são da identidade visual aprovada).
const SECTOR_COLORS: Array[Color] = [Color(0.95, 0.75, 0.10), Color(0.20, 0.65, 0.95), Color(0.85, 0.30, 0.85),
	Color(0.30, 0.85, 0.45), Color(0.98, 0.50, 0.15)]

var _st := SurfaceTool.new()


func build(track: RaceTrack) -> ArrayMesh:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ground(track)
	_ribbon(track, -RaceTrack.WIDTH / 2.0, RaceTrack.WIDTH / 2.0, Y_ASPHALT, func(_s: float) -> Color: return ASPHALT)
	var hw := RaceTrack.WIDTH / 2.0
	_ribbon(track, hw - LINE_WIDTH, hw, Y_PAINT, func(_s: float) -> Color: return WHITE)
	_ribbon(track, -hw, -hw + LINE_WIDTH, Y_PAINT,
		func(s: float) -> Color: return SECTOR_COLORS[track.sector_of(s)])
	_kerbs(track)
	_cross_line(track, 0.0, 1.6, WHITE)
	for i in range(RaceTrack.SECTOR_ENDS.size() - 1):
		_cross_line(track, RaceTrack.SECTOR_ENDS[i] * track.length, 0.8, SECTOR_COLORS[i + 1])
	_pit(track)
	_box(Vector3(130, 6, -32), Vector3(420, 12, 10), Color(0.55, 0.57, 0.62))  # arquibancada
	var mesh := _st.commit()
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mesh.surface_set_material(0, mat)
	return mesh


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, normal := Vector3.UP) -> void:
	# a-b na seção atual, c-d na seguinte; normal explícita (sem depender do sentido)
	for p in [a, c, b, b, c, d]:
		_st.set_color(col)
		_st.set_normal(normal)
		_st.add_vertex(p)


func _ground(track: RaceTrack) -> void:
	var r := track.bounds().grow(220.0)
	var y := Y_GROUND
	_quad(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y),
		Vector3(r.position.x, y, r.end.y), Vector3(r.end.x, y, r.end.y), GRASS)


func _ribbon(track: RaceTrack, l0: float, l1: float, y: float, color_at: Callable) -> void:
	var n := int(ceilf(track.length / STEP))
	for k in n:
		var s0 := k * STEP
		var s1 := minf((k + 1) * STEP, track.length)
		_section(track, s0, s1, l0, l1, y, color_at.call(s0))


func _section(track: RaceTrack, s0: float, s1: float, l0: float, l1: float, y: float, col: Color) -> void:
	var a: Vector2 = track.frame_at(s0, l1)["pos"]
	var b: Vector2 = track.frame_at(s0, l0)["pos"]
	var c: Vector2 = track.frame_at(s1, l1)["pos"]
	var d: Vector2 = track.frame_at(s1, l0)["pos"]
	_quad(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y), Vector3(d.x, y, d.y), col)


func _kerbs(track: RaceTrack) -> void:
	var hw := RaceTrack.WIDTH / 2.0
	var n := int(ceilf(track.length / STEP))
	for k in n:
		var s0 := k * STEP
		var i := int(s0 / RaceTrack.DS) % track.sample_count()
		if absf(track.curvature[i]) < KERB_CURVATURE:
			continue
		var col := KERB_RED if k % 2 == 0 else WHITE
		var s1 := minf(s0 + STEP, track.length)
		_section(track, s0, s1, hw, hw + KERB_WIDTH, Y_PAINT, col)
		_section(track, s0, s1, -hw - KERB_WIDTH, -hw, Y_PAINT, col)


func _cross_line(track: RaceTrack, s: float, width: float, col: Color) -> void:
	var hw := RaceTrack.WIDTH / 2.0
	_section(track, s, s + width, -hw, hw, Y_PAINT + 0.002, col)


func _pit(track: RaceTrack) -> void:
	var pl := track.pit_polyline()
	for i in pl.size() - 1:
		var a := pl[i]
		var b := pl[i + 1]
		var dir := (b - a).normalized()
		var left := Vector2(dir.y, -dir.x) * 4.0
		_quad(Vector3(a.x + left.x, Y_ASPHALT, a.y + left.y), Vector3(a.x - left.x, Y_ASPHALT, a.y - left.y),
			Vector3(b.x + left.x, Y_ASPHALT, b.y + left.y), Vector3(b.x - left.x, Y_ASPHALT, b.y - left.y), PIT_ASPHALT)
	# garagens: 16 boxes (um por equipe no maior grid)
	var x0 := RaceTrack.PIT_X0 + 20.0
	var w := (RaceTrack.PIT_X1 - RaceTrack.PIT_X0 - 40.0) / 16.0
	for g in 16:
		var shade := 0.62 if g % 2 == 0 else 0.68
		_box(Vector3(x0 + (g + 0.5) * w, 3.0, RaceTrack.PIT_OFFSET + 10.0), Vector3(w - 1.0, 6.0, 9.0),
			Color(shade, shade, shade + 0.03))


func _box(center: Vector3, size: Vector3, col: Color) -> void:
	var h := size / 2.0
	var c := [center + Vector3(-h.x, -h.y, -h.z), center + Vector3(h.x, -h.y, -h.z), center + Vector3(h.x, h.y, -h.z),
		center + Vector3(-h.x, h.y, -h.z), center + Vector3(-h.x, -h.y, h.z), center + Vector3(h.x, -h.y, h.z),
		center + Vector3(h.x, h.y, h.z), center + Vector3(-h.x, h.y, h.z)]
	var faces := [[0, 3, 2, 1], [4, 5, 6, 7], [0, 4, 7, 3], [1, 2, 6, 5], [3, 7, 6, 2], [0, 1, 5, 4]]
	var normals := [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN]
	for fi in faces.size():
		var f: Array = faces[fi]
		for idx in [f[0], f[1], f[2], f[0], f[2], f[3]]:
			_st.set_color(col)
			_st.set_normal(normals[fi])
			_st.add_vertex(c[idx])
