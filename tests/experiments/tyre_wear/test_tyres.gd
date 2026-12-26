extends RefCounted

const T := preload("res://tests/experiments/tyre_wear/tyres.gd")
const R := preload("res://core/contracts/result.gd")
const NAMES := ["macio", "medio", "duro", "intermediario", "chuva_intensa"]
const SOFT_WEAR := 75_000_000_000


func test_t01_compostos_e_controles(ctx) -> void:
	var specs := [[75, 90000, 105000, 10000, "vermelho"], [120, 85000, 100000, 9850, "amarelo"],
		[170, 80000, 95000, 9700, "branco"], [110, 60000, 85000, null, "verde"], [150, 45000, 75000, null, "azul"]]
	for i in range(NAMES.size()):
		var spec: Array = specs[i]
		var start: Dictionary = T.fresh(NAMES[i], spec[1], spec[2]).value
		var measured: Dictionary = T.assessment(start).value
		ctx.eq([measured["dry_base_bps"], measured["color"]], [spec[3], spec[4]], "Base seca e cor")
		ctx.eq([measured["front"]["thermal_loss_bps"], measured["rear"]["thermal_loss_bps"]], [0, 0], "Extremos ideais inclusivos")
		var outside: Dictionary = T.assessment(T.fresh(NAMES[i], spec[1] - 100, spec[2] + 100).value).value
		ctx.eq([outside["front"]["thermal_loss_bps"], outside["rear"]["thermal_loss_bps"]], [1, 1], "Bordas da faixa")
		var life: int = spec[0] * 1000
		var penultimate := T.advance(start, life - 1, 3, 3, _inputs())
		ctx.eq(penultimate.value["state"]["front"]["wear"], (life - 1) * 1_000_000, "Desgaste neutro por metro")
		var last := T.advance(penultimate.value["state"], 1, 3, 3, _inputs())
		ctx.eq(last.value["state"]["rear"]["wear"], life * 1_000_000, "Durabilidade nominal")
		ctx.eq(last.value["condition_bps"], {"front": 0, "rear": 0}, "Esgotado na durabilidade nominal")
	var soft: Dictionary = T.fresh("macio", 90000, 90000).value
	var previous := [0, 0]
	for i in range(5):
		var aggression: Dictionary = T.advance(soft, 1000, i + 1, 3, _inputs()).value["state"]
		var usage: Dictionary = T.advance(soft, 1000, 3, i + 1, _inputs()).value["state"]
		var pair := [aggression["front"]["wear"], usage["front"]["wear"]]
		ctx.eq(pair, [[750_000_000, 700_000_000], [900_000_000, 850_000_000], [1_000_000_000, 1_000_000_000],
			[1_200_000_000, 1_200_000_000], [1_450_000_000, 1_450_000_000]][i], "Referência independente dos controles")
		ctx.is_true(pair[0] > previous[0] and pair[1] > previous[1], "Mais agressividade ou uso aumenta desgaste")
		previous = pair


func test_t02_eixos_temperaturas_e_particoes(ctx) -> void:
	var start: Dictionary = T.fresh("macio", 90000, 105000).value
	var input := _inputs(50, 150, 93000, 92000)
	var zero := T.advance(start, 0, 5, 5, input)
	ctx.eq(zero.value, {"state": start, "condition_bps": {"front": 10000, "rear": 10000}}, "Distância zero")
	var first := T.advance(start, 1000, 3, 3, input)
	ctx.eq(first.value["state"]["front"], {"wear": 500_000_000, "temp_mc": 93000}, "Aquece até o alvo")
	ctx.eq(first.value["state"]["rear"], {"wear": 1_500_000_000, "temp_mc": 95000}, "Resfria gradualmente")
	for distance in [2000, 1000000]:
		var part: Dictionary = start
		for length in [1000, distance - 1000]:
			part = T.advance(part, length, 3, 3, input).value["state"]
		ctx.eq(part, T.advance(start, distance, 3, 3, input).value["state"], "Partições antes ou após saturação")
	var exhausted: Dictionary = T.advance(start, 1000000, 5, 5, input).value["state"]
	ctx.eq(exhausted["rear"]["wear"], SOFT_WEAR, "Saturação")
	var cooled: Dictionary = T.advance(exhausted, 100, 1, 1, _inputs(50, 50, 0, 0)).value["state"]
	ctx.eq(cooled["rear"], {"wear": SOFT_WEAR, "temp_mc": 91000}, "Resfriar não recupera a condição")


func test_t03_perdas_limites_tipos_e_replay(ctx) -> void:
	for spec in [[SOFT_WEAR, 0], [63_750_000_000, 107], [48_750_000_000, 250],
			[22_500_000_000, 500], [11_250_000_000, 1250], [0, 2000]]:
		ctx.eq(_at_remaining(spec[0])["wear_loss_bps"], spec[1], "Âncoras, interpolação e inclinação inferior")
	for spec in [[22_500_000_001, "normal", false], [22_500_000_000, "atencao", false],
			[15_000_000_000, "atencao", false], [14_999_999_999, "atencao", true],
			[11_250_000_001, "atencao", true], [11_250_000_000, "critico", true]]:
		var status := _at_remaining(spec[0])
		ctx.eq([status["alert"], status["puncture_risk_high"]], spec.slice(1), "Limiar cru, sem arredondar")
	var thermal: Dictionary = T.assessment(T.fresh("macio", -20000, 119999).value).value
	ctx.eq([thermal["front"]["thermal_loss_bps"], thermal["rear"]["thermal_loss_bps"]], [1000, 149], "Penalidade térmica truncada e limitada")
	var start: Dictionary = T.fresh("macio", 90000, 90000).value
	var before := start.duplicate(true)
	for args in [[-1, 3, 3], [1000001, 3, 3], [1.0, 3, 3], [0, 0, 3], [0, 6, 3], [0, 3, 0],
			[0, 3, 6], [0, 3, 3.0], [0, true, 3]]:
		ctx.fails(T.advance(start, args[0], args[1], args[2], _inputs()), R.INVALID_ARGUMENT, "Controle inválido")
	for input in [_inputs(49), _inputs(100, 151), _inputs(100.0), _inputs(100, 100, 180001),
			_inputs(100, 100, 90000, -20001), _inputs(100, 100, 90000, false), {}]:
		ctx.fails(T.advance(start, 100, 3, 3, input), R.INVALID_ARGUMENT, "Condição ou alvo inválido")
	for shape in [{"wear": 1.0, "temp_mc": 90000}, {"wear": -1, "temp_mc": 90000},
			{"wear": SOFT_WEAR + 1, "temp_mc": 90000}, {"wear": 0, "temp_mc": 90000, "compound": "duro"},
			{&"wear": 0, "temp_mc": 90000}, {"wear": 0, "temp_mc": 180001}]:
		var bad := start.duplicate()
		bad["rear"] = shape
		ctx.fails(T.advance(bad, 100, 3, 3, _inputs()), R.INVALID_ARGUMENT, "Estado inválido")
		ctx.fails(T.assessment(bad), R.INVALID_ARGUMENT, "Consulta inválida")
	ctx.fails(T.fresh(&"macio", 90000, 90000), R.INVALID_ARGUMENT, "Composto com tipo coercível")
	ctx.fails(T.fresh("inexistente", 90000, 90000), R.INVALID_ARGUMENT, "Composto desconhecido")
	var original: Dictionary = T.advance(start, 250, 5, 1, _inputs()).value
	ctx.eq(T.advance(start, 250, 5, 1, _inputs()).value, original, "Replay determinístico")
	original["state"]["front"]["temp_mc"] = -20000
	ctx.eq(start, before, "Entradas preservadas e saída defensiva")


func test_t04_cinquenta_km(ctx) -> void:
	var expected := [[[6150,6850],[2666,4000],[0,0]], [[7593,8031],[5416,6250],[363,2115]],
		[[8301,8610],[6764,7352],[3197,4434]], [[7375,7852],[5000,5909],[0,1398]],
		[[8075,8425],[6333,7000],[2290,3692]]]
	for i in range(NAMES.size()):
		for j in range(3):
			var level: int = [1, 3, 5][j]
			var state: Dictionary = T.fresh(NAMES[i], 30000, 120000).value
			var stint := T.advance(state, 50000, level, level, _inputs(110, 90, 97000, 74000))
			ctx.ok(stint, "Stint válido")
			var conditions: Dictionary = stint.value["condition_bps"]
			var final: Dictionary = stint.value["state"]
			ctx.eq([conditions["front"], conditions["rear"]], expected[i][j], "Condição final bate com referência")
			ctx.eq([final["front"]["temp_mc"], final["rear"]["temp_mc"]], [97000, 74000], "Ambos atingem os alvos")
			print("T04 %s nível=%d condição_bps=%s temperatura_mc=[97000, 74000]" % [NAMES[i], level, str(conditions)])


func _at_remaining(remaining: int) -> Dictionary:
	var state: Dictionary = T.fresh("macio", 90000, 90000).value
	state["front"]["wear"] = SOFT_WEAR - remaining
	return T.assessment(state).value["front"]


func _inputs(front: Variant = 100, rear: Variant = 100,
		front_target: Variant = 90000, rear_target: Variant = 90000) -> Dictionary:
	return {"front": {"conditions_pct": front, "target_mc": front_target},
		"rear": {"conditions_pct": rear, "target_mc": rear_target}}
