extends RefCounted
## VIS-LAB-003 (2D) — relógio da apresentação. Converte tempo real em passos
## inteiros da simulação (0,5 s simulado cada). A simulação nunca recebe o delta
## do quadro: só "dê N passos". Velocidades 1x/2x/4x/8x mudam quantos passos por
## segundo real, não o passo. Se a renderização atrasar, no máximo
## MAX_STEPS_PER_FRAME passos por quadro; o excesso de tempo real é descartado
## (a corrida fica visualmente mais lenta, o resultado não muda).

const MapSim := preload("res://tests/experiments/vis_race_rendering/map2d/map_sim.gd")

const SPEEDS: Array[float] = [1.0, 2.0, 4.0, 8.0]
const MAX_STEPS_PER_FRAME := 8
const DT_US := 500000  # passo da simulação em µs

var time_scale := 1.0
var paused := false
var acc_us := 0  # tempo acumulado em µs inteiros: sem deriva de ponto flutuante
var dropped_seconds := 0.0
var prev := {}
var curr := {}


func reset(sim: MapSim) -> void:
	acc_us = 0
	dropped_seconds = 0.0
	curr = sim.snapshot()
	prev = curr


func set_speed(x: float) -> void:
	assert(SPEEDS.has(x), "velocidade fora de 1x/2x/4x/8x")
	time_scale = x


## Avança `real_dt` segundos reais; devolve quantos passos foram dados.
func advance(sim: MapSim, real_dt: float) -> int:
	if paused:
		return 0
	acc_us += int(roundf(real_dt * 1e6)) * int(time_scale)
	var due := acc_us / DT_US
	var steps := mini(due, MAX_STEPS_PER_FRAME)
	for i in steps:
		if i == steps - 1:
			prev = sim.snapshot()
		sim.step()
	acc_us -= steps * DT_US
	if due > steps:
		dropped_seconds += (due - steps) * MapSim.DT
		acc_us -= (due - steps) * DT_US
	if steps > 0:
		curr = sim.snapshot()
	return steps


func alpha() -> float:
	return clampf(float(acc_us) / DT_US, 0.0, 1.0)


## Distância interpolada do carro i (só leitura dos snapshots).
func s_of(i: int) -> float:
	var s0: PackedFloat64Array = prev["s"]
	var s1: PackedFloat64Array = curr["s"]
	return lerpf(s0[i], s1[i], alpha())


func in_pit(i: int) -> bool:
	var l: PackedByteArray = curr["lane"]
	return l[i] == MapSim.LANE_PIT


func order() -> PackedInt32Array:
	return curr["order"]
