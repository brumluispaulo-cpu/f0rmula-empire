extends RefCounted
## Turno gerencial (DEV-013 §4.4): avança até 72 horas em passos de
## `calendar:step`, cada um uma transação confirmada, e para no instante do
## primeiro vencimento obrigatório, depois de concluir as fases dele, ou no fim
## da temporada. Não guarda estado nem grava em disco: o turno seguinte é novo.
##
##   advance(hours) -> Result({from, to, stoppedBy, steps})
##     stoppedBy   "limit" | "mandatory" | "season_end" | "career_ended"
##     steps       payloads de `calendar.stepped` com fase, na ordem
##
## Falha antes do primeiro passo (horas inválidas, sessão bloqueada, carreira
## sem equipe): o erro original. Falha num passo: os anteriores continuam
## valendo e o contexto traz `turn` = {from, to, stoppedBy: "error", steps}.
## Assinante que recusa um vencimento travaria a carreira naquele instante: vira
## INTERNAL_ERROR `due_processing_refused`, com o erro original em `cause`.
##
## Se a carreira termina no turno (DEV-017 §4.6), ele para ali com sucesso, sem o
## passo que concluiria o instante; daí em diante todo turno é recusado com
## INVALID_STATE `career_ended`.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const CareerHandlers := preload("res://core/application/career/career_handlers.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")

const MAX_HOURS := 72
const CMD_STEP := "calendar:step"
const QRY_NOW := "calendar:now"
const EVT_STEPPED := "calendar.stepped"
const BY_LIMIT := "limit"
const BY_MANDATORY := "mandatory"
const BY_SEASON_END := "season_end"
const BY_CAREER_ENDED := "career_ended"
const BY_ERROR := "error"
## Recusa da própria sessão, não de quem processa o vencimento.
const SEQUENCE_OVERFLOW := "sequence_overflow"

var _session: CareerSession


func _init(session: CareerSession) -> void:
	_session = session


func advance(hours: Variant = MAX_HOURS) -> Result:
	if typeof(hours) != TYPE_INT or hours < 1 or hours > MAX_HOURS:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_hours", "field": "hours"})
	var start := _start()
	if not start.is_ok:
		return start
	var from: Dictionary = start.value
	var season_end := SimInstant.season_end(from["season"])
	var limit := SimInstant.add_hours(from, hours)
	if SimInstant.is_before(season_end, limit):
		limit = season_end
	var turn := {"from": from, "to": from, "stoppedBy": BY_LIMIT, "steps": []}
	while true:
		var done := _session.execute(Command.create(CMD_STEP, {"limit": limit}).value)
		if not done.is_ok:
			return _failed(done, turn)
		var step := _stepped(done.value["events"])
		turn["to"] = step["reached"]
		if step["phase"] == null:
			break
		(turn["steps"] as Array).append(step)
		if done.value["state"]["endedAt"] != null:
			turn["stoppedBy"] = BY_CAREER_ENDED
			return Result.success(turn)
		if step["mandatoryHit"]:
			# Conclui as fases que faltam neste instante; a próxima parada é aqui.
			limit = step["reached"]
			turn["stoppedBy"] = BY_MANDATORY
	if SimInstant.equals(turn["to"], season_end):
		turn["stoppedBy"] = BY_SEASON_END
	return Result.success(turn)


## Instante atual, se a carreira pode avançar.
func _start() -> Result:
	var state := _session.query(Query.create(CareerHandlers.QRY_GET_STATE).value)
	if not state.is_ok:
		return state
	if state.value["phase"] != CareerState.PHASE_TEAM_CREATED:
		return Result.failure(Result.INVALID_STATE, {"reason": "career_not_created", "field": "state.phase"})
	if state.value["endedAt"] != null:
		return Result.failure(Result.INVALID_STATE, {"reason": "career_ended", "field": "state.endedAt"})
	var now := _session.query(Query.create(QRY_NOW).value)
	return Result.success(now.value["instant"]) if now.is_ok else now


static func _stepped(events: Array) -> Dictionary:
	for event: Dictionary in events:
		if event["type"] == EVT_STEPPED:
			return event["payload"]
	return {}


static func _failed(failure: Result, turn: Dictionary) -> Result:
	turn["stoppedBy"] = BY_ERROR
	var context := failure.context.duplicate(true)
	var code := failure.code
	if code != Result.INTERNAL_ERROR and context.get("reason") != SEQUENCE_OVERFLOW:
		context = {"reason": "due_processing_refused", "cause": {"code": code, "context": context}}
		code = Result.INTERNAL_ERROR
	context["turn"] = turn
	return Result.failure(code, context)
