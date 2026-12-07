extends RefCounted

const F := preload("res://tests/experiments/driver_fatigue/fatigue.gd")
const R := preload("res://core/contracts/result.gd")
const POINT := 1_000_000


func test_t01_conducao_e_monotonicidade(ctx) -> void:
	var initial := 10 * POINT
	ctx.ok_value(F.drive(initial, 0, 5, 0, 100, 100), initial, "Distância zero")
	ctx.ok_value(F.rest(initial, 0, 100), initial, "Descanso zero")
	# Resistência 37, clima 17, circuito 23: acréscimos de 31 + 4 + 5.
	var expected := [9_917_000, 10_060_000, 10_100_000, 10_140_000, 10_180_000]
	var previous := 0
	for level in range(1, 6):
		var driven := F.drive(initial, 1000, level, 37, 17, 23)
		ctx.ok_value(driven, expected[level - 1], "Referência por nível")
		ctx.is_true(driven.value > previous, "Mais agressividade aumenta fadiga resultante")
		previous = driven.value
		var baseline: int = F.drive(initial, 1000, level, 50, 0, 0).value
		ctx.is_true(F.drive(initial, 1000, level, 50, 100, 0).value > baseline, "Clima mais exigente")
		ctx.is_true(F.drive(initial, 1000, level, 50, 0, 100).value > baseline, "Circuito mais exigente")
		ctx.is_true(F.drive(initial, 1000, level, 100, 0, 0).value < baseline, "Maior resistência reduz fadiga")
	ctx.ok_value(F.drive(0, 1, 5, 0, 100, 100), 240, "Taxa máxima por metro")
	ctx.ok_value(F.drive(1000, 1, 1, 100, 0, 0), 850, "Taxa conservadora mínima")


func test_t02_recuperacao_e_particoes(ctx) -> void:
	var initial := 60 * POINT
	ctx.ok_value(F.drive(initial, 100_000, 1, 50, 60, 40), 51 * POINT, "Recuperação conservadora de 9 pontos")
	ctx.ok_value(F.rest(initial, 3600, 50), 58_380_000, "450 milionésimos por segundo")
	ctx.ok_value(F.rest(initial, 3600, 100), 57_840_000, "Mais resistência acelera a recuperação")
	for example in [[60 * POINT, 3, 0, 71_000_000], [90 * POINT, 5, 0, 100 * POINT],
			[60 * POINT, 1, 0, 51 * POINT], [4 * POINT, 1, 0, 0]]:
		var level: int = example[1]
		var state: int = example[0]
		for block in [10_001, 39_999, 1, 49_999]:
			var part := F.drive(state, block, level, 50, 60, 40)
			ctx.ok(part, "Bloco válido")
			state = part.value
		var whole := F.drive(example[0], 100_000, level, 50, 60, 40)
		ctx.ok_value(whole, example[3], "Referência de condução")
		ctx.eq(state, whole.value, "Partições de distância equivalentes")
	for start in [60 * POINT, POINT]:
		var state: int = start
		for block in [74, 1, 3525]:
			state = F.rest(state, block, 50).value
		ctx.eq(state, F.rest(start, 3600, 50).value, "Partições de descanso equivalentes")
		ctx.eq(state, maxi(0, start - 1_620_000), "Recuperação com piso zero")
	var fixture := {"alfa": 8 * POINT, "bravo": 32 * POINT}
	fixture["alfa"] = F.drive(fixture["alfa"], 10_000, 2, 100, 0, 0).value
	ctx.eq(fixture, {"alfa": 8_200_000, "bravo": 32 * POINT}, "Somente o estado do piloto que dirigiu muda")


func test_t03_curva_alertas_e_rejeicoes(ctx) -> void:
	for example in [[0, 0, "normal"], [20, 0, "normal"], [30, 25, "normal"], [40, 50, "normal"],
			[50, 100, "normal"], [60, 150, "atencao"], [70, 225, "atencao"], [80, 300, "critico"],
			[90, 400, "critico"], [100, 500, "critico"]]:
		ctx.ok_value(F.assessment(example[0] * POINT), {"loss_bps": example[1], "alert": example[2]},
			"Âncora, interpolação e alerta")
	ctx.ok_value(F.assessment(39_999_999), {"loss_bps": 49, "alert": "normal"}, "Truncamento abaixo da âncora")
	ctx.ok_value(F.assessment(59_999_999), {"loss_bps": 149, "alert": "normal"}, "Antes do primeiro alerta")
	ctx.ok_value(F.assessment(79_999_999), {"loss_bps": 299, "alert": "atencao"}, "Antes do segundo alerta")
	var previous := 0
	for point in range(101):
		var loss: int = F.assessment(point * POINT).value["loss_bps"]
		ctx.is_true(loss >= previous and loss <= 500, "Penalidade monótona e limitada")
		previous = loss
	for args in [[-1, 1, 2, 0, 0, 0], [100_000_001, 1, 2, 0, 0, 0], [0, -1, 2, 0, 0, 0],
			[0, 1_000_001, 2, 0, 0, 0], [0, 1, 0, 0, 0, 0], [0, 1, 6, 0, 0, 0], [0, 1, 2, -1, 0, 0],
			[0, 1, 2, 101, 0, 0], [0, 1, 2, 0, 101, 0], [0, 1, 2, 0, 0, -1],
			[0.0, 1, 2, 0, 0, 0], [0, 1.0, 2, 0, 0, 0], [0, 1, 2.0, 0, 0, 0],
			[0, 1, 2, true, 0, 0], [0, 1, 2, 0, "0", 0], [0, 1, 2, 0, 0, null]]:
		ctx.fails(F.drive(args[0], args[1], args[2], args[3], args[4], args[5]), R.INVALID_ARGUMENT, "Condução inválida")
	for args in [[0, -1, 0], [0, 604_801, 0], [0, 1.0, 0], [0, 1, 101], [0, 1, 100.0], [true, 1, 0]]:
		ctx.fails(F.rest(args[0], args[1], args[2]), R.INVALID_ARGUMENT, "Descanso inválido")
	for state in [-1, 100_000_001, 0.0, true, "0"]:
		ctx.fails(F.assessment(state), R.INVALID_ARGUMENT, "Consulta inválida")
	ctx.ok_value(F.drive(100 * POINT, 1_000_000, 5, 0, 100, 100), 100 * POINT, "Extremo superior")
	ctx.ok_value(F.drive(100 * POINT, 1_000_000, 1, 100, 0, 0), 0, "Extremo inferior")
	ctx.ok_value(F.rest(100 * POINT, 604_800, 100), 0, "Maior descanso permitido")
	var state := 45 * POINT
	var before: Dictionary = F.assessment(state).value
	F.drive(state, -1, 2, 0, 0, 0)
	var driven: int = F.drive(state, 3000, 4, 40, 10, 20).value
	var rested: int = F.rest(driven, 95, 40).value
	ctx.eq(F.assessment(state).value, before, "Consultar e calcular não alteram a entrada")
	ctx.ok_value(F.rest(F.drive(state, 3000, 4, 40, 10, 20).value, 95, 40), rested, "Replay das mesmas entradas")


func test_t04_quatro_pilotos_tres_estrategias(ctx) -> void:
	# Referência precomputada em pontos × 1000, na ordem chegada, após 12h, após 24h.
	var expected := [
		[[14750, 494, 0], [69650, 55394, 41138], [94050, 79794, 65538]],
		[[7125, 0, 0], [65685, 48189, 30693], [90085, 72589, 55093]],
		[[0, 0, 0], [61110, 39726, 18342], [85510, 64126, 42742]],
		[[0, 0, 0], [57450, 32826, 8202], [81850, 57226, 32602]],
	]
	for i in range(4):
		var resistance: int = [10, 35, 65, 90][i]
		for j in range(3):
			var level: int = [1, 3, 5][j]
			var arrived := F.drive(30 * POINT, 305_000, level, resistance, 60, 40)
			ctx.ok_value(arrived, expected[i][j][0] * 1000, "Chegada")
			var after12 := F.rest(arrived.value, 43_200, resistance)
			var after24 := F.rest(arrived.value, 86_400, resistance)
			ctx.ok_value(after12, expected[i][j][1] * 1000, "Descanso de 12h")
			ctx.ok_value(after24, expected[i][j][2] * 1000, "Descanso de 24h")
			print("T04 R=%d nível=%d início=30000000 chegada=%d 12h=%d 24h=%d" % [
				resistance, level, arrived.value, after12.value, after24.value])
