extends RefCounted
## Comandos e consultas mínimos da carreira (DEV-005 §4). Os manipuladores
## recebem o índice de catálogo por bind (fora do estado) e nunca o alteram.
##
## Comandos:
##   career:set_draft   payload = patch de um ou mais campos do rascunho
##                      (null limpa). Tudo-ou-nada. Não usa RNG nem IDs.
##   career:clear_draft payload = {} -> rascunho todo null (no-op aceito
##                      também avança a sequência, como qualquer comando).
## Consultas (params = {}):
##   career:get_state              DTO completo (cópia).
##   career:get_creation_options   opções de criação do catálogo (cópia).
##   career:get_creation_quote     cotação derivada do rascunho (DEV-006).
##   career:get_overview           visão geral da equipe criada, com nomes do
##                                 catálogo (DEV-007; só em team_created).
##   career:get_catalog_names      {"names": {código: {namePtBr, nameEn}}} de
##                                 todo item nomeado dos catálogos, em qualquer
##                                 fase (DEV-027A §4.4). Sem pessoas nem equipes.
## Comando de criação (DEV-006):
##   career:confirm_creation payload = {} -> fase team_created, atomicamente.
## Depois da criação, comandos de rascunho e consultas de criação devolvem
## INVALID_STATE (`career_already_created`): nunca simulam uma segunda equipe.
## DEV-011 — adaptador do estado-base no estado composto da sessão:
##   run_command     roda um manipulador acima sobre a cópia de trabalho, grava
##                   a prova da criação e devolve os eventos da carreira.
##   apply_base_op   único ponto que altera o estado-base a pedido de módulo,
##                   depois que a transação conferiu forma e autoria.
## Não existem comandos de avançar tempo, salvar, correr, comprar instalações
## depois da criação ou mexer em saldo: tipos desconhecidos são NOT_IMPLEMENTED.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const CareerCreation := preload("res://core/domain/career/career_creation.gd")
const CareerOverview := preload("res://core/domain/career/career_overview.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const InvestorAccess := preload("res://core/domain/career/investor_access.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")

const CMD_SET_DRAFT := "career:set_draft"
const CMD_CLEAR_DRAFT := "career:clear_draft"
const QRY_GET_STATE := "career:get_state"
const QRY_GET_CREATION_OPTIONS := "career:get_creation_options"
const QRY_GET_CREATION_QUOTE := "career:get_creation_quote"
const CMD_CONFIRM_CREATION := "career:confirm_creation"
const QRY_GET_OVERVIEW := "career:get_overview"
const QRY_GET_CATALOG_NAMES := "career:get_catalog_names"
const EVT_TEAM_CREATED := "career.team_created"
const COMMAND_TYPES: Array[String] = [CMD_SET_DRAFT, CMD_CLEAR_DRAFT, CMD_CONFIRM_CREATION]
const QUERY_TYPES: Array[String] = [QRY_GET_STATE, QRY_GET_CREATION_OPTIONS, QRY_GET_CREATION_QUOTE, QRY_GET_OVERVIEW,
		QRY_GET_CATALOG_NAMES]
const EVENT_TYPES: Array[String] = [EVT_TEAM_CREATED]
const EVENT_SOURCE := "career"

## Pedidos de alteração do estado-base (baseOps, DEV-011 §5.3): chaves exatas
## além de `op`, e grupo de campos cujo responsável pode pedir. "" = basta a
## permissão `allocatesIds` do descritor.
const BASE_OPS := {
	"advance_date": {"keys": {"date": TYPE_DICTIONARY}, "group": CareerState.DATE},
	"set_category": {"keys": {"categoryId": TYPE_STRING}, "group": CareerState.CATEGORY},
	"set_reputation": {"keys": {"reputation": TYPE_INT}, "group": CareerState.REPUTATION},
	"post_ledger": {"keys": {"kind": TYPE_STRING, "referenceId": TYPE_STRING, "amountCents": TYPE_INT},
			"group": CareerState.FINANCE},
	"add_facility": {"keys": {"id": TYPE_STRING, "facilityId": TYPE_STRING, "costCents": TYPE_INT},
			"group": CareerState.FACILITIES},
	"remove_facility": {"keys": {"id": TYPE_STRING}, "group": CareerState.FACILITIES},
	"set_facility_level": {"keys": {"id": TYPE_STRING, "level": TYPE_INT, "costCents": TYPE_INT},
			"group": CareerState.FACILITIES},
	"end_career": {"keys": {"at": TYPE_DICTIONARY}, "group": CareerState.CAREER_END},
	"allocate_id": {"keys": {"namespace": TYPE_STRING}, "group": ""},
}
const FACILITY_NAMESPACE := "facility_instance"


static func build_dispatcher(index: Dictionary) -> CommandDispatcher:
	var d := CommandDispatcher.new()
	d.register_command(CMD_SET_DRAFT, _set_draft.bind(index))
	d.register_command(CMD_CLEAR_DRAFT, _clear_draft.bind(index))
	d.register_query(QRY_GET_STATE, _get_state.bind(index))
	d.register_query(QRY_GET_CREATION_OPTIONS, _get_creation_options.bind(index))
	d.register_query(QRY_GET_CREATION_QUOTE, _get_creation_quote.bind(index))
	d.register_command(CMD_CONFIRM_CREATION, _confirm_creation.bind(index))
	d.register_query(QRY_GET_OVERVIEW, _get_overview.bind(index))
	d.register_query(QRY_GET_CATALOG_NAMES, _get_catalog_names.bind(index))
	return d


static func _set_draft(context: Dictionary, command: Command, index: Dictionary) -> Result:
	var state: Dictionary = context["state"]
	if state.get("phase") != CareerState.PHASE_SETUP_PENDING:
		return _already_created()
	var patch: Dictionary = command.payload()
	if patch.is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "empty_patch", "field": "payload"})
	for key in patch.keys():
		if typeof(key) != TYPE_STRING or not CareerState.DRAFT_KEYS.has(key):
			return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unknown_draft_field", "field": "payload.%s" % str(key)})
	# Valida tudo antes de aplicar qualquer campo.
	for key: String in patch.keys():
		var checked := CareerState.validate_draft_value(key, patch[key], index)
		if not checked.is_ok:
			return Result.failure(checked.code, {"reason": checked.context["reason"], "field": "payload." + key})
	var draft: Dictionary = state["draft"]
	for key: String in patch.keys():
		draft[key] = patch[key]
	return Result.success(state)


static func _clear_draft(context: Dictionary, command: Command, _index: Dictionary) -> Result:
	if not command.payload().is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "payload_not_empty", "field": "payload"})
	var state: Dictionary = context["state"]
	if state.get("phase") != CareerState.PHASE_SETUP_PENDING:
		return _already_created()
	state["draft"] = CareerState.empty_draft()
	return Result.success(state)


static func _get_state(state: Dictionary, query: Query, _index: Dictionary) -> Result:
	if not query.params().is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "params_not_empty", "field": "params"})
	return Result.success(state)


static func _get_creation_options(state: Dictionary, query: Query, index: Dictionary) -> Result:
	if not query.params().is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "params_not_empty", "field": "params"})
	if state.get("phase") != CareerState.PHASE_SETUP_PENDING:
		return _already_created()
	return Result.success((index["creationOptions"] as Dictionary).duplicate(true))


## Cotação (DEV-006 §3): derivada do rascunho e do catálogo; sem efeitos.
static func _get_creation_quote(state: Dictionary, query: Query, index: Dictionary) -> Result:
	if not query.params().is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "params_not_empty", "field": "params"})
	if state.get("phase") != CareerState.PHASE_SETUP_PENDING:
		return _already_created()
	return Result.success(CareerCreation.quote(state["draft"], index, state["reputation"]))


## Confirmação (DEV-006 §3): payload vazio; tudo é recalculado no domínio a
## partir do rascunho e do catálogo. Não usa RNG. Validação pós-comando e
## rollback pela ApplicationSession.
static func _confirm_creation(context: Dictionary, command: Command, index: Dictionary) -> Result:
	if not command.payload().is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "payload_not_empty", "field": "payload"})
	return CareerCreation.build_team_state(context["state"], index)


## Visão geral (DEV-007 §5): somente leitura, só depois da criação; DTO novo
## a cada chamada (cópia defensiva).
static func _get_overview(state: Dictionary, query: Query, index: Dictionary) -> Result:
	if not query.params().is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "params_not_empty", "field": "params"})
	var r := CareerOverview.build(state, index)
	if not r.is_ok:
		return r
	return Result.success((r.value as Dictionary).duplicate(true))


## Nomes do catálogo (DEV-027A §4.4): somente leitura, em qualquer fase; cópia
## defensiva do que foi montado quando a sessão abriu os catálogos.
static func _get_catalog_names(_state: Dictionary, query: Query, index: Dictionary) -> Result:
	if not query.params().is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "params_not_empty", "field": "params"})
	return Result.success({"names": (index["names"] as Dictionary).duplicate(true)})


static func _already_created() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "career_already_created", "field": "state.phase"})


## Adaptador (DEV-011 §5.3): encaixa um manipulador de `career`, que continua
## devolvendo só o estado-base, em `work` = {career, creation, modules}.
## Sucesso: rascunhos de evento {type, payload}. `work` só muda em sucesso.
static func run_command(handler: Callable, work: Dictionary, random: RefCounted, command: Command) -> Result:
	var context := {"state": (work["career"] as Dictionary).duplicate(true), "random": random}
	var outcome: Variant = handler.call(context, command)
	context.clear()
	if outcome == null:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "handler_returned_null", "type": command.type})
	if not Result.is_wellformed(outcome):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "handler_malformed_result", "type": command.type})
	if not outcome.is_ok:
		return outcome
	if typeof(outcome.value) != TYPE_DICTIONARY or not PlainData.validate(outcome.value).is_ok:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "handler_state_not_plain", "type": command.type})
	var before: Variant = work["career"].get("phase")
	var career: Dictionary = (outcome.value as Dictionary).duplicate(true)
	work["career"] = career
	if before != CareerState.PHASE_SETUP_PENDING or career.get("phase") != CareerState.PHASE_TEAM_CREATED:
		return Result.success([])
	# A prova é a abertura exata, antes de qualquer efeito dos assinantes.
	work["creation"] = career.duplicate(true)
	return Result.success([{"type": EVT_TEAM_CREATED,
			"payload": {"teamId": career["team"]["id"], "categoryId": career["categoryId"]}}])


## Aplica um pedido já conferido em `career` (cópia de trabalho). `journal` é
## da transação: {allocated: IDs ainda sem uso, posted: lançamentos novos,
## due: custos que exigem débito, ledgerOpen: lista do razão aberta para lançar}. Recusa de negócio aborta a transação.
static func apply_base_op(career: Dictionary, op: Dictionary, journal: Dictionary, index: Dictionary) -> Result:
	if career["phase"] != CareerState.PHASE_TEAM_CREATED:
		return Result.failure(Result.INVALID_STATE, {"reason": "career_not_created", "field": "state.phase"})
	match op["op"]:
		"advance_date":
			return _advance_date(career, op["date"])
		"set_category":
			return _set_category(career, op["categoryId"], index)
		"set_reputation":
			return _set_reputation(career, op["reputation"])
		"post_ledger":
			return _post_ledger(career, op, journal, index)
		"add_facility":
			return _add_facility(career, op, journal, index)
		"remove_facility":
			return _remove_facility(career, op["id"], index)
		"set_facility_level":
			return _set_facility_level(career, op, journal, index)
		"end_career":
			return _end_career(career, op["at"])
		"allocate_id":
			return _allocate_id(career, op["namespace"], journal)
	return Result.failure(Result.INTERNAL_ERROR, {"reason": "module_outcome_invalid", "cause": "unknown_op"})


## Todo custo declarado precisa de um débito igual, na mesma transação, com a
## mesma referência: obra sem débito aceito não é confirmada (§5.3).
static func check_costs_paid(journal: Dictionary) -> Result:
	var posted: Array = (journal["posted"] as Array).duplicate()
	for due: Dictionary in journal["due"]:
		var at := posted.find({"referenceId": due["referenceId"], "amountCents": -due["costCents"]})
		if at < 0:
			return Result.failure(Result.INVALID_STATE, {"reason": "cost_without_debit", "field": "state.finance.ledger"})
		posted.remove_at(at)
	return Result.success(null)


static func _advance_date(career: Dictionary, date: Dictionary) -> Result:
	var checked := SimDate.validate(date)
	if not checked.is_ok:
		return checked
	if SimDate.is_before(checked.value, SimDate.of(career).value):
		return Result.failure(Result.INVALID_STATE, {"reason": "date_regressed", "field": "state.day"})
	career.merge(checked.value, true)
	return Result.success(null)


static func _set_category(career: Dictionary, category_id: String, index: Dictionary) -> Result:
	if not (index["categoryIds"] as Array).has(category_id):
		return Result.failure(Result.NOT_FOUND, {"reason": "unknown_reference", "field": "state.categoryId"})
	career["categoryId"] = category_id
	return Result.success(null)


static func _set_reputation(career: Dictionary, reputation: int) -> Result:
	if reputation < 0 or reputation > InvestorAccess.MAX_REPUTATION:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "reputation_out_of_range", "field": "state.reputation"})
	career["reputation"] = reputation
	return Result.success(null)


## Uma vez só, e no dia atual: o tempo para ali (DEV-017 §4.6).
static func _end_career(career: Dictionary, at: Dictionary) -> Result:
	var instant := SimInstant.validate(at)
	if not instant.is_ok:
		return instant
	if career["endedAt"] != null or not SimDate.equals(instant.value, career):
		return Result.failure(Result.INVALID_STATE, {"reason": "ended_at_invalid", "field": "state.endedAt"})
	career["endedAt"] = instant.value
	return Result.success(null)


## O módulo informa só tipo, referência e valor: ordem, data e saldo são da sessão.
static func _post_ledger(career: Dictionary, op: Dictionary, journal: Dictionary, index: Dictionary) -> Result:
	if not CareerState.is_ledger_kind(op["kind"]):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_ledger_kind", "field": "state.finance.ledger"})
	if not CareerState.is_ledger_reference(op["referenceId"], career, index):
		return Result.failure(Result.NOT_FOUND, {"reason": "unknown_reference", "field": "state.finance.ledger"})
	var finance: Dictionary = career["finance"]
	var cash := Int64.add(finance["cashCents"], op["amountCents"])
	if not cash.is_ok:
		return Result.failure(Result.OVERFLOW, {"reason": "cash_overflow", "field": "state.finance.cashCents"})
	var ledger: Array = finance["ledger"]
	if ledger.is_read_only():
		ledger = ledger.duplicate()
		finance["ledger"] = ledger
		journal["ledgerOpen"] = true
	var entry := {"entry": ledger.size() + 1, "kind": op["kind"], "referenceId": op["referenceId"],
			"amountCents": op["amountCents"], "season": career["season"], "month": career["month"], "day": career["day"]}
	entry.make_read_only()  # não muda mais: daqui em diante é compartilhado, nunca copiado (PERF-014)
	ledger.append(entry)
	finance["cashCents"] = cash.value
	(journal["posted"] as Array).append({"referenceId": op["referenceId"], "amountCents": op["amountCents"]})
	return Result.success(null)


## Trava de novo a lista que `_post_ledger` abriu, com todos os lançamentos já
## travados: até o próximo lançamento ela é compartilhada como está (PERF-014).
static func lock_ledger(career: Dictionary, journal: Dictionary) -> void:
	if journal["ledgerOpen"]:
		(career["finance"]["ledger"] as Array).make_read_only()
		journal["ledgerOpen"] = false


## O ID tem de ter sido alocado nesta transação e ainda não ter sido usado.
static func _add_facility(career: Dictionary, op: Dictionary, journal: Dictionary, index: Dictionary) -> Result:
	if not (index["facilities"] as Dictionary).has(op["facilityId"]):
		return Result.failure(Result.NOT_FOUND, {"reason": "unknown_reference", "field": "state.facilities"})
	if (career["facilities"] as Array).any(func(f: Dictionary) -> bool: return f["facilityId"] == op["facilityId"]):
		return Result.failure(Result.INVALID_STATE, {"reason": "duplicate_facility", "field": "state.facilities"})
	if not (journal["allocated"] as Array).has(op["id"]) or CareerState.entity_number(op["id"], FACILITY_NAMESPACE) == 0:
		return Result.failure(Result.INVALID_STATE, {"reason": "entity_id_not_allocated", "field": "state.facilities"})
	var due := _register_cost(op["id"], op["costCents"], journal)
	if not due.is_ok:
		return due
	(journal["allocated"] as Array).erase(op["id"])
	(career["facilities"] as Array).append({"id": op["id"], "facilityId": op["facilityId"],
			"level": CareerCreation.INITIAL_LEVEL, "costCents": op["costCents"], "acquiredSeason": career["season"],
			"acquiredMonth": career["month"], "acquiredDay": career["day"]})
	return Result.success(null)


static func _remove_facility(career: Dictionary, id: String, index: Dictionary) -> Result:
	var at := _facility_at(career, id)
	if at < 0:
		return Result.failure(Result.NOT_FOUND, {"reason": "unknown_reference", "field": "state.facilities"})
	if (index["mandatoryFacilityIds"] as Array).has(career["facilities"][at]["facilityId"]):
		return Result.failure(Result.INVALID_STATE, {"reason": "mandatory_facility", "field": "state.facilities"})
	(career["facilities"] as Array).remove_at(at)
	return Result.success(null)


static func _set_facility_level(career: Dictionary, op: Dictionary, journal: Dictionary, index: Dictionary) -> Result:
	var at := _facility_at(career, op["id"])
	if at < 0:
		return Result.failure(Result.NOT_FOUND, {"reason": "unknown_reference", "field": "state.facilities"})
	var facility: Dictionary = career["facilities"][at]
	if op["level"] < 1 or op["level"] > index["facilities"][facility["facilityId"]]["maxLevel"]:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "facility_level_out_of_range", "field": "state.facilities"})
	var due := _register_cost(op["id"], op["costCents"], journal)
	if not due.is_ok:
		return due
	facility["level"] = op["level"]
	return Result.success(null)


static func _allocate_id(career: Dictionary, id_namespace: String, journal: Dictionary) -> Result:
	var allocated := Allocator.allocate(career["nextEntitySequence"], id_namespace)
	if not allocated.is_ok:
		return allocated
	career["nextEntitySequence"] = allocated.value["next"]
	(journal["allocated"] as Array).append(allocated.value["id"])
	return Result.success(null)


static func _register_cost(id: String, cost: int, journal: Dictionary) -> Result:
	if cost < 0:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_cost", "field": "state.facilities"})
	if cost > 0:
		(journal["due"] as Array).append({"referenceId": id, "costCents": cost})
	return Result.success(null)


static func _facility_at(career: Dictionary, id: String) -> int:
	for i in (career["facilities"] as Array).size():
		if career["facilities"][i]["id"] == id:
			return i
	return -1
