extends RefCounted
## VIS-LAB-003 — circuito EXPERIMENTAL de geometria original (não é um dos 49
## circuitos do ART-008 nem reproduz circuito real). Só dados: linha central
## amostrada a cada metro, curvatura, cinco setores, reta dos boxes e um perfil
## de velocidade experimental por categoria. Nada aqui é regra do GDD.

## Pontos de controle (m) no plano XZ do Godot, sentido de percurso 0 -> 1 -> ...
const CONTROL_POINTS: Array[Vector2] = [
	Vector2(0, 0), Vector2(420, 0), Vector2(560, -30), Vector2(610, -130), Vector2(560, -230),
	Vector2(470, -250), Vector2(400, -320), Vector2(420, -430), Vector2(520, -470), Vector2(640, -430),
	Vector2(720, -470), Vector2(760, -560), Vector2(700, -650), Vector2(560, -680), Vector2(380, -650),
	Vector2(250, -560), Vector2(170, -450), Vector2(60, -420), Vector2(-60, -470), Vector2(-180, -430),
	Vector2(-230, -330), Vector2(-170, -240), Vector2(-260, -170), Vector2(-330, -80), Vector2(-280, 0),
	Vector2(-150, 0),
]
const SAMPLES_PER_SPAN := 40
const DS := 1.0  # espaçamento da reamostragem (m)
const WIDTH := 12.0  # largura da pista (m)
## Fim de cada setor como fração da volta (5 setores, conforme o GDD).
const SECTOR_ENDS: Array[float] = [0.2, 0.4, 0.6, 0.8, 1.0]
## Reta dos boxes: paralela à reta principal, por fora (z > 0).
const PIT_X0 := -170.0
const PIT_X1 := 400.0
const PIT_OFFSET := 26.0

## Perfis EXPERIMENTAIS por categoria (não são parâmetros do GDD): velocidade
## máxima (m/s), aceleração lateral (m/s²), frenagem e aceleração (m/s²).
const PROFILES := {
	"bronze": {"vmax": 72.0, "a_lat": 20.0, "a_brake": 24.0, "a_acc": 9.0},
	"silver": {"vmax": 78.0, "a_lat": 24.0, "a_brake": 29.0, "a_acc": 11.0},
	"gold": {"vmax": 85.0, "a_lat": 28.0, "a_brake": 34.0, "a_acc": 13.0},
}

var points := PackedVector2Array()  # centro a cada DS metros
var tangents := PackedVector2Array()
var curvature := PackedFloat32Array()  # 1/m, sinal: + = curva à esquerda
var length := 0.0


func _init() -> void:
	_build()


func _build() -> void:
	var dense := _catmull_rom(CONTROL_POINTS, SAMPLES_PER_SPAN)
	var cum := PackedFloat64Array([0.0])
	for i in range(1, dense.size() + 1):
		cum.append(cum[i - 1] + dense[i - 1].distance_to(dense[i % dense.size()]))
	length = cum[cum.size() - 1]
	var n := int(floorf(length / DS))
	points.resize(n)
	var j := 0
	for k in n:
		var s := k * DS
		while cum[j + 1] < s:
			j += 1
		var t := (s - cum[j]) / (cum[j + 1] - cum[j])
		points[k] = dense[j].lerp(dense[(j + 1) % dense.size()], t)
	length = n * DS  # volta = número inteiro de amostras (a última fecha na primeira)
	tangents.resize(n)
	curvature.resize(n)
	for k in n:
		var a := points[(k - 3 + n) % n]
		var b := points[(k + 3) % n]
		tangents[k] = (b - a).normalized()
	for k in n:
		var t0 := tangents[(k - 4 + n) % n]
		var t1 := tangents[(k + 4) % n]
		curvature[k] = t0.angle_to(t1) / (8.0 * DS)


static func _catmull_rom(p: Array[Vector2], per_span: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		var p0 := p[(i - 1 + n) % n]
		var p1 := p[i]
		var p2 := p[(i + 1) % n]
		var p3 := p[(i + 2) % n]
		var t0 := 0.0
		var t1 := t0 + sqrt(p0.distance_to(p1))
		var t2 := t1 + sqrt(p1.distance_to(p2))
		var t3 := t2 + sqrt(p2.distance_to(p3))
		for k in per_span:
			var t := lerpf(t1, t2, float(k) / per_span)
			var a1 := p0 * ((t1 - t) / (t1 - t0)) + p1 * ((t - t0) / (t1 - t0))
			var a2 := p1 * ((t2 - t) / (t2 - t1)) + p2 * ((t - t1) / (t2 - t1))
			var a3 := p2 * ((t3 - t) / (t3 - t2)) + p3 * ((t - t2) / (t3 - t2))
			var b1 := a1 * ((t2 - t) / (t2 - t0)) + a2 * ((t - t0) / (t2 - t0))
			var b2 := a2 * ((t3 - t) / (t3 - t1)) + a3 * ((t - t1) / (t3 - t1))
			out.append(b1 * ((t2 - t) / (t2 - t1)) + b2 * ((t - t1) / (t2 - t1)))
	return out


func sample_count() -> int:
	return points.size()


## Posição na volta (0..length) a partir da distância total percorrida.
func wrap_s(s: float) -> float:
	return fposmod(s, length)


func sector_of(s: float) -> int:
	var f := wrap_s(s) / length
	for i in SECTOR_ENDS.size():
		if f < SECTOR_ENDS[i]:
			return i
	return SECTOR_ENDS.size() - 1


## Ponto e direção interpolados em s; lateral > 0 = à esquerda do sentido de percurso.
func frame_at(s: float, lateral := 0.0) -> Dictionary:
	var n := points.size()
	var x := wrap_s(s) / DS
	var i := int(floorf(x)) % n
	var f := x - floorf(x)
	var p := points[i].lerp(points[(i + 1) % n], f)
	var t := tangents[i].slerp(tangents[(i + 1) % n], f).normalized()
	var left := Vector2(t.y, -t.x)  # esquerda de (tx, tz) com Y para cima: up × t
	return {"pos": p + left * lateral, "dir": t, "left": left}


## Transform do carro: nariz do GLB em +Z, esquerda em +X, Y para cima.
func transform_at(s: float, lateral: float, height := 0.0) -> Transform3D:
	var fr := frame_at(s, lateral)
	var d: Vector2 = fr["dir"]
	var z := Vector3(d.x, 0.0, d.y)
	var x := Vector3.UP.cross(z)
	var p: Vector2 = fr["pos"]
	return Transform3D(Basis(x, Vector3.UP, z), Vector3(p.x, height, p.y))


## Perfil de velocidade experimental (m/s por amostra): limite por curvatura,
## depois passadas de frenagem (para trás) e aceleração (para frente), na volta
## fechada (duas voltas de cada passada para convergir no fechamento).
func speed_profile(category: String) -> PackedFloat32Array:
	var pr: Dictionary = PROFILES[category]
	var n := points.size()
	var v := PackedFloat32Array()
	v.resize(n)
	for k in n:
		var c := 0.0
		for d in range(-6, 7):
			c = maxf(c, absf(curvature[(k + d + n) % n]))
		v[k] = minf(pr["vmax"], sqrt(pr["a_lat"] / maxf(c, 1e-6)))
	for pass_i in 2:
		for kk in range(n - 1, -1, -1):
			var nxt := v[(kk + 1) % n]
			v[kk] = minf(v[kk], sqrt(nxt * nxt + 2.0 * pr["a_brake"] * DS))
	for pass_i in 2:
		for k in n:
			var prv := v[(k - 1 + n) % n]
			var acc: float = pr["a_acc"] * (1.0 - prv / pr["vmax"]) + 1.0
			v[k] = minf(v[k], sqrt(prv * prv + 2.0 * acc * DS))
	return v


## Pontos da linha central da reta dos boxes (para desenho; os carros não entram).
func pit_polyline() -> PackedVector2Array:
	return PackedVector2Array([Vector2(PIT_X0 - 60, 0), Vector2(PIT_X0, PIT_OFFSET), Vector2(PIT_X1, PIT_OFFSET),
		Vector2(PIT_X1 + 70, 0)])


func bounds() -> Rect2:
	var r := Rect2(points[0], Vector2.ZERO)
	for p in points:
		r = r.expand(p)
	for p in pit_polyline():
		r = r.expand(p)
	return r.grow(WIDTH)
