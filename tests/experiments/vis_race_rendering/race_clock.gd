extends RefCounted
## VIS-LAB-003 — relógio da apresentação. Converte tempo real em passos inteiros
## da simulação (0,5 s simulado cada). A simulação nunca recebe o delta do quadro:
## só "dê N passos". Se a renderização atrasar, no máximo MAX_STEPS_PER_FRAME
## passos são dados por quadro e o excesso de tempo real é descartado: a corrida
## fica visualmente mais lenta, mas o resultado continua o mesmo (GDD: "desacelerar
## visual se preciso").

const RaceSim := preload("res://tests/experiments/vis_race_rendering/race_sim.gd")

const MAX_STEPS_PER_FRAME := 8

var time_scale := 1.0  # 1x, 2x, 4x, 8x
var paused := false
var acc := 0.0
var dropped_seconds := 0.0  # tempo simulado descartado por quadros lentos
var prev := {}  # snapshot antes do último passo
var curr := {}  # snapshot depois do último passo


func reset(sim: RaceSim) -> void:
	acc = 0.0
	dropped_seconds = 0.0
	curr = sim.snapshot()
	prev = curr


## Avança o relógio em `real_dt` segundos reais; devolve quantos passos foram dados.
## Copia o estado uma vez por quadro (antes do último passo), não a cada passo.
func advance(sim: RaceSim, real_dt: float) -> int:
	if paused:
		return 0
	acc += real_dt * time_scale
	var due := int(floorf(acc / RaceSim.DT))
	var steps := mini(due, MAX_STEPS_PER_FRAME)
	for i in steps:
		if i == steps - 1:
			prev = sim.snapshot()
		sim.step()
	acc -= steps * RaceSim.DT
	if due > steps:
		dropped_seconds += (due - steps) * RaceSim.DT
		acc -= (due - steps) * RaceSim.DT
	if steps > 0:
		curr = sim.snapshot()
	return steps


## Fração entre o penúltimo e o último passo, para interpolar a posição exibida.
func alpha() -> float:
	return clampf(acc / RaceSim.DT, 0.0, 1.0)


## Distância e faixa interpoladas do carro i (somente leitura dos snapshots).
func render_state(i: int) -> Vector2:
	var a := alpha()
	var s0: PackedFloat64Array = prev["s"]
	var s1: PackedFloat64Array = curr["s"]
	var l0: PackedFloat64Array = prev["lat"]
	var l1: PackedFloat64Array = curr["lat"]
	return Vector2(lerpf(s0[i], s1[i], a), lerpf(l0[i], l1[i], a))
