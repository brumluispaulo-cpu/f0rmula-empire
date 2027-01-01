extends RefCounted
## Consultas do módulo `market` (DEV-020 §4.7).

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const MonthStart := preload("res://core/domain/time/month_start.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const PayrollSchedule := preload("res://core/domain/people/payroll_schedule.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const Section := preload("res://core/domain/market/market_section.gd")
const TeamMarket := preload("res://core/domain/market/team_market.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")
const Scoring := preload("res://core/domain/market/offer_scoring.gd")

const QRY_FREE := "people:free"
const QRY_BIDDING := "people:bidding"
const QRY_CONTRACTED := "people:contracted"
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
	return Result.success(_with_pending(found.value, view))


## {teamId: uma rival} -> as pessoas contratadas por ela, com os campos de `list`, menos
## o potencial (DEV-025B §4.7, A2). Só saem a faixa e o que a pessoa pede: salário,
## contrato e papel do piloto no elenco são os de `rivals:team`.
static func targets(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	if params.keys() != ["teamId"]:
		return _unexpected()
	if not slice["teamOrder"].has(params["teamId"]):
		return _refuse(Result.INVALID_ARGUMENT, "unknown_rival_team", "params.teamId")
	if view["career"]["team"] == null:
		return not_created()
	var found: Result = view["ask"].call(QRY_CONTRACTED, {"at": _tomorrow(view["career"]), "teamIds": [params["teamId"]]})
	if not found.is_ok:
		return found
	var rows := _with_pending(found.value, view)
	for row: Dictionary in rows:
		row.erase("feeCents")
		row.erase("teamId")
	return Result.success(rows)


## As linhas de `people` com o pedido (H3) e se o jogador já tem proposta pendente.
static func _with_pending(rows: Array, view: Dictionary) -> Array:
	var pending := {}
	for o: Dictionary in _own_offers(view):
		pending[o["personId"]] = true
	return rows.map(func(p: Dictionary) -> Dictionary:
		var row := p.duplicate()
		if row.has("referenceMonthlyCents"):
			row["askingMonthlyCents"] = row["referenceMonthlyCents"]
			row.erase("referenceMonthlyCents")
		row["offerPending"] = pending.has(p["personId"])
		return row)


## Só as do jogador: ele não vê quem mais disputa a pessoa (DEV-025B §4.6).
static func _own_offers(view: Dictionary) -> Array:
	return view["section"]["offers"].filter(func(o: Dictionary) -> bool: return view["career"]["team"] != null and o["teamId"] == view["career"]["team"]["id"])


## {} -> quem o jogador perdeu neste mês, depois de o aviso vencer: {kind, personId,
## teamId: a equipe nova, amountCents: a multa recebida, dueAt}.
static func notices(view: Dictionary, query: RefCounted) -> Result:
	if not query.params().is_empty():
		return _unexpected()
	return Result.success(view["section"]["notices"].filter(func(n: Dictionary) -> bool:
		return n["done"] and MonthStart.same_month(n["dueAt"], view["career"])).map(func(n: Dictionary) -> Dictionary:
			var row := n.duplicate(true)
			row.erase("done")
			return row))


static func player_team(career: Dictionary, money: Dictionary, vacancies: Dictionary) -> Dictionary:
	return {"freeCashCents": money["freeCashCents"], "freeMarginCents": money["freeMarginCents"], "reputationTenths": career["reputation"],
			"vacancies": vacancies}


static func _tomorrow(career: Dictionary) -> Dictionary:
	return Section.next_day(SimInstant.at_hour(career, 0))


## As pendentes e a última resposta por pessoa: `accepted` e o motivo da recusa,
## null se aceita (C8, R2).
static func offers(view: Dictionary, query: RefCounted) -> Result:
	if not query.params().is_empty():
		return _unexpected()
	if view["career"]["team"] == null:
		return not_created()
	var pending := _own_offers(view).duplicate(true)
	for o: Dictionary in pending:
		o.erase(Section.FROM)
		o.erase(Section.PRIORITY)
	return Result.success({"pending": pending, "answers": view["section"]["answers"].map(
			func(a: Dictionary) -> Dictionary: return a.merged({"accepted": a["reason"] == Resolution.ACCEPTED,
					"reason": null if a["reason"] == Resolution.ACCEPTED else a["reason"]}, true))})


## {personId, role: só de piloto, monthlyCents?, durationSeasons?} -> o que custa
## contratar com uma proposta enviada agora: quem aceita começa no dia seguinte. Sem
## salário ou duração valem o pedido e a menor duração (DEV-028A §4.8).
##
## Duas conferências com o estado de hoje e a mesma regra da resposta: `blockedBy` olha
## só esta proposta; `blockedWithPending`, a fila de amanhã, com as pendentes antes dela.
## Null = caberia. Proposta pendente à mesma pessoa fica fora da fila. `feeCents` é a
## multa que se pagaria à equipe atual da pessoa, 0 se está livre, calculada no dia da
## resposta (DEV-025B §4.7); a disputa com o contrato atual não é prevista.
static func quote(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	if not _is_quote(params):
		return _unexpected()
	var id: String = params["personId"]
	var own := _own_offers(view)
	var queue: Array = own.filter(func(o: Dictionary) -> bool: return o["personId"] != id)
	var ask: Callable = view["ask"]
	if view["career"]["team"] == null:
		return not_created()
	var now: Dictionary = view["career"]
	var starts := _tomorrow(now)
	var hiring: Result = ask.call(QRY_BIDDING, {"personIds": [id] + queue.map(func(o: Dictionary) -> String: return o["personId"]), "at": starts})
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
	var money: Result = ask.call(QRY_CAN_CHARGE, PROBE)
	var payroll: Result = ask.call(QRY_PAYROLL, {})
	var cost := PayrollSchedule.of(person["kind"], monthly, starts)
	for r: Result in [money, payroll, cost]:
		if not r.is_ok:
			return r
	var after := Int64.add(payroll.value["monthlyCents"], monthly)
	if not after.is_ok:
		return _refuse(Result.INVALID_ARGUMENT, PayrollSchedule.OUT_OF_RANGE, "params.monthlyCents")
	var current: Variant = person["contract"]
	var trial := {"id": "", "teamId": now["team"]["id"], "personId": id, Section.FROM: null if current == null else current["teamId"], "role": role, "monthlyCents": monthly, "durationSeasons": seasons}
	var context := {"at": starts, "people": hiring.value["people"], "lost": TeamMarket.lost_in(view["section"], starts),
			"teams": {now["team"]["id"]: player_team(now, money.value, hiring.value["vacancies"])}}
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
			"untilSeasonEndCents": cost.value["untilSeasonEndCents"],
			"feeCents": 0 if current == null or current["teamId"] == now["team"]["id"] else current["feeCents"], "payrollMonthlyCents": payroll.value["monthlyCents"],
			"payrollMonthlyAfterCents": after.value, "insideCap": slice["insideCap"][person["kind"]],
			"freeCashCents": money.value["freeCashCents"], "freeMarginCents": money.value["freeMarginCents"],
			"blockedBy": _reason(alone), "monthlyCents": monthly, "durationSeasons": seasons, "endSeason": starts["season"] + seasons - 1,
			"topMonthlyCents": _top_cents(terms["askingCents"], slice["scoring"]["ratioLimitBp"]),
			"minSeasons": slice["minSeasons"], "maxSeasons": slice["maxSeasons"], "pendingOffers": own.size(),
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
