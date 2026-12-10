extends RefCounted
## VIS-LAB-003 (2D) — movimentação EXPERIMENTAL para alimentar o mapa. Não é o
## motor de corrida, não tem física nem regra oficial: só gera posições
## plausíveis. Passo fixo de 0,5 s e PRNG próprio com semente: o estado depende
## só da semente, do circuito e do número de passos, nunca do FPS nem da
## velocidade de reprodução. A apresentação lê cópias (snapshot).
##
## Cada carro segue o perfil de velocidade da categoria × um fator próprio. Ao
## alcançar outro carro, passa com probabilidade fixa por passo; senão acompanha.
## Cada carro faz uma parada experimental: entra na pit lane na passagem
## `pit_pass` pela entrada do box, anda a 80 km/h, para STOP_TICKS passos e sai.

const MapCircuit := preload("res://tests/experiments/vis_race_rendering/map2d/map_circuit.gd")

const DT := 0.5
const NOISE := 0.004
const GAP_FOLLOW := 10.0  # m
const PASS_CHANCE := 0.12  # por passo, quando mais rápido e colado
const GRID_GAP := 6.0  # m entre carros no grid
const STOP_TICKS := 12  # 6 s parado (experimental)
const GARAGE_FIRST := 0.18  # fração da janela do box da primeira garagem
const GARAGE_LAST := 0.82  # e da última (garagens distribuídas por equipe)
const CARS_PER_TEAM := 2
const LANE_TRACK := 0
const LANE_PIT := 1

var circuit: MapCircuit
var profile := PackedFloat32Array()
var count := 0
var tick := 0
var s := PackedFloat64Array()  # distância total desde a linha (m)
var v := PackedFloat64Array()
var lane := PackedByteArray()  # LANE_TRACK ou LANE_PIT
var stop_left := PackedInt32Array()  # passos restantes parado (-1 = ainda não parou)
var pit_pass := PackedInt32Array()  # passagem pela entrada em que o carro para (-1 = já parou)
var skill := PackedFloat64Array()
var _rng := RandomNumberGenerator.new()


func _init(p_circuit: MapCircuit, category: String, car_count: int, seed_value: int, first_pit_pass := 1) -> void:
	circuit = p_circuit
	profile = circuit.speed_profile(category)
	count = car_count
	_rng.seed = seed_value
	_rng.state = seed_value
	s.resize(count)
	v.resize(count)
	skill.resize(count)
	lane.resize(count)
	stop_left.resize(count)
	pit_pass.resize(count)
	for i in count:
		s[i] = -(i + 1) * GRID_GAP
		v[i] = 0.0
		lane[i] = LANE_TRACK
		stop_left[i] = -1
		skill[i] = 0.955 + 0.045 * _rng.randf()
		pit_pass[i] = first_pit_pass + _rng.randi_range(0, 2)


## Ordem de corrida: maior distância primeiro; empate pelo índice (estável).
func order() -> PackedInt32Array:
	var idx: Array[int] = []
	for i in count:
		idx.append(i)
	idx.sort_custom(func(a: int, b: int) -> bool: return s[a] > s[b] or (s[a] == s[b] and a < b))
	return PackedInt32Array(idx)


func _passes(x: float) -> int:
	return int(floorf((x - circuit.pit_entry) / circuit.length))


func step() -> void:
	var ord := order()
	var n := circuit.sample_count()
	var new_v := PackedFloat64Array()
	new_v.resize(count)
	var ahead := -1  # último carro na pista visto na ordem (o da frente)
	for rank in ord.size():
		var i := ord[rank]
		var noise := _rng.randf_range(-NOISE, NOISE)  # sorteio sempre consumido: sequência fixa
		var roll := _rng.randf()
		if lane[i] == LANE_PIT:
			new_v[i] = _pit_speed(i)
			continue
		var k := int(floorf(circuit.wrap_s(s[i]) / MapCircuit.DS)) % n
		var target := profile[k] * skill[i] * (1.0 + noise)
		var nv := v[i] + clampf(target - v[i], -36.0 * DT, 12.0 * DT)
		if ahead >= 0:
			var gap := s[ahead] - s[i]
			if gap < GAP_FOLLOW and nv > v[ahead] and roll > PASS_CHANCE:
				nv = minf(nv, v[ahead])
		new_v[i] = maxf(nv, 0.0)
		ahead = i
	for i in count:
		var s_old := s[i]
		if lane[i] == LANE_PIT and stop_left[i] > 0:
			stop_left[i] -= 1
			v[i] = 0.0
			continue
		var s_new := s_old + (v[i] + new_v[i]) * 0.5 * DT
		if lane[i] == LANE_PIT:
			var u_old := circuit.pit_u(s_old)
			var u_stop := circuit.pit_window() * garage_at(i)
			if stop_left[i] == -1 and u_old < u_stop and fposmod(s_new - circuit.pit_entry, circuit.length) >= u_stop:
				s_new = s_old + (u_stop - u_old)  # para exatamente na garagem
				stop_left[i] = STOP_TICKS
				new_v[i] = 0.0
			elif circuit.pit_u(s_new) < 0.0:
				lane[i] = LANE_TRACK  # saiu da janela: volta à pista
				stop_left[i] = -1
		elif pit_pass[i] >= 0 and _passes(s_new) > _passes(s_old) and _passes(s_new) == pit_pass[i]:
			lane[i] = LANE_PIT
			pit_pass[i] = -1
			new_v[i] = minf(new_v[i], MapCircuit.PIT_SPEED)
		s[i] = s_new
		v[i] = new_v[i]
	tick += 1


## Garagem do carro i como fração da janela do box (uma por equipe).
func garage_at(i: int) -> float:
	var teams := maxi(1, ceili(float(count) / CARS_PER_TEAM))
	var team := i / CARS_PER_TEAM
	return GARAGE_FIRST + (GARAGE_LAST - GARAGE_FIRST) * (float(team) / maxf(1.0, teams - 1.0))


func _pit_speed(i: int) -> float:
	if stop_left[i] > 0:
		return 0.0
	return minf(v[i] + 6.0 * DT, MapCircuit.PIT_SPEED)


## Cópia independente do estado para a apresentação.
func snapshot() -> Dictionary:
	return {"tick": tick, "s": s.duplicate(), "lane": lane.duplicate(), "order": order()}


## SHA-256 do estado completo (posições, velocidades, box, PRNG e passo).
func state_hash() -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(s.to_byte_array())
	h.update(v.to_byte_array())
	h.update(lane)
	h.update(stop_left.to_byte_array())
	h.update(pit_pass.to_byte_array())
	h.update(PackedInt64Array([tick, _rng.state]).to_byte_array())
	return h.finish().hex_encode()


func laps_of(i: int) -> int:
	return int(floorf(s[i] / circuit.length))
