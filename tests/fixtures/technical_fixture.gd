extends RefCounted
## FIXTURE DE TESTE — estado técnico trivial para provar contratos de comando,
## consulta, isolamento, IDs e replay. Não é regra de jogo, não é registrado no
## aplicativo e não representa moeda, equipe, piloto, calendário ou save.

const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")

const CMD_INCREMENT := "fixture.increment"
const CMD_ROLL := "fixture.roll"
const CMD_RENAME := "fixture.rename"
const CMD_ROLL_THEN_FAIL := "fixture.roll_then_fail"
const QRY_COUNTER := "fixture.counter"
const QRY_ENTITY := "fixture.entity"
const QRY_TRY_MUTATE := "fixture.try_mutate"
const MAX_INCREMENT := 1000


static func initial_state() -> Dictionary:
	return {
		"counter": 0,
		"log": [],
		"rolls": [],
		"entity": {"id": "fixture:alpha", "display_name": "Alpha", "tags": ["a"]},
	}


static func build_dispatcher() -> CommandDispatcher:
	var d := CommandDispatcher.new()
	d.register_command(CMD_INCREMENT, _increment)
	d.register_command(CMD_ROLL, _roll)
	d.register_command(CMD_RENAME, _rename)
	d.register_command(CMD_ROLL_THEN_FAIL, _roll_then_fail)
	d.register_query(QRY_COUNTER, _query_counter)
	d.register_query(QRY_ENTITY, _query_entity)
	d.register_query(QRY_TRY_MUTATE, _query_try_mutate)
	return d


## Sessão nova com RNG semeado. Retorna Result(sessão) ou falha.
static func new_session(rng_seed: int) -> Result:
	var rng := Rng.create(rng_seed)
	if not rng.is_ok:
		return rng
	return ApplicationSession.create(initial_state(), build_dispatcher(), rng.value)


static func _increment(context: Dictionary, command) -> Result:
	var p: Dictionary = command.payload()
	var amount: Variant = p.get("amount")
	if typeof(amount) != TYPE_INT or amount < 1 or amount > MAX_INCREMENT:
		return Result.failure(Result.INVALID_ARGUMENT, {"field": "amount"})
	var state: Dictionary = context["state"]
	state["counter"] = state["counter"] + amount
	(state["log"] as Array).append("inc:%d" % amount)
	return Result.success(state)


static func _roll(context: Dictionary, command) -> Result:
	var p: Dictionary = command.payload()
	var r: Result = context["random"].next_int(p.get("sides"))
	if not r.is_ok:
		return r
	var state: Dictionary = context["state"]
	(state["rolls"] as Array).append(r.value)
	(state["log"] as Array).append("roll:%d" % r.value)
	return Result.success(state)


static func _rename(context: Dictionary, command) -> Result:
	var name: Variant = command.payload().get("display_name")
	if typeof(name) != TYPE_STRING or (name as String).strip_edges().is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"field": "display_name"})
	var state: Dictionary = context["state"]
	state["entity"]["display_name"] = name
	return Result.success(state)


## Consome RNG e altera a cópia de trabalho, depois falha: prova o rollback.
static func _roll_then_fail(context: Dictionary, _command) -> Result:
	context["random"].next_int(6)
	context["state"]["counter"] = -999
	return Result.failure(Result.INVALID_STATE, {"reason": "fixture_forced_failure"})


static func _query_counter(state: Dictionary, _query) -> Result:
	return Result.success({"counter": state["counter"], "log": state["log"]})


static func _query_entity(state: Dictionary, _query) -> Result:
	var e: Dictionary = state["entity"]
	if not StableId.is_valid(e["id"]):
		return Result.failure(Result.INVALID_STATE, {"reason": "invalid_entity_id"})
	return Result.success(e)


## Consulta "mal-comportada": tenta alterar o estado recebido.
static func _query_try_mutate(state: Dictionary, _query) -> Result:
	state["counter"] = 123456
	(state["log"] as Array).append("mutated-by-query")
	return Result.success({"counter": state["counter"]})
