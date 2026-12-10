extends RefCounted
## VIS-LAB-003 — movimentação EXPERIMENTAL dos carros (não é o motor de corrida,
## não tem física nem regra oficial). Passo fixo de 0,5 s, como o GDD exige para
## o motor real, e PRNG com semente: o estado depende só da semente e do número
## de passos, nunca do FPS. A apresentação lê cópias (snapshot) e interpola.
##
## Cada carro segue o perfil de velocidade da categoria × um fator próprio, com
## ruído pequeno por passo. Ao alcançar um carro mais lento, desloca-se de lado
## para ultrapassar; sem espaço lateral, acompanha a velocidade do da frente.

const RaceTrack := preload("res://tests/experiments/vis_race_rendering/race_track.gd")

const DT := 0.5
const NOISE := 0.0015
const GAP_FOLLOW := 14.0  # m: distância em que o carro de trás reage
const LANE_OFFSET := 3.5  # m: deslocamento lateral para ultrapassar
const LANE_SPEED := 1.5  # m por passo
const GRID_ROW := 8.0  # m entre filas do grid
const GRID_SIDE := 2.2  # m: deslocamento lateral do grid escalonado

var track: RaceTrack
var profile := PackedFloat32Array()
var count := 0
var tick := 0
var s := PackedFloat64Array()  # distância total desde a linha de largada (m)
var v := PackedFloat64Array()  # m/s
var lat := PackedFloat64Array()  # m, > 0 = esquerda
var lat_target := PackedFloat64Array()
var skill := PackedFloat64Array()
var _rng := RandomNumberGenerator.new()


func _init(p_track: RaceTrack, category: String, car_count: int, seed_value: int) -> void:
	track = p_track
	profile = track.speed_profile(category)
	count = car_count
	_rng.seed = seed_value
	_rng.state = seed_value  # estado explícito: a sequência não depende de nada externo
	s.resize(count)
	v.resize(count)
	lat.resize(count)
	lat_target.resize(count)
	skill.resize(count)
	for i in count:
		# grid escalonado atrás da linha (posição i = ordem de largada)
		s[i] = -GRID_ROW * 0.5 - i * GRID_ROW * 0.5
		lat[i] = GRID_SIDE if i % 2 == 0 else -GRID_SIDE
		lat_target[i] = 0.0
		v[i] = 0.0
		skill[i] = 0.965 + 0.035 * _rng.randf()


## Ordem de corrida: maior distância primeiro; empate pelo índice (estável).
func order() -> PackedInt32Array:
	var idx: Array[int] = []
	for i in count:
		idx.append(i)
	idx.sort_custom(func(a: int, b: int) -> bool: return s[a] > s[b] or (s[a] == s[b] and a < b))
	return PackedInt32Array(idx)


func step() -> void:
	var ord := order()
	var n := track.sample_count()
	var new_v := PackedFloat64Array()
	new_v.resize(count)
	for rank in ord.size():
		var i := ord[rank]
		var k := int(floorf(track.wrap_s(s[i]) / RaceTrack.DS)) % n
		var target := profile[k] * skill[i] * (1.0 + _rng.randf_range(-NOISE, NOISE))
		var a_max: float = 12.0
		var nv := v[i] + clampf(target - v[i], -3.0 * a_max * DT, a_max * DT)
		var desired_lane := 0.0
		if rank > 0:
			var j := ord[rank - 1]
			var gap := s[j] - s[i]
			if gap < GAP_FOLLOW * 2.0:
				desired_lane = lat_target[i]  # mantém a manobra enquanto está perto
			if gap < GAP_FOLLOW and nv > v[j]:
				if absf(lat_target[i]) < 0.1:
					desired_lane = -LANE_OFFSET if lat[j] > 0.0 else LANE_OFFSET
				if absf(lat[i] - lat[j]) < 2.0:
					nv = minf(nv, v[j])  # sem espaço ao lado: acompanha
		lat_target[i] = desired_lane
		new_v[i] = maxf(nv, 0.0)
	for i in count:
		s[i] += (v[i] + new_v[i]) * 0.5 * DT
		v[i] = new_v[i]
		lat[i] += clampf(lat_target[i] - lat[i], -LANE_SPEED, LANE_SPEED)
	tick += 1


## Cópia independente do estado para a apresentação.
func snapshot() -> Dictionary:
	return {"tick": tick, "s": s.duplicate(), "lat": lat.duplicate(), "v": v.duplicate()}


## SHA-256 do estado completo (posições, velocidades, faixas, PRNG e passo).
func state_hash() -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(s.to_byte_array())
	h.update(v.to_byte_array())
	h.update(lat.to_byte_array())
	h.update(lat_target.to_byte_array())
	h.update(PackedInt64Array([tick, _rng.state]).to_byte_array())
	return h.finish().hex_encode()


func laps_of(i: int) -> int:
	return int(floorf(s[i] / track.length))
