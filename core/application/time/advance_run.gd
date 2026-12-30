extends RefCounted
## Avanço pedido pelo jogador (DEV-030A §4.1 e §4.2): um turno de 72 h ("turn") ou
## turnos seguidos até as 23h do último dia do mês ("month"). Não conhece tela, não
## salva e não muda a regra do tempo: só repete o turno da DEV-013.
##
##   open(session, mode) -> Result(AdvanceRun)
##   step()              um passo; no fim do turno, decide se para. Devolve is_done()
##   request_stop()      nenhum turno novo começa; o que está em curso termina
##   result()            {from, to, stoppedBy, reasons, steps, summary}, depois do fim
##
## A decisão é só no fim do turno: `reasons` traz todos os motivos dele e `stoppedBy`
## é o mais forte, na ordem de STRENGTH, não importa a hora em que cada um ocorreu.
## `summary` é o de turn_summary.gd, do avanço inteiro; null se a leitura falhou.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const TurnService := preload("res://core/application/time/turn_service.gd")
const TurnSummary := preload("res://core/application/time/turn_summary.gd")

const MODE_TURN := "turn"
const MODE_MONTH := "month"
const BY_ANSWER := "answer"
const BY_OFFERS := "offers"
const BY_STOPPED := "stopped"
const STRENGTH: Array[String] = [TurnService.BY_ERROR, TurnService.BY_CAREER_ENDED, TurnService.BY_SEASON_END, TurnService.BY_MANDATORY,
		BY_ANSWER, BY_OFFERS, BY_STOPPED, TurnService.BY_LIMIT]

var _session: RefCounted
var _service: TurnService
var _mode: String
var _from: Dictionary
var _position: Dictionary
var _target: Dictionary
var _before: Dictionary
## O que já existia no começo do turno em curso: {offers, answers}, códigos.
var _known: Dictionary
var _turn: TurnService.Turn
var _steps: Array = []
var _stop := false
var _result := {}


static func open(session: RefCounted, mode: String) -> Result:
	if not mode in [MODE_TURN, MODE_MONTH]:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unknown_mode", "field": "mode"})
	var run := new()
	run._session = session
	run._service = TurnService.new(session)
	run._mode = mode
	# O turno confere antes se a carreira pode avançar: a recusa é a dele.
	var now := TurnSummary.ask(session, TurnService.QRY_NOW)
	if now.is_ok:
		run._from = now.value["instant"]
		run._target = month_end(run._from) if mode == MODE_MONTH else SimInstant.add_hours(run._from, TurnService.MAX_HOURS)
	var first := run._service.begin(run._hours(run._from) if now.is_ok else TurnService.MAX_HOURS)
	if not first.is_ok:
		return first
	run._turn = first.value
	run._position = run._from
	var before := TurnSummary.capture(session)
	if not before.is_ok:
		return before
	run._before = before.value
	run._known = {"offers": before.value["offerIds"], "answers": TurnSummary.answered_ids(before.value["answers"])}
	return Result.success(run)


## 23h do último dia do mês de `from`; já nele, do mês seguinte.
static func month_end(from: Dictionary) -> Dictionary:
	var end := _last_hour(from["season"], from["month"])
	if not SimInstant.equals(from, end):
		return end
	return _last_hour(from["season"], from["month"] + 1) if from["month"] < 12 else _last_hour(from["season"] + 1, 1)


static func _last_hour(season: int, month: int) -> Dictionary:
	return {"season": season, "month": month, "day": SimDate.DAYS_IN_MONTH[month - 1], "hour": SimInstant.HOURS_PER_DAY - 1}


func step() -> bool:
	if is_done():
		return true
	if not _turn.step():
		_position = _turn.reached()
		return false
	var ended := _turn.result()
	var turn: Dictionary = ended.value if ended.is_ok else ended.context["turn"]
	_position = turn["to"]
	_steps.append_array(turn["steps"])
	var reasons := _reasons(turn)
	if _mode == MODE_TURN or not reasons.is_empty() or not SimInstant.is_before(_position, _target):
		_finish(reasons)
		return true
	var next := _service.begin(_hours(_position))
	if next.is_ok:
		_turn = next.value
	else:
		_finish([TurnService.BY_ERROR])
	return is_done()


func request_stop() -> void:
	_stop = true


func is_done() -> bool:
	return not _result.is_empty()


## Instante a que o avanço chegou.
func position() -> Dictionary:
	return _position


func result() -> Dictionary:
	return _result


func _hours(from: Dictionary) -> int:
	return mini(TurnService.MAX_HOURS, SimInstant.hours_between(from, _target))


## Os motivos deste turno, do mais forte ao mais fraco; [] se nada o parou.
func _reasons(turn: Dictionary) -> Array:
	var found := {}
	if turn["stoppedBy"] != TurnService.BY_LIMIT:
		found[turn["stoppedBy"]] = true
	if turn["steps"].any(func(s: Dictionary) -> bool: return s["mandatoryHit"]):
		found[TurnService.BY_MANDATORY] = true
	var market := TurnSummary.ask(_session, "market:offers")
	var offers := TurnSummary.ask(_session, "commercial:offers")
	if not market.is_ok or not offers.is_ok:
		found[TurnService.BY_ERROR] = true
	else:
		var now := {"offers": TurnSummary.offer_ids(offers.value), "answers": TurnSummary.answered_ids(market.value["answers"])}
		for pair: Array in [["answers", BY_ANSWER], ["offers", BY_OFFERS]]:
			if now[pair[0]].any(func(id: String) -> bool: return not _known[pair[0]].has(id)):
				found[pair[1]] = true
		_known = now
	# "Parar" só é motivo se deixou de haver um turno que existiria.
	if _stop and _mode == MODE_MONTH and SimInstant.is_before(_position, _target):
		found[BY_STOPPED] = true
	return STRENGTH.filter(func(r: String) -> bool: return found.has(r))


func _finish(reasons: Array) -> void:
	var all: Array = [TurnService.BY_LIMIT] if reasons.is_empty() else reasons
	var after := TurnSummary.capture(_session)
	var summary := TurnSummary.between(_before, after.value, _session, _steps) if after.is_ok else after
	_result = {"from": _from, "to": _position, "stoppedBy": all[0], "reasons": all, "steps": _steps, "summary": summary.value if summary.is_ok else null}
