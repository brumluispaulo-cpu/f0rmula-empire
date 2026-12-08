extends RefCounted

const S := preload("res://tests/experiments/sector_performance/sector.gd")
const R := preload("res://core/contracts/result.gd")
const DIMS := ["power_speed", "acceleration", "aero", "braking", "mechanical_grip"]
const CONTROLS := ["setup", "strategy", "experience_adaptation"]
const FACTORS := ["tyres", "weather", "fuel", "fatigue", "damage"]


func test_t01_pesos_e_precisao(ctx) -> void:
	for points in [0, 8137, 10000]:
		var homogeneous := _homogeneous(points)
		ctx.ok(homogeneous, "Vetores homogêneos")
		ctx.eq(homogeneous.value["score_bps"], points, "Neutralidade e extremos")
		ctx.eq(homogeneous.value["base_num"], points * 10000, "Numerador exato")
	var weights := _vector(DIMS, [30, 25, 20, 15, 10])
	var uniform := _fill(DIMS, 4000)
	var controls := _fill(CONTROLS, 4000)
	var modifiers := _fill(FACTORS, 10000)
	var components := uniform.duplicate()
	components["power_speed"] += 1000
	ctx.eq(S.evaluate(weights, components, uniform, controls, modifiers, null).value["score_bps"], 4150,
		"Uma dimensão de componentes contribui 30% × 50%")
	var driver := uniform.duplicate()
	driver["aero"] += 1000
	ctx.eq(S.evaluate(weights, uniform, driver, controls, modifiers, null).value["score_bps"], 4050,
		"Uma dimensão de piloto contribui 20% × 25%")
	ctx.eq(S.evaluate(weights, _fill(DIMS, 5000), uniform, controls, modifiers, null).value["score_bps"],
		4500, "Categoria componentes pesa 50%")
	ctx.eq(S.evaluate(weights, uniform, _fill(DIMS, 5000), controls, modifiers, null).value["score_bps"],
		4250, "Categoria piloto pesa 25%")
	for i in range(CONTROLS.size()):
		var altered := controls.duplicate()
		altered[CONTROLS[i]] += 1000
		ctx.eq(S.evaluate(weights, uniform, uniform, altered, modifiers, null).value["score_bps"],
			[4100, 4100, 4050][i], "Categorias restantes pesam 10%, 10%, 5%")
	var sparse := _vector(DIMS, [199, 0, 0, 0, 0])
	var exact := S.evaluate(_vector(DIMS, [1, 99, 0, 0, 0]), sparse, sparse, _fill(CONTROLS, 0), modifiers, null)
	ctx.eq([exact.value["component_num"], exact.value["driver_num"], exact.value["base_num"],
		exact.value["base_bps"]], [199, 199, 14925, 1], "Somar antes do truncamento")


func test_t02_cinco_setores_dois_carros(ctx) -> void:
	var sectors := [[55,20,10,10,5], [15,50,10,10,15], [10,10,50,15,15], [10,15,15,50,10], [20,15,15,10,40]]
	var cars := [[9300,8300,5800,5900,7000], [6500,7200,9400,9200,7000]]
	var drivers := [[8000,7500,7800,8500,8100], [6500,6700,8800,9400,8700]]
	# Referência calculada sobre as frações da média ponderada, arredondada ao fim.
	var expected := [[[8039,7848],[7504,7313]], [[7739,7653],[7599,7513]], [[7190,7314],[8143,8267]],
		[[7294,7392],[8167,8264]], [[7587,7602],[7659,7674]]]
	var controls := _vector(CONTROLS, [8123,7567,6789])
	var neutral := _fill(FACTORS, 10000)
	for i in range(5):
		var weights := _vector(DIMS, sectors[i])
		var row := []
		for car in cars:
			var values := []
			for driver in drivers:
				var result := S.evaluate(weights, _vector(DIMS, car), _vector(DIMS, driver), controls, neutral, null)
				ctx.ok(result, "Setor válido")
				values.append(result.value["score_bps"])
			row.append(values)
		ctx.eq(row, expected[i], "Oráculo para dois carros e troca isolada do piloto")
		ctx.eq(row[0][0] > row[1][0], i < 2, "A vantagem depende do setor")
		print("T02 setor %d [carro potência, carro aero/frenagem] × [piloto base, alternativo] = %s" % [i + 1, str(row)])


func test_t03_modificadores_e_ar_sujo(ctx) -> void:
	var values := [8000, 9101, 9789, 8123, 9457]
	var expected_single := [6509, 7405, 7965, 6609, 7695]
	for i in range(FACTORS.size()):
		var isolated := _fill(FACTORS, 10000)
		isolated[FACTORS[i]] = values[i]
		ctx.eq(_homogeneous(8137, isolated).value["score_bps"], expected_single[i], "Cada fator só uma vez")
	var combined := _vector(FACTORS, values)
	var result := _homogeneous(8137, combined)
	ctx.eq(result.value["after_modifiers"], _vector(FACTORS, [6509,5923,5798,4709,4453]),
		"Truncamento canônico. Inverter os dois primeiros daria 5924 no segundo estágio")
	ctx.eq(result.value["score_bps"], 4453, "Resultado combinado")
	var reversed := {}
	for index in range(FACTORS.size() - 1, -1, -1):
		reversed[FACTORS[index]] = values[index]
	ctx.eq(_homogeneous(8137, reversed).value, result.value, "Ordem de inserção não altera cálculo")
	for gap in [0, 999, 1000, 1001, null, 3_600_000]:
		var applied: bool = gap != null and gap <= 1000
		var air := _homogeneous(8137, combined, gap)
		ctx.eq([air.value["dirty_air"], air.value["score_bps"]], [applied, 4363 if applied else 4453],
			"Ar sujo aplicado uma vez após os fatores")
		ctx.eq(air.value["base_bps"], 8137, "Ar sujo não altera a base")
	ctx.eq(_homogeneous(8137, _fill(FACTORS, 10000), 1000).value["score_bps"], 7974, "Ar sujo isolado")
	combined["fatigue"] = 0
	ctx.eq(_homogeneous(8137, combined, 0).value["score_bps"], 0, "Fator zero satura o escore")
	print("T03 isolados=%s combinado=4453 com_ar_sujo=4363" % str(expected_single))


func test_t04_validacao_e_defesa(ctx) -> void:
	var valid := [_fill(DIMS, 20), _fill(DIMS, 10000), _fill(DIMS, 10000),
		_fill(CONTROLS, 10000), _fill(FACTORS, 10000), null]
	var saved := valid.duplicate(true)
	for index in range(5):
		var key: String = valid[index].keys()[0]
		for value in [-1, 101 if index == 0 else 10001, 20.0, true, "20"]:
			var bad := valid.duplicate(true)
			bad[index][key] = value
			ctx.fails(_evaluate(bad), R.INVALID_ARGUMENT, "Valor de vetor inválido")
		# Campo ausente, extra, substituição e chave StringName são recusados.
		for kind in ["missing", "extra", "wrong", "coercible"]:
			var bad := valid.duplicate(true)
			if kind != "extra":
				bad[index].erase(key)
			if kind in ["extra", "wrong"]:
				bad[index]["unknown"] = 0
			if kind == "coercible":
				bad[index][StringName(key)] = valid[index][key]
			ctx.fails(_evaluate(bad), R.INVALID_ARGUMENT, "Campos de vetor exatos")
		var wrong_type := valid.duplicate()
		wrong_type[index] = []
		ctx.fails(_evaluate(wrong_type), R.INVALID_ARGUMENT, "Estrutura de vetor inválida")
	for total_delta in [-1, 1]:
		var bad := valid.duplicate(true)
		bad[0]["power_speed"] += total_delta
		ctx.fails(_evaluate(bad), R.INVALID_ARGUMENT, "Soma deve ser 100")
	for gap in [-1, 3_600_001, 1000.0, "0", false]:
		var bad := valid.duplicate()
		bad[5] = gap
		ctx.fails(_evaluate(bad), R.INVALID_ARGUMENT, "Gap inválido")
	var result := _evaluate(valid)
	ctx.ok(result, "Máximo aceito")
	ctx.eq([result.value["component_num"], result.value["driver_num"], result.value["base_num"],
		result.value["score_bps"]], [1000000, 1000000, 100000000, 10000], "Máximo exato")
	ctx.eq(_evaluate(valid).value, result.value, "Replay determinístico")
	result.value["after_modifiers"]["tyres"] = -1
	ctx.eq(valid, saved, "Entradas preservadas e saída defensiva")
	ctx.eq(_evaluate(valid).value["after_modifiers"]["tyres"], 10000, "Saídas independentes")


func _evaluate(args: Array) -> R:
	return S.evaluate(args[0], args[1], args[2], args[3], args[4], args[5])


func _homogeneous(points: int, modifiers: Dictionary = {}, gap: Variant = null) -> R:
	var scores := _fill(DIMS, points)
	return S.evaluate(_fill(DIMS, 20), scores, scores, _fill(CONTROLS, points),
		_fill(FACTORS, 10000) if modifiers.is_empty() else modifiers, gap)


func _fill(keys: Array, value: int) -> Dictionary:
	var output := {}
	for key in keys:
		output[key] = value
	return output


func _vector(keys: Array, values: Array) -> Dictionary:
	var output := {}
	for i in range(keys.size()):
		output[keys[i]] = values[i]
	return output
