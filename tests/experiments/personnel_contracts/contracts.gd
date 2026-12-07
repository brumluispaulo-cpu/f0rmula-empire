extends RefCounted
## LAB-006. O relógio e os valores de cadastro são fixtures sintéticas.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const PILOT_SLOTS := {"titular": 2, "reserva": 1}
const DEPARTMENTS := ["engenharia", "fabricacao", "operacao_esportiva", "administracao",
	"comercial", "desenvolvimento_pilotos"]

var _teams := {}
var _people := {}
var _active := {}
var _issued := {}


func register_team(id: Variant, cents: Variant, capacities: Variant) -> Result:
	if not _id(id) or not _nonnegative(cents) or typeof(capacities) != TYPE_DICTIONARY:
		return Result.failure(Result.INVALID_ARGUMENT)
	for department in capacities:
		if typeof(department) != TYPE_STRING or department not in DEPARTMENTS or not _nonnegative(capacities[department]):
			return Result.failure(Result.INVALID_ARGUMENT)
	if _teams.has(id):
		return Result.failure(Result.CONFLICT)
	_teams[id] = {"cash": cents, "capacities": capacities.duplicate()}
	return Result.success()


func register_person(id: Variant, kind: Variant, age: Variant, cents: Variant = 0) -> Result:
	if not _id(id) or typeof(kind) != TYPE_STRING or kind not in ["piloto", "funcionario"] \
			or not _nonnegative(age) or not _nonnegative(cents):
		return Result.failure(Result.INVALID_ARGUMENT)
	if _people.has(id):
		return Result.failure(Result.CONFLICT)
	_people[id] = {"kind": kind, "age": age, "cash": cents}
	return Result.success()


## A chamada comunica que a oferta já foi aceita. Um vínculo anterior gera transferência.
func sign(contract_id: Variant, person_id: Variant, team_id: Variant, slot: Variant,
		salary: Variant, months: Variant) -> Result:
	if not _id(contract_id) or not _id(person_id) or not _id(team_id) or not _id(slot) \
			or not _nonnegative(salary) or salary == 0 or salary % 4 != 0 \
			or typeof(months) != TYPE_INT or months < 12 or months > 60 or months % 12 != 0:
		return Result.failure(Result.INVALID_ARGUMENT)
	if not _people.has(person_id) or not _teams.has(team_id):
		return Result.failure(Result.NOT_FOUND)
	var person: Dictionary = _people[person_id]
	var team: Dictionary = _teams[team_id]
	var limit: int
	if person["kind"] == "piloto":
		if person["age"] < 18 or not PILOT_SLOTS.has(slot):
			return Result.failure(Result.INVALID_ARGUMENT)
		limit = PILOT_SLOTS[slot]
	else:
		if slot not in DEPARTMENTS:
			return Result.failure(Result.INVALID_ARGUMENT)
		limit = team["capacities"].get(slot, 0)
	var previous: Dictionary = _active.get(person_id, {})
	if _issued.has(contract_id) or previous.get("team") == team_id or _occupied(team_id, slot) >= limit:
		return Result.failure(Result.CONFLICT)
	var maximum := _penalty(salary, months)
	if not maximum.is_ok:
		return maximum
	var settlement := Result.success(0)
	if not previous.is_empty():
		var source: Dictionary = _teams[previous["team"]]
		settlement = _settle(team, source, previous)
		if not settlement.is_ok:
			return settlement
	_active[person_id] = {"id": contract_id, "team": team_id, "slot": slot,
		"salary": salary, "remaining": months}
	_issued[contract_id] = true
	return settlement


func terminate(person_id: Variant, contract_id: Variant) -> Result:
	if not _id(person_id) or not _id(contract_id):
		return Result.failure(Result.INVALID_ARGUMENT)
	var contract: Dictionary = _active.get(person_id, {})
	if contract.get("id") != contract_id:
		return Result.failure(Result.NOT_FOUND)
	var settlement := _settle(_teams[contract["team"]], _people[person_id], contract)
	if settlement.is_ok:
		_active.erase(person_id)
	return settlement


## O teste fornece meses inteiros. Ao chegar a zero, a pessoa fica livre.
func advance_months(months: Variant) -> Result:
	if typeof(months) != TYPE_INT or months <= 0:
		return Result.failure(Result.INVALID_ARGUMENT)
	var expired: Array[String] = []
	for person_id in _active:
		var contract: Dictionary = _active[person_id]
		if months >= contract["remaining"]:
			expired.append(person_id)
		else:
			contract["remaining"] -= months
	expired.sort()
	for person_id in expired:
		_active.erase(person_id)
	return Result.success(expired)


func snapshot() -> Dictionary:
	return {"teams": _teams.duplicate(true), "people": _people.duplicate(true),
		"active": _active.duplicate(true), "issued": _issued.duplicate()}


func _occupied(team_id: String, slot: String) -> int:
	var count := 0
	for contract in _active.values():
		if contract["team"] == team_id and contract["slot"] == slot:
			count += 1
	return count


static func _settle(payer: Dictionary, receiver: Dictionary, contract: Dictionary) -> Result:
	var amount := _penalty(contract["salary"], contract["remaining"])
	if not amount.is_ok:
		return amount
	if payer["cash"] < amount.value:
		return Result.failure(Result.CONFLICT)
	var credit := Int64.add(receiver["cash"], amount.value)
	if not credit.is_ok:
		return credit
	var debit := Int64.subtract(payer["cash"], amount.value)
	if not debit.is_ok:
		return debit
	payer["cash"] = debit.value
	receiver["cash"] = credit.value
	return amount


@warning_ignore("integer_division")
static func _penalty(salary: int, months: int) -> Result:
	return Int64.multiply(salary / 4, months)


static func _id(value: Variant) -> bool:
	return typeof(value) == TYPE_STRING and not value.is_empty()


static func _nonnegative(value: Variant) -> bool:
	return typeof(value) == TYPE_INT and value >= 0
