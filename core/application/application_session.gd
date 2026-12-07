extends RefCounted
## Coordena a execução de comandos e consultas sobre um estado de dados simples.
## Garantias:
##  - Comando válido: estado, sequência lógica e RNG avançam exatamente uma vez.
##  - Comando inválido/rejeitado: estado, sequência e RNG permanecem idênticos.
##  - Consulta: trabalha sobre cópia, não recebe RNG e não altera nada.
##  - Snapshots e DTOs são cópias profundas (sem referências mutáveis vazando).
## Dependências injetadas (dispatcher e fonte aleatória); nenhuma é criada aqui.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const RandomSourcePort := preload("res://core/contracts/ports/random_source_port.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")

var _state: Dictionary = {}
var _last_sequence: int = 0
var _dispatcher: CommandDispatcher
var _random: RandomSourcePort


## `confirmed_sequence` permite retomar a partir de um snapshot (última sequência
## lógica já aplicada, >= 0); o contador persistível é especificado no DEV-005.
static func create(initial_state: Variant, dispatcher: CommandDispatcher, random: RandomSourcePort,
		confirmed_sequence: Variant = 0) -> Result:
	if typeof(initial_state) != TYPE_DICTIONARY:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "state_not_dictionary"})
	var plain := PlainData.validate(initial_state)
	if not plain.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "state_not_plain", "detail": plain.context})
	if dispatcher == null or random == null:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "missing_dependency"})
	if typeof(confirmed_sequence) != TYPE_INT or confirmed_sequence < 0:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_sequence"})
	var s := new()
	s._last_sequence = confirmed_sequence
	s._state = PlainData.deep_copy(initial_state)
	s._dispatcher = dispatcher
	s._random = random
	return Result.success(s)


func last_sequence() -> int:
	return _last_sequence


## Cópia profunda do estado atual.
func snapshot() -> Dictionary:
	return _state.duplicate(true)


func execute(command: Command) -> Result:
	if command == null:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "null_command"})
	var expected := _last_sequence + 1
	if command.sequence != Command.NO_SEQUENCE and command.sequence != expected:
		return Result.failure(Result.CONFLICT,
				{"reason": "unexpected_sequence", "expected": expected, "received": command.sequence})
	var handler := _dispatcher.command_handler(command.type)
	if not handler.is_ok:
		return handler
	var random_before := _random.capture_state()
	var context := {"state": _state.duplicate(true), "random": _random}
	var outcome: Result = (handler.value as Callable).call(context, command)
	if outcome == null:
		_random.restore_state(random_before)
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "handler_returned_null", "type": command.type})
	if not outcome.is_ok:
		_random.restore_state(random_before)
		return outcome
	if typeof(outcome.value) != TYPE_DICTIONARY or not PlainData.validate(outcome.value).is_ok:
		_random.restore_state(random_before)
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "handler_state_not_plain", "type": command.type})
	_state = PlainData.deep_copy(outcome.value)
	_last_sequence = expected
	return Result.success({"sequence": expected, "state": snapshot()})


func query(q: Query) -> Result:
	if q == null:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "null_query"})
	var handler := _dispatcher.query_handler(q.type)
	if not handler.is_ok:
		return handler
	var outcome: Result = (handler.value as Callable).call(_state.duplicate(true), q)
	if outcome == null:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "handler_returned_null", "type": q.type})
	if not outcome.is_ok:
		return outcome
	if not PlainData.validate(outcome.value).is_ok:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "dto_not_plain", "type": q.type})
	return Result.success(PlainData.deep_copy(outcome.value))
