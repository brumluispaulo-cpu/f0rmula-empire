extends RefCounted

const W := preload("res://tests/experiments/component_wear/wear.gd")
const R := preload("res://core/contracts/result.gd")


@warning_ignore("integer_division")
func test_t01_catalogo_vida_e_alertas(ctx) -> void:
	var catalogue := {"asa_dianteira": 2000, "asa_traseira": 2500, "assoalho": 2500,
		"sidepods": 3000, "cobertura_motor": 3000, "motor": 2500, "ers": 3000,
		"turbo": 2500, "cambio": 3500, "escapamento": 2000, "chassi": 6000,
		"suspensao_dianteira": 2500, "suspensao_traseira": 2500, "freios": 1500, "radiador": 3000}
	for type in catalogue:
		var previous := 0
		for durability in [0, 50, 100]:
			var life: int = catalogue[type] * [500, 1000, 1500][durability / 50]
			var initial := W.fresh(type, durability, 77)
			ctx.ok(initial, "Componente catalogado")
			ctx.ok_value(W.assessment(initial.value), {"condition_bps": 10000, "alert": "normal",
				"usable": true, "theoretical_life_m": life}, "Condição e vida inicial")
			var driven := W.advance(initial.value, 100_000, 100)
			var actual: int = W.assessment(driven.value).value["condition_bps"]
			var expected := 10000 - (1_000_000_000 + life - 1) / life
			ctx.eq(actual, expected, "Desgaste em distância equivalente")
			ctx.is_true(actual > previous, "Maior durabilidade conserva mais condição")
			previous = actual
	var brake := _start("freios", 0, 50)
	var depleted := W.advance(brake, 1_000_000, 100)
	ctx.eq([depleted.value["balance"], depleted.value["metres"]], [0, 1_000_000], "Satura e contabiliza bloco solicitado")
	ctx.fails(W.advance(depleted.value, 1, 100), R.INVALID_STATE, "Peça zerada já não avança")
	ctx.ok_value(W.advance(depleted.value, 0, 100), depleted.value, "Zero metros após esgotamento")
	var motor := _start()
	var maximum: int = motor["balance"]
	for row in [[30, 1, "normal"], [30, 0, "atencao"], [10, 1, "atencao"], [10, 0, "critico"]]:
		motor["balance"] = maximum / 100 * row[0] + row[1]
		ctx.eq(W.assessment(motor).value["alert"], row[2], "Limiar usa saldo exato")
	motor["balance"] = 1
	ctx.eq([W.assessment(motor).value["condition_bps"], W.assessment(motor).value["usable"]],
		[0, true], "Exibição truncada não torna o componente inutilizável")


func test_t02_reparos_e_novo_desgaste(ctx) -> void:
	var worn: Dictionary = W.advance(_start("motor", 50, 7), 1_000_000, 100).value
	var first := W.repair(worn, 15)
	ctx.ok(first, "Primeiro reparo recupera 15% da perda")
	ctx.eq(_read(first.value), [6600, 2, 1, 1_000_000], "Primeiro reparo")
	var second := W.repair(first.value, 20)
	ctx.ok(second, "Segundo reparo recupera 20% da perda restante")
	ctx.eq(_read(second.value), [7280, 0, 2, 1_000_000], "Confiabilidade no piso e quilometragem preservada")
	ctx.fails(W.repair(second.value, 15), R.INVALID_STATE, "Terceiro reparo")
	var again := W.advance(second.value, 305_000, 120)
	ctx.eq(_read(again.value), [5816, 0, 2, 1_305_000], "Desgaste incremental preserva reparos")
	ctx.eq([again.value["type"], again.value["durability"]], ["motor", 50], "Atributos fixos")
	ctx.eq(W.assessment(again.value).value.keys().size(), 4, "Consulta sem modificador de desempenho")
	for type in ["motor", "turbo", "cambio", "suspensao_dianteira", "suspensao_traseira", "radiador"]:
		ctx.ok(W.repair(W.advance(_start(type), 1000, 100).value, 20), "Componente reparável")
	for type in ["asa_dianteira", "asa_traseira", "assoalho", "sidepods", "cobertura_motor", "ers",
			"escapamento", "chassi", "freios"]:
		ctx.fails(W.repair(W.advance(_start(type), 1000, 100).value, 20), R.INVALID_STATE, "Componente não reparável")
	ctx.fails(W.repair(_start(), 20), R.INVALID_STATE, "Sem desgaste a reparar")
	var empty := W.advance(_start("motor", 0), 1_000_000, 150)
	ctx.fails(W.repair(empty.value, 20), R.INVALID_STATE, "Peça zerada não admite reparo")


func test_t03_validacao_limites_particoes(ctx) -> void:
	for args in [[&"motor", 50, 90], ["desconhecido", 50, 90], ["motor", -1, 90], ["motor", 101, 90],
			["motor", 50.0, 90], ["motor", 50, true], ["motor", 50, 101]]:
		ctx.fails(W.fresh(args[0], args[1], args[2]), R.INVALID_ARGUMENT, "Criação inválida")
	var initial := _start("chassi", 100, 90)
	var saved := initial.duplicate()
	ctx.eq(initial["balance"], 90_000_000_000_000_000, "Maior saldo permitido")
	ctx.eq(W.assessment(initial).value["condition_bps"], 10000, "Avaliação do maior saldo")
	for change in [{"balance": -1}, {"balance": initial["balance"] + 1}, {"balance": 0.0},
			{"repairs": 3}, {"repairs": -1}, {"metres": -1}, {"metres": 1_000_000_001}, {"extra": 0}]:
		var bad := initial.duplicate()
		bad.merge(change, true)
		ctx.fails(W.assessment(bad), R.INVALID_ARGUMENT, "Estado inválido")
		ctx.fails(W.advance(bad, 1, 100), R.INVALID_ARGUMENT, "Avanço rejeita estado inválido")
		ctx.fails(W.repair(bad, 15), R.INVALID_ARGUMENT, "Reparo rejeita estado inválido")
	var coercible := initial.duplicate()
	coercible.erase("type")
	coercible[&"type"] = "chassi"
	ctx.fails(W.assessment(coercible), R.INVALID_ARGUMENT, "Chave coercível")
	for args in [[-1, 100], [1_000_001, 100], [1.0, 100], [1, 49], [1, 151], [1, true]]:
		ctx.fails(W.advance(initial, args[0], args[1]), R.INVALID_ARGUMENT, "Avanço inválido")
	for rate in [14, 21, 15.0, true]:
		ctx.fails(W.repair(initial, rate), R.INVALID_ARGUMENT, "Taxa de reparo inválida")
	ctx.ok_value(W.advance(initial, 0, 150), initial, "Distância zero")
	var edge := initial.duplicate()
	edge["metres"] = 999_000_000
	var maximum := W.advance(edge, 1_000_000, 150)
	ctx.ok(maximum, "Maior distância e desgaste por chamada")
	ctx.eq(maximum.value["metres"], 1_000_000_000, "Quilometragem máxima")
	ctx.eq(maximum.value["balance"], 75_000_000_000_000_000, "Produto extremo exato")
	ctx.fails(W.advance(maximum.value, 1, 100), R.OVERFLOW, "Quilometragem não ultrapassa o limite")
	var motor := _start()
	var whole: Dictionary = W.advance(motor, 305000, 115).value
	var split: Dictionary = W.advance(W.advance(motor, 105001, 115).value, 199999, 115).value
	ctx.eq(split, whole, "Partições antes do reparo")
	var repaired: Dictionary = W.repair(split, 17).value
	var once: Dictionary = W.advance(repaired, 305000, 115).value
	var pieces: Dictionary = W.advance(W.advance(repaired, 304999, 115).value, 1, 115).value
	ctx.eq(pieces, once, "Partições após o reparo")
	ctx.eq(W.advance(repaired, 305000, 115).value, once, "Replay")
	var next: Dictionary = W.advance(initial, 0, 100).value
	next["balance"] = 0
	ctx.eq(initial, saved, "Entrada preservada e saída defensiva")


@warning_ignore("integer_division")
func test_t04_vinte_e_sete_casos_e_trajetoria(ctx) -> void:
	for fixture in [["motor", 2500], ["freios", 1500], ["chassi", 6000]]:
		var results := []
		for band in range(3):
			var durability: int = [0, 50, 100][band]
			var nominal_m: int = fixture[1] * [500, 1000, 1500][band]
			var row := []
			for usage in [50, 100, 150]:
				var initial := _start(fixture[0], durability)
				var result := W.advance(initial, 305000, usage)
				ctx.ok(result, "Stint de 305 km")
				var view: Dictionary = W.assessment(result.value).value
				var numerator: int = 305000 * usage * 100
				ctx.eq(view["condition_bps"], 10000 - (numerator + nominal_m - 1) / nominal_m, "Oráculo por metros equivalentes")
				ctx.eq(result.value["metres"], 305000, "Quilometragem contabilizada")
				row.append(view["condition_bps"])
			results.append(row)
		print("T04 %s condição_bps por durabilidade e uso: %s" % [fixture[0], str(results)])
	var worn: Dictionary = W.advance(_start("motor", 50, 80), 1_000_000, 100).value
	var repaired: Dictionary = W.repair(worn, 20).value
	var final: Dictionary = W.advance(repaired, 305000, 120).value
	ctx.eq([_read(worn), _read(repaired), _read(final)],
		[[6000, 80, 0, 1000000], [6800, 75, 1, 1000000], [5336, 75, 1, 1305000]], "Referência analítica da trajetória com reparo")
	print("T04 motor com reparo, condição/confiabilidade/reparos/metres: ", [_read(worn), _read(repaired), _read(final)])


func _start(type: String = "motor", durability: int = 50, reliability: int = 50) -> Dictionary:
	return W.fresh(type, durability, reliability).value


func _read(state: Dictionary) -> Array:
	return [W.assessment(state).value["condition_bps"], state["reliability"], state["repairs"], state["metres"]]
