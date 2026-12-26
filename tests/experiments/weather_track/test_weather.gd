extends RefCounted

const W := preload("res://tests/experiments/weather_track/weather.gd")
const R := preload("res://core/contracts/result.gd")


func test_t01_avanco_e_particoes(ctx) -> void:
	var start := _state(20_000_000, 15000)
	ctx.ok_value(W.advance(start, 0, 100, -20000, 100), start, "Duração zero")
	ctx.ok_value(W.advance(start, 5, 5, 20000, 30), _state(20_000_000, 15050), "Chuva e secagem em equilíbrio")
	ctx.ok_value(W.advance(start, 5, 10, 20000, 30), _state(20_025_000, 15050), "Chuva aumenta água")
	ctx.ok_value(W.advance(start, 5, 0, 0, 30), _state(19_980_000, 14950), "Secagem e resfriamento")
	ctx.ok_value(W.advance(start, 5, 0, -19999, 30), _state(19_980_000, 14950), "Temperatura negativa não reduz secagem")
	ctx.ok_value(W.advance(start, 10, 5, 20001, 30), _state(20_000_000, 15100), "Alvo fracionário não arredonda o grau para cima")
	ctx.ok_value(W.advance(start, 10, 5, 15003, 30), _state(20_002_500, 15003), "Temperatura não ultrapassa o alvo")
	var baseline: int = W.advance(start, 50, 0, 18000, 0).value["water"]
	ctx.is_true(W.advance(start, 50, 0, 40000, 0).value["water"] < baseline, "Temperatura eleva secagem")
	ctx.is_true(W.advance(start, 50, 0, 18000, 90).value["water"] < baseline, "Passagem eleva secagem")
	ctx.is_true(W.advance(start, 50, 30, 18000, 0).value["water"] > baseline, "Chuva eleva água")
	for fixture in [[100, 80000, 0, 100_000_000, 51000], [0, -20000, 100, 0, -20000], [10, 22000, 50, 30_440_000, 22000]]:
		var whole := W.advance(start, 3600, fixture[0], fixture[1], fixture[2])
		ctx.ok_value(whole, _state(fixture[3], fixture[4]), "Referência no limite de duração")
		var split := start
		for seconds in [30, 1190, 2380]:
			split = W.advance(split, seconds, fixture[0], fixture[1], fixture[2]).value
		ctx.eq(split, whole.value, "Partições exatas")


func test_t02_referencia_e_interpolacao(ctx) -> void:
	for row in [[0, "seco", 10000, 2000, 1000], [20, "intermediario", 8000, 8000, 3000],
			[31, "intermediario", 6000, 9000, 4500], [42, "intermediario", 4000, 10000, 6000],
			[65, "intermediario", 2000, 8000, 8000], [100, "chuva_intensa", 1000, 3000, 10000]]:
		ctx.ok_value(W.suitability(row[0] * 1_000_000), _suitability(row[1], row[2], row[3], row[4]), "Âncoras e ponto médio")
	ctx.ok_value(W.suitability(53_500_000), _suitability("intermediario", 3000, 9000, 7000), "Meio do intervalo 42–65")
	ctx.ok_value(W.suitability(82_500_000), _suitability("chuva_intensa", 1500, 5500, 9000), "Meio do intervalo 65–100")
	for edge in [[20_000_000, "seco", "intermediario"], [65_000_000, "intermediario", "chuva_intensa"]]:
		var left: Dictionary = W.suitability(edge[0] - 1).value
		var center: Dictionary = W.suitability(edge[0]).value
		var right: Dictionary = W.suitability(edge[0] + 1).value
		ctx.eq([left["reference"], center["reference"], right["reference"]], [edge[1], "intermediario", edge[2]], "Limiar exato")
		for group in ["seco", "intermediario", "chuva_intensa"]:
			var a: int = left["suitability_bps"][group]
			var b: int = center["suitability_bps"][group]
			var c: int = right["suitability_bps"][group]
			ctx.is_true(a > 0 and b > 0 and c > 0 and absi(a - b) <= 1 and absi(b - c) <= 1, "Continuidade em bps sem bloqueio")


func test_t03_agenda_validacao_e_replay(ctx) -> void:
	var agenda := _agenda()
	var original := agenda.duplicate(true)
	ctx.ok_value(W.weather_at(agenda, 1799), {"rain": 0, "target_mc": 35000}, "Antes da mudança")
	ctx.ok_value(W.weather_at(agenda, 1800), {"rain": 55, "target_mc": 20000}, "Início inclusivo")
	ctx.ok_value(W.weather_at(agenda, 3600), {"rain": 0, "target_mc": 45000}, "Terceiro bloco")
	ctx.fails(W.weather_at(agenda, 5400), R.NOT_FOUND, "Fim exclusivo")
	for horizon in [15, 30, 60]:
		ctx.ok_value(W.forecast(agenda, 0, horizon), W.weather_at(agenda, horizon * 60).value, "Previsão coincide com clima futuro")
	ctx.fails(W.forecast(agenda, 1800, 60), R.NOT_FOUND, "Previsão além da agenda")
	ctx.fails(W.forecast(agenda, 0, 15.0), R.INVALID_ARGUMENT, "Horizonte coercível")
	ctx.fails(W.forecast(agenda, 0, 45), R.INVALID_ARGUMENT, "Horizonte não previsto")
	ctx.fails(W.weather_at(agenda, -1), R.INVALID_ARGUMENT, "Segundo negativo")
	ctx.fails(W.weather_at(agenda, 0.0), R.INVALID_ARGUMENT, "Segundo coercível")
	for wrong in [_block(1799, 1800, 0, 35000), _block(1801, 1800, 0, 35000),
			_block(1800, 0, 0, 35000), _block(1800, 86400, 0, 35000),
			_block(1800, 1800, 101, 35000), _block(1800, 1800, 0, -20001),
			_block(1800, 1800.0, 0, 35000), {"start": 1800}]:
		ctx.fails(W.weather_at([agenda[0], wrong], 0), R.INVALID_ARGUMENT, "Agenda inteira validada mesmo na consulta inicial")
	ctx.fails(W.weather_at([_block(1, 1800, 50, 20000)], 1), R.INVALID_ARGUMENT, "Começo diferente de zero")
	ctx.fails(W.weather_at([], 0), R.INVALID_ARGUMENT, "Agenda vazia")
	var too_many := []
	for i in range(65):
		too_many.append(_block(i, 1, 0, 0))
	ctx.fails(W.weather_at(too_many, 0), R.INVALID_ARGUMENT, "Mais de 64 blocos")
	ctx.ok_value(W.weather_at([_block(0, 86400, 100, 80000)], 86399), {"rain": 100, "target_mc": 80000}, "Limite da agenda")
	var state := _state(0, 10000)
	var saved := state.duplicate()
	for bad in [{}, {"water": -1, "temp_mc": 0}, {"water": 100_000_001, "temp_mc": 0},
			{"water": 0.0, "temp_mc": 0}, {"water": 0, "temp_mc": 0.0}, {&"water": 0, "temp_mc": 0}]:
		ctx.fails(W.advance(bad, 5, 0, 0, 0), R.INVALID_ARGUMENT, "Estrutura e tipo de estado")
	for args in [[-1, 0, 0, 0], [3601, 0, 0, 0], [5.0, 0, 0, 0], [5, true, 0, 0],
			[5, -1, 0, 0], [5, 101, 0, 0], [5, 0, 80001, 0], [5, 0, -20001, 0], [5, 0, 0, 101]]:
		ctx.fails(W.advance(state, args[0], args[1], args[2], args[3]), R.INVALID_ARGUMENT, "Entrada inválida")
	for value in [-1, 100_000_001, 40.0]:
		ctx.fails(W.suitability(value), R.INVALID_ARGUMENT, "Água inválida")
	var output: Dictionary = W.advance(state, 50, 50, 60000, 10).value
	ctx.eq(W.advance(state, 50, 50, 60000, 10).value, output, "Replay")
	output["water"] = 0
	ctx.eq(state, saved, "Estado e retorno independentes")
	var outlook: Dictionary = W.forecast(agenda, 0, 30).value
	outlook["rain"] = 0
	ctx.eq(agenda, original, "Agenda preservada")


func test_t04_noventa_minutos(ctx) -> void:
	var agenda := _agenda()
	for checkpoint in [[15, 0, 35000], [30, 55, 20000], [60, 0, 45000]]:
		ctx.ok_value(W.forecast(agenda, 0, checkpoint[0]), {"rain": checkpoint[1], "target_mc": checkpoint[2]}, "Previsões antes do stint")
	for fixture in [[15, [-7_650_000, 92_700_000, -8_550_000], [[10000,2000,1000],[1208,4042,9582],[1452,5264,9094]]],
			[75, [-18_450_000, 81_900_000, -19_350_000], [[10000,2000,1000],[1517,5585,8965],[2213,8213,7786]]]]:
		var state := _state(0, 26000)
		var water := 0
		for i in range(agenda.size()):
			var start: int = agenda[i]["start"]
			var climate := W.weather_at(agenda, start)
			ctx.ok(climate, "Clima no início do bloco")
			var step := W.advance(state, 1800, climate.value["rain"], climate.value["target_mc"], fixture[0])
			ctx.ok(step, "Bloco executado")
			state = step.value
			water = clampi(water + fixture[1][i], 0, 100_000_000)
			ctx.eq(state, _state(water, [35000, 20000, 38000][i]), "Oráculo de saldo por bloco e temperatura")
			var scores: Dictionary = W.suitability(water).value["suitability_bps"]
			ctx.eq([scores["seco"], scores["intermediario"], scores["chuva_intensa"]], fixture[2][i], "Referência independente de adequação")
			print("T04 passagem=%d minuto=%d estado=%s adequação=%s" % [fixture[0], (i + 1) * 30, str(state), str(scores)])


func _state(water: int, temperature: int) -> Dictionary:
	return {"water": water, "temp_mc": temperature}


func _suitability(reference: String, dry: int, intermediate: int, wet: int) -> Dictionary:
	return {"reference": reference, "suitability_bps": {"seco": dry, "intermediario": intermediate, "chuva_intensa": wet}}


func _block(start: int, duration: Variant, rain: int, target: int) -> Dictionary:
	return {"start": start, "duration": duration, "rain": rain, "target_mc": target}


func _agenda() -> Array:
	return [_block(0, 1800, 0, 35000), _block(1800, 1800, 55, 20000), _block(3600, 1800, 0, 45000)]
