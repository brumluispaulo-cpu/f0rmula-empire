extends RefCounted
## T09 — replay técnico em fixture: mesma seed + mesmos comandos = mesmo resultado,
## com lotes de avanço diferentes, restauração intermediária e ordem estável.

const Result := preload("res://core/contracts/result.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")
const LogicalClock := preload("res://simulation/logical_clock.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const Replay := preload("res://tests/fixtures/replay_fixture.gd")
const Fx := preload("res://tests/fixtures/technical_fixture.gd")


func _record() -> Dictionary:
	return {
		"schemaVersion": 1,
		"rng": {"algorithm": "pm48271-v1", "seed": 20261206},
		"commands": [
			{"tick": 0, "sequence": 1, "type": Fx.CMD_INCREMENT, "payload": {"amount": 3}},
			{"tick": 4, "sequence": 2, "type": Fx.CMD_ROLL, "payload": {"sides": 20}},
			{"tick": 4, "sequence": 3, "type": Fx.CMD_ROLL, "payload": {"sides": 6}},
			{"tick": 9, "sequence": 4, "type": Fx.CMD_INCREMENT, "payload": {"amount": 10}},
			{"tick": 17, "sequence": 5, "type": Fx.CMD_ROLL, "payload": {"sides": 100}},
			{"tick": 17, "sequence": 6, "type": Fx.CMD_ROLL, "payload": {"sides": 2}},
			{"tick": 30, "sequence": 7, "type": Fx.CMD_INCREMENT, "payload": {"amount": 1}},
		],
		"endTick": 40,
	}


func _observable(r: Result) -> Dictionary:
	return {"state": r.value["state"], "rng": r.value["rng"], "clock": r.value["clock"], "outcomes": r.value["outcomes"]}


func test_same_inputs_same_outputs(t) -> void:
	var a := Replay.run(_record(), 1)
	var b := Replay.run(_record(), 1)
	t.ok(a, "execução A")
	t.ok(b, "execução B")
	t.eq(_observable(a), _observable(b), "resultado idêntico")
	t.eq(a.value["clock"]["ticks"], 40, "tick final")
	t.eq(a.value["state"]["counter"], 14, "contador final")
	t.eq((a.value["state"]["rolls"] as Array).size(), 4, "quatro sorteios")


func test_batch_sizes_equivalent(t) -> void:
	var base := _observable(Replay.run(_record(), 1))
	for batch in [2, 3, 7, 100]:
		t.eq(_observable(Replay.run(_record(), batch)), base, "lote %d equivalente ao lote 1" % batch)


func test_command_order_is_explicit(t) -> void:
	var shuffled := _record()
	var cmds: Array = shuffled["commands"]
	cmds.reverse()
	var tmp = cmds[2]
	cmds[2] = cmds[5]
	cmds[5] = tmp
	t.eq(_observable(Replay.run(shuffled, 5)), _observable(Replay.run(_record(), 5)),
			"ordem do array não importa: ordenação (tick, sequence)")
	var swapped := _record()
	swapped["commands"][1]["sequence"] = 3
	swapped["commands"][2]["sequence"] = 2
	var r1 := Replay.run(swapped, 1)
	t.is_true(_observable(r1)["state"]["rolls"] != _observable(Replay.run(_record(), 1))["state"]["rolls"],
			"trocar a sequência lógica muda o resultado (a ordem é significativa)")


func test_intermediate_restore_continues_identically(t) -> void:
	var full := Replay.run(_record(), 1)
	var partial := Replay.run(_record(), 1, 4)  # para após 4 comandos
	t.ok(partial, "execução parcial")
	var snap_state: Dictionary = partial.value["state"]
	var snap_rng: Dictionary = partial.value["rng"]
	var snap_clock: Dictionary = partial.value["clock"]
	var last_seq: int = partial.value["session"].last_sequence()
	t.eq(last_seq, 4, "parou na sequência 4")
	# Restaura em objetos novos (sem compartilhar nada com a execução parcial).
	var rng = Rng.create(1).value
	t.ok(rng.restore_state(snap_rng), "restaura RNG")
	var clock := LogicalClock.new()
	t.ok(clock.restore_state(snap_clock), "restaura relógio")
	var created: Result = ApplicationSession.create(snap_state, Fx.build_dispatcher(), rng, last_seq)
	t.ok(created, "sessão retomada com a sequência confirmada")
	var session = created.value
	var resumed := Replay.continue_run(session, rng, clock, Replay.ordered_commands(_record()), 40, 3)
	t.ok(resumed, "continuação")
	t.eq(_observable(resumed)["state"], _observable(full)["state"], "estado final igual")
	t.eq(_observable(resumed)["rng"], _observable(full)["rng"], "RNG final igual")
	t.eq(_observable(resumed)["clock"], _observable(full)["clock"], "relógio final igual")


func test_different_seed_differs(t) -> void:
	var other := _record()
	other["rng"]["seed"] = 20261207
	t.is_true(_observable(Replay.run(other, 1))["state"]["rolls"] != _observable(Replay.run(_record(), 1))["state"]["rolls"],
			"seed diferente produz sorteios diferentes nesta fixture")


func test_invalid_record_rejected(t) -> void:
	var bad := _record()
	bad["rng"]["algorithm"] = "other"
	t.fails(Replay.run(bad, 1), Result.INVALID_ARGUMENT, "algoritmo desconhecido")
	var bad2 := _record()
	bad2["schemaVersion"] = 2
	t.fails(Replay.run(bad2, 1), Result.NOT_IMPLEMENTED, "versão de registro desconhecida")
