extends RefCounted

const T := preload("res://tests/experiments/thermal_management/thermal.gd")
const R := preload("res://core/contracts/result.gd")


func test_t01_alvos_monotonicidade_e_extremos(ctx) -> void:
	var normal := _inputs()
	ctx.ok_value(T.targets(normal), _state(100_000, 35_000), "Referência neutra")
	for example in [[{"effort": 4}, 108_000, 35_000], [{"ambient_mc": 35_000}, 105_000, 35_000],
			[{"opening": 55}, 99_250, 35_000], [{"efficiency": 60}, 98_000, 35_000],
			[{"radiator": 80}, 105_000, 35_000], [{"demand": 60}, 100_000, 47_000],
			[{"resistance": 60}, 100_000, 30_000], [{"ambient_mc": 24_999}, 100_000, 35_000],
			[{"ambient_mc": 24_997}, 99_999, 35_000]]:
		ctx.ok_value(T.targets(_inputs(example[0])), _state(example[1], example[2]), "Alterar uma variável")
	var low := _inputs({"effort": 1, "ambient_mc": -20_000, "opening": 100, "efficiency": 100,
		"radiator": 100, "demand": 0, "resistance": 100})
	var high := _inputs({"effort": 5, "ambient_mc": 50_000, "opening": 0, "efficiency": 0,
		"radiator": 0, "demand": 100, "resistance": 0})
	ctx.ok_value(T.targets(low), _state(44_000, 0), "Extremidades baixas")
	ctx.ok_value(T.targets(high), _state(171_000, 100_000), "Extremidades altas e teto de freios")
	for opening in [-5, 101, 52, 50.0]:
		ctx.fails(T.targets(_inputs({"opening": opening})), R.INVALID_ARGUMENT, "Abertura em passos de cinco")
	ctx.fails(T.targets(_inputs({"wear": 20})), R.INVALID_ARGUMENT, "Desgaste fica fora da interface térmica")


func test_t02_dinamica_particoes_e_replay(ctx) -> void:
	var normal := _inputs()
	var start := _state(99_989, 35_001)
	ctx.ok_value(T.advance(start, 0, normal), start, "Zero ticks")
	ctx.ok_value(T.advance(start, 1, normal), _state(100_000, 35_000), "Chega sem ultrapassar")
	var cold := _state(0, 100_000)
	ctx.ok_value(T.advance(cold, 401, normal), _state(10_025, 59_900), "Aquece a unidade e alivia freios")
	var total := T.advance(cold, 2200, normal)
	var part := T.advance(cold, 400, normal)
	ctx.ok_value(T.advance(part.value, 1800, normal), total.value, "Partição com freios atingindo o alvo")
	ctx.ok_value(T.advance(cold, 2200, normal), total.value, "Replay")
	ctx.ok_value(T.advance(_state(-20_000, 0), 7200, normal), _state(100_000, 35_000), "Aproximação limitada pelo alvo")
	ctx.ok_value(T.advance(_state(130_000, 0), 2, normal), _state(129_950, 200), "Resfriamento e aumento da sobrecarga")


func test_t03_indicadores_validacao_e_copia(ctx) -> void:
	for row in [[89_999, 60_000, 0, 0, "normal", "abaixo", 60], [90_000, 0, 0, 0, "normal", "referencia", 0],
			[110_000, 60_001, 0, 0, "normal", "referencia", 60],
			[110_001, 60_027, 0, 1, "atencao", "acima", 60],
			[120_000, 80_000, 400, 750, "atencao", "acima", 80],
			[120_001, 100_000, 400, 1500, "critico", "acima", 100],
			[180_000, 99_999, 2000, 1499, "critico", "acima", 99]]:
		ctx.ok_value(T.assessment(_state(row[0], row[1])), {"power_temp_mc": row[0], "brake_load": row[6],
			"power_loss_bps": row[2], "brake_loss_bps": row[3], "power_alert": row[4], "power_band": row[5]},
			"Limiares estritos, truncamento e indicadores separados")
	var start := _state(100_000, 40_000)
	var normal := _inputs()
	var saved := normal.duplicate()
	for change in [{"effort": 0}, {"effort": 6}, {"effort": true}, {"ambient_mc": -20001},
			{"ambient_mc": 50_001}, {"efficiency": -1}, {"efficiency": 101}, {"radiator": 100.0},
			{"radiator": -1}, {"demand": 101}, {"demand": false}, {"resistance": -1}, {"resistance": 101}]:
		ctx.fails(T.advance(start, 1, _inputs(change)), R.INVALID_ARGUMENT, "Entrada inválida")
	for ticks in [-1, 7201, 1.0, true]:
		ctx.fails(T.advance(start, ticks, normal), R.INVALID_ARGUMENT, "Ticks inválidos")
	for state in [{}, {"power_temp_mc": 180001, "brake_load_milli": 1},
			{"power_temp_mc": 110000.0, "brake_load_milli": 1},
			{"power_temp_mc": 110000, "brake_load_milli": -1},
			{"power_temp_mc": 110000, "brake_load_milli": 100001},
			{&"power_temp_mc": 110000, "brake_load_milli": 1}]:
		ctx.fails(T.advance(state, 1, normal), R.INVALID_ARGUMENT, "Estado inválido")
		ctx.fails(T.assessment(state), R.INVALID_ARGUMENT, "Consulta recusa estado inválido")
	ctx.fails(T.initial(-20_001, 0), R.INVALID_ARGUMENT, "Temperatura inicial abaixo do piso")
	ctx.fails(T.initial(0, 1.0), R.INVALID_ARGUMENT, "Tipo do índice inicial")
	var result := T.advance(start, 0, normal)
	result.value["power_temp_mc"] = 0
	ctx.eq(start, _state(100_000, 40_000), "Saída defensiva")
	ctx.eq(normal, saved, "Entradas preservadas")


func test_t04_tres_trajetorias_de_sessenta_minutos(ctx) -> void:
	var normal := _inputs()
	var high := _inputs({"effort": 5, "ambient_mc": 45_000, "opening": 15, "efficiency": 30,
		"demand": 100, "resistance": 20})
	var failed := _inputs({"effort": 4, "ambient_mc": 30_000, "radiator": 20, "demand": 85, "resistance": 40})
	var eased := _inputs({"effort": 1, "ambient_mc": 30_000, "radiator": 20, "demand": 30, "resistance": 40})
	for fixture in [
			["normal", [normal, _inputs({"ambient_mc": 35_000, "demand": 65}), normal],
				[[100_000,35_000,0,0],[105_000,53_000,0,0],[100_000,35_000,0,0]]],
			["esforco_elevado", [normal, high, high],
				[[100_000,35_000,0,0],[135_250,100_000,1010,1500],[135_250,100_000,1010,1500]]],
			["radiador", [normal, failed, eased],
				[[100_000,35_000,0,0],[130_500,82_000,820,825],[106_500,16_000,0,0]]]]:
		var initial := T.initial(85000, 10000)
		ctx.ok(initial, "Estado inicial explícito")
		var state: Dictionary = initial.value
		var expected_state := state
		for i in range(3):
			var row: Array = fixture[2][i]
			var target := _state(row[0], row[1])
			var ticks: int = [1800, 1800, 3600][i]
			ctx.ok_value(T.targets(fixture[1][i]), target, "Alvos de referência independentes")
			expected_state = _state(_walk(expected_state["power_temp_mc"], row[0], 25, ticks),
				_walk(expected_state["brake_load_milli"], row[1], 100, ticks))
			var driven := T.advance(state, ticks, fixture[1][i])
			ctx.ok_value(driven, expected_state, "Oráculo de avanço por tick")
			state = driven.value
			var read: Dictionary = T.assessment(state).value
			ctx.eq([read["power_loss_bps"], read["brake_loss_bps"]], row.slice(2), "Perdas no ponto de mudança")
			print("T04 %s minuto=%d estado=%s perdas_bps=%s" % [fixture[0], [15,30,60][i], str(state), str(row.slice(2))])


func _walk(start: int, target: int, step: int, ticks: int) -> int:
	for _tick in range(ticks):
		if start == target:
			break
		start = mini(start + step, target) if start < target else maxi(start - step, target)
	return start


func _state(power: int, brake: int) -> Dictionary:
	return {"power_temp_mc": power, "brake_load_milli": brake}


func _inputs(overrides: Dictionary = {}) -> Dictionary:
	var inputs := {"effort": 3, "ambient_mc": 25_000, "opening": 50,
		"efficiency": 50, "radiator": 100, "demand": 50, "resistance": 50}
	inputs.merge(overrides, true)
	return inputs
