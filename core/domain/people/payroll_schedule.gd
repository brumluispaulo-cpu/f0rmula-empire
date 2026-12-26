extends RefCounted
## O que uma contratação custa na temporada em que começa (DEV-019+020 §4.5): a
## parte imediata, proporcional aos dias que restam do mês, e as folhas dos dias
## 1 seguintes até 31/12. Puro. A regra das parcelas é a de recurring.gd (E1).

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Recurring := preload("res://core/domain/economy/recurring.gd")

const OUT_OF_RANGE := "salary_out_of_range"


## {immediateCents, installments, untilSeasonEndCents}. Valor que não cabe em
## int64: INVALID_ARGUMENT `salary_out_of_range` (B5).
static func of(kind: String, monthly_cents: int, start_at: Dictionary) -> Result:
	var schedule := Recurring.monthly_schedule({"amountCents": monthly_cents, "startAt": start_at, "kind": kind})
	if not schedule.is_ok:
		return _out_of_range() if schedule.code == Result.OVERFLOW else schedule
	var total: int = schedule.value["immediateCents"]
	for installment: Dictionary in schedule.value["installments"]:
		var sum := Int64.add(total, installment["amountCents"])
		if not sum.is_ok:
			return _out_of_range()
		total = sum.value
	return Result.success(schedule.value.merged({"untilSeasonEndCents": total}))


static func _out_of_range() -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": OUT_OF_RANGE, "field": "payload.monthlyCents"})
