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
## Comando de criação (DEV-006):
##   career:confirm_creation payload = {} -> fase team_created, atomicamente.
## Depois da criação, comandos de rascunho e consultas de criação devolvem
## INVALID_STATE (`career_already_created`): nunca simulam uma segunda equipe.
## Não existem comandos de avançar tempo, salvar, correr, comprar instalações
## depois da criação ou mexer em saldo: tipos desconhecidos são NOT_IMPLEMENTED.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const CareerCreation := preload("res://core/domain/career/career_creation.gd")
const CareerOverview := preload("res://core/domain/career/career_overview.gd")

const CMD_SET_DRAFT := "career:set_draft"
const CMD_CLEAR_DRAFT := "career:clear_draft"
const QRY_GET_STATE := "career:get_state"
const QRY_GET_CREATION_OPTIONS := "career:get_creation_options"
const QRY_GET_CREATION_QUOTE := "career:get_creation_quote"
const CMD_CONFIRM_CREATION := "career:confirm_creation"
const QRY_GET_OVERVIEW := "career:get_overview"


static func build_dispatcher(index: Dictionary) -> CommandDispatcher:
	var d := CommandDispatcher.new()
	d.register_command(CMD_SET_DRAFT, _set_draft.bind(index))
	d.register_command(CMD_CLEAR_DRAFT, _clear_draft.bind(index))
	d.register_query(QRY_GET_STATE, _get_state.bind(index))
	d.register_query(QRY_GET_CREATION_OPTIONS, _get_creation_options.bind(index))
	d.register_query(QRY_GET_CREATION_QUOTE, _get_creation_quote.bind(index))
	d.register_command(CMD_CONFIRM_CREATION, _confirm_creation.bind(index))
	d.register_query(QRY_GET_OVERVIEW, _get_overview.bind(index))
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


static func _already_created() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "career_already_created", "field": "state.phase"})
