extends RefCounted
## Regras econômicas de UMA equipe, do jogador ou da IA (DEV-014 §4.3 a §4.7).
## Puro: recebe os dados da equipe e devolve o efeito, sem aplicar nada.
##
##   team = {cashCents, ledger, categoryId, nextEntityId, section}
##   now  = posição {instant, phase} (SimInstant)
##
## Sucesso: efeito {section, postings: [{kind, amountCents, referenceId}],
## newIds: quantos IDs `obligation` foram usados a partir de nextEntityId,
## events: [{name, payload}]}. Quem chama lança `postings` na ordem.
##
## Invariante recebida (Obligations.check_section e caixa não negativo): a soma
## das obrigações cabe em int64, então caixa − obrigações nunca estoura.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const CostCap := preload("res://core/domain/economy/cost_cap.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const Requests := preload("res://core/domain/economy/economy_requests.gd")

const CHARGED := "charged"
const RECEIVED := "received"
const DECLINED := "charge_declined"
const REGISTERED := "obligation_registered"
const DUE_PROCESSED := "due_processed"
const OVERDUE_SETTLED := "overdue_settled"
const RECOVERED := "recovered"
const EVENTS: Array[String] = [CHARGED, RECEIVED, DECLINED, REGISTERED, DUE_PROCESSED, OVERDUE_SETTLED, RECOVERED]

const NO_CASH := "insufficient_free_cash"
const NO_MARGIN := "cap_margin_exceeded"
const _NONE := ""


# --- Cobrança e recebimento (§4.4) ------------------------------------------

static func charge(team: Dictionary, slice: Dictionary, now: Dictionary, request: Dictionary) -> Result:
	var checked := Requests.check_charge(request)
	if checked.is_ok:
		checked = LedgerKinds.resolve(request["kind"], LedgerKinds.EXPENSE)
	if not checked.is_ok:
		return checked
	var season: int = now["instant"]["season"]
	var barrier := _barrier(team, slice, season, request["amountCents"], _by_season(request["kind"], slice, season, request["amountCents"]))
	if not barrier.is_ok:
		return barrier
	if barrier.value != _NONE:
		return _turn_down(team, request, barrier.value)
	var effect := _effect(team["section"])
	_post(effect, request["kind"], -request["amountCents"], request["referenceId"])
	_emit(effect, CHARGED, {"key": request["key"], "entry": team["ledger"].size() + 1, "amountCents": request["amountCents"]})
	return Result.success(effect)


static func receive(team: Dictionary, now: Dictionary, request: Dictionary) -> Result:
	var checked := Requests.check_income(request)
	if checked.is_ok:
		checked = LedgerKinds.resolve(request["kind"], LedgerKinds.INCOME)
	if not checked.is_ok:
		return checked
	var cash := Int64.add(team["cashCents"], request["amountCents"])
	if not cash.is_ok:
		return cash
	var effect := _effect(team["section"])
	_post(effect, request["kind"], request["amountCents"], request["referenceId"])
	_emit(effect, RECEIVED, {"key": request["key"], "entry": team["ledger"].size() + 1, "amountCents": request["amountCents"]})
	_settle_overdue(effect, cash.value, now["instant"])
	return Result.success(effect)


## {allowed, reason, freeCashCents, freeMarginCents}. Compromisso responde pelo
## total até 31/12, cobrança imediata pelo valor (T2). Só a data importa.
static func preview(team: Dictionary, slice: Dictionary, season: int, request: Dictionary) -> Result:
	var checked := Requests.check_preview(request)
	if checked.is_ok:
		checked = LedgerKinds.resolve(request["kind"], LedgerKinds.EXPENSE)
	if not checked.is_ok:
		return checked
	var amount: int = request.get("totalUntilSeasonEndCents", request["amountCents"])
	var free := Obligations.free_cash(team["cashCents"], team["section"]["obligations"], season)
	var cap := cap_summary(team, slice, season, season)
	var barrier := _barrier(team, slice, season, amount, _by_season(request["kind"], slice, season, amount))
	for r: Result in [free, cap, barrier]:
		if not r.is_ok:
			return r
	return Result.success({"allowed": barrier.value == _NONE, "reason": null if barrier.value == _NONE else barrier.value,
			"freeCashCents": free.value, "freeMarginCents": cap.value["marginCents"]})


static func cap_summary(team: Dictionary, slice: Dictionary, season: int, current: int) -> Result:
	return CostCap.summary(slice, team["categoryId"], team["ledger"], team["section"]["obligations"], season, current)


# --- Compromissos (§4.5) ----------------------------------------------------

## Registra o compromisso; com `replacing`, troca as parcelas pendentes dele
## pelas novas, e as travas conferem só o acréscimo (R6, V3).
static func commit(team: Dictionary, slice: Dictionary, now: Dictionary, requester: String, request: Dictionary,
		replacing: bool = false) -> Result:
	var checked := _check_commitment(now, request)
	if not checked.is_ok:
		return checked
	var mine := _of_commitment(team["section"]["obligations"], requester, request["key"])
	if not replacing and not mine.is_empty():
		return Result.failure(Result.INVALID_STATE, {"reason": "duplicate_commitment", "field": "key"})
	var cancelled := Obligations.with_status(mine, Obligations.PENDING)
	var ids := Allocator.allocate_many(team["nextEntityId"], _namespaces(request["installments"].size()))
	if not ids.is_ok:
		return ids
	var added := _installments(request, requester, ids.value["ids"], 1 + _last_installment(mine))
	var open := _without(team["section"]["obligations"], cancelled) + added
	var fits := Obligations.total(open)
	if not fits.is_ok:
		return fits
	if request["voluntary"]:
		var barrier := _barrier_for_change(team, slice, now["instant"]["season"], cancelled, added, replacing)
		if not barrier.is_ok:
			return barrier
		if barrier.value != _NONE:
			return _turn_down(team, request, barrier.value)
	var effect := _effect(team["section"], open)
	effect["newIds"] = added.size()
	_emit(effect, REGISTERED, {"key": request["key"], "ids": ids.value["ids"]})
	return Result.success(effect)


## Só o próprio requisitante alcança o compromisso. Sem parcela pendente, nada
## muda: recusar aqui travaria quem cancela dentro de `calendar.due`.
static func cancel(team: Dictionary, requester: String, request: Dictionary) -> Result:
	var checked := Requests.check_cancellation(request)
	if not checked.is_ok:
		return checked
	var mine := _of_commitment(team["section"]["obligations"], requester, request["key"])
	return Result.success(_effect(team["section"],
			_without(team["section"]["obligations"], Obligations.with_status(mine, Obligations.PENDING))))


static func _check_commitment(now: Dictionary, request: Dictionary) -> Result:
	var checked := Requests.check_commitment(request)
	if checked.is_ok:
		checked = LedgerKinds.resolve(request["kind"], LedgerKinds.EXPENSE)
	if not checked.is_ok:
		return checked
	var kind: Dictionary = checked.value
	if not request["voluntary"] and not kind["canBeMandatory"]:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "kind_cannot_be_mandatory", "field": "voluntary"})
	for installment: Dictionary in request["installments"]:
		if installment["phase"] != kind["phase"]:
			return Result.failure(Result.INVALID_ARGUMENT, {"reason": "phase_does_not_match_kind", "field": "phase"})
		var allowed := SimInstant.check_schedule(now, SimInstant.position(installment["dueAt"], installment["phase"]))
		if not allowed.is_ok:
			return allowed
	return Result.success(null)


static func _namespaces(count: int) -> Array:
	var out := []
	out.resize(count)
	out.fill(Obligations.NAMESPACE)
	return out


static func _installments(request: Dictionary, requester: String, ids: Array, first: int) -> Array:
	var out: Array = []
	for i in ids.size():
		var installment: Dictionary = request["installments"][i]
		out.append({"id": ids[i], "key": request["key"], "installment": first + i, "requester": requester,
				"kind": request["kind"], "voluntary": request["voluntary"], "amountCents": installment["amountCents"],
				"dueAt": installment["dueAt"].duplicate(), "phase": installment["phase"],
				"stopsTurn": installment["stopsTurn"], "status": Obligations.PENDING})
	return out


static func _of_commitment(obligations: Array, requester: String, key: String) -> Array:
	return obligations.filter(func(o: Dictionary) -> bool: return o["requester"] == requester and o["key"] == key)


## Maior parcela ainda na seção, vencidas inclusive: a troca nunca reusa número (V2).
static func _last_installment(mine: Array) -> int:
	return mine.reduce(func(last: int, o: Dictionary) -> int: return maxi(last, o["installment"]), -1)


static func _without(obligations: Array, removed: Array) -> Array:
	var gone := {}
	for o: Dictionary in removed:
		gone[o["id"]] = true
	return obligations.filter(func(o: Dictionary) -> bool: return not gone.has(o["id"]))


# --- Travas -----------------------------------------------------------------

## Motivo da trava, ou "" se cabe. `cap_by_season`: {temporada: quanto o pedido
## acrescenta dentro do teto}.
static func _barrier(team: Dictionary, slice: Dictionary, season: int, cash_needed: int, cap_by_season: Dictionary) -> Result:
	var free := Obligations.free_cash(team["cashCents"], team["section"]["obligations"], season)
	if not free.is_ok:
		return free
	if cash_needed > free.value:
		return Result.success(NO_CASH)
	for other: int in cap_by_season:
		var cap := cap_summary(team, slice, other, season)
		if not cap.is_ok:
			return cap
		if cap_by_season[other] > cap.value["marginCents"]:
			return Result.success(NO_MARGIN)
	return Result.success(_NONE)


static func _by_season(kind: String, slice: Dictionary, season: int, amount: int) -> Dictionary:
	return {season: amount} if CostCap.is_inside(slice, kind) else {}


## Trava do compromisso voluntário. Na substituição, só acréscimo positivo é
## conferido: reduzir é sempre permitido, mesmo com caixa livre ou margem negativos.
static func _barrier_for_change(team: Dictionary, slice: Dictionary, season: int, cancelled: Array, added: Array,
		replacing: bool) -> Result:
	var cash: int = Obligations.total(Obligations.due_until_season_end(added, season)).value \
			- Obligations.total(Obligations.due_until_season_end(cancelled, season)).value
	var cap := {}
	for o: Dictionary in added:
		if CostCap.is_inside(slice, o["kind"]):
			cap[o["dueAt"]["season"]] = cap.get(o["dueAt"]["season"], 0) + o["amountCents"]
	for o: Dictionary in cancelled:
		if CostCap.is_inside(slice, o["kind"]) and cap.has(o["dueAt"]["season"]):
			cap[o["dueAt"]["season"]] -= o["amountCents"]
	if replacing:
		for other: int in cap.keys():
			if cap[other] <= 0:
				cap.erase(other)
		if cash <= 0:
			cash = Int64.MIN
	return _barrier(team, slice, season, cash, cap)


## Com `ifAffordable` o pedido é declinado por evento; sem ele, a recusa desfaz
## a transação inteira (B5, R2).
static func _turn_down(team: Dictionary, request: Dictionary, reason: String) -> Result:
	if not request.get("ifAffordable", false):
		return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": "amountCents"})
	var effect := _effect(team["section"])
	_emit(effect, DECLINED, {"key": request["key"], "reason": reason})
	return Result.success(effect)


# --- Vencimento e quitação (§4.5) -----------------------------------------------

## Processa o que vence em `now` (instante e fase). Nunca recusa: o que o caixa
## não cobre vira vencido e agenda o aviso que para o turno.
static func process_due(team: Dictionary, now: Dictionary) -> Result:
	var effect := _effect(team["section"])
	var section: Dictionary = effect["section"]
	var instant: Dictionary = now["instant"]
	if now["phase"] == Obligations.NOTICE_PHASE:
		section["noticeAt"] = null
	var cash: int = team["cashCents"]
	var paid: Array = []
	var late := {}
	for o: Dictionary in Obligations.due_at(section["obligations"], instant, now["phase"]):
		if cash >= o["amountCents"]:
			cash -= o["amountCents"]
			paid.append(o)
			_post(effect, o["kind"], -o["amountCents"], o["id"])
		else:
			late[o["id"]] = true
	section["obligations"] = _without(section["obligations"], paid).map(func(o: Dictionary) -> Dictionary:
		return o.merged({"status": Obligations.OVERDUE}, true) if late.has(o["id"]) else o)
	if not late.is_empty():
		section["noticeAt"] = instant.duplicate()
		if section["overdueSince"] == null:
			section["overdueSince"] = instant.duplicate()
	_emit(effect, DUE_PROCESSED, {"at": instant.duplicate(), "phase": now["phase"], "paid": _ids(paid), "overdue": late.keys()})
	_settle_overdue(effect, cash, instant)
	return Result.success(effect)


## Quita as vencidas da mais antiga, cada uma integral, pulando a que não cabe.
## O que ainda vence neste instante fica garantido antes (R1, Rodada 88).
static func _settle_overdue(effect: Dictionary, cash: int, instant: Dictionary) -> void:
	var section: Dictionary = effect["section"]
	var overdue := Obligations.sorted(Obligations.with_status(section["obligations"], Obligations.OVERDUE))
	if overdue.is_empty():
		return
	var available := cash
	for o: Dictionary in Obligations.pending_at(section["obligations"], instant):
		available -= o["amountCents"]
	var paid: Array = []
	for o: Dictionary in overdue:
		if available >= o["amountCents"]:
			available -= o["amountCents"]
			paid.append(o)
			_post(effect, o["kind"], -o["amountCents"], o["id"])
	if paid.is_empty():
		return
	section["obligations"] = _without(section["obligations"], paid)
	_emit(effect, OVERDUE_SETTLED, {"paid": _ids(paid)})
	if paid.size() == overdue.size():
		section["overdueSince"] = null
		_emit(effect, RECOVERED, {"at": instant.duplicate()})


static func _ids(obligations: Array) -> Array:
	return obligations.map(func(o: Dictionary) -> String: return o["id"])


# --- Projeção (§4.6) ----------------------------------------------------------

## [{date, balanceCents}] de hoje até `until`, um por dia, só com o que já foi
## registrado. As vencidas saem hoje; o saldo pode ficar negativo na projeção.
static func projection(team: Dictionary, today: Dictionary, until: Dictionary) -> Array:
	var balance: int = team["cashCents"]
	var by_day := {}
	var first := SimDate.days_from_origin(today)
	for o: Dictionary in team["section"]["obligations"]:
		var day := maxi(first, SimDate.days_from_origin(o["dueAt"]))
		by_day[day] = by_day.get(day, 0) + o["amountCents"]
	var out: Array = []
	for day in range(first, SimDate.days_from_origin(until) + 1):
		balance -= by_day.get(day, 0)
		var date := SimDate.from_day_of_season(1 + day / SimDate.DAYS_PER_SEASON, day % SimDate.DAYS_PER_SEASON)
		out.append({"date": date, "balanceCents": balance})
	return out


# --- Efeito -------------------------------------------------------------------

static func _effect(section: Dictionary, obligations: Variant = null) -> Dictionary:
	var next := section.duplicate()
	if obligations != null:
		next["obligations"] = obligations
	return {"section": next, "postings": [], "newIds": 0, "events": []}


static func _post(effect: Dictionary, kind: String, amount: int, reference: String) -> void:
	(effect["postings"] as Array).append({"kind": kind, "amountCents": amount, "referenceId": reference})


static func _emit(effect: Dictionary, name: String, payload: Dictionary) -> void:
	(effect["events"] as Array).append({"name": name, "payload": payload})
