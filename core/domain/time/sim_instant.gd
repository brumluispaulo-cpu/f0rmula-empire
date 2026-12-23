extends RefCounted
## Instante simulado com hora inteira e ordem das fases (DEV-013 §4.1 e §4.5).
## Instante: {season: int >= 1, month: 1-12, day, hour: 0-23}. A data segue a
## tabela de SimDate; o dia tem 24 horas e não há ano bissexto (DP-01, DP-04).
##
## Posição = {instant, phase}: `phase` é a última fase já processada no
## instante, "" = nenhuma. Ordena por instante e depois pela ordem de PHASES.
## A lista fica aqui, e não em modules/calendar/, porque todo módulo compara
## posições e um módulo não importa outro. O save guarda o nome da fase, nunca
## o índice: fase nova no meio da lista não exige migração.
##
## Consumidores comparam só por esta API, nunca pelos campos. As funções que
## não devolvem Result valem só para valores já validados.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")

const KEYS: Array[String] = ["season", "month", "day", "hour"]
const POSITION_KEYS: Array[String] = ["instant", "phase"]
const HOURS_PER_DAY := 24
const LAST_HOUR := HOURS_PER_DAY - 1
const DAYS_PER_WEEK := 7
const NO_PHASE := ""
## Ordem no mesmo instante (DP-03 e decisão de 23/12/2026 sobre `income`).
const PHASES: Array[String] = ["income", "payroll", "maintenance", "installment", "construction", "monthly_decision",
		"notice"]
## Reservadas da 0.4.0: nomes conhecidos, ainda sem regra.
const BLOCKED_PHASES: Array[String] = ["race_weekend", "session", "transport"]


## Sucesso: cópia só com as quatro chaves, na ordem canônica.
static func validate(v: Variant) -> Result:
	if typeof(v) != TYPE_DICTIONARY:
		return _bad("instant_not_dictionary", "instant")
	var d: Dictionary = v
	if d.size() != KEYS.size() or not d.has("hour"):
		return _bad("invalid_instant_shape", "instant")
	var date := SimDate.of(d)
	if not date.is_ok:
		return date
	if typeof(d["hour"]) != TYPE_INT:
		return _bad("wrong_type", "instant.hour")
	if not is_valid_hour(d["hour"]):
		return _bad("invalid_hour", "instant.hour")
	return Result.success(at_hour(date.value, d["hour"]))


static func is_valid_hour(hour: int) -> bool:
	return hour >= 0 and hour <= LAST_HOUR


static func at_hour(date: Dictionary, hour: int) -> Dictionary:
	return {"season": date["season"], "month": date["month"], "day": date["day"], "hour": hour}


static func date_of(instant: Dictionary) -> Dictionary:
	return {"season": instant["season"], "month": instant["month"], "day": instant["day"]}


## Última hora da temporada: 31/12 às 23h.
static func season_end(season: int) -> Dictionary:
	return {"season": season, "month": SimDate.MONTHS, "day": SimDate.DAYS_IN_MONTH[-1], "hour": LAST_HOUR}


## -1, 0 ou 1 (ordem total).
static func compare(a: Dictionary, b: Dictionary) -> int:
	var by_date := SimDate.compare(a, b)
	return by_date if by_date != 0 else signi(a["hour"] - b["hour"])


static func is_before(a: Dictionary, b: Dictionary) -> bool:
	return compare(a, b) < 0


static func equals(a: Dictionary, b: Dictionary) -> bool:
	return compare(a, b) == 0


## Soma `hours` >= 0, atravessando dia, mês e temporada. Sem trava: a da
## temporada é do calendário (§4.6).
static func add_hours(instant: Dictionary, hours: int) -> Dictionary:
	var total: int = instant["hour"] + hours
	var days: int = SimDate.day_of_season(instant) + total / HOURS_PER_DAY
	var date := SimDate.from_day_of_season(instant["season"] + days / SimDate.DAYS_PER_SEASON, days % SimDate.DAYS_PER_SEASON)
	return at_hour(date, total % HOURS_PER_DAY)


## Horas de `a` até `b`; negativo se `b` vem antes.
static func hours_between(a: Dictionary, b: Dictionary) -> int:
	return (SimDate.days_from_origin(b) - SimDate.days_from_origin(a)) * HOURS_PER_DAY + b["hour"] - a["hour"]


## 0 = segunda-feira … 6 = domingo. 1/1 da temporada 1 é segunda (DP-01) e a
## semana é contínua entre temporadas.
static func weekday(instant: Dictionary) -> int:
	return SimDate.days_from_origin(instant) % DAYS_PER_WEEK


static func position(instant: Dictionary, phase: String) -> Dictionary:
	return {"instant": instant.duplicate(), "phase": phase}


static func validate_position(v: Variant) -> Result:
	if typeof(v) != TYPE_DICTIONARY or v.size() != POSITION_KEYS.size() or not v.has("instant") or not v.has("phase"):
		return _bad("invalid_position_shape", "position")
	var instant := validate(v["instant"])
	if not instant.is_ok:
		return instant
	if not is_processed_phase(v["phase"]):
		return _bad("unknown_phase", "position.phase")
	return Result.success(position(instant.value, v["phase"]))


## Fase que o cursor pode guardar: "" ou uma de PHASES.
static func is_processed_phase(v: Variant) -> bool:
	return typeof(v) == TYPE_STRING and (v == NO_PHASE or PHASES.has(v))


## -1, 0 ou 1 (ordem total). NO_PHASE vem antes de todas as fases.
static func compare_positions(a: Dictionary, b: Dictionary) -> int:
	var by_instant := compare(a["instant"], b["instant"])
	return by_instant if by_instant != 0 else signi(PHASES.find(a["phase"]) - PHASES.find(b["phase"]))


## Regra de agendamento (§4.3): um item só nasce em posição estritamente
## posterior à atual, qualquer que seja a origem. Todo módulo a chama antes de
## guardar o item e devolve a falha como está: `current` é ctx.time.position().
static func check_schedule(current: Dictionary, item: Dictionary) -> Result:
	var wanted := validate_position(item)
	if not wanted.is_ok:
		return wanted
	if item["phase"] == NO_PHASE:
		return _bad("unknown_phase", "position.phase")
	if compare_positions(wanted.value, current) <= 0:
		return Result.failure(Result.INVALID_STATE, {"reason": "schedule_in_past", "field": "position"})
	return Result.success(null)


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason, "field": field})
