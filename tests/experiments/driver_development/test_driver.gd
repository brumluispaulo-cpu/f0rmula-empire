extends RefCounted

const D := preload("res://tests/experiments/driver_development/driver.gd")
const R := preload("res://core/contracts/result.gd")
const MAX := 9223372036854775807
const OBSERVED := ["reflexos", "resistencia_fisica", "frenagem", "feedback_tecnico"]
const DECLINE := {"reflexos": 1, "resistencia_fisica": 3}


func test_t01_limites_e_potencial(ctx) -> void:
	for pair in [[16, 6], [20, 6], [21, 4], [25, 4], [26, 3], [30, 3], [31, 2], [35, 2], [36, 1]]:
		var driver := _driver(pair[0])
		ctx.ok_value(driver.gain(1, {"velocidade": 1}), {"velocidade": 1}, "Primeira atividade")
		ctx.ok_value(driver.gain(1, {"velocidade": MAX}), {"velocidade": pair[1] - 1}, "Segunda atividade satura")
		ctx.ok_value(driver.gain(1, {"velocidade": 1, "feedback_tecnico": MAX}),
			{"velocidade": 0, "feedback_tecnico": pair[1]}, "Orçamento por atributo e por ano")
		ctx.eq(driver.snapshot()["used"]["velocidade"], pair[1], "Limite na idade %d" % pair[0])
	var values := _uniform(99)
	var potential := _uniform(100)
	potential["feedback_tecnico"] = 99
	var ceiling: D = D.create("fixture:teto", 16, values, potential).value
	ctx.ok_value(ceiling.gain(1, {"frenagem": 90, "feedback_tecnico": 2}),
		{"frenagem": 1, "feedback_tecnico": 0}, "Potencial individual e teto de 100")
	ctx.eq(ceiling.snapshot()["values"]["frenagem"], 100, "Valor máximo")
	ctx.eq(ceiling.snapshot()["used"]["frenagem"], 1, "Só ganho efetivo consome orçamento")
	ctx.eq(ceiling.snapshot()["used"]["feedback_tecnico"], 0, "Pedido saturado não consome orçamento")


func test_t02_declino_e_fechamento(ctx) -> void:
	var driver := _driver(31, 4)
	ctx.ok(driver.close_year(1, DECLINE), "31 para 32")
	ctx.eq(driver.snapshot()["values"], _uniform(4), "Sem redução antes de 33")
	ctx.ok_value(driver.gain(2, {"reflexos": 2}), {"reflexos": 2}, "Esgota orçamento de reflexos")
	ctx.ok_value(driver.gain(2, {"reflexos": 2}), {"reflexos": 0}, "Sem novo orçamento na mesma temporada")
	ctx.ok(driver.close_year(2, DECLINE), "32 para 33 com declínio")
	var closed := driver.snapshot()
	ctx.eq(closed["age"], 33, "Idade atingida dispara declínio")
	ctx.eq(closed["values"]["reflexos"], 5, "Redução mínima de um ponto")
	ctx.eq(closed["values"]["resistencia_fisica"], 1, "Redução máxima de três pontos")
	ctx.eq(closed["values"]["frenagem"], 4, "Atributo técnico preservado")
	ctx.eq(closed["potential"], _uniform(100), "Potencial preservado")
	ctx.eq(closed["used"], _uniform(0), "Novo orçamento somente na próxima temporada")
	ctx.fails(driver.gain(2, {"reflexos": 1}), R.INVALID_STATE, "Perda física não reabre orçamento anterior")
	ctx.fails(driver.close_year(2, DECLINE), R.INVALID_STATE, "Fechamento duplicado")
	ctx.eq(driver.snapshot(), closed, "Comandos do ano fechado não alteram estado")
	ctx.ok(driver.close_year(3, DECLINE), "Fechamento sequencial")
	ctx.eq(driver.snapshot()["values"]["resistencia_fisica"], 0, "Saturação no zero")


func test_t03_validacao_rollback_e_replay(ctx) -> void:
	var values := _uniform(8)
	var potential := _uniform(40)
	for invalid_id in ["", "sem espaco", &"fixture:p1"]:
		ctx.fails(D.create(invalid_id, 18, values, potential), R.INVALID_ARGUMENT, "StableId inválido")
	for age in [15, 16.0, true]:
		ctx.fails(D.create("fixture:p1", age, values, potential), R.INVALID_ARGUMENT, "Idade inválida")
	for bad in [-1, 101, 8.0]:
		var bad_values := values.duplicate()
		bad_values["frenagem"] = bad
		ctx.fails(D.create("fixture:p1", 18, bad_values, potential), R.INVALID_ARGUMENT, "Atributo inválido")
	var partial := potential.duplicate()
	partial.erase("frenagem")
	ctx.fails(D.create("fixture:p1", 18, values, partial), R.INVALID_ARGUMENT, "Potencial incompleto")
	partial["frenagem"] = 7
	ctx.fails(D.create("fixture:p1", 18, values, partial), R.INVALID_ARGUMENT, "Potencial abaixo do valor")
	var driver: D = D.create("fixture:p1", 32, values, potential).value
	var replay: D = D.create("fixture:p1", 32, values, potential).value
	var before := driver.snapshot()
	values["frenagem"] = 100
	potential["frenagem"] = 0
	var copy := driver.snapshot()
	copy["values"]["frenagem"] = 0
	copy["potential"].clear()
	copy["used"]["reflexos"] = 99
	ctx.eq(driver.snapshot(), before, "Cópias defensivas na entrada e saída")
	for bad in [{"reflexos": 1, "desconhecido": 0}, {"reflexos": 1, "frenagem": -1},
			{"frenagem": 1.0}, {&"frenagem": 1}, {"frenagem": true}, []]:
		ctx.fails(driver.gain(1, bad), R.INVALID_ARGUMENT, "Lote de ganhos inválido é atômico")
	for bad in [{"reflexos": 0, "resistencia_fisica": 1}, {"reflexos": 1, "resistencia_fisica": 4},
			{"reflexos": 1, "resistencia_fisica": 1.0}, {"reflexos": 1}, {"reflexos": 1, "frenagem": 2}]:
		ctx.fails(driver.close_year(1, bad), R.INVALID_ARGUMENT, "Redução inválida")
	ctx.fails(driver.gain(1.0, {"frenagem": 1}), R.INVALID_ARGUMENT, "Ano com tipo incorreto")
	ctx.fails(driver.close_year(2, DECLINE), R.INVALID_STATE, "Ano pulado")
	ctx.eq(driver.snapshot(), before, "Rollback integral")
	for individual in [driver, replay]:
		ctx.ok_value(individual.gain(1, {"frenagem": 7, "reflexos": 1}),
			{"frenagem": 2, "reflexos": 1}, "Resultado estável")
		ctx.ok(individual.close_year(1, DECLINE), "Replay do fechamento")
		ctx.fails(individual.close_year(1, DECLINE), R.INVALID_STATE, "Duplicidade rejeitada no replay")
	ctx.eq(driver.snapshot(), replay.snapshot(), "Estado idêntico após os mesmos comandos")
	var extreme := _driver(MAX)
	var original := extreme.snapshot()
	ctx.fails(extreme.close_year(1, DECLINE), R.OVERFLOW, "Overflow da idade")
	ctx.eq(extreme.snapshot(), original, "Overflow preserva estado")


func test_t04_oito_pilotos_vinte_temporadas(ctx) -> void:
	var ages := [16, 20, 25, 30, 32, 33, 35, 40]
	var ids := ["alfa", "bravo", "charlie", "delta", "eco", "foxtrot", "golfe", "hotel"]
	for i in range(ids.size()):
		var initial := _uniform(20 + i)
		var potential := _uniform(65 + i)
		for j in range(OBSERVED.size()):
			initial[OBSERVED[j]] = [30, 18, 45, 54][j] + i
			potential[OBSERVED[j]] = [50, 45, 78, 83][j] + i
		var id: String = "fixture:" + ids[i]
		var driver: D = D.create(id, ages[i], initial, potential).value
		var marks := [_observe(initial)]
		for year in range(1, 21):
			var opening := driver.snapshot()
			ctx.eq([opening["id"], opening["age"], opening["year"]],
				[id, ages[i] + year - 1, year], "Identidade, idade e ano sequenciais")
			var age: int = ages[i] + year - 1
			var band := int(age >= 21) + int(age >= 26) + int(age >= 31) + int(age >= 36)
			var limit: int = [6, 4, 3, 2, 1][band]
			ctx.ok(driver.gain(year, _uniform(2)), "Atividade um")
			ctx.ok(driver.gain(year, _uniform(5)), "Atividade dois")
			var expected: Dictionary = opening["values"].duplicate()
			var used := {}
			for attribute in D.ATTRIBUTES:
				used[attribute] = mini(limit, potential[attribute] - expected[attribute])
				expected[attribute] += used[attribute]
			var trained := driver.snapshot()
			ctx.eq(trained["used"], used, "Ganhos efetivos respeitam teto anual e potencial")
			ctx.eq(trained["values"], expected, "Ganho exato em todos os atributos")
			var reductions := {"reflexos": 1 if year % 2 == 0 else 3, "resistencia_fisica": 2}
			ctx.ok(driver.close_year(year, reductions), "Fechamento na fixture")
			if age + 1 >= 33:
				for physical in reductions:
					expected[physical] = maxi(expected[physical] - reductions[physical], 0)
			var closed := driver.snapshot()
			ctx.eq(closed["values"], expected, "Declínio, saturação e atributos técnicos")
			ctx.eq(closed["potential"], potential, "Potencial fixo")
			ctx.eq(closed["used"], _uniform(0), "Novo ano sem consumo")
			if year in [10, 20]:
				marks.append(_observe(closed["values"]))
		print("T04 %s idade=%d | início=%s após10=%s após20=%s" % [id, ages[i], marks[0], marks[1], marks[2]])


func _driver(age: int, points: int = 0) -> D:
	return D.create("fixture:piloto", age, _uniform(points), _uniform(100)).value


func _uniform(points: int) -> Dictionary:
	var values := {}
	for attribute in D.ATTRIBUTES:
		values[attribute] = points
	return values


func _observe(values: Dictionary) -> Array:
	return OBSERVED.map(func(attribute): return values[attribute])
