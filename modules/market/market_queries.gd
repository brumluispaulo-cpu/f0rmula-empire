extends RefCounted
## Consultas do módulo `market` (DEV-020 §4.7).

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const PayrollSchedule := preload("res://core/domain/people/payroll_schedule.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const Section := preload("res://core/domain/market/market_section.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")
const Scoring := preload("res://core/domain/market/offer_scoring.gd")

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


## {personId, role: só de piloto, monthlyCents?, durationSeasons?} -> o que custa
## contratar com uma proposta enviada agora: quem aceita começa no dia seguinte. Sem
## salário ou duração valem o pedido e a menor duração (DEV-028A §4.8).
##
## Duas conferências com o estado de hoje e a mesma regra da resposta: `blockedBy` olha
## só esta proposta; `blockedWithPending`, a fila de amanhã, com as pendentes antes dela.
## Null = caberia. Proposta pendente à mesma pessoa fica fora da fila.
static func quote(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	if not _is_quote(params):
		return _unexpected()
	var id: String = params["personId"]
	var queue: Array = view["section"]["offers"].filter(func(o: Dictionary) -> bool: return o["personId"] != id)
	var ask: Callable = view["ask"]
	var hiring: Result = ask.call(QRY_HIRING, {"personIds": [id] + queue.map(func(o: Dictionary) -> String: return o["personId"])})
	if not hiring.is_ok:
		return hiring
	var person: Dictionary = hiring.value["people"].get(id, {})
	if person.is_empty():
		return _refuse(Result.INVALID_ARGUMENT, "person_not_found", "params.personId")
	var role: String = params.get("role", "")
	if person.get("underage", false):
		return _refuse(Result.INVALID_STATE, Resolution.UNDERAGE, "params.personId")
	var terms := Resolution.terms_of(person, role)
	if terms.is_empty():
		return _refuse(Result.INVALID_ARGUMENT, "invalid_role", "params.role")
	var monthly: int = params.get("monthlyCents", terms["askingCents"])
	var seasons: int = params.get("durationSeasons", slice["minSeasons"])
	if seasons < slice["minSeasons"] or seasons > slice["maxSeasons"]:
		return _refuse(Result.INVALID_ARGUMENT, "invalid_duration", "params.durationSeasons")
	if monthly <= 0:
		return _refuse(Result.INVALID_ARGUMENT, "amount_not_positive", "params.monthlyCents")
	var now: Dictionary = view["career"]
	var starts := Section.next_day({"season": now["season"], "month": now["month"], "day": now["day"], "hour": 0})
	var money: Result = ask.call(QRY_CAN_CHARGE, PROBE)
	var payroll: Result = ask.call(QRY_PAYROLL, {})
	var cost := PayrollSchedule.of(person["kind"], monthly, starts)
	for r: Result in [money, payroll, cost]:
		if not r.is_ok:
			return r
	var after := Int64.add(payroll.value["monthlyCents"], monthly)
	if not after.is_ok:
		return _refuse(Result.INVALID_ARGUMENT, PayrollSchedule.OUT_OF_RANGE, "params.monthlyCents")
	var trial := {"id": "", "teamId": now["team"]["id"], "personId": id, "role": role, "monthlyCents": monthly, "durationSeasons": seasons}
	var context := {"at": starts, "people": hiring.value["people"], "teams": {now["team"]["id"]: {"freeCashCents": money.value["freeCashCents"],
			"freeMarginCents": money.value["freeMarginCents"], "reputationTenths": now["reputation"], "vacancies": hiring.value["vacancies"]}}}
	var alone: String = Resolution.resolve([trial], context, slice, null)[""]
	var answers := Resolution.resolve(queue + [trial], context, slice, null)
	var group: String = terms["groupId"]
	var free: int = hiring.value["vacancies"][group]
	var taken := 0
	for o: Dictionary in queue:
		if answers[o["id"]] == Resolution.ACCEPTED and Resolution.terms_of(hiring.value["people"][o["personId"]], o["role"])["groupId"] == group:
			taken += 1
	return Result.success({"personId": id, "role": role, "askingMonthlyCents": terms["askingCents"],
			"freeVacancies": free, "startsAt": starts, "immediateCents": cost.value["immediateCents"],
			"untilSeasonEndCents": cost.value["untilSeasonEndCents"], "payrollMonthlyCents": payroll.value["monthlyCents"],
			"payrollMonthlyAfterCents": after.value, "insideCap": slice["insideCap"][person["kind"]],
			"freeCashCents": money.value["freeCashCents"], "freeMarginCents": money.value["freeMarginCents"],
			"blockedBy": _reason(alone), "monthlyCents": monthly, "durationSeasons": seasons, "endSeason": starts["season"] + seasons - 1,
			"topMonthlyCents": _top_cents(terms["askingCents"], slice["scoring"]["ratioLimitBp"]),
			"minSeasons": slice["minSeasons"], "maxSeasons": slice["maxSeasons"], "pendingOffers": view["section"]["offers"].size(),
			"freeVacanciesWithPending": maxi(free - taken, 0), "blockedWithPending": _reason(answers[""])})


static func _is_quote(params: Dictionary) -> bool:
	var known := {"personId": TYPE_STRING, "role": TYPE_STRING, "monthlyCents": TYPE_INT, "durationSeasons": TYPE_INT}
	return params.has("personId") and (not params.has("role") or Roster.is_role(params["role"])) \
			and params.keys().all(func(k: Variant) -> bool: return known.has(k) and typeof(params[k]) == known[k])


static func _reason(answer: String) -> Variant:
	return null if answer == Resolution.ACCEPTED else answer


## O menor salário que chega ao limite da razão sobre o pedido do papel. É o teto da
## proposta na tela. No reserva é escolha de projeto (DEV-028B, D-03): o escore compara
## toda oferta com o pedido de titular.
static func _top_cents(asking: int, limit_bp: int) -> int:
	return (asking * limit_bp + Scoring.BP - 1) / Scoring.BP


static func _refuse(code: String, reason: String, field: String) -> Result:
	return Result.failure(code, {"reason": reason, "field": field})


static func not_created() -> Result:
	return _refuse(Result.INVALID_STATE, "career_not_created", "state.phase")


static func _unexpected() -> Result:
	return _refuse(Result.INVALID_ARGUMENT, "unexpected_params", "params")
