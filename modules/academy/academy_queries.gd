extends RefCounted
## Consultas do módulo `academy` (DEV-023+024 §4.8). Os atributos só aparecem como
## as estimativas de `people:youths`: nem valor interno, nem média, nem progresso.

const Result := preload("res://core/contracts/result.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Capacity := preload("res://core/domain/facilities/facility_capacity.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Section := preload("res://core/domain/academy/academy_section.gd")
const Fees := preload("res://core/domain/academy/academy_fees.gd")
const TeamAcademy := preload("res://core/domain/academy/team_academy.gd")

const QRY_YOUTHS := "people:youths"
const QRY_OBLIGATIONS := "economy:obligations"
const QRY_CAN_CHARGE := "economy:can_charge"


## {onlyFilter?, onlyWatched?} -> os jovens em ordem de ID: a linha de
## `people:youths`, `watched` e `funding` = {since, priorities, paidFeesCents,
## monthPaid, overdueCents, pendingCents} | null.
static func list(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	if not params.keys().all(func(k: String) -> bool: return k in ["onlyFilter", "onlyWatched"] and typeof(params[k]) == TYPE_BOOL):
		return _unexpected()
	if view["career"]["team"] == null:
		return not_created()
	var youths: Result = view["ask"].call(QRY_YOUTHS, {})
	var obligations: Result = view["ask"].call(QRY_OBLIGATIONS, {})
	for r: Result in [youths, obligations]:
		if not r.is_ok:
			return r
	var section: Dictionary = view["section"]
	var open := Fees.open_months(obligations.value)
	var out: Array = []
	for youth: Dictionary in youths.value:
		var watched: bool = section["watchlist"].has(youth["personId"])
		if (params.get("onlyWatched", false) and not watched) \
				or (params.get("onlyFilter", false) and not TeamAcademy.matches(youth, section["filter"]["minimums"])):
			continue
		var funding := Section.funding_of(section, youth["personId"])
		var row: Variant = null
		if not funding.is_empty():
			var paid := Fees.paid_cents(funding, view["career"], open, slice)
			var due := Fees.open_cents(funding["id"], obligations.value)
			for r: Result in [paid, due]:
				if not r.is_ok:
					return r
			row = {"since": funding["since"].duplicate(), "priorities": funding["priorities"].duplicate(), "paidFeesCents": paid.value,
					"monthPaid": Fees.is_month_paid(funding, view["career"], open)}.merged(due.value)
		out.append(youth.merged({"watched": watched, "funding": row}))
	return Result.success(out)


## O filtro gravado, na ordem em que foi salvo, e os limites das três escolhas da
## academia, para a tela não escrever nenhum (DEV-028C §4.8; PEND-023-03). `watched` é
## quantos estão na lista de observação; `attributeIds`, os 16 em ordem de catálogo.
## Devolve cópia.
static func filter(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	if not query.params().is_empty():
		return _unexpected()
	if view["career"]["team"] == null:
		return not_created()
	var section: Dictionary = view["section"]
	return Result.success({"minimums": section["filter"]["minimums"].duplicate(true), "maxMinimums": slice["filterMax"],
			"lowestEstimate": slice["minEstimate"], "highestEstimate": slice["maxEstimate"], "maxPriorities": slice["maxPriorities"],
			"watched": section["watchlist"].size(), "maxWatched": slice["watchlistMax"], "attributeIds": slice["attributeIds"].duplicate()})


## {level: do centro de treinamento, 0 se não há, capacity, occupied, free, maxCapacity,
## isMaximum}: acima do nível 4 as vagas não crescem mais (LAC-18).
static func capacity(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	if not query.params().is_empty():
		return _unexpected()
	if view["career"]["team"] == null:
		return not_created()
	var level := 0
	for f: Dictionary in view["career"]["facilities"]:
		if f["facilityId"] == Capacity.TRAINING_CENTER:
			level = f["level"]
	var total := Section.vacancies(view["career"]["facilities"], slice)
	var occupied: int = view["section"]["fundings"].size()
	return Result.success({"level": level, "capacity": total, "occupied": occupied, "free": maxi(total - occupied, 0),
			"maxCapacity": slice["maxFunded"], "isMaximum": total >= slice["maxFunded"]})


## {personId} -> quanto custa financiar agora. `blockedBy` é o motivo que
## recusaria o comando, null = caberia; `evolvesThisSeason` falso = o jovem não
## treina mais nesta temporada, e o que se paga espera a virada (B2).
static func quote(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	if query.params().keys() != ["personId"] or typeof(query.params()["personId"]) != TYPE_STRING:
		return _unexpected()
	if view["career"]["team"] == null:
		return not_created()
	var found := youth(view["ask"], query.params()["personId"])
	if not found.is_ok:
		return found
	var money := cost(view["ask"], slice, SimInstant.at_hour(view["career"], 0))
	if not money.is_ok:
		return money
	var reason := TeamAcademy.funding_problem({"facilities": view["career"]["facilities"], "section": view["section"]}, slice, found.value)
	if reason.is_empty() and not money.value["problem"].is_empty():
		reason = TeamAcademy.NO_CASH
	var terms: Dictionary = money.value["terms"]
	return Result.success({"personId": query.params()["personId"], "monthlyCents": slice["feeCents"], "entryCents": terms["immediateCents"],
			"untilSeasonEndCents": terms["untilSeasonEndCents"], "freeCashCents": money.value["freeCashCents"],
			"evolvesThisSeason": view["section"][Section.NEXT] != null, "blockedBy": null if reason.is_empty() else reason})


## {terms, problem, freeCashCents}: o que custa começar em `at` e o motivo do
## `economy` se o caixa livre não cobre a entrada e as mensalidades até 31/12, ""
## se cobre (B4). O comando e a cotação fazem a mesma pergunta.
static func cost(ask: Callable, slice: Dictionary, at: Dictionary) -> Result:
	var terms := Fees.schedule(slice, at)
	if not terms.is_ok:
		return terms
	var answer: Result = ask.call(QRY_CAN_CHARGE, {"kind": LedgerKinds.ACADEMY_FEE, "amountCents": terms.value["immediateCents"],
			"totalUntilSeasonEndCents": terms.value["untilSeasonEndCents"]})
	return answer if not answer.is_ok else Result.success({"terms": terms.value, "problem": "" if answer.value["allowed"] else str(answer.value["reason"]),
			"freeCashCents": answer.value["freeCashCents"]})


## A linha do jovem em `people:youths`, {} se a pessoa não é um.
static func youth(ask: Callable, person_id: String) -> Result:
	var found: Result = ask.call(QRY_YOUTHS, {})
	if not found.is_ok:
		return found
	return Result.success(found.value.reduce(func(hit: Dictionary, y: Dictionary) -> Dictionary:
		return y if y["personId"] == person_id else hit, {}))


static func not_created() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "career_not_created", "field": "state.phase"})


static func _unexpected() -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unexpected_params", "field": "params"})
