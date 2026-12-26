extends RefCounted
## Consultas do módulo `market` (DEV-020 §4.7).

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const PayrollSchedule := preload("res://core/domain/people/payroll_schedule.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const Section := preload("res://core/domain/market/market_section.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")

const QRY_FREE := "people:free"
const QRY_HIRING := "people:hiring"
const QRY_PAYROLL := "people:payroll"
const QRY_CAN_CHARGE := "economy:can_charge"
## Caixa livre e margem do teto não dependem do tipo nem do valor perguntado.
const PROBE := {"kind": "salary_capped", "amountCents": 1}


## {functionId?} -> funcionários livres em ordem de ID, com o salário pedido (H3)
## e se já há proposta pendente. {kind: "driver"} -> pilotos livres, com o pedido
## de titular e o de reserva e as estimativas dos atributos.
static func list(view: Dictionary, query: RefCounted) -> Result:
	var found: Result = view["ask"].call(QRY_FREE, query.params())
	if not found.is_ok:
		return found
	var pending := {}
	for o: Dictionary in view["section"]["offers"]:
		pending[o["personId"]] = true
	return Result.success(found.value.map(func(p: Dictionary) -> Dictionary:
		var row := p.duplicate()
		if row.has("referenceMonthlyCents"):
			row["askingMonthlyCents"] = row["referenceMonthlyCents"]
			row.erase("referenceMonthlyCents")
		row["offerPending"] = pending.has(p["personId"])
		return row))


## As pendentes e a última resposta por pessoa: `accepted` e o motivo da recusa,
## null se aceita (C8, R2).
static func offers(view: Dictionary, query: RefCounted) -> Result:
	if not query.params().is_empty():
		return _unexpected()
	if view["career"]["team"] == null:
		return not_created()
	return Result.success({"pending": view["section"]["offers"].duplicate(true), "answers": view["section"]["answers"].map(
			func(a: Dictionary) -> Dictionary: return a.merged({"accepted": a["reason"] == Resolution.ACCEPTED,
					"reason": null if a["reason"] == Resolution.ACCEPTED else a["reason"]}, true))})


## {personId, role: só de piloto} -> o que custa contratar pelo salário pedido uma proposta enviada
## agora: quem aceita começa no dia seguinte. `blockedBy` antecipa a conferência
## da resposta com o estado de hoje; null = caberia.
static func quote(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	if params.size() != (2 if params.has("role") else 1) or typeof(params.get("personId")) != TYPE_STRING \
			or (params.has("role") and not Roster.is_role(params["role"])):
		return _unexpected()
	var ask: Callable = view["ask"]
	var hiring: Result = ask.call(QRY_HIRING, {"personIds": [params["personId"]]})
	if not hiring.is_ok:
		return hiring
	var person: Dictionary = hiring.value["people"].get(params["personId"], {})
	if person.is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "person_not_found", "field": "params.personId"})
	var role: String = params.get("role", "")
	if person.get("underage", false):
		return Result.failure(Result.INVALID_STATE, {"reason": Resolution.UNDERAGE, "field": "params.personId"})
	var terms := Resolution.terms_of(person, role)
	if terms.is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_role", "field": "params.role"})
	var asking: int = terms["askingCents"]
	var now: Dictionary = view["career"]
	var starts := Section.next_day({"season": now["season"], "month": now["month"], "day": now["day"], "hour": 0})
	var money: Result = ask.call(QRY_CAN_CHARGE, PROBE)
	var payroll: Result = ask.call(QRY_PAYROLL, {})
	var cost := PayrollSchedule.of(person["kind"], asking, starts)
	for r: Result in [money, payroll, cost]:
		if not r.is_ok:
			return r
	var after := Int64.add(payroll.value["monthlyCents"], asking)
	if not after.is_ok:
		return after
	var team := {"freeCashCents": money.value["freeCashCents"], "freeMarginCents": money.value["freeMarginCents"], "reputationTenths": 0,
			"vacancies": hiring.value["vacancies"]}
	var trial := {"id": "", "teamId": "", "personId": params["personId"], "role": role, "monthlyCents": asking}
	var reason: String = Resolution.resolve([trial], {"at": starts, "people": hiring.value["people"], "teams": {"": team}}, slice, null)[""]
	return Result.success({"personId": params["personId"], "role": role, "askingMonthlyCents": asking,
			"freeVacancies": hiring.value["vacancies"][terms["groupId"]], "startsAt": starts, "immediateCents": cost.value["immediateCents"],
			"untilSeasonEndCents": cost.value["untilSeasonEndCents"], "payrollMonthlyCents": payroll.value["monthlyCents"],
			"payrollMonthlyAfterCents": after.value, "insideCap": slice["insideCap"][person["kind"]],
			"freeCashCents": money.value["freeCashCents"], "freeMarginCents": money.value["freeMarginCents"],
			"blockedBy": null if reason == Resolution.ACCEPTED else reason})


static func not_created() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "career_not_created", "field": "state.phase"})


static func _unexpected() -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unexpected_params", "field": "params"})
