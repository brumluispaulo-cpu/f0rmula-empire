extends RefCounted
## Vencimentos recorrentes (DEV-016 §4.1, E1 e E2): o que se paga no dia 1 de
## cada mês, até 31/12 da temporada em que começa. Puro. As entregas donas da
## folha, da manutenção e da academia registram o resultado como compromisso.

const Result := preload("res://core/contracts/result.gd")
const Money := preload("res://core/domain/values/money.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")

const PAYROLL := "payroll"
const MAINTENANCE := "maintenance"


## `request`: {amountCents: valor mensal, startAt: instante do início, kind,
## includeCurrentDay?}.
## Sucesso: {immediateCents, installments: [{amountCents, dueAt, phase,
## stopsTurn}]}. A folha cobra no ato os dias que restam do mês, contando o do
## início; a manutenção começa no dia 1 seguinte, sem proporcional. As parcelas
## vêm vazias em dezembro.
##
## `includeCurrentDay` (DEV-018 §4.3), só para a manutenção: se o início é a 0h de
## um dia 1 cuja fase ainda não passou, a parcela desse dia entra também. Quem
## pede responde por a fase não ter passado.
static func monthly_schedule(request: Dictionary) -> Result:
	var amount: Variant = request.get("amountCents")
	if typeof(amount) != TYPE_INT or amount <= 0:
		return _bad("amount_not_positive", "amountCents")
	var start := SimInstant.validate(request.get("startAt"))
	if not start.is_ok:
		return start
	var kind := LedgerKinds.resolve(request.get("kind"), LedgerKinds.EXPENSE)
	if not kind.is_ok:
		return kind
	var phase: String = kind.value["phase"]
	if not phase in [PAYROLL, MAINTENANCE]:
		return _bad("kind_not_recurring", "kind")
	var include_today: Variant = request.get("includeCurrentDay", false)
	if typeof(include_today) != TYPE_BOOL or (include_today and phase != MAINTENANCE):
		return _bad("include_current_day_invalid", "includeCurrentDay")
	var days := first_days_after(start.value)
	if include_today and start.value["day"] == 1 and start.value["hour"] == 0:
		days.push_front(start.value)
	var immediate := Result.success(0)
	if phase == PAYROLL:
		var length: int = SimDate.DAYS_IN_MONTH[start.value["month"] - 1]
		immediate = Money.apply_ratio(amount, length - start.value["day"] + 1, length, Money.ROUND_HALF_AWAY_FROM_ZERO)
	if not immediate.is_ok:
		return immediate
	return Result.success({"immediateCents": immediate.value, "installments": days.map(
			func(due: Dictionary) -> Dictionary: return {"amountCents": amount, "dueAt": due, "phase": phase, "stopsTurn": false})})


## Os dias 1, à 0h, dos meses seguintes ao de `instant`, na mesma temporada.
static func first_days_after(instant: Dictionary) -> Array:
	return range(instant["month"] + 1, SimDate.MONTHS + 1).map(func(month: int) -> Dictionary:
		return {"season": instant["season"], "month": month, "day": 1, "hour": 0})


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason, "field": field})
