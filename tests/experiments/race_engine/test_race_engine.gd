extends RefCounted

const Race := preload("res://tests/experiments/race_engine/race_engine.gd")
const Context := preload("res://tests/support/test_context.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const Result := preload("res://core/contracts/result.gd")


func test_same_seed_and_batches(t: Context) -> void:
	var baseline: Race = Race.create(32, 127).value
	var candidates: Array[Race] = []
	var batches: Array[int] = [1, 2, 4, 8]
	for batch in batches:
		candidates.append(Race.create(32, 127).value)
	var different: Race = Race.create(32, 128).value
	for checkpoint in range(3):
		t.ok(baseline.advance(257), "referência")
		for i in range(batches.size()):
			var remaining := 257
			while remaining > 0:
				var count := mini(remaining, batches[i])
				t.ok(candidates[i].advance(count), "lote %d" % batches[i])
				remaining -= count
			t.eq(candidates[i].capture_state(), baseline.capture_state(), "estado completo no checkpoint")
			t.eq(candidates[i].classification(), baseline.classification(), "classificação no checkpoint")
		t.ok(different.advance(257), "outra semente")
	t.is_true(different.capture_state()["distances_mm"] != baseline.capture_state()["distances_mm"],
		"sementes escolhidas produzem distâncias distintas")
	t.eq(baseline.capture_state()["clock"]["ticks"] * 500, 385_500, "tempo lógico do cenário")


func test_sector_boundaries_and_laps(t: Context) -> void:
	var boundaries: Array[int] = [650_000, 1_550_000, 2_300_000, 3_100_000, 4_000_000]
	for i in range(boundaries.size()):
		var before := Race.progress_at(boundaries[i] - 1)
		var at := Race.progress_at(boundaries[i])
		var after := Race.progress_at(boundaries[i] + 1)
		t.eq(before["sector"], i + 1, "setor antes do limite")
		t.eq(at["sector"], (i + 1) % 5 + 1, "setor no limite")
		t.eq(at["sector_crossings"], i + 1, "cruzamentos no limite")
		t.eq(after["sector"], at["sector"], "setor após o limite")
		t.eq(at["completed_laps"], int(i == 4), "volta na linha")
	t.eq(Race.progress_at(4_000_000)["lap_mm"], 0, "linha zera o deslocamento na volta")

	var race: Race = Race.create(1, 31).value
	var prior := race.classification()[0]
	for tick in range(170):
		t.ok(race.advance(1), "tick de travessia")
		var row := race.classification()[0]
		var crossed: int = row["sector_crossings"] - prior["sector_crossings"]
		t.is_true(crossed == 0 or crossed == 1, "travessia sem saltos na pista sintética")
		if crossed == 1:
			t.eq(row["sector"], prior["sector"] % 5 + 1, "sequência de setores")
			t.eq(row["completed_laps"], prior["completed_laps"] + int(row["sector"] == 1),
				"volta contabilizada na linha")
		prior = row
	t.eq(prior["completed_laps"], 1, "170 ticks completam exatamente uma volta")


func test_classification_and_tie(t: Context) -> void:
	var race: Race = Race.create(4, 7).value
	var state := race.capture_state()
	state["clock"]["ticks"] = 150
	state["distances_mm"] = [4_010_000, 4_100_000, 4_100_000, 3_990_000]
	t.ok(race.restore_state(state), "fixture com empate e carros dos dois lados da linha")
	var rows := race.classification()
	for i in range(rows.size()):
		t.eq(rows[i]["car_id"], [2, 3, 1, 4][i], "distância decrescente e ID crescente")
		t.eq(rows[i]["position"], i + 1, "posição consecutiva")


func test_snapshot_replay_and_ownership(t: Context) -> void:
	var original: Race = Race.create(32, 272).value
	t.ok(original.advance(137), "primeiro trecho")
	var saved := original.capture_state()
	t.ok(PlainData.validate(saved), "snapshot usa dados simples")
	var restored: Race = Race.create(1, 99).value
	t.ok(restored.restore_state(saved), "restauração em instância nova")
	t.eq(restored.capture_state(), saved, "mesmo estado no ponto de restauração")
	saved["distances_mm"][0] = 0
	saved["clock"]["ticks"] = 0
	saved["rng"]["state"] = 0
	t.eq(restored.capture_state(), original.capture_state(), "snapshot sem referências compartilhadas")
	t.ok(original.advance(511), "continuação original")
	t.ok(restored.advance(511), "continuação restaurada")
	t.eq(restored.capture_state(), original.capture_state(), "mesma continuação, incluindo RNG")
	t.eq(restored.classification(), original.classification(), "mesma classificação restaurada")


func test_invalid_inputs_preserve_state(t: Context) -> void:
	t.fails(Race.create(0, 7), Result.INVALID_ARGUMENT, "grid vazio")
	t.fails(Race.create(33, 7), Result.INVALID_ARGUMENT, "grid acima do limite")
	t.fails(Race.create(2, 0), Result.INVALID_ARGUMENT, "semente inválida")
	var race: Race = Race.create(2, 7).value
	t.ok(race.advance(2), "estado inicial do teste")
	var before := race.capture_state()
	t.ok(race.advance(0), "lote vazio")
	t.fails(race.advance(-1), Result.INVALID_ARGUMENT, "lote negativo")
	t.fails(race.advance(Race.MAX_TICKS), Result.OVERFLOW, "lote excessivo")
	for key in ["clock", "rng", "distances_mm"]:
		var invalid := before.duplicate(true)
		match key:
			"clock": invalid[key]["ticks"] = -1
			"rng": invalid[key]["state"] = 0
			"distances_mm": invalid[key][0] = 0
		t.fails(race.restore_state(invalid), Result.INVALID_ARGUMENT, "campo inválido " + key)
		t.eq(race.capture_state(), before, "falha atômica")
	var paused := before.duplicate(true)
	paused["clock"]["paused"] = true
	t.ok(race.restore_state(paused), "restaurar pausa")
	t.fails(race.advance(1), Result.INVALID_STATE, "relógio pausado bloqueia avanço")
	t.eq(race.capture_state(), paused, "pausa preserva o estado")
