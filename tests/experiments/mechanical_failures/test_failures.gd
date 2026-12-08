extends RefCounted

const F := preload("res://tests/experiments/mechanical_failures/failures.gd")
const R := preload("res://core/contracts/result.gd")


func test_t01_taxas_e_monotonicidade(ctx) -> void:
	for component in ["asa_dianteira", "asa_traseira", "assoalho", "sidepods", "cobertura_motor", "motor",
			"ers", "turbo", "cambio", "escapamento", "chassi", "suspensao_dianteira", "suspensao_traseira",
			"freios", "radiador"]:
		var profile := _profile(component)
		ctx.ok_value(F.rate(profile), 10, "Taxa mínima por componente")
		var baseline := F.advance(F.initial_state(), profile, 0, [])
		ctx.ok_value(baseline, _result(F.initial_state(), 0, 0), "Zero metros não sorteia")
		profile["condition_bps"] = 0
		ctx.fails(F.advance(F.initial_state(), profile, 1, []), R.INVALID_STATE, "Peça zerada indisponível")
		ctx.ok_value(F.advance(F.initial_state(), profile, 0, []), baseline.value, "Zero metros com peça indisponível")
	var motor := _profile("motor", 70, 9437, 3)
	motor["temp_mc"] = 114999
	ctx.ok_value(F.rate(motor), 766, "10 + 300 + 56 + 200 + 200")
	for change in [{"reliability": 69}, {"condition_bps": 9420}, {"effort": 4}, {"temp_mc": 115000}]:
		var worse := motor.duplicate()
		worse.merge(change, true)
		ctx.is_true(F.rate(worse).value > 766, "Maior risco isolado")
	motor["temp_mc"] = -20000
	ctx.ok_value(F.rate(motor), 566, "Frio sem termo térmico")
	var brakes := _profile("freios", 70, 9437, 3)
	brakes["brake_load"] = 35
	ctx.ok_value(F.rate(brakes), 916, "Sobrecarga dos freios acrescenta 350")
	brakes["brake_load"] = 36
	ctx.ok_value(F.rate(brakes), 926, "Sobrecarga eleva risco")
	var extreme := _profile("motor", 0, 0, 5)
	extreme["temp_mc"] = 180000
	ctx.ok_value(F.rate(extreme), 5910, "Extremo válido calculado antes do teto")


func test_t02_janela_severidade_e_particoes(ctx) -> void:
	var p := _profile("chassi")
	var other := _profile("chassi", 100, 9960)
	var first := F.advance(F.initial_state(), p, 400, [])
	ctx.ok_value(first, _result(_state(400, 4000, "none", 0), 400, 0), "Parte de janela")
	var short := F.advance(first.value["state"], other, 599, [])
	ctx.ok_value(short, _result(_state(999, 12386, "none", 0), 599, 0), "Perfis distintos na mesma janela")
	var no_failure := F.advance(short.value["state"], other, 1, [13])
	ctx.ok_value(no_failure, _result(_state(0, 0, "none", 1), 1, 1), "13 acima do limiar inteiro de 12")
	var partial := F.advance(short.value["state"], other, 800, [12, 250001])
	ctx.ok_value(partial, _result(_state(0, 0, "partial", 0), 1, 2), "12 no limiar, falha parcial e parada")
	ctx.ok_value(F.advance(partial.value["state"], other, 9999, []),
		_result(partial.value["state"], 0, 0), "Terminal não volta a avançar ou sortear")
	var total := F.advance(first.value["state"], other, 1500, [12, 250000])
	ctx.ok_value(total, _result(_state(0, 0, "total", 0), 600, 2), "Limite inclusivo de severidade")
	var split := F.advance(short.value["state"], other, 901, [12, 250000])
	ctx.eq([split.value["state"], split.value["processed_m"] + 599, split.value["rolls_consumed"]],
		[total.value["state"], total.value["processed_m"], total.value["rolls_consumed"]], "Mesmos perfis e rolls particionados")
	var whole := F.advance(F.initial_state(), p, 2500, [11, 1000000])
	var a := F.advance(F.initial_state(), p, 1700, [11])
	var b := F.advance(a.value["state"], p, 800, [1000000])
	ctx.ok_value(whole, _result(_state(500, 5000, "none", 2), 2500, 2), "Duas janelas e saldo")
	ctx.eq([b.value["state"], a.value["processed_m"] + b.value["processed_m"],
		a.value["rolls_consumed"] + b.value["rolls_consumed"]],
		[whole.value["state"], whole.value["processed_m"], whole.value["rolls_consumed"]], "Partição com dois checkpoints")
	ctx.eq(F.advance(F.initial_state(), p, 2500, [11, 1000000]).value, whole.value, "Replay")


func test_t03_validacao_e_cursor(ctx) -> void:
	var initial := F.initial_state()
	var p := _profile("motor")
	for fields in [{"metres_in_window": 1000}, {"metres_in_window": -1}, {"metres_in_window": 1.0},
			{"exposure": 1}, {"outcome": &"none"}, {"outcome": "falha"}, {"windows": 1_000_001},
			{"windows": -1}, {"metres_in_window": 1, "outcome": "partial"}, {"extra": 0}]:
		var bad := initial.duplicate()
		bad.merge(fields, true)
		ctx.fails(F.advance(bad, p, 0, []), R.INVALID_ARGUMENT, "Estado inválido")
	for fields in [{"component": &"motor"}, {"component": "desconhecido"}, {"temp_mc": null},
			{"temp_mc": 180001}, {"temp_mc": -20001}, {"temp_mc": 100000.0}, {"brake_load": 0},
			{"reliability": -1}, {"reliability": 101}, {"reliability": true}, {"condition_bps": -1},
			{"condition_bps": 10001}, {"effort": 0}, {"effort": 6}]:
		var bad := p.duplicate()
		bad.merge(fields, true)
		ctx.fails(F.advance(initial, bad, 0, []), R.INVALID_ARGUMENT, "Perfil inválido")
	var brake := _profile("freios")
	brake["brake_load"] = 101
	ctx.fails(F.rate(brake), R.INVALID_ARGUMENT, "Limite da sobrecarga")
	brake["brake_load"] = 50
	brake["temp_mc"] = 50000
	ctx.fails(F.rate(brake), R.INVALID_ARGUMENT, "Freios não aceitam graus")
	var chassis := _profile("chassi")
	chassis["temp_mc"] = 0
	ctx.fails(F.rate(chassis), R.INVALID_ARGUMENT, "Chassi não aceita temperatura")
	for distance in [-1, 100001, 0.0, true]:
		ctx.fails(F.advance(initial, p, distance, []), R.INVALID_ARGUMENT, "Distância inválida")
	for rolls in [[0], [1000001], [1.0], [true], [1000000, "10"], {}]:
		ctx.fails(F.advance(initial, p, 0, rolls), R.INVALID_ARGUMENT, "Todos os rolls, mesmo sem consumo, são validados")
	var rolls := [1000000, 10]
	var saved := rolls.duplicate()
	var failed := F.advance(initial, p, 2000, rolls)
	ctx.fails(failed, R.INVALID_ARGUMENT, "Segundo roll da falha ausente")
	ctx.eq(failed.context.get("reason"), "sorteio_de_severidade_ausente", "Falta de severidade identificada")
	ctx.fails(F.advance(initial, p, 1000, []), R.INVALID_ARGUMENT, "Roll de ocorrência ausente")
	ctx.eq(initial, _state(0, 0, "none", 0), "Entrada intacta apesar da janela intermediária")
	ctx.eq(rolls, saved, "Stream do chamador intacto")
	rolls.append(250001)
	ctx.ok_value(F.advance(initial, p, 2000, rolls), _result(_state(0, 0, "partial", 1), 2000, 3),
		"Retry pode confirmar cursor só no sucesso")
	var exhausted_counter := _state(999, 100000 * 999, "none", 1_000_000)
	ctx.fails(F.advance(exhausted_counter, p, 1, [1000000]), R.OVERFLOW, "Limite de janelas")
	ctx.eq(exhausted_counter["exposure"], 99_900_000, "Overflow atômico no maior valor de exposição")
	var copy: Dictionary = F.advance(initial, p, 0, []).value["state"]
	copy["windows"] = 2
	ctx.eq(initial, _state(0, 0, "none", 0), "Cópia defensiva")


func test_t04_tres_componentes_dois_riscos(ctx) -> void:
	var rolls := []
	rolls.resize(307)
	rolls.fill(1000000)
	rolls[9] = 2000
	rolls[10] = 300000
	rolls[19] = 1700
	rolls[20] = 250000
	for fixture in [["motor", 2260], ["freios", 1760], ["chassi", 1260]]:
		for high in [false, true]:
			var profile := _profile(fixture[0], 55 if high else 95, 5000 if high else 9500, 4 if high else 1)
			if high and fixture[0] == "motor":
				profile["temp_mc"] = 130000
			if high and fixture[0] == "freios":
				profile["brake_load"] = 50
			var probability: int = fixture[1] if high else 110
			ctx.ok_value(F.rate(profile), probability, "Taxa calculada independentemente")
			var expected := [305000, 305, "none", 305]
			for window in range(305):
				if rolls[window] <= probability:
					expected = [(window + 1) * 1000, window + 2,
						"total" if rolls[window + 1] <= 250000 else "partial", window]
					break
			var state := F.initial_state()
			var metres := 0
			var used := 0
			for block in [100000, 100000, 100000, 5000]:
				var result := F.advance(state, profile, block, rolls.slice(used))
				ctx.ok(result, "Bloco válido")
				state = result.value["state"]
				metres += result.value["processed_m"]
				used += result.value["rolls_consumed"]
			ctx.eq([metres, used, state["outcome"], state["windows"]], expected, "Oráculo de janelas completas")
			print("T04 %s risco=%s ppm=%d metros=%d rolls=%d resultado=%s" %
				[fixture[0], str(high), probability, metres, used, state["outcome"]])


func _profile(component: String, reliability: int = 100, condition: int = 10000, effort: int = 1) -> Dictionary:
	var heated := component in ["motor", "ers", "turbo", "cambio", "escapamento", "radiador"]
	return {"component": component, "reliability": reliability, "condition_bps": condition, "effort": effort,
		"temp_mc": 100000 if heated else null, "brake_load": 0 if component == "freios" else null}


func _state(metres: int, exposure: int, outcome: String, windows: int) -> Dictionary:
	return {"metres_in_window": metres, "exposure": exposure, "outcome": outcome, "windows": windows}


func _result(state: Dictionary, distance: int, rolls: int) -> Dictionary:
	return {"state": state, "processed_m": distance, "rolls_consumed": rolls}
