extends RefCounted
## Estágios de atraso de uma equipe (DEV-017 §4.6, 13C.1 e D163). Puro.
##
## A idade do atraso é contada em dias, pela data do vencimento mais antigo
## ainda em aberto; a hora não conta. O marco é a 0h do dia em que ela chega à
## crise ou à insolvência, na fase `notice`, e para o turno. `rules` é o recorte
## de credit_rules.gd.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")

const ALERT := "alert"
const CRISIS := "crisis"
const INSOLVENT := "insolvent"
const OVERDUE := "overdue"
const PHASE := "notice"
const MILESTONE_KEY := "milestone"
const REASON := "financial_crisis"
## Gastos voluntários recusados desde a 0h do dia da crise (E8).
const BLOCKED_KINDS: Array[String] = ["development", "marketing", "facility_purchase"]
## Empire Bronze: única categoria em que a insolvência encerra a carreira.
const CAREER_ENDING_CATEGORY := "category:f3000"


## Vencimento original mais antigo entre as vencidas; {} se não há nenhuma.
static func oldest_due(obligations: Array) -> Dictionary:
	var oldest := {}
	for o: Dictionary in obligations:
		if o["status"] == OVERDUE and (oldest.is_empty() or SimInstant.is_before(o["dueAt"], oldest)):
			oldest = o["dueAt"]
	return oldest


static func days_late(oldest: Dictionary, today: Dictionary) -> int:
	return SimDate.days_from_origin(today) - SimDate.days_from_origin(oldest)


static func stage(days: int, rules: Dictionary) -> String:
	if days >= rules["insolvencyDays"]:
		return INSOLVENT
	return CRISIS if days >= rules["crisisDays"] else ALERT


## O gasto voluntário de `kind` está bloqueado em `today`?
static func blocks(kind: String, obligations: Array, today: Dictionary, rules: Dictionary) -> bool:
	if not BLOCKED_KINDS.has(kind):
		return false
	var oldest := oldest_due(obligations)
	return not oldest.is_empty() and days_late(oldest, today) >= rules["crisisDays"]


## A insolvência encerra a carreira em `today`? Quem chama já tentou pagar tudo.
static func ends_career(category_id: String, obligations: Array, today: Dictionary, rules: Dictionary) -> bool:
	var oldest := oldest_due(obligations)
	return category_id == CAREER_ENDING_CATEGORY and not oldest.is_empty() and days_late(oldest, today) >= rules["insolvencyDays"]


# --- Marco ------------------------------------------------------------------

## O menor marco estritamente posterior à posição `now`, ou null: um marco nunca
## é agendado no passado nem repetido (B2).
static func next_milestone(obligations: Array, now: Dictionary, rules: Dictionary) -> Variant:
	var oldest := oldest_due(obligations)
	if oldest.is_empty():
		return null
	for days: int in [rules["crisisDays"], rules["insolvencyDays"]]:
		var at := milestone_at(oldest, days)
		if SimInstant.compare_positions(SimInstant.position(at, PHASE), now) > 0:
			return at
	return null


static func milestone_at(oldest: Dictionary, days: int) -> Dictionary:
	return SimInstant.add_hours(SimInstant.at_hour(oldest, 0), days * SimInstant.HOURS_PER_DAY)


## Marco e fim de carreira guardados, contra as vencidas (Q1). A fase não chega
## aqui: o marco de hoje pode ainda não ter sido processado, e é aceito.
## `can_end` falso = equipe cuja insolvência não encerra carreira alguma: a rival,
## em qualquer categoria (DEV-025A §4.6).
static func check(section: Dictionary, today: Dictionary, category_id: String, ended_at: Variant, rules: Dictionary, can_end: bool = true) -> Result:
	var oldest := oldest_due(section["obligations"])
	var stored: Variant = section["nextMilestoneAt"]
	if stored != null and not SimInstant.validate(stored).is_ok:
		return _bad("milestone_invalid", "economy.nextMilestoneAt")
	if ended_at != null and not (can_end and ends_career(category_id, section["obligations"], today, rules)):
		return _bad("career_end_unfounded", "state.endedAt")
	var allowed: Array = [null] if oldest.is_empty() else _allowed(oldest, today, can_end and category_id == CAREER_ENDING_CATEGORY, ended_at, rules)
	return Result.success(null) if allowed.has(stored) else _bad("milestone_invalid", "economy.nextMilestoneAt")


static func _allowed(oldest: Dictionary, today: Dictionary, ends_here: bool, ended_at: Variant, rules: Dictionary) -> Array:
	var days := days_late(oldest, today)
	if days < rules["insolvencyDays"]:
		var out: Array = []
		if days <= rules["crisisDays"]:
			out.append(milestone_at(oldest, rules["crisisDays"]))
		if days >= rules["crisisDays"]:
			out.append(milestone_at(oldest, rules["insolvencyDays"]))
		return out
	if ended_at != null:
		return [null]
	var pending: Array = [milestone_at(oldest, days)] if days == rules["insolvencyDays"] else []
	return pending if ends_here else pending + [null]


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})
