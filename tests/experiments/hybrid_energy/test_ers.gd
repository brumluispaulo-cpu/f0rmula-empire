extends RefCounted

const E := preload("res://tests/experiments/hybrid_energy/ers.gd")
const R := preload("res://core/contracts/result.gd")
const J := 1_000_000


func test_t01_categorias_modos_e_referencia(ctx) -> void:
	for fixture in [["F2000", 5000, 75_000, 100_000], ["F1000", 10000, 150_000, 200_000]]:
		var unit := _unit(fixture[0], fixture[1], fixture[2])
		var capacity: int = fixture[1] * 3600 * J
		ctx.ok_value(E.initial_charge(unit), capacity, "Largada com carga instalada cheia")
		for mode in range(1, 6):
			var expected: int = [0, 18_750, 37_500, 56_250, 75_000][mode - 1] * (1 if fixture[0] == "F2000" else 2) * J
			var result := E.discharge(unit, capacity, mode, 100, 1000)
			ctx.ok(result, "Modo válido")
			ctx.eq(result.value["requested_uj"], expected, "Referência em joules para um segundo")
			ctx.eq(result.value["useful_uj"], expected, "Saída com eficiência unitária")
			ctx.eq(result.value["charge_uj"], capacity - expected, "Saldo após entrega")
		ctx.ok_value(E.initial_charge(_unit(fixture[0], 1, fixture[3])), 3600 * J, "Capacidade menor e teto de potência")
		ctx.fails(E.initial_charge(_unit(fixture[0], fixture[1] + 1, fixture[2])), R.INVALID_ARGUMENT, "Teto de capacidade")
		ctx.fails(E.initial_charge(_unit(fixture[0], fixture[1], fixture[3] + 1)), R.INVALID_ARGUMENT, "Teto de potência")
	var basic := _unit()
	var partial := E.discharge(basic, 18_000_000 * J, 2, 80, 2000)
	ctx.eq(partial.value["useful_uj"], 30_000 * J, "25% × 80% por dois segundos")
	for args in [[0, 1000], [100, 0]]:
		var zero := E.discharge(basic, 18_000_000 * J, 5, args[0], args[1])
		ctx.eq(zero.value["withdrawn_uj"], 0, "Disponibilidade ou duração nula")
		ctx.eq(zero.value["charge_uj"], 18_000_000 * J, "Carga preservada")


func test_t02_balanco_alertas_e_recarga(ctx) -> void:
	var unit := _unit("F2000", 1, 1, 40_000, 50, 75)
	var draw := E.discharge(unit, 7, 5, 100, 1)
	ctx.ok_value(draw, {"charge_uj": 1, "requested_uj": 1000, "requested_remainder_tenths_uj": 0,
		"useful_uj": 3, "withdrawn_uj": 6, "loss_uj": 3, "charge_limited": true,
		"empty": false, "unusable_residual_uj": 1}, "Carga parcial, resíduo explícito e conservação")
	var no_power := E.discharge(unit, 1, 5, 100, 1)
	ctx.eq(no_power.value["withdrawn_uj"], 0, "Resíduo não é consumido sem saída")
	var empty := E.discharge(unit, 0, 5, 100, 1)
	ctx.eq([empty.value["useful_uj"], empty.value["empty"], empty.value["charge_limited"]],
		[0, true, true], "Bateria vazia sem energia elétrica")
	var capacity := 3600 * J
	for fixture in [[1, "critico"], [0, "critico"], [180 * J, "critico"], [180 * J + 1, "atencao"],
			[720 * J, "atencao"], [720 * J + 1, "normal"], [capacity, "normal"]]:
		ctx.ok_value(E.assessment(unit, fixture[0]), {"alert": fixture[1], "empty": fixture[0] == 0}, "Alerta inclusivo")
	var recharge := E.recover(unit, 0, 50, 100)
	ctx.ok_value(recharge, {"charge_uj": 1500 * J, "capturable_uj": 2000 * J,
		"stored_uj": 1500 * J, "not_stored_uj": 500 * J, "efficiency_remainder_hundredths_uj": 0},
		"Frenagem de 20 kW por 0,1 s e eficiência de 75%")
	ctx.eq(E.discharge(unit, recharge.value["charge_uj"], 5, 100, 1).value["useful_uj"], 1000, "Volta a entregar energia")
	var full := E.recover(unit, capacity - 100, 50, 100)
	ctx.eq([full.value["charge_uj"], full.value["stored_uj"], full.value["not_stored_uj"]],
		[capacity, 100, 2000 * J - 100], "Excedente compõe a dissipação sem ultrapassar capacidade")
	for args in [[0, 100], [50, 0]]:
		ctx.eq(E.recover(unit, 0, args[0], args[1]).value["capturable_uj"], 0, "Sem frenagem ou duração")
	var rounded := E.discharge(_unit("F2000", 1, 1, 1, 83), 13, 5, 100, 1)
	ctx.eq([rounded.value["useful_uj"], rounded.value["withdrawn_uj"], rounded.value["loss_uj"]],
		[10, 13, 3], "Retirada usa teto inteiro")


func test_t03_validacao_particoes_e_replay(ctx) -> void:
	var unit := _unit("F1000", 10000, 200_000, 200_000)
	var capacity := 36_000_000 * J
	for override in [{"category": "F3000"}, {"category": &"F1000"}, {"capacity_wh": 0}, {"capacity_wh": 1.0},
			{"nominal_w": 0}, {"nominal_w": 200001}, {"recovery_w": 200001}, {"recovery_w": -1},
			{"discharge_eff": 0}, {"discharge_eff": true}, {"recovery_eff": 101}, {"recovery_eff": -1},
			{"unknown": 1}, {"nominal_w": 9223372036854775807}]:
		var bad := unit.duplicate()
		bad.merge(override, true)
		ctx.fails(E.initial_charge(bad), R.INVALID_ARGUMENT, "Unidade inválida")
		ctx.fails(E.discharge(bad, 0, 5, 100, 1), R.INVALID_ARGUMENT, "Descarga recusada")
		ctx.fails(E.recover(bad, 0, 100, 1), R.INVALID_ARGUMENT, "Recuperação recusada")
	for args in [[-1, 1, 100, 1], [capacity + 1, 1, 100, 1], [0.0, 1, 100, 1], [0, 0, 100, 1],
			[0, 6, 100, 1], [0, 1.0, 100, 1], [0, 1, -1, 1], [0, 1, 101, 1],
			[0, 1, true, 1], [0, 1, 100, -1], [0, 1, 100, 60001], [0, 1, 100, 1.0]]:
		ctx.fails(E.discharge(unit, args[0], args[1], args[2], args[3]), R.INVALID_ARGUMENT, "Descarga inválida")
	for args in [[-1, 100, 1], [capacity + 1, 100, 1], [0, 101, 1], [0, true, 1], [0, 100, 60001]]:
		ctx.fails(E.recover(unit, args[0], args[1], args[2]), R.INVALID_ARGUMENT, "Frenagem inválida")
	var baseline := unit.duplicate()
	var whole := E.discharge(unit, capacity, 5, 100, 60_000)
	ctx.eq(whole.value["useful_uj"], 12_000_000 * J, "Teto de potência e duração")
	var first := E.discharge(unit, capacity, 5, 100, 10_000)
	var last := E.discharge(unit, first.value["charge_uj"], 5, 100, 50_000)
	ctx.eq(last.value["charge_uj"], whole.value["charge_uj"], "Partição exata de descarga")
	var brake := E.recover(unit, 0, 100, 10_000)
	var split := E.recover(unit, brake.value["charge_uj"], 100, 50_000)
	ctx.eq(brake.value["capturable_uj"] + split.value["capturable_uj"], 12_000_000 * J, "Captura aditiva")
	ctx.eq(split.value["charge_uj"], E.recover(unit, 0, 100, 60_000).value["charge_uj"], "Partição exata de recuperação")
	var tiny := _unit("F2000", 1, 1, 1, 100, 1)
	var short := E.discharge(tiny, 100, 2, 1, 1)
	ctx.eq([short.value["useful_uj"], short.value["requested_remainder_tenths_uj"]], [2, 5], "Pedido de 2,5 µJ")
	ctx.eq(E.discharge(tiny, 100, 2, 1, 2).value["useful_uj"], 5, "Dois milissegundos em um quantum")
	ctx.eq(E.discharge(tiny, short.value["charge_uj"], 2, 1, 1).value["charge_uj"], 96, "Duas operações entregam 4 µJ")
	ctx.eq(E.recover(tiny, 0, 1, 1).value["efficiency_remainder_hundredths_uj"], 10, "Recuperação quantizada explicita fração")
	ctx.eq(E.discharge(unit, capacity, 5, 100, 60_000).value, whole.value, "Replay")
	ctx.eq(unit, baseline, "Configuração de entrada preservada")


@warning_ignore("integer_division")
func test_t04_vinte_ciclos_por_categoria(ctx) -> void:
	# Oráculo em joules inteiros. As fixtures foram escolhidas para divisões exatas.
	for case in [["F2000", 5000, 75_000, 100_000, 80, 90, 18_000_000, 4_500_000, 5, 4, 9, 10],
			["F1000", 10000, 150_000, 200_000, 75, 85, 36_000_000, 9_000_000, 4, 3, 17, 20]]:
		var unit := _unit(case[0], case[1], case[2], case[3], case[4], case[5])
		var cap: int = case[6]
		var expected := cap
		var charge: int = E.initial_charge(unit).value
		var totals := [0, 0, 0, 0, 0, 0] # retirada, útil, perda, captável, armazenada, dissipação
		var empty_count := 0
		var full_count := 0
		for i in range(20):
			var useful: int = mini(case[7] if i < 10 else 0, expected * case[9] / case[8])
			var withdrawn: int = useful * case[8] / case[9]
			var discharge := E.discharge(unit, charge, 5 if i < 10 else 1, 100, 60_000)
			expected -= withdrawn
			ctx.eq([discharge.value["charge_uj"], discharge.value["useful_uj"], discharge.value["withdrawn_uj"]],
				[expected * J, useful * J, withdrawn * J], "Descarga coincide com oráculo em joules")
			var captured: int = case[3] * (1 if i < 10 else 60)
			var stored: int = mini(cap - expected, captured * case[10] / case[11])
			var regeneration := E.recover(unit, discharge.value["charge_uj"], 100, 1000 if i < 10 else 60_000)
			expected += stored
			charge = regeneration.value["charge_uj"]
			ctx.eq([charge, regeneration.value["capturable_uj"], regeneration.value["stored_uj"]],
				[expected * J, captured * J, stored * J], "Frenagem coincide com oráculo em joules")
			var step := [discharge.value["withdrawn_uj"], discharge.value["useful_uj"], discharge.value["loss_uj"],
				regeneration.value["capturable_uj"], regeneration.value["stored_uj"], regeneration.value["not_stored_uj"]]
			for k in range(step.size()):
				totals[k] += step[k]
			empty_count += int(discharge.value["empty"])
			full_count += int(charge == cap * J)
		ctx.eq(totals[0], totals[1] + totals[2], "Conservação na descarga total")
		ctx.eq(totals[3], totals[4] + totals[5], "Conservação na recuperação total")
		ctx.eq(charge, cap * J + totals[4] - totals[0], "Balanço final de carga")
		ctx.is_true(empty_count > 0 and full_count > 0, "Esgotamento e saturação presentes")
		print("T04 %s retirada/útil/perda/captável/armazenada/dissipada (µJ)=%s vazios=%d cheios=%d carga_final=%d" %
			[case[0], str(totals), empty_count, full_count, charge])


func _unit(category: String = "F2000", capacity_wh: int = 5000, nominal_w: int = 75000,
		recovery_w: int = 0, discharge_eff: int = 100, recovery_eff: int = 100) -> Dictionary:
	return {"category": category, "capacity_wh": capacity_wh, "nominal_w": nominal_w, "recovery_w": recovery_w,
		"discharge_eff": discharge_eff, "recovery_eff": recovery_eff}
