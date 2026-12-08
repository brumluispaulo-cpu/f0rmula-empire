extends RefCounted

const F := preload("res://tests/experiments/fuel_consumption/fuel.gd")
const R := preload("res://core/contracts/result.gd")
const CATEGORIES := ["F3000", "F2000", "F1000"]
const CAPACITIES := [90_000_000, 110_000_000, 130_000_000]
const RATES := [[1920, 2160, 2400, 2640, 2832], [2400, 2700, 3000, 3300, 3540],
	[2800, 3150, 3500, 3850, 4130]]
const FULL_RANGE := [[468750, 416666, 375000, 340909, 317796],
	[458333, 407407, 366666, 333333, 310734], [464285, 412698, 371428, 337662, 314769]]


func test_t01_consumo_capacidade_massa_e_autonomia(ctx) -> void:
	for i in range(CATEGORIES.size()):
		var category: String = CATEGORIES[i]
		var capacity: int = CAPACITIES[i]
		ctx.ok_value(F.mass_ug(category, capacity), [67_500_000_000, 82_500_000_000, 97_500_000_000][i],
			"Massa em microgramas do tanque cheio")
		ctx.ok_value(F.mass_ug(category, 1, 2), 900, "Massa de 1,2 µL")
		ctx.fails(F.mass_ug(category, capacity + 1), R.INVALID_ARGUMENT, "Capacidade é o máximo")
		for mode in range(1, 6):
			var rate: int = RATES[i][mode - 1]
			var full_metres: int = FULL_RANGE[i][mode - 1]
			var driven := F.advance(category, capacity, mode, 100)
			ctx.ok(driven, "Cem metros com tanque cheio")
			ctx.eq(driven.value["consumed"], _volume(rate * 100), "Referência independente de consumo")
			ctx.eq(driven.value["distance"], _distance(100, 0, rate), "Distância integral")
			ctx.ok_value(F.autonomy(category, capacity, mode),
				_distance(full_metres, capacity * 10 - full_metres * rate, rate), "Autonomia exata do tanque cheio")


func test_t02_esgotamento_e_particoes(ctx) -> void:
	var exact := F.advance("F3000", 1416, 5, 5)
	ctx.ok_value(exact, {"remaining": _volume(0), "consumed": _volume(14160),
		"distance": _distance(5, 0, 2832), "exhausted": true}, "Esgotamento exatamente ao final")
	var partial := F.advance("F3000", 1000, 5, 9)
	ctx.ok_value(partial, {"remaining": _volume(0), "consumed": _volume(10000),
		"distance": _distance(3, 1504, 2832), "exhausted": true}, "Esgotamento em 3 m mais 150,4/283,2 m")
	ctx.ok_value(F.advance("F3000", 0, 5, 200), {"remaining": _volume(0), "consumed": _volume(0),
		"distance": _distance(0, 0, 2832), "exhausted": true}, "Tanque vazio imobiliza")
	var split := _drive_blocks(1000, [[5, 1], [5, 2], [5, 6], [5, 10]])
	ctx.eq(split, [3, _volume(1504), _volume(0)], "Partição conserva distância fracionária e saldo no esgotamento")
	var with_fuel := _drive_blocks(1500, [[5, 1], [5, 1], [5, 1]])
	ctx.eq(with_fuel, [3, _volume(0), _volume(6504)], "Décimos de µL passam entre passos sem perda")
	ctx.eq(_drive_blocks(1500, [[5, 3]]), with_fuel, "Partição antes do esgotamento")
	var mixed := _drive_blocks(1000, [[3, 2], [5, 8]])
	ctx.eq(mixed, [3, _volume(2368), _volume(0)], "Mudança de modo após dois metros completos")
	ctx.eq(_drive_blocks(1000, [[3, 1], [3, 1], [5, 1], [5, 7]]), mixed, "Mesma fronteira de mudança")


func test_t03_validacao_reserva_e_replay(ctx) -> void:
	for args in [[&"F3000", 1, 1, 0, 0], ["f3000", 1, 1, 0, 0], ["F3000", -1, 1, 0, 0],
			["F3000", 90_000_001, 1, 0, 0], ["F3000", 90_000_000, 1, 0, 1],
			["F3000", 1.0, 1, 0, 0], ["F3000", true, 1, 0, 0], ["F3000", 1, 0, 0, 0],
			["F3000", 1, 6, 0, 0], ["F3000", 1, 1.0, 0, 0], ["F3000", 1, 1, -1, 0],
			["F3000", 1, 1, 1_000_001, 0], ["F3000", 1, 1, 0.0, 0], ["F3000", 1, 1, 0, 10],
			["F3000", 1, 1, 0, -1], ["F3000", 1, 1, 0, 0.0]]:
		ctx.fails(F.advance(args[0], args[1], args[2], args[3], args[4]), R.INVALID_ARGUMENT, "Entrada inválida")
		ctx.fails(F.project(args[0], args[1], args[2], args[3], args[4]), R.INVALID_ARGUMENT, "Projeção inválida")
	ctx.fails(F.autonomy("F1000", 1, 5, true), R.INVALID_ARGUMENT, "Tipo coercível na autonomia")
	ctx.fails(F.mass_ug("F1000", 9223372036854775807), R.INVALID_ARGUMENT, "Rejeita extremo antes de multiplicar")
	ctx.ok_value(F.project("F3000", 3_000_240, 3, 1), {"alert": "normal", "reserve": _volume(30_000_000)},
		"Reserva de exatamente três litros")
	ctx.ok_value(F.project("F3000", 3_000_239, 3, 1), {"alert": "reserva", "reserve": _volume(29_999_990)},
		"Abaixo de três litros")
	ctx.ok_value(F.project("F3000", 240, 3, 1), {"alert": "reserva", "reserve": _volume(0)},
		"Exatamente suficiente")
	ctx.ok_value(F.project("F3000", 239, 3, 1, 9), {"alert": "critico", "reserve": _volume(0)},
		"Insuficiência de um décimo de µL tem prioridade")
	var far := F.advance("F1000", 130_000_000, 5, 1_000_000)
	ctx.ok(far, "Distância máxima e maior tanque")
	ctx.eq(far.value["distance"], _distance(314769, 4030, 4130), "Limite numérico")
	ctx.eq(F.advance("F1000", 130_000_000, 5, 1_000_000).value, far.value, "Replay determinístico")
	ctx.eq(F.advance("F3000", 1000, 5, 0).value["remaining"], _volume(10000), "Distância zero")


func test_t04_trezentos_e_cinco_km(ctx) -> void:
	var required_ul := [[58_560_000, 65_880_000, 73_200_000, 80_520_000, 86_376_000],
		[73_200_000, 82_350_000, 91_500_000, 100_650_000, 107_970_000],
		[85_400_000, 96_075_000, 106_750_000, 117_425_000, 125_965_000]]
	for i in range(CATEGORIES.size()):
		var category: String = CATEGORIES[i]
		for mode in range(1, 6):
			var required: int = required_ul[i][mode - 1]
			var rate: int = RATES[i][mode - 1]
			var result := F.advance(category, CAPACITIES[i], mode, 305_000)
			ctx.ok_value(result, {"remaining": _volume((CAPACITIES[i] - required) * 10), "consumed": _volume(required * 10),
				"distance": _distance(305000, 0, rate), "exhausted": false}, "305 km completos com tanque cheio")
			print("T04 %s modo=%d consumo_ul=%d autonomia_m=%d chegada=sim" %
				[category, mode, required, FULL_RANGE[i][mode - 1]])
	var partial := F.advance("F3000", 60_000_000, 3, 305_000)
	ctx.ok_value(partial, {"remaining": _volume(0), "consumed": _volume(600_000_000),
		"distance": _distance(250000, 0, 2400), "exhausted": true}, "Carga parcial de 60 L")
	ctx.ok_value(F.autonomy("F3000", 60_000_000, 3), _distance(250000, 0, 2400), "Autonomia da carga parcial")
	print("T04 F3000 modo=3 carga_ul=60000000 consumo_ul=60000000 autonomia_m=250000 chegada=não")


func _drive_blocks(load_ul: int, blocks: Array) -> Array:
	var total := 0
	var fraction := _volume(0)
	var remaining := _volume(load_ul * 10)
	for block in blocks:
		var step: Dictionary = F.advance("F3000", remaining["ul"], block[0], block[1], remaining["tenths"]).value
		remaining = step["remaining"]
		total += step["distance"]["metres"]
		if step["distance"]["remainder"] != _volume(0):
			fraction = step["distance"]["remainder"]
	return [total, fraction, remaining]


@warning_ignore("integer_division")
func _volume(amount: int) -> Dictionary:
	return {"ul": amount / 10, "tenths": amount % 10}


func _distance(metres: int, remainder: int, rate: int) -> Dictionary:
	return {"metres": metres, "remainder": _volume(remainder), "rate_tenths_ul_per_m": rate}
