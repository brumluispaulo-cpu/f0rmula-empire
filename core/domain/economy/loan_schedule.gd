extends RefCounted
## Cronograma de um empréstimo com parcela fixa, `fixed_installment_v1`
## (DEV-017 §4.5, E4 e E5). Puro e determinístico: o save não o guarda.
##
## A parcela é calculada em `float64` por multiplicação repetida, nunca com
## `pow`, cujo último bit varia entre plataformas (O-01). Dali em diante tudo é
## inteiro, e a última parcela paga o saldo que restar, mais os juros dele.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")

const BP_BASE := 10000
## Acima disto um inteiro não cabe exato em `float64`.
const MAX_PRINCIPAL := 9007199254740992


## Valor de todas as parcelas, menos a última.
static func installment_cents(principal: int, term: int, interest_bp: int) -> Result:
	if principal > MAX_PRINCIPAL:
		return Result.failure(Result.OVERFLOW, {"reason": "principal_too_large", "field": "amountCents"})
	if principal < 1 or term < 1 or interest_bp < 1:
		return _not_positive()
	var rate := interest_bp / float(BP_BASE)
	var growth := 1.0
	for _month in term:
		growth *= 1.0 + rate
	var value := int(floor(principal * rate / (1.0 - 1.0 / growth) + 0.5))
	return Result.success(value) if value > 0 else _not_positive()


## {installmentCents, items: [{installment, dueAt, amountCents, interestCents,
## principalCents, balanceCents: saldo depois dela}]}. `installment` conta de 0.
static func build(principal: int, term: int, taken_at: Dictionary, interest_bp: int) -> Result:
	var fixed := installment_cents(principal, term, interest_bp)
	if not fixed.is_ok:
		return fixed
	var items: Array = []
	var balance := principal
	for i in term:
		var interest := interest_on(balance, interest_bp)
		var amount: int = balance + interest if i == term - 1 else fixed.value
		balance -= amount - interest
		if amount < 1 or balance < 0:
			return _not_positive()
		items.append({"installment": i, "dueAt": due_at(taken_at, i), "amountCents": amount, "interestCents": interest,
				"principalCents": amount - interest, "balanceCents": balance})
	return Result.success({"installmentCents": fixed.value, "items": items})


## Juros de um mês sobre o saldo, no centavo mais próximo; meio centavo sobe.
static func interest_on(balance: int, interest_bp: int) -> int:
	return (balance * interest_bp + BP_BASE / 2) / BP_BASE


## Dia 1, à 0h, do mês seguinte ao empréstimo para a parcela 0, e assim por diante.
static func due_at(taken_at: Dictionary, installment: int) -> Dictionary:
	var months: int = taken_at["month"] + installment  # 1-12 do mês seguinte, contado de 0
	return {"season": taken_at["season"] + months / SimDate.MONTHS, "month": months % SimDate.MONTHS + 1, "day": 1, "hour": 0}


static func _not_positive() -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": "installment_not_positive", "field": "amountCents"})
