extends RefCounted
## VIS-LAB-003 (2D) — circuito do mapa: só dados. Linha central amostrada a cada
## metro, 3 ou 5 setores (decisão "setores configuráveis 3 e 5", 08/12/2026),
## pit lane por duas âncoras (entrada e saída, como no LAB-002 e na TSV-M05) e
## perfil de velocidade EXPERIMENTAL por categoria. Nada aqui é regra do GDD nem
## geometria aprovada: a geometria definitiva dos 49 circuitos está pendente.
##
## Coordenadas em metros, eixo y para baixo (tela). "Anti-horário" é o sentido
## visto no mapa.

const DS := 1.0  # espaçamento da reamostragem (m)
const WIDTH := 12.0  # largura nominal (m)
const PIT_RAMP := 70.0  # m de transição entre a pista e a pit lane
const PIT_SPEED := 80.0 / 3.6  # m/s: limite de 80 km/h dos boxes (GDD 024.12)
const VALID_SECTOR_COUNTS: Array[int] = [3, 5]

## Perfis EXPERIMENTAIS (não são parâmetros do GDD): vmax (m/s), aceleração
## lateral, frenagem e aceleração (m/s²).
const PROFILES := {
	"bronze": {"vmax": 72.0, "a_lat": 20.0, "a_brake": 24.0, "a_acc": 9.0},
	"silver": {"vmax": 78.0, "a_lat": 24.0, "a_brake": 29.0, "a_acc": 11.0},
	"gold": {"vmax": 85.0, "a_lat": 28.0, "a_brake": 34.0, "a_acc": 13.0},
}

## Pontos de controle do circuito sintético do VIS-LAB-003 (mesmos números de
## race_track.gd, copiados para que o mapa não dependa dos arquivos 3D).
const SYNTH_POINTS: Array[Vector2] = [
	Vector2(0, 0), Vector2(420, 0), Vector2(560, -30), Vector2(610, -130), Vector2(560, -230),
	Vector2(470, -250), Vector2(400, -320), Vector2(420, -430), Vector2(520, -470), Vector2(640, -430),
	Vector2(720, -470), Vector2(760, -560), Vector2(700, -650), Vector2(560, -680), Vector2(380, -650),
	Vector2(250, -560), Vector2(170, -450), Vector2(60, -420), Vector2(-60, -470), Vector2(-180, -430),
	Vector2(-230, -330), Vector2(-170, -240), Vector2(-260, -170), Vector2(-330, -80), Vector2(-280, 0),
	Vector2(-150, 0),
]

var id := ""
var name := ""
var kind := "road"  # informativo (TSV-V07): road | oval
var source := ""  # de onde vem a geometria (texto para o relatório)
var points := PackedVector2Array()
var tangents := PackedVector2Array()
var curvature := PackedFloat32Array()
var length := 0.0
var sector_ends := PackedFloat64Array()  # fim de cada setor em m (o último = length)
var pit_entry := 0.0  # m na volta
var pit_exit := 0.0  # m na volta (pode ser menor que a entrada: atravessa a linha)
var pit_side := 1.0  # +1 = à esquerda do sentido de percurso
var pit_offset := 30.0
var pit_points := PackedVector2Array()  # pit lane amostrada a cada DS de projeção
var errors: Array[String] = []
var _bounds := Rect2()


## Circuito a partir de uma linha central fechada já densa, limites de setor em
## fração da volta (3 ou 5 valores crescentes, último = 1) e âncoras do box em fração.
static func build(p_id: String, p_name: String, p_kind: String, p_source: String, dense: PackedVector2Array,
		ends_frac: Array, entry_frac: float, exit_frac: float, side: float, offset: float) -> RefCounted:
	var c: RefCounted = load("res://tests/experiments/vis_race_rendering/map2d/map_circuit.gd").new()
	c.id = p_id
	c.name = p_name
	c.kind = p_kind
	c.source = p_source
	c._resample(dense)
	c._set_sectors(ends_frac)
	c.pit_entry = entry_frac * c.length
	c.pit_exit = exit_frac * c.length
	c.pit_side = side
	c.pit_offset = offset
	c._build_pit()
	return c


## 049 Empire Speedway: oval de 4,02 km, anti-horário, quatro curvas, três setores
## (decisão aprovada). Inspirado em Indianápolis (especificação TSV rev. 1.1): retas
## de 1.006 m, retas curtas de 201 m e quatro curvas de 402 m (raio 256 m). As
## proporções vêm dessa descrição textual; a arte ART-008I não foi vetorizada.
## Setores: S1 linha → saída da curva 2; S2 → saída da curva 4; S3 → linha
## (arranjo sugerido na TSV §9). Pit lane por dentro da reta principal.
static func empire_speedway_049() -> RefCounted:
	var straight := 1006.0
	var chute := 201.0
	var turn := 402.0
	var r := turn / (PI / 2.0)
	# Retângulo arredondado. Linha no meio da reta principal (embaixo), sentido
	# anti-horário NA TELA (y para baixo): da esquerda para a direita embaixo, sobe
	# pela direita, volta por cima.
	var hx := straight / 2.0
	var hy := chute / 2.0
	var dense := PackedVector2Array()
	var step := 0.5
	# reta principal, metade final: x de 0 a hx em y = hy + r
	var segs: Array = []
	segs.append(["line", Vector2(0, hy + r), Vector2(hx, hy + r)])
	segs.append(["arc", Vector2(hx, hy), PI / 2.0, 0.0])  # curva 1 (centro, ângulo inicial, final)
	segs.append(["line", Vector2(hx + r, hy), Vector2(hx + r, -hy)])
	segs.append(["arc", Vector2(hx, -hy), 0.0, -PI / 2.0])  # curva 2
	segs.append(["line", Vector2(hx, -hy - r), Vector2(-hx, -hy - r)])
	segs.append(["arc", Vector2(-hx, -hy), -PI / 2.0, -PI])  # curva 3
	segs.append(["line", Vector2(-hx - r, -hy), Vector2(-hx - r, hy)])
	segs.append(["arc", Vector2(-hx, hy), -PI, -3.0 * PI / 2.0])  # curva 4
	segs.append(["line", Vector2(-hx, hy + r), Vector2(0, hy + r)])
	for sg in segs:
		if sg[0] == "line":
			var a: Vector2 = sg[1]
			var b: Vector2 = sg[2]
			var n := int(ceilf(a.distance_to(b) / step))
			for k in n:
				dense.append(a.lerp(b, float(k) / n))
		else:
			var ctr: Vector2 = sg[1]
			var a0: float = sg[2]
			var a1: float = sg[3]
			var n := int(ceilf(absf(a1 - a0) * r / step))
			for k in n:
				var ang := lerpf(a0, a1, float(k) / n)
				dense.append(ctr + Vector2(cos(ang), sin(ang)) * r)
	var total := 2.0 * straight + 2.0 * chute + 4.0 * turn
	var t2_exit := hx + turn + chute + turn
	var t4_exit := t2_exit + straight + turn + chute + turn
	return build("049", "Empire Speedway", "oval",
		"Descrição textual da TSV rev. 1.1 (4,02 km, 4 curvas, anti-horário); arte ART-008I não vetorizada",
		dense, [t2_exit / total, t4_exit / total, 1.0], 1.0 - 420.0 / total, 300.0 / total, 1.0, 34.0)


## Circuito sintético de 3,48 km (geometria original do VIS-LAB-003, não é um
## circuito do catálogo) com 5 setores de extensões desiguais, ou com 3 setores
## (fusão S1+S2 e S4+S5), para comparar a mesma pista nas duas configurações.
static func synthetic(sector_count: int) -> RefCounted:
	var ends: Array = [0.17, 0.36, 0.58, 0.79, 1.0] if sector_count == 5 else [0.36, 0.58, 1.0]
	if sector_count != 3 and sector_count != 5:
		ends = [0.25, 0.5, 0.75, 1.0]  # inválido de propósito: o build registra o erro
	return build("SYN-%d" % sector_count, "Circuito sintético VIS-LAB-003", "road",
		"Geometria original do VIS-LAB-003 (race_track.gd), fora do catálogo", catmull_rom(SYNTH_POINTS, 40),
		ends, 0.94, 0.09, -1.0, 26.0)


static func catmull_rom(p: Array[Vector2], per_span: int) -> PackedVector2Array:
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


func _resample(dense: PackedVector2Array) -> void:
	var cum := PackedFloat64Array([0.0])
	for i in range(1, dense.size() + 1):
		cum.append(cum[i - 1] + dense[i - 1].distance_to(dense[i % dense.size()]))
	var total := cum[cum.size() - 1]
	var n := int(floorf(total / DS))
	points.resize(n)
	var j := 0
	for k in n:
		var s := k * DS
		while cum[j + 1] < s:
			j += 1
		var t := (s - cum[j]) / (cum[j + 1] - cum[j])
		points[k] = dense[j].lerp(dense[(j + 1) % dense.size()], t)
	length = n * DS
	tangents.resize(n)
	curvature.resize(n)
	for k in n:
		tangents[k] = (points[(k + 3) % n] - points[(k - 3 + n) % n]).normalized()
	for k in n:
		curvature[k] = tangents[(k - 4 + n) % n].angle_to(tangents[(k + 4) % n]) / (8.0 * DS)


## Aceita exclusivamente 3 ou 5 limites crescentes, o último igual à volta.
func _set_sectors(ends_frac: Array) -> void:
	sector_ends.clear()
	if not VALID_SECTOR_COUNTS.has(ends_frac.size()):
		errors.append("quantidade de setores inválida: %d (aceitos: 3 ou 5)" % ends_frac.size())
		return
	var last := 0.0
	for f in ends_frac:
		var ff := float(f)
		if ff <= last or ff > 1.0:
			errors.append("limites de setor fora de ordem")
			sector_ends.clear()
			return
		last = ff
		sector_ends.append(ff * length)
	if not is_equal_approx(last, 1.0):
		errors.append("o último setor deve terminar na linha")
		sector_ends.clear()
		return
	sector_ends[sector_ends.size() - 1] = length


func is_valid() -> bool:
	return errors.is_empty()


func sector_count() -> int:
	return sector_ends.size()


func sample_count() -> int:
	return points.size()


func wrap_s(s: float) -> float:
	return fposmod(s, length)


func sector_of(s: float) -> int:
	var x := wrap_s(s)
	for i in sector_ends.size():
		if x < sector_ends[i]:
			return i
	return sector_ends.size() - 1


func sector_start(i: int) -> float:
	return 0.0 if i == 0 else sector_ends[i - 1]


## Centro da pista em s (interpolado) e tangente.
func point_at(s: float) -> Vector2:
	var n := points.size()
	var x := wrap_s(s) / DS
	var i := int(floorf(x)) % n
	return points[i].lerp(points[(i + 1) % n], x - floorf(x))


func tangent_at(s: float) -> Vector2:
	var n := points.size()
	var i := int(floorf(wrap_s(s) / DS)) % n
	return tangents[i]


## Normal à esquerda do sentido de percurso, na tela (y para baixo).
func left_at(s: float) -> Vector2:
	var t := tangent_at(s)
	return Vector2(t.y, -t.x)


## Extensão da janela do box medida na volta (entrada → saída, atravessando a linha).
func pit_window() -> float:
	return fposmod(pit_exit - pit_entry, length)


## Distância desde a entrada do box, ou -1 se s está fora da janela.
func pit_u(s: float) -> float:
	var u := fposmod(s - pit_entry, length)
	return u if u <= pit_window() else -1.0


## Pit lane como projeção monotônica sobre a pista: a cada metro da janela, um
## ponto deslocado para o lado do box, com rampas de entrada e saída.
func _build_pit() -> void:
	pit_points.clear()
	var w := pit_window()
	var n := int(floorf(w / DS))
	for k in n + 1:
		var u := k * DS
		var ramp := clampf(minf(u, w - u) / PIT_RAMP, 0.0, 1.0)
		ramp = ramp * ramp * (3.0 - 2.0 * ramp)
		var s := pit_entry + u
		pit_points.append(point_at(s) + left_at(s) * pit_side * pit_offset * ramp)


## Posição no mapa: na pista, ou na pit lane se in_pit e dentro da janela.
func map_point(s: float, in_pit: bool) -> Vector2:
	if in_pit:
		var u := pit_u(s)
		if u >= 0.0:
			var x := u / DS
			var i := mini(int(floorf(x)), pit_points.size() - 1)
			var j := mini(i + 1, pit_points.size() - 1)
			return pit_points[i].lerp(pit_points[j], x - floorf(x))
	return point_at(s)


## Área com sinal na convenção matemática (y para cima): > 0 = anti-horário no mapa.
func signed_area_ccw() -> float:
	var a := 0.0
	var n := points.size()
	for k in n:
		var p := points[k]
		var q := points[(k + 1) % n]
		a += p.x * (-q.y) - q.x * (-p.y)
	return a * 0.5


## Perfil de velocidade experimental (m/s por amostra): limite por curvatura,
## passadas de frenagem e de aceleração na volta fechada.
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


## Limites do desenho (calculados uma vez: a câmera do mapa consulta a cada carro).
func bounds() -> Rect2:
	if _bounds.has_area():
		return _bounds
	var r := Rect2(points[0], Vector2.ZERO)
	for p in points:
		r = r.expand(p)
	for p in pit_points:
		r = r.expand(p)
	_bounds = r.grow(WIDTH * 2.0)
	return _bounds
