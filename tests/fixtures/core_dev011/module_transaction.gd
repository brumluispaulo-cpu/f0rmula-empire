extends RefCounted
## FIXTURE DE TESTE (PERF-011): cópia congelada do núcleo em 78ebf9d, referência
## do teste de equivalência. Não corrigir nem evoluir.
##
## Execução de um comando ou consulta sobre o estado composto da carreira,
## {career, creation, modules} (DEV-011 §§5.3-5.6). A ApplicationSession
## continua dona das guardas, do RNG, da confirmação e do rollback; aqui só se
## trabalha sobre a cópia recebida, que é descartada se algo falhar.
##
## Comando: manipulador -> pedidos ao estado-base (baseOps) -> eventos numa
## fila FIFO -> assinantes na ordem canônica, cada um com o mesmo tratamento.
## Qualquer falha encerra a transação inteira.
##
## `ctx` do módulo: {career, section, random, time, ask}, sempre cópias. O
## módulo devolve {section, events, baseOps?}; o autor é inferido do registro.
## Chave extra, pedido desconhecido ou de quem não responde pelo campo:
## INTERNAL_ERROR `module_outcome_invalid`, com a causa.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const DomainEvent := preload("res://core/contracts/domain_event.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const PlainData := preload("res://tests/fixtures/core_dev011/plain_data.gd")
const CareerSnapshot := preload("res://tests/fixtures/core_dev011/career_snapshot.gd")
const ModuleRegistry := preload("res://core/application/module_registry.gd")
const CareerHandlers := preload("res://core/application/career/career_handlers.gd")
const TimeSource := preload("res://core/application/career/career_state_time_source.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")

## Trava técnica contra cascata infinita, sem efeito de jogo (DP-04: valor
## proposto com medição no relatório da DEV-011).
const MAX_EVENTS_PER_COMMAND := 1024
## Módulo e consulta que informam a hora e a última fase processada (DEV-013 §4.2).
const CALENDAR := "calendar"
const CALENDAR_NOW := "calendar:now"
const OUTCOME_KEYS: Array[String] = ["section", "events", "baseOps"]

var _registry: ModuleRegistry
var _index: Dictionary


func _init(registry: ModuleRegistry, index: Dictionary) -> void:
	_registry = registry
	_index = index


## Parte do estado composto que o resultado público mostra (contrato da 0.1.0).
func public_state(composite: Dictionary) -> Dictionary:
	return (composite["career"] as Dictionary).duplicate(true)


## `work` é cópia de trabalho exclusiva. Sucesso: {state: work, events: Array}.
func run_command(handler: Callable, work: Dictionary, random: RefCounted, command: Command) -> Result:
	var tx := {"open": true, "work": work, "random": random, "events": [],
			"journal": {"allocated": [], "posted": [], "due": []}}
	var done := _run_transaction(handler, tx, command)
	tx["open"] = false  # um `ask` guardado pelo módulo deixa de responder
	if not done.is_ok:
		return done
	return Result.success({"state": tx["work"], "events": tx["events"]})


func _run_transaction(handler: Callable, tx: Dictionary, command: Command) -> Result:
	var owner := _registry.command_owner(command.type)
	var first: Result
	if owner.is_empty():
		first = _run_career(handler, tx, command)
	else:
		first = _run_module(owner, handler, tx, command)
	if not first.is_ok:
		return first
	# `events` é a fila FIFO e o resultado: quem é emitido entra no fim.
	var at := 0
	while at < (tx["events"] as Array).size():
		var event: Dictionary = tx["events"][at]
		at += 1
		for id in _registry.subscribers(event["type"]):
			var r := _run_module(id, _registry.subscription(id, event["type"]), tx, event.duplicate(true))
			if not r.is_ok:
				return r
	return CareerHandlers.check_costs_paid(tx["journal"])


func _run_career(handler: Callable, tx: Dictionary, command: Command) -> Result:
	var drafts := CareerHandlers.run_command(handler, tx["work"], tx["random"], command)
	if not drafts.is_ok:
		return drafts
	return _enqueue(CareerHandlers.EVENT_SOURCE, drafts.value, CareerHandlers.EVENT_TYPES, tx)


## Roda um manipulador ou assinante e aplica o retorno: seção própria,
## pedidos ao estado-base e, por último, eventos.
func _run_module(id: String, handler: Callable, tx: Dictionary, input: Variant) -> Result:
	var time := _time_source(tx)
	if not time.is_ok:
		return time
	var ctx := _view(id, tx)
	ctx["random"] = tx["random"]
	ctx["time"] = time.value
	var r: Variant = handler.call(ctx, input)
	ctx.clear()
	if r == null:
		return _fault(id, "handler_returned_null")
	if not Result.is_wellformed(r):
		return _fault(id, "handler_malformed_result")
	if not r.is_ok:
		return r
	var shape := _check_outcome(id, r.value)
	if not shape.is_ok:
		return shape
	var outcome: Dictionary = (r.value as Dictionary).duplicate(true)
	tx["work"]["modules"][id]["data"] = outcome["section"]
	if id == CALENDAR or outcome.has("baseOps"):
		tx.erase("time")  # hora, fase ou data podem ter mudado
	for op: Variant in outcome.get("baseOps", []):
		var applied := _apply_op(id, op, tx)
		if not applied.is_ok:
			return applied
	return _enqueue(id, outcome["events"], _registry.publishes(id), tx)


## Porta de tempo do momento atual da transação. A hora e a fase vêm da consulta
## `calendar:now`, nunca da seção bruta. Sem `calendar` registrado: 0h da data,
## nenhuma fase. A porta vale até o estado de que ela depende mudar (ver
## _run_module). Registrado e sem a consulta, ou com resposta que não bate com a
## data do estado-base: defeito visível.
func _time_source(tx: Dictionary) -> Result:
	if tx.has("time"):
		return Result.success(tx["time"])
	var career: Dictionary = tx["work"]["career"]
	if not _registry.ids().has(CALENDAR):
		return Result.success(TimeSource.from_state(career))
	var handler := _registry.query_handler(CALENDAR_NOW, CALENDAR)
	if handler.is_null():
		return _fault(CALENDAR, "calendar_now_missing")
	var r: Variant = handler.call(_view(CALENDAR, tx), Query.create(CALENDAR_NOW).value)
	if not Result.is_wellformed(r) or not r.is_ok:
		return _fault(CALENDAR, "calendar_now_invalid")
	var current := SimInstant.validate_position(r.value)
	if not current.is_ok or not SimDate.equals(current.value["instant"], career):
		return _fault(CALENDAR, "calendar_now_invalid")
	tx["time"] = TimeSource.from_state(career, current.value)
	return Result.success(tx["time"])


func _check_outcome(id: String, value: Variant) -> Result:
	if typeof(value) != TYPE_DICTIONARY:
		return _invalid(id, "outcome_not_dictionary")
	for k: Variant in value:
		if typeof(k) != TYPE_STRING or not OUTCOME_KEYS.has(k):
			return _invalid(id, "unexpected_key")
	if not value.has("section") or not value.has("events"):
		return _invalid(id, "missing_key")
	if not CareerSnapshot.is_storable_section(value["section"]):
		return _invalid(id, "section_not_storable")
	if typeof(value["events"]) != TYPE_ARRAY or typeof(value.get("baseOps", [])) != TYPE_ARRAY:
		return _invalid(id, "wrong_type")
	if not PlainData.validate(value["events"]).is_ok or not PlainData.validate(value.get("baseOps", [])).is_ok:
		return _invalid(id, "not_plain")
	return Result.success(null)


## Forma e autoria aqui; efeito e regra de negócio no adaptador da carreira.
func _apply_op(id: String, op: Variant, tx: Dictionary) -> Result:
	if typeof(op) != TYPE_DICTIONARY or not CareerHandlers.BASE_OPS.has(op.get("op")):
		return _invalid(id, "unknown_op")
	var spec: Dictionary = CareerHandlers.BASE_OPS[op["op"]]
	var keys: Dictionary = spec["keys"]
	if op.size() != keys.size() + 1:
		return _invalid(id, "op_shape_invalid")
	for k: String in keys:
		if not op.has(k) or typeof(op[k]) != keys[k]:
			return _invalid(id, "op_shape_invalid")
	if spec["group"] == "":
		if not _registry.allocates_ids(id):
			return Result.failure(Result.INVALID_STATE, {"reason": "id_allocation_not_allowed", "module": id})
	elif _registry.base_owner(spec["group"]) != id:
		return _invalid(id, "op_not_authorized")
	return CareerHandlers.apply_base_op(tx["work"]["career"], op, tx["journal"], _index)


## `source`, `ordinal` e `at` são impostos aqui; a data é a da emissão, já com
## os pedidos do emissor aplicados.
func _enqueue(source: String, drafts: Array, declared: Array, tx: Dictionary) -> Result:
	var events: Array = tx["events"]
	for draft: Variant in drafts:
		var checked := DomainEvent.check_draft(draft, declared)
		if not checked.is_ok:
			return _invalid(source, checked.context["reason"])
		if events.size() >= MAX_EVENTS_PER_COMMAND:
			return Result.failure(Result.INVALID_STATE, {"reason": "event_limit_exceeded", "limit": MAX_EVENTS_PER_COMMAND})
		var at: Result = TimeSource.from_state(tx["work"]["career"]).now()
		if not at.is_ok:
			return at
		var event := DomainEvent.build(draft, source, events.size() + 1, at.value)
		if not event.is_ok:
			return _invalid(source, event.context["reason"])
		events.append(event.value)
	return Result.success(null)


## Consulta pública. A da carreira recebe só o estado-base, como na 0.1.0.
func run_query(handler: Callable, composite: Dictionary, query: Query) -> Variant:
	var owner := StableId.namespace_of(query.type)
	if not _registry.ids().has(owner):
		return handler.call(composite["career"], query)
	var tx := {"open": true, "work": composite}
	var r: Variant = handler.call(_view(owner, tx), query)
	tx["open"] = false
	return r


## Visão somente leitura do módulo: cópias do estado-base e da própria seção,
## e o `ask` restrito a `dependsOn`.
func _view(id: String, tx: Dictionary) -> Dictionary:
	return {"career": (tx["work"]["career"] as Dictionary).duplicate(true),
			"section": (tx["work"]["modules"][id]["data"] as Dictionary).duplicate(true),
			"ask": _ask.bind(id, tx)}


## Consulta a outro módulo sobre a cópia de trabalho atual, sem reentrar na
## sessão. O grafo de `dependsOn` não tem ciclo: a cadeia sempre termina.
func _ask(query_type: Variant, params: Variant, asker: String, tx: Dictionary) -> Result:
	if not tx["open"]:
		return Result.failure(Result.INVALID_STATE, {"reason": "ask_closed"})
	var query := Query.create(query_type, params)
	if not query.is_ok:
		return query
	var target := StableId.namespace_of(query_type)
	if not _registry.depends_on(asker, target):
		return Result.failure(Result.INVALID_STATE, {"reason": "undeclared_dependency", "module": asker})
	var handler := _registry.query_handler(query_type, target)
	if handler.is_null():
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "unknown_query", "type": query_type})
	var r: Variant = handler.call(_view(target, tx), query.value)
	if r == null:
		return _fault(target, "handler_returned_null")
	if not Result.is_wellformed(r):
		return _fault(target, "handler_malformed_result")
	if not r.is_ok:
		return r
	if not PlainData.validate(r.value).is_ok:
		return _fault(target, "dto_not_plain")
	return Result.success(PlainData.deep_copy(r.value))


static func _fault(id: String, reason: String) -> Result:
	return Result.failure(Result.INTERNAL_ERROR, {"reason": reason, "module": id})


static func _invalid(id: String, cause: String) -> Result:
	return Result.failure(Result.INTERNAL_ERROR, {"reason": "module_outcome_invalid", "cause": cause, "module": id})
