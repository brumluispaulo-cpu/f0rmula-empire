extends RefCounted

const Money := preload("res://core/domain/values/money.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Result := preload("res://core/contracts/result.gd")
const ROUND := Money.ROUND_HALF_AWAY_FROM_ZERO
const FINE_PCT := [0, 5, 10, 20, 30, 40, 50]
const RECOVERY_DAYS := 90
const TERMS := [12, 24, 36]
# Limite técnico de operação para preservar todos os intermediários da anuidade.
const MAX_PRINCIPAL := 1_000_000_000_000
const DISCOUNT_SCALE := 100_000_000


## Somente para quantias do cenário limitadas pelo orquestrador.
static func ratio(amount: int, numerator: int, denominator: int = 100) -> int:
	var result := Money.apply_ratio(amount, numerator, denominator, ROUND)
	if not result.is_ok:
		push_error("proporção monetária fora da faixa: " + result.code)
		return 0
	return result.value


static func investor_adjustment(annual: int, target: int, position: int) -> int:
	var gap := position - target
	if gap > 0:
		return -ratio(annual, FINE_PCT[mini(6, gap)])
	return ratio(annual, mini(25, -gap * 5))


static func championship(top: int, last: int, grid: int, position: int) -> int:
	return last + ratio(top - last, grid - position, grid - 1)


static func credit_limit(guaranteed: int) -> int:
	@warning_ignore("integer_division")
	var whole := guaranteed / 100
	var remainder := guaranteed % 100
	return whole * 30 + int(Money.apply_ratio(remainder, 30, 100, Money.ROUND_FLOOR).value)


static func available_cap(cap: int, consumed: int, reserved: int) -> int:
	return 0 if consumed >= cap else maxi(0, cap - consumed - reserved)


static func payment(principal: int, months: int) -> Result:
	if principal > MAX_PRINCIPAL:
		return Result.failure(Result.OVERFLOW, {"reason": "loan_domain_limit"})
	if principal <= 0 or months not in TERMS:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "loan_input"})
	var factor := DISCOUNT_SCALE
	var annuity := 0
	for month in range(months):
		factor = ratio(factor, 100, 101)
		annuity += factor
	# Decompõe P / a para evitar o produto P × escala.
	@warning_ignore("integer_division")
	var whole := principal / annuity
	var remainder := principal % annuity
	return Result.success(maxi(1, whole * DISCOUNT_SCALE + ratio(remainder, DISCOUNT_SCALE, annuity)))


static func loan(principal: int, months: int) -> Result:
	var fixed := payment(principal, months)
	if not fixed.is_ok:
		return fixed
	return Result.success({"scheduled": principal, "overdue": 0, "months": months, "fixed": fixed.value})


## O principal vencido continua no saldo até o caixa quitar a obrigação.
static func installment(note: Dictionary) -> Dictionary:
	var interest := ratio(note["scheduled"] + note["overdue"], 1)
	var principal: int = note["scheduled"] if note["months"] == 1 else 		mini(note["scheduled"], maxi(0, note["fixed"] - interest))
	note["scheduled"] -= principal
	note["overdue"] += principal
	note["months"] = maxi(0, note["months"] - 1)
	return {"principal": principal, "interest": interest}


static func recovery_expired(first_due_day: int, day: int) -> bool:
	return first_due_day >= 0 and day - first_due_day >= RECOVERY_DAYS
