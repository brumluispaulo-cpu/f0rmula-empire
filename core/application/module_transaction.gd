extends RefCounted
## Execução de um comando ou consulta sobre o estado composto da carreira,
## {career, creation, modules} (DEV-011 §§5.3-5.6). A ApplicationSession
## continua dona das guardas, do RNG, da confirmação e do rollback; aqui nunca se
## altera o estado recebido: cada parte (estado-base, seção de cada módulo) só é
## copiada quando muda, e tudo é descartado se algo falhar (PERF-011).
##
## Comando: manipulador -> pedidos ao estado-base (baseOps) -> eventos numa
## fila FIFO -> assinantes na ordem canônica, cada um com o mesmo tratamento.
## Qualquer falha encerra a transação inteira.
##
## `ctx` do módulo: {career, section, random, time, ask}, sempre cópias, menos os
## lançamentos do razão, somente leitura (CareerSnapshot.career_view). A consulta
## recebe também a seção somente leitura, sem cópia (_view). O módulo devolve
## {section, events, baseOps?}; o autor é inferido do registro.
## Chave extra, pedido desconhecido ou de quem não responde pelo campo:
## INTERNAL_ERROR `module_outcome_invalid`, com a causa.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const DomainEvent := preload("res://core/contracts/domain_event.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const CareerSnapshot := preload("res://core/domain/career/career_snapshot.gd")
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
var _modules: Dictionary  # ModuleRegistry.restore_context(), imutável por convenção


func _init(registry: ModuleRegistry, index: Dictionary) -> void:
	_registry = registry
	_index = index
	_modules = registry.restore_context()


## Parte do estado composto que o resultado público mostra (contrato da 0.1.0).
func public_state(composite: Dictionary) -> Dictionary:
	return CareerSnapshot.career_view(composite["career"])


## Sucesso: {state, events: Array}. O que não mudou em `state` é a mesma
## referência de `confirmed`, que nunca é alterado.
func run_command(handler: Callable, confirmed: Dictionary, random: RefCounted, command: Command) -> Result:
	var tx := {"open": true, "confirmed": confirmed, "work": confirmed.duplicate(), "random": random, "events": [],
			"journal": {"allocated": [], "posted": [], "due": [], "ledgerOpen": false}}
	var done := _run_transaction(handler, tx, command)
	tx["open"] = false  # um `ask` guardado pelo módulo deixa de responder
	if not done.is_ok:
		return done
	return Result.success({"state": tx["work"], "events": tx["events"]})


## `produced` (de `run_command`) pode ser confirmado sem a validação integral.
## Ver CareerSnapshot.proves_change; trava `produced`.
func proves(produced: Dictionary, confirmed: Dictionary) -> bool:
	return CareerSnapshot.proves_change(produced, confirmed, _index, _modules)


func _run_transaction(handler: Callable, tx: Dictionary, command: Command) -> Result:
	var owner := _registry.command_owner(command.type)
	var first: Result
	if owner.is_empty():
		first = _run_career(handler, tx, command)
	elif tx["work"]["career"].get("endedAt") != null:
		# Único ponto da recusa (DEV-017 §4.6). Assinante não passa por aqui: o que
		# a transação do fim ainda provoca, como a queda da reputação, acontece.
		return Result.failure(Result.INVALID_STATE, {"reason": "career_ended", "field": "state.endedAt"})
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
	ctx["section"] = (ctx["section"] as Dictionary).duplicate(true)  # só quem devolve a seção pode alterá-la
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
	var kept := _check_outcome(id, r.value, tx["work"]["modules"][id]["data"])
	if not kept.is_ok:
		return kept
	_store_section(id, kept.value, tx)
	var ops: Array = (r.value.get("baseOps", []) as Array).duplicate(true)
	if id == CALENDAR or not ops.is_empty():
		tx.erase("time")  # hora, fase ou data podem ter mudado
	for op: Variant in ops:
		var applied := _apply_op(id, op, tx)
		if not applied.is_ok:
			return applied
	CareerHandlers.lock_ledger(tx["work"]["career"], tx["journal"])
	return _enqueue(id, r.value["events"], _registry.publishes(id), tx)


## A seção a guardar no lugar de `known`: cada campo que voltou igual continua
## sendo o atual, já conferido, e só o resto é conferido e copiado. Nada mudou:
## a própria `known`. null: o save não gravaria (CareerSnapshot.is_storable_section).
static func _merge_section(section: Dictionary, known: Dictionary) -> Variant:
	var data := {}
	var changed := section.keys() != known.keys()
	for key: Variant in section:
		if typeof(key) != TYPE_STRING:
			return null
		if known.has(key) and _same_content(section[key], known[key]):
			data[key] = known[key]
		elif CareerSnapshot.is_storable_section({key: section[key]}):  # na profundidade que o campo tem na seção
			data[key] = PlainData.deep_copy(section[key])
			changed = true
		else:
			return null
	return data if changed else known


func _store_section(id: String, data: Dictionary, tx: Dictionary) -> void:
	var work: Dictionary = tx["work"]
	var current: Dictionary = work["modules"][id]
	if is_same(data, current["data"]):
		return
	if is_same(work["modules"], tx["confirmed"]["modules"]):
		work["modules"] = (work["modules"] as Dictionary).duplicate()
	work["modules"][id] = {"sectionVersion": current["sectionVersion"], "data": data}


## Mesmos tipos, valores e ordem das chaves, em todos os níveis. São os bytes que
## decidem: o `==` ignora a ordem das chaves e o sinal do zero, e registra erro
## no motor antes da profundidade máxima de PlainData.
static func _same_content(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) and var_to_bytes(a) == var_to_bytes(b)


## Estado-base que os pedidos podem alterar. Na primeira vez copia o que eles
## mudam; equipe, rascunho e razão continuam compartilhados. A lista do razão só
## é copiada para receber um lançamento (CareerHandlers).
static func _own_career(tx: Dictionary) -> Dictionary:
	var work: Dictionary = tx["work"]
	if is_same(work["career"], tx["confirmed"]["career"]):
		var career: Dictionary = (work["career"] as Dictionary).duplicate()
		if career["finance"] != null:
			career["finance"] = (career["finance"] as Dictionary).duplicate()
		career["facilities"] = (career["facilities"] as Array).duplicate(true)
		work["career"] = career
	return work["career"]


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


## Confere o retorno de um manipulador. Sucesso: a seção a guardar (_merge_section).
func _check_outcome(id: String, value: Variant, known: Dictionary) -> Result:
	if typeof(value) != TYPE_DICTIONARY:
		return _invalid(id, "outcome_not_dictionary")
	for k: Variant in value:
		if typeof(k) != TYPE_STRING or not OUTCOME_KEYS.has(k):
			return _invalid(id, "unexpected_key")
	if not value.has("section") or not value.has("events"):
		return _invalid(id, "missing_key")
	var section: Variant = _merge_section(value["section"], known) if typeof(value["section"]) == TYPE_DICTIONARY else null
	if section == null:
		return _invalid(id, "section_not_storable")
	if typeof(value["events"]) != TYPE_ARRAY or typeof(value.get("baseOps", [])) != TYPE_ARRAY:
		return _invalid(id, "wrong_type")
	if not PlainData.validate(value["events"]).is_ok or not PlainData.validate(value.get("baseOps", [])).is_ok:
		return _invalid(id, "not_plain")
	return Result.success(section)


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
	return CareerHandlers.apply_base_op(_own_career(tx), op, tx["journal"], _index)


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
		return handler.call(public_state(composite), query)
	var tx := {"open": true, "work": composite}
	var r: Variant = handler.call(_view(owner, tx), query)
	tx["open"] = false
	return r


## Conferência entre seções de um save aberto, na ordem canônica (SEC-020-A).
## {descriptor, result} da primeira recusa, ou {}.
func first_restore_problem(composite: Dictionary) -> Dictionary:
	var tx := {"open": true, "work": composite}
	for d: Dictionary in _modules["descriptors"]:
		if (d["validateRestored"] as Callable).is_null():
			continue
		var r: Variant = (d["validateRestored"] as Callable).call(_view(d["moduleId"], tx))
		if not Result.is_wellformed(r) or not r.is_ok:
			tx["open"] = false
			return {"descriptor": d, "result": r}
	tx["open"] = false
	return {}


## Visão de uma consulta: cópia do estado-base, o `ask` restrito a `dependsOn` e a
## própria seção, sem cópia e travada (PERF-019): escrever nela é erro do motor e
## não altera nada. Quem recebe a resposta da consulta recebe uma cópia livre.
func _view(id: String, tx: Dictionary) -> Dictionary:
	var section: Dictionary = tx["work"]["modules"][id]["data"]
	PlainData.seal(section)  # a confirmada já veio travada; a deste comando trava aqui, uma vez
	return {"career": CareerSnapshot.career_view(tx["work"]["career"]), "section": section, "ask": _ask.bind(id, tx)}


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
