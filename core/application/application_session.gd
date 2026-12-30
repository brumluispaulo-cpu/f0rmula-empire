extends RefCounted
## Coordena a execução de comandos e consultas sobre um estado de dados simples.
## Garantias:
##  - Comando válido: estado, sequência lógica e RNG avançam exatamente uma vez.
##  - Comando inválido/rejeitado: estado, sequência e RNG permanecem idênticos.
##  - Consulta: trabalha sobre cópia, não recebe RNG e não altera nada.
##  - Snapshots e DTOs são cópias profundas (sem referências mutáveis vazando). No
##    `state` de `execute`, os lançamentos do razão são somente leitura (PERF-014).
##  - Sequência lógica com soma int64 verificada: no limite, OVERFLOW sem mudanças (C01).
##  - Rollback do RNG verificado; se falhar, a sessão é bloqueada (C02).
##  - Comandos e consultas revalidados na fronteira (C05).
##  - DEV-005:
##    · R04: o manipulador recebe em context["random"] um DrawScope (só next_int e
##      next_unit_float), fechado antes de avaliar o retorno; nunca a fonte.
##    · R03: Result malformado de manipulador ou da porta é INTERNAL_ERROR.
##    · Validador de estado opcional (Callable(state) -> Result) aplicado na
##      criação e antes de confirmar cada comando; a carreira sempre injeta o seu.
##    · Reentrância: execute/query/capture_snapshot chamados durante uma
##      operação em curso — manipulador, validador ou callback de porta (captura
##      ou restauração do RNG) — devolvem INVALID_STATE (`reentrant_call`) sem
##      consumir RNG (C01: a guarda cobre a transação inteira).
##    · Rollback confere a captura efetivamente restaurada (C02).
##    · capture_snapshot() -> Result verificado; sessão bloqueada não produz
##      snapshot normal (INVALID_STATE) e expõe recovery_info().
##  - DEV-011: com um ModuleTransaction injetado, o estado é o composto
##    {career, creation, modules} e o comando inclui os assinantes de eventos.
##    Continua uma transação só: o DrawScope fecha depois do último assinante e
##    qualquer falha desfaz tudo. O resultado traz `events` (cópia; vazio sem
##    transação de módulos) e `state` continua sendo só o estado-base.
##  - PERF-011: com transação de módulos, `_state` fica travado contra escrita e
##    o comando trabalha sobre as mesmas partes, copiando só as que altera. Na
##    confirmação, ModuleTransaction.proves dispensa a validação do que não
##    mudou; se não provar, vale a validação integral de sempre.
## Dependências injetadas (dispatcher, fonte aleatória, validador, transação);
## nenhuma é criada aqui.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const RandomSourcePort := preload("res://core/contracts/ports/random_source_port.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const DrawScope := preload("res://core/application/draw_scope.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const ModuleTransaction := preload("res://core/application/module_transaction.gd")
const CareerSnapshot := preload("res://core/domain/career/career_snapshot.gd")
const ValidatedSnapshot := preload("res://core/domain/career/validated_snapshot.gd")

var _state: Dictionary = {}
var _last_sequence: int = 0
var _dispatcher: CommandDispatcher
var _random: RandomSourcePort
var _blocked: bool = false
var _blocked_context: Dictionary = {}
var _validator: Callable = Callable()
var _transaction: ModuleTransaction = null
var _busy: bool = false


## `confirmed_sequence` permite retomar a partir de um snapshot (última sequência
## lógica já aplicada, >= 0); o contador persistível é especificado no DEV-005.
## `validator`: Callable(state: Dictionary) -> Result opcional (vazio = sem
## validação semântica, comportamento técnico do DEV-002).
## `transaction`: execução com módulos (DEV-011); null = manipulador direto.
static func create(initial_state: Variant, dispatcher: CommandDispatcher, random: RandomSourcePort,
		confirmed_sequence: Variant = 0, validator: Callable = Callable(),
		transaction: ModuleTransaction = null) -> Result:
	if typeof(initial_state) != TYPE_DICTIONARY:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "state_not_dictionary"})
	var plain := PlainData.validate(initial_state)
	if not plain.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "state_not_plain", "detail": plain.context})
	if dispatcher == null or random == null:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "missing_dependency"})
	if typeof(confirmed_sequence) != TYPE_INT or confirmed_sequence < 0:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_sequence"})
	if not validator.is_null():
		if not validator.is_valid():
			return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_validator"})
		var checked := _run_validator(validator, PlainData.deep_copy(initial_state))
		if not checked.is_ok:
			return checked
	var s := _started(dispatcher, random, confirmed_sequence, validator, transaction)
	s._state = PlainData.deep_copy(initial_state)
	if transaction != null:
		PlainData.seal(s._state)
	return Result.success(s)


## Sessão de módulos sobre um snapshot já validado por inteiro (DEV-026A §4.1): sem
## validar nem copiar de novo. O estado do snapshot é travado, como o confirmado
## de uma sessão, e as duas partes o compartilham.
static func resume(snapshot: ValidatedSnapshot, dispatcher: CommandDispatcher, random: RandomSourcePort,
		validator: Callable, transaction: ModuleTransaction) -> Result:
	if snapshot == null or dispatcher == null or random == null or transaction == null or not validator.is_valid():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "missing_dependency"})
	var s := _started(dispatcher, random, snapshot.confirmed_sequence(), validator, transaction)
	s._state = CareerSnapshot.composite_of(snapshot.envelope())
	PlainData.seal(s._state)
	return Result.success(s)


static func _started(dispatcher: CommandDispatcher, random: RandomSourcePort, sequence: int, validator: Callable,
		transaction: ModuleTransaction) -> RefCounted:
	var s := new()
	s._validator = validator
	s._transaction = transaction
	s._last_sequence = sequence
	s._dispatcher = dispatcher
	s._random = random
	return s


func last_sequence() -> int:
	return _last_sequence


## Cópia profunda do estado atual.
func snapshot() -> Dictionary:
	return _state.duplicate(true)


func execute(command: Command) -> Result:
	if _busy:
		return _reentrant_failure()
	if _blocked:
		return _blocked_failure()
	# DEV-005-C01: a guarda cobre a transação inteira (captura do RNG,
	# manipulador, validador, commit/rollback e callbacks das portas) e é
	# liberada em todos os caminhos — um erro de script dentro de _execute_guarded
	# faz a chamada devolver null e a execução continua aqui.
	_busy = true
	var r: Variant = _execute_guarded(command)
	_busy = false
	return _guarded_result(r)


func _execute_guarded(command: Command) -> Result:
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
	var captured: Variant = _random.capture_state()
	if typeof(captured) != TYPE_DICTIONARY or not PlainData.validate(captured).is_ok:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "random_capture_invalid"})
	# R-DEV005-03: cópia defensiva imediata — uma porta defeituosa que devolva
	# o próprio dicionário interno não altera a referência de rollback.
	var random_before: Dictionary = (captured as Dictionary).duplicate(true)
	var scope := DrawScope.open(_random)
	var outcome: Variant = _run_handler(handler.value, scope, command)
	scope.close()  # R04: fechado antes de avaliar o retorno, em todo caminho
	return _commit_or_rollback(outcome, random_before, expected, command.type)


## Manipulador direto (retorna o novo estado) ou transação de módulos
## (retorna {state, events}, já com os assinantes executados).
func _run_handler(handler: Callable, scope: DrawScope, command: Command) -> Variant:
	if _transaction != null:
		return _transaction.run_command(handler, _state, scope, command)
	var context := {"state": _state.duplicate(true), "random": scope}
	var outcome: Variant = handler.call(context, command)
	context.clear()
	return outcome


## Resultado de uma operação guardada: Result malformado ou null (erro de
## script interno) vira INTERNAL_ERROR explícito.
static func _guarded_result(r: Variant) -> Result:
	if Result.is_wellformed(r):
		return r
	return Result.failure(Result.INTERNAL_ERROR, {"reason": "session_internal_failure"})


## Avalia o retorno do manipulador (já com o escopo de sorteio fechado):
## Result bem-formado, sucesso com estado simples e aprovado pelo validador
## -> confirma; qualquer outra coisa -> rollback verificado do RNG.
func _commit_or_rollback(outcome: Variant, random_before: Dictionary, expected: int, type: String) -> Result:
	if outcome == null:
		return _rollback(random_before, Result.failure(Result.INTERNAL_ERROR, {"reason": "handler_returned_null", "type": type}))
	if not Result.is_wellformed(outcome):
		return _rollback(random_before, Result.failure(Result.INTERNAL_ERROR, {"reason": "handler_malformed_result", "type": type}))
	if not outcome.is_ok:
		return _rollback(random_before, outcome)
	var produced: Variant = outcome.value["state"] if _transaction != null else outcome.value
	var events: Array = outcome.value["events"] if _transaction != null else []
	if _transaction != null and _transaction.proves(produced, _state):
		_state = produced
	else:
		if typeof(produced) != TYPE_DICTIONARY or not PlainData.validate(produced).is_ok:
			return _rollback(random_before, Result.failure(Result.INTERNAL_ERROR, {"reason": "handler_state_not_plain", "type": type}))
		var next_state: Dictionary = PlainData.deep_copy(produced)
		if not _validator.is_null():
			var checked := _run_validator(_validator, next_state.duplicate(true))
			if not checked.is_ok:
				return _rollback(random_before, checked)
		if _transaction != null:
			PlainData.seal(next_state)
		_state = next_state
	_last_sequence = expected
	var public := snapshot() if _transaction == null else _transaction.public_state(_state)
	return Result.success({"sequence": expected, "state": public, "events": events.duplicate(true)})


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
	var restored: Variant = _random.restore_state(random_before.duplicate(true))
	var restore_result := "malformed"
	if Result.is_wellformed(restored):
		restore_result = restored.code
		if restored.is_ok:
			# DEV-005-C02: sucesso declarado não basta; a captura efetiva precisa
			# ser igual à anterior, senão a sessão bloqueia.
			var after: Variant = _random.capture_state()
			# R-DEV005-03: igualdade estrutural com tipos exatos (int ≠ float).
			if typeof(after) == TYPE_DICTIONARY and ExactCompare.equals(after, random_before):
				return original
			restore_result = "mismatch"
	_blocked = true
	_blocked_context = {
		"reason": "random_rollback_failed",
		"original_code": original.code,
		"original_context": original.context.duplicate(true),
		"restore_result": restore_result,
		"expected_random_state": random_before.duplicate(true),
	}
	return Result.failure(Result.INTERNAL_ERROR, _blocked_context)


func _blocked_failure() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "session_blocked", "cause": _blocked_context.duplicate(true)})


func query(q: Query) -> Result:
	if _busy:
		return _reentrant_failure()
	if _blocked:
		return _blocked_failure()
	_busy = true  # DEV-005-C01: guarda durante toda a consulta
	var r: Variant = _query_guarded(q)
	_busy = false
	return _guarded_result(r)


func _query_guarded(q: Query) -> Result:
	var valid := Query.validate(q)  # DEV-002-C05
	if not valid.is_ok:
		return valid
	var handler := _dispatcher.query_handler(q.type)
	if not handler.is_ok:
		return handler
	var outcome: Variant = _run_query_handler(handler.value, q)
	if outcome == null:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "handler_returned_null", "type": q.type})
	if not Result.is_wellformed(outcome):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "handler_malformed_result", "type": q.type})
	if not outcome.is_ok:
		return outcome
	if not PlainData.validate(outcome.value).is_ok:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "dto_not_plain", "type": q.type})
	return Result.success(PlainData.deep_copy(outcome.value))


func _run_query_handler(handler: Callable, q: Query) -> Variant:
	if _transaction != null:
		return _transaction.run_query(handler, _state, q)
	return handler.call(_state.duplicate(true), q)


## Snapshot lógico verificado (DEV-005 §5): {"state", "confirmedSequence", "rng"},
## cópias. Sessão bloqueada ou chamada reentrante: INVALID_STATE, nunca um
## snapshot "normal" enganoso. Captura de RNG inválida: INTERNAL_ERROR.
func capture_snapshot() -> Result:
	return _capture(true)


## Como `capture_snapshot`, mas `state` é o próprio estado confirmado, travado, sem
## cópia: só para quem vai validá-lo e copiá-lo (CareerSession). Exige transação.
func capture_locked() -> Result:
	return _capture(_transaction == null)


func _capture(copied: bool) -> Result:
	if _busy:
		return _reentrant_failure()
	if _blocked:
		return _blocked_failure()
	_busy = true  # DEV-005-C01: callbacks da porta durante a captura não reentram
	var r: Variant = _capture_guarded(copied)
	_busy = false
	return _guarded_result(r)


func _capture_guarded(copied: bool) -> Result:
	var rng: Variant = _random.capture_state()
	if typeof(rng) != TYPE_DICTIONARY or not PlainData.validate(rng).is_ok:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "random_capture_invalid"})
	return Result.success({
		"state": _state.duplicate(true) if copied else _state,
		"confirmedSequence": _last_sequence,
		"rng": (rng as Dictionary).duplicate(true),
	})


## Recuperação técnica de sessão bloqueada (DEV-002-C02): estado e sequência
## confirmados mais o estado de RNG esperado. Sem auto-save. Sessão não
## bloqueada: INVALID_STATE (`session_not_blocked`).
func recovery_info() -> Result:
	if not _blocked:
		return Result.failure(Result.INVALID_STATE, {"reason": "session_not_blocked"})
	return Result.success({
		"state": _state.duplicate(true),
		"confirmedSequence": _last_sequence,
		"expectedRandomState": (_blocked_context["expected_random_state"] as Dictionary).duplicate(true),
	})


func _reentrant_failure() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "reentrant_call"})


## Executa o validador e normaliza o retorno: Result malformado vira
## INTERNAL_ERROR (`validator_malformed_result`).
static func _run_validator(validator: Callable, state: Dictionary) -> Result:
	var r: Variant = validator.call(state)
	if not Result.is_wellformed(r):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "validator_malformed_result"})
	return r

