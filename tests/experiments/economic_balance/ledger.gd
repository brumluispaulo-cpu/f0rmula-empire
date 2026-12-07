extends RefCounted
## Livro-caixa e fila de obrigações. Despesas são reconhecidas no vencimento.
## Principal é uma variação patrimonial. Juros são uma despesa.

const Int64 := preload("res://core/domain/values/int64.gd")
const Result := preload("res://core/contracts/result.gd")
const Rules := preload("res://tests/experiments/economic_balance/economic_rules.gd")

const COLUMNS := ["investment", "sponsor", "tv", "race_prize", "championship", "investor_bonus",
	"construction", "maintenance", "staff_in", "staff_out", "pilot_pay", "gp",
	"project", "investor_fine", "interest", "loan_in", "principal_due", "principal_paid", "interest_paid", "paid"]
const IN_CAP := ["staff_in", "gp", "project"]

var cash := 0
var consumed := 0
var obligations: Array[Dictionary] = []
var flows := {}
var _overdue := 0


func reset_period() -> void:
	flows.clear()


func credit(kind: String, amount: int) -> Result:
	if amount < 0:
		return Result.failure(Result.INVALID_ARGUMENT)
	var balance := Int64.add(cash, amount)
	if not balance.is_ok:
		return balance
	var flow := Int64.add(flows.get(kind, 0), amount)
	if not flow.is_ok:
		return flow
	cash = balance.value
	flows[kind] = flow.value
	return Result.success()


func due(kind: String, amount: int, day: int, note: Dictionary = {}) -> Result:
	if amount < 0:
		return Result.failure(Result.INVALID_ARGUMENT)
	if amount == 0:
		return Result.success()
	var total := Int64.add(_overdue, amount)
	var flow := Int64.add(flows.get(kind, 0), amount)
	var regulated := Int64.add(consumed, amount if kind in IN_CAP else 0)
	if not total.is_ok or not flow.is_ok or not regulated.is_ok:
		return Result.failure(Result.OVERFLOW)
	_overdue = total.value
	flows[kind] = flow.value
	consumed = regulated.value
	obligations.append({"kind": kind, "amount": amount, "day": day, "note": note})
	return Result.success()


func settle() -> void:
	while cash > 0 and not obligations.is_empty():
		var bill := obligations[0]
		var paid := mini(cash, bill["amount"])
		cash -= paid
		_overdue -= paid
		bill["amount"] -= paid
		flows["paid"] = flows.get("paid", 0) + paid
		if bill["kind"] == "principal_due":
			bill["note"]["overdue"] -= paid
			flows["principal_paid"] = flows.get("principal_paid", 0) + paid
		if bill["kind"] == "interest":
			flows["interest_paid"] = flows.get("interest_paid", 0) + paid
		if bill["amount"] == 0:
			obligations.pop_front()


func overdue() -> int:
	return _overdue


func oldest() -> int:
	return -1 if obligations.is_empty() else obligations.front()["day"]


func expired(day: int) -> bool:
	return Rules.recovery_expired(oldest(), day)
