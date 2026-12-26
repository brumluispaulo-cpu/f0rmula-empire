extends RefCounted

const A := preload("res://tests/experiments/car_adaptation/adaptation.gd")
const R := preload("res://core/contracts/result.gd")
const PILOTS := ["piloto:alfa", "piloto:bravo", "piloto:charlie"]
const CARS := ["carro:a", "carro:b"]
const SETUPS := ["acerto:a", "acerto:b"]


func test_t01_ganhos_e_teto(ctx) -> void:
	var lab := _lab()
	var pilot: String = PILOTS[0]
	var car: String = CARS[0]
	var setup: String = SETUPS[0]
	ctx.ok_value(lab.metrics(pilot, car, setup), _metrics(0, 0), "Zero inicial")
	ctx.ok_value(lab.record_session(pilot, car, "sessao:zero", setup, 0, 100, 100, true),
		_gains(0, 0), "Sem ganho quando não há volta válida")
	ctx.ok_value(lab.record_session(pilot, car, "sessao:min", setup, 1, 0, 0, true),
		_gains(1000, 50), "Extremos mínimos")
	ctx.ok_value(lab.record_session(pilot, car, "sessao:max", setup, 1000, 100, 100, true),
		_gains(2000, 99950), "Extremos máximos e saturação do conhecimento")
	ctx.ok_value(lab.metrics(pilot, car, setup), _metrics(3000, 100000, setup),
		"Conhecimento saturado com adaptação ainda baixa")
	for index in range(48):
		ctx.ok_value(lab.record_session(pilot, car, "sessao:serie:%d" % index, setup, 1, 100, 100, true),
			_gains(2000, 0), "Adaptação segue crescendo no mesmo acerto")
	ctx.ok_value(lab.record_session(pilot, car, "sessao:limite", setup, 1, 100, 100, true),
		_gains(1000, 0), "Saturação parcial da adaptação")
	ctx.ok_value(lab.record_session(pilot, car, "sessao:saturada", setup, 1, 100, 100, true),
		_gains(0, 0), "Sessão válida com ambos indicadores saturados")
	ctx.fails(lab.record_session(pilot, car, "sessao:saturada", setup, 1, 100, 100, true),
		R.CONFLICT, "ID consumido mesmo no teto")
	ctx.ok_value(lab.metrics(pilot, car, setup), _metrics(100000, 100000, setup), "Teto exato")


func test_t02_componentes_e_isolamento(ctx) -> void:
	var lab := _lab()
	var pilot: String = PILOTS[0]
	var car: String = CARS[0]
	var setup: String = SETUPS[0]
	var alternate: String = SETUPS[1]
	# Referência por pontos: uma sessão dá 1,37 e sete voltas dão 7 × 0,063.
	ctx.ok_value(lab.record_session(pilot, car, "sessao:um", setup, 7, 37, 13, true),
		_gains(1370, 441), "Ganhos distintos")
	ctx.ok_value(lab.change_components(pilot, car, "pecas:leve", _changes([1])), 1,
		"0,1% de 1370 é 1,37 milésimos, perda truncada em 1")
	ctx.ok_value(lab.change_components(pilot, car, "pecas:media", _changes([100, 50])), 205,
		"15% de 1369 é 205,35 milésimos")
	ctx.ok_value(lab.change_components(pilot, car, "pecas:nula", _changes([0, 0])), 0, "Relevância nula")
	ctx.ok_value(lab.change_components(pilot, car, "pecas:vazia", []), 0, "Nenhuma troca")
	ctx.ok_value(lab.change_components(pilot, car, "pecas:forte", _changes([100, 100, 100, 100, 100, 100])),
		582, "Perda limitada à metade dos 1164 milésimos")
	ctx.ok_value(lab.select_setup(pilot, car, "acerto:troca", alternate), _metrics(582, 0, alternate),
		"Acerto alternativo não herda conhecimento nem reduz adaptação")
	ctx.ok_value(lab.record_session(pilot, car, "sessao:dois", alternate, 1, 100, 0, true),
		_gains(2000, 50), "Sessão no outro acerto")
	ctx.ok_value(lab.select_setup(pilot, car, "acerto:retorno", setup), _metrics(2582, 441, setup),
		"Retorno recupera conhecimento original")
	ctx.ok_value(lab.metrics(pilot, car, alternate), _metrics(2582, 50, setup), "Conhecimento alternativo preservado")
	ctx.ok_value(lab.metrics(PILOTS[1], car, setup), _metrics(0, 0), "Outro piloto isolado")
	ctx.ok_value(lab.metrics(pilot, CARS[1], setup), _metrics(0, 0), "Outro carro isolado")


func test_t03_validacao_e_replay(ctx) -> void:
	var lab := _lab()
	var retry := _lab()
	var pilot: String = PILOTS[0]
	var car: String = CARS[0]
	var setup: String = SETUPS[0]
	for engine in [lab, retry]:
		ctx.ok_value(engine.record_session(pilot, car, "sessao:um", setup, 1, 0, 0, true), _gains(1000, 50),
			"Primeiro evento")
		ctx.ok_value(engine.change_components(pilot, car, "pecas:um", _changes([100])), 100, "Mudança de componentes")
		ctx.ok_value(engine.record_session(pilot, car, "sessao:zero", setup, 0, 0, 0, true), _gains(0, 0),
			"Zero volta consome identidade")
		ctx.ok(engine.record_session(PILOTS[1], car, "sessao:um", setup, 1, 0, 0, true), "Mesmo ID, outro piloto")
		ctx.ok(engine.record_session(pilot, CARS[1], "sessao:um", setup, 1, 0, 0, true), "Mesmo ID, outro carro")
	ctx.eq(lab.snapshot(), retry.snapshot(), "Replay de comandos")
	var before := lab.snapshot()
	ctx.fails(lab.change_components(pilot, car, "sessao:zero", []), R.CONFLICT, "Deduplicação entre tipos")
	ctx.fails(lab.select_setup(pilot, car, "pecas:um", SETUPS[1]), R.CONFLICT, "Deduplicação na troca de acerto")
	for args in [[-1, 0, 0, true], [1001, 0, 0, true], [1.0, 0, 0, true], [1, -1, 0, true],
			[1, 101, 0, true], [1, 0, 101, true], [1, 0, 0.0, true], [1, 0, 0, 1], [1, 0, 0, false]]:
		ctx.fails(lab.record_session(pilot, car, "sessao:nova", setup, args[0], args[1], args[2], args[3]),
			R.INVALID_ARGUMENT, "Campos da sessão inválidos")
	for changes in [[{"id": "peca:1", "relevance": 20}, {"id": "peca:1", "relevance": 5}],
			_changes([-1]), _changes([101]), _changes([1.0]), [{"id": "peca:1"}],
			[{&"id": "peca:1", "relevance": 1}], ["peca:1"], {}, _changes(range(17))]:
		ctx.fails(lab.change_components(pilot, car, "sessao:nova", changes), R.INVALID_ARGUMENT,
			"Lista, componente ou relevância inválidos")
	ctx.fails(lab.change_components(pilot, car, "sessao:nova", [{"id": "peca:99", "relevance": 10}]),
		R.NOT_FOUND, "Componente desconhecido")
	ctx.fails(lab.select_setup("piloto:ausente", car, "sessao:nova", setup), R.NOT_FOUND, "Piloto desconhecido")
	ctx.fails(lab.select_setup(pilot, "carro:ausente", "sessao:nova", setup), R.NOT_FOUND, "Carro desconhecido")
	ctx.fails(lab.select_setup(pilot, car, "sessao:nova", "acerto:ausente"), R.NOT_FOUND, "Acerto desconhecido")
	ctx.fails(lab.select_setup(pilot, car, &"sessao:nova", setup), R.INVALID_ARGUMENT, "ID coercível")
	ctx.eq(lab.snapshot(), before, "Rollbacks preservam valores, acertos e IDs")
	var copy := lab.snapshot()
	copy["states"][pilot][car]["knowledge"][setup] = 0
	copy["states"][pilot][car]["accepted"].clear()
	copy["cars"].clear()
	ctx.eq(lab.snapshot(), before, "Snapshot defensivo")
	ctx.ok(lab.select_setup(pilot, car, "sessao:nova", SETUPS[1]), "Recusas não consomem o ID")


@warning_ignore("integer_division")
func test_t04_tres_pilotos_vinte_e_quatro_sessoes(ctx) -> void:
	var lab := _lab()
	var final := {}
	for i in range(PILOTS.size()):
		var pilot: String = PILOTS[i]
		for index in range(24):
			var car_index := index % 2
			var visit := index / 2
			var setup: String = SETUPS[visit % 2]
			var laps := 1000 if visit == 11 else 10 * (car_index + 1)
			ctx.ok(lab.record_session(pilot, CARS[car_index], "sessao:%d" % index, setup, laps, i * 50, i * 50, true),
				"Sessão sintética")
			if visit == 5:
				var relevance := [15, 35] if car_index == 0 else [100, 100, 100, 100, 100, 100]
				var loss := (1000 + 500 * i) * 6 / (20 if car_index == 0 else 2)
				ctx.ok_value(lab.change_components(pilot, CARS[car_index], "pecas:meio", _changes(relevance)),
					loss, "Perda corresponde a 1/20 ou 1/2 após seis sessões")
		var rows := []
		for car in CARS:
			var first: Dictionary = lab.metrics(pilot, car, SETUPS[0]).value
			var second: Dictionary = lab.metrics(pilot, car, SETUPS[1]).value
			rows.append([first["adaptation"], first["knowledge"], second["knowledge"]])
		final[pilot] = rows
	ctx.eq(final, {PILOTS[0]: [[11700, 3000, 52500], [9000, 6000, 55000]],
		PILOTS[1]: [[17550, 6000, 100000], [13500, 12000, 100000]],
		PILOTS[2]: [[23400, 9000, 100000], [18000, 18000, 100000]]}, "Resultados calculados com as duas taxas de perda")
	print("T04 [adaptação, conhecimento A, conhecimento B] para cada carro: ", final)


func _lab() -> A:
	var ids := []
	for index in range(1, 18):
		ids.append("peca:%d" % index)
	return A.create(PILOTS, CARS, SETUPS, ids).value


func _changes(relevance: Array) -> Array:
	var changes := []
	for index in range(relevance.size()):
		changes.append({"id": "peca:%d" % (index + 1), "relevance": relevance[index]})
	return changes


func _gains(adaptation: int, knowledge: int) -> Dictionary:
	return {"adaptation": adaptation, "knowledge": knowledge}


func _metrics(adaptation: int, knowledge: int, setup: String = "") -> Dictionary:
	return {"adaptation": adaptation, "knowledge": knowledge, "selected_setup": setup}
