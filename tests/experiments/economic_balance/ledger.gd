extends RefCounted
## Livro-caixa e fila de obrigações. Despesas são reconhecidas no vencimento.
## Principal é uma variação patrimonial. Juros são uma despesa.

const Int64 := preload("res://core/domain/values/int64.gd")
const Result := preload("res://core/contracts/result.gd")
const Rules := preload("res://tests/experiments/economic_balance/economic_rules.gd")

const COLUMNS := ["investment", "sponsor", "tv", "race_prize", "championship", "investor_bonus",
	"construction", "maintenance", "staff_in", "staff_out", "pilot_pay", "gp",
	"project", "components", "extra_staff", "external", "investor_fine", "interest", "loan_in", "principal_due", "principal_paid", "interest_paid", "paid"]
const IN_CAP := ["staff_in", "gp", "project", "components", "extra_staff", "external"]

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


func settle() -> Result:
	var remaining := mini(cash, _overdue)
	if remaining == 0:
		return Result.success()
	var totals := {"paid": remaining, "principal_paid": 0, "interest_paid": 0}
	for bill in obligations:
		if remaining == 0:
			break
		var paid := mini(remaining, bill["amount"])
		remaining -= paid
		if bill["kind"] == "principal_due":
			totals["principal_paid"] += paid
		elif bill["kind"] == "interest":
			totals["interest_paid"] += paid
	for field in totals:
		var checked := Int64.add(flows.get(field, 0), totals[field])
		if not checked.is_ok:
			return checked
		totals[field] = checked.value
	while cash > 0 and not obligations.is_empty():
		var bill := obligations[0]
		var paid := mini(cash, bill["amount"])
		cash -= paid
		_overdue -= paid
		bill["amount"] -= paid
		if bill["kind"] == "principal_due":
			bill["note"]["overdue"] -= paid
		if bill["amount"] == 0:
			obligations.pop_front()
	flows.merge(totals, true)
	return Result.success()


func overdue() -> int:
	return _overdue


func oldest() -> int:
	return -1 if obligations.is_empty() else obligations.front()["day"]


func expired(day: int) -> bool:
	return Rules.recovery_expired(oldest(), day)
