extends RefCounted
## Coordena a execução de comandos e consultas sobre um estado de dados simples.
## Garantias:
##  - Comando válido: estado, sequência lógica e RNG avançam exatamente uma vez.
##  - Comando inválido/rejeitado: estado, sequência e RNG permanecem idênticos.
##  - Consulta: trabalha sobre cópia, não recebe RNG e não altera nada.
##  - Snapshots e DTOs são cópias profundas (sem referências mutáveis vazando).
##  - Sequência lógica com soma int64 verificada: no limite, OVERFLOW sem mudanças (C01).
##  - Rollback do RNG verificado; se falhar, a sessão é bloqueada (C02).
##  - Comandos e consultas revalidados na fronteira (C05).
## Dependências injetadas (dispatcher e fonte aleatória); nenhuma é criada aqui.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const RandomSourcePort := preload("res://core/contracts/ports/random_source_port.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const Int64 := preload("res://core/domain/values/int64.gd")

var _state: Dictionary = {}
var _last_sequence: int = 0
var _dispatcher: CommandDispatcher
var _random: RandomSourcePort
var _blocked: bool = false
var _blocked_context: Dictionary = {}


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
	if _blocked:
		return _blocked_failure()
	var valid := Command.validate(command)  # DEV-002-C05: revalida na fronteira
	if not valid.is_ok:
		return valid
	var next := Int64.add(_last_sequence, 1)  # DEV-002-C01: sem wrap-around
	if not next.is_ok:
		return Result.failure(Result.OVERFLOW, {"reason": "sequence_overflow", "last_sequence": _last_sequence})
	var expected: int = next.value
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
		return _rollback(random_before,
				Result.failure(Result.INTERNAL_ERROR, {"reason": "handler_returned_null", "type": command.type}))
	if not outcome.is_ok:
		return _rollback(random_before, outcome)
	if typeof(outcome.value) != TYPE_DICTIONARY or not PlainData.validate(outcome.value).is_ok:
		return _rollback(random_before,
				Result.failure(Result.INTERNAL_ERROR, {"reason": "handler_state_not_plain", "type": command.type}))
	_state = PlainData.deep_copy(outcome.value)
	_last_sequence = expected
	return Result.success({"sequence": expected, "state": snapshot()})


## Sessão bloqueada após falha de rollback do RNG (DEV-002-C02). O estado e a
## sequência confirmados continuam íntegros, mas a fonte aleatória não está no
## estado esperado: a recuperação segura é criar uma nova sessão a partir de
## `snapshot()` e `last_sequence()`, com a fonte aleatória restaurada para o
## `expected_random_state` informado no erro.
func is_blocked() -> bool:
	return _blocked


## Restaura o RNG e devolve o erro original; se a restauração falhar, bloqueia
## a sessão e devolve INTERNAL_ERROR explícito (DEV-002-C02).
func _rollback(random_before: Dictionary, original: Result) -> Result:
	var restored := _random.restore_state(random_before)
	if restored != null and restored.is_ok:
		return original
	_blocked = true
	_blocked_context = {
		"reason": "random_rollback_failed",
		"original_code": original.code,
		"original_context": original.context.duplicate(true),
		"restore_result": "null" if restored == null else restored.code,
		"expected_random_state": random_before.duplicate(true),
	}
	return Result.failure(Result.INTERNAL_ERROR, _blocked_context)


func _blocked_failure() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "session_blocked", "cause": _blocked_context.duplicate(true)})


func query(q: Query) -> Result:
	if _blocked:
		return _blocked_failure()
	var valid := Query.validate(q)  # DEV-002-C05
	if not valid.is_ok:
		return valid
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
