extends RefCounted
## FIXTURE DE TESTE — execução de um registro técnico de replay (formato em
## docs/CONTRATOS-TECNICOS.md §Replay). Prova mínima de determinismo; não é o
## motor esportivo e não afirma equivalência de corrida real.
##
## Registro: {
##   "schemaVersion": 1,
##   "rng": {"algorithm": "pm48271-v1", "seed": int},
##   "commands": [{"tick": int, "sequence": int, "type": String, "payload": Dictionary}],
##   "endTick": int
## }

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")
const LogicalClock := preload("res://simulation/logical_clock.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const TechnicalFixture := preload("res://tests/fixtures/technical_fixture.gd")

const RECORD_SCHEMA_VERSION := 1


## Ordem estável explícita: (tick, sequence). Não depende da ordem do array.
static func ordered_commands(record: Dictionary) -> Array:
	var cmds: Array = (record["commands"] as Array).duplicate(true)
	cmds.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["tick"] != b["tick"]:
			return a["tick"] < b["tick"]
		return a["sequence"] < b["sequence"])
	return cmds


## Executa o registro avançando o relógio em lotes de até `batch` ticks.
## Retorna Result com {"state", "rng", "clock", "outcomes"}.
static func run(record: Dictionary, batch: int, stop_after: int = -1) -> Result:
	if record.get("schemaVersion") != RECORD_SCHEMA_VERSION:
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "record_version"})
	var rng_info: Dictionary = record["rng"]
	if rng_info.get("algorithm") != Rng.ALGORITHM:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "algorithm"})
	var rng_r := Rng.create(rng_info["seed"])
	if not rng_r.is_ok:
		return rng_r
	var session_r := ApplicationSession.create(TechnicalFixture.initial_state(),
			TechnicalFixture.build_dispatcher(), rng_r.value)
	if not session_r.is_ok:
		return session_r
	return continue_run(session_r.value, rng_r.value, LogicalClock.new(),
			ordered_commands(record), record["endTick"], batch, stop_after)


## Continua a partir de objetos já existentes (usado também após restauração).
static func continue_run(session: ApplicationSession, rng: Rng, clock: LogicalClock,
		cmds: Array, end_tick: int, batch: int, stop_after: int = -1) -> Result:
	var outcomes: Array = []
	var executed := 0
	for c: Dictionary in cmds:
		if c["sequence"] <= session.last_sequence():
			continue  # já aplicado antes da restauração
		if stop_after >= 0 and executed >= stop_after:
			break
		var adv := _advance_to(clock, c["tick"], batch)
		if not adv.is_ok:
			return adv
		var cmd := Command.create(c["type"], c["payload"], c["sequence"])
		if not cmd.is_ok:
			return cmd
		var r := session.execute(cmd.value)
		outcomes.append({"sequence": c["sequence"], "tick": clock.ticks(), "code": r.code})
		executed += 1
	if stop_after < 0:
		var adv_end := _advance_to(clock, end_tick, batch)
		if not adv_end.is_ok:
			return adv_end
	return Result.success({
		"state": session.snapshot(),
		"rng": rng.capture_state(),
		"clock": clock.capture_state(),
		"outcomes": outcomes,
		"session": session, "rng_obj": rng, "clock_obj": clock,
	})


static func _advance_to(clock: LogicalClock, target: int, batch: int) -> Result:
	if target < clock.ticks():
		return Result.failure(Result.INVALID_STATE, {"reason": "tick_in_past"})
	while clock.ticks() < target:
		var step := mini(batch, target - clock.ticks())
		var r := clock.advance(step)
		if not r.is_ok:
			return r
	return Result.success(clock.ticks())
