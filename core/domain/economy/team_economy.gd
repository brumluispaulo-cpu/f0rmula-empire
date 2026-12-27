extends RefCounted
## Regras econômicas de UMA equipe, do jogador ou da IA (DEV-014 §4.3 a §4.7 e
## DEV-017 §4.6). Puro: recebe os dados da equipe e devolve o efeito, sem aplicar nada.
##
##   team = {cashCents, ledger, categoryId, nextEntityId, section}
##   now  = posição {instant, phase} (SimInstant)
##   slice = recorte do catálogo: o de cost_cap.gd mais `credit` (credit_rules.gd)
##
## Sucesso: efeito {section, postings: [{kind, amountCents, referenceId}],
## newIds: [namespace, ...] usados a partir de nextEntityId, events: [{name,
## payload}], endsCareer: a carreira termina agora} (economy_effect.gd). Quem
## chama lança `postings` na ordem.
##
## Invariante recebida (Obligations.check_section e caixa não negativo): a soma
## das obrigações cabe em int64, então caixa − obrigações nunca estoura.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const CostCap := preload("res://core/domain/economy/cost_cap.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const Delinquency := preload("res://core/domain/economy/delinquency.gd")
const Effect := preload("res://core/domain/economy/economy_effect.gd")
const TeamCredit := preload("res://core/domain/economy/team_credit.gd")
const Requests := preload("res://core/domain/economy/economy_requests.gd")

const CHARGED := "charged"
const RECEIVED := "received"
const DECLINED := "charge_declined"
const REGISTERED := "obligation_registered"
const DUE_PROCESSED := "due_processed"
const INSOLVENCY_DECLARED := "insolvency_declared"
const EVENTS: Array[String] = [CHARGED, RECEIVED, DECLINED, REGISTERED, DUE_PROCESSED, Effect.OVERDUE_SETTLED, Effect.RECOVERED,
		INSOLVENCY_DECLARED, TeamCredit.LOAN_TAKEN]

const NO_CASH := "insufficient_free_cash"
const NO_MARGIN := "cap_margin_exceeded"
const _NONE := ""


# --- Cobrança e recebimento (§4.4) ------------------------------------------

## À vista, com a trava de caixa livre. Com conta vencida, a multa de rescisão vira
## obrigação do próximo dia 1, sem trava e sem lançamento agora (DEV-021C).
static func charge(team: Dictionary, slice: Dictionary, now: Dictionary, requester: String, request: Dictionary) -> Result:
	var checked := Requests.check_charge(request)
	if checked.is_ok:
		checked = LedgerKinds.resolve_request(request["kind"], LedgerKinds.EXPENSE)
	if not checked.is_ok:
		return checked
	var due: Variant = Obligations.deferred_until(request["kind"], team["section"]["obligations"], now["instant"])
	if due != null:
		return _defer(team, requester, request, due)
	var barrier := _barrier_for_spending(team, slice, now["instant"], request["kind"], request["amountCents"])
	if not barrier.is_ok:
		return barrier
	if barrier.value != _NONE:
		return _turn_down(team, request, barrier.value)
	var effect := Effect.start(team)
	Effect.post(effect, request["kind"], -request["amountCents"], request["referenceId"])
	Effect.emit(effect, CHARGED, {"key": request["key"], "entry": team["ledger"].size() + 1, "amountCents": request["amountCents"]})
	return Result.success(effect)


## Uma obrigação a mais no mesmo contrato, ao lado do salário vencido dele: por isso
## não passa por `commit`, que recusaria a chave repetida (DEV-021C §4.3).
static func _defer(team: Dictionary, requester: String, request: Dictionary, due: Dictionary) -> Result:
	var ids := Allocator.allocate_many(team["nextEntityId"], Obligations.namespaces(1))
	if not ids.is_ok:
		return ids
	var open: Array = team["section"]["obligations"]
	var installment := {"amountCents": request["amountCents"], "dueAt": due, "phase": LedgerKinds.KINDS[request["kind"]]["deferredPhase"],
			"stopsTurn": false}
	var added := Obligations.from_request({"kind": request["kind"], "key": request["key"], "voluntary": false, "installments": [installment]},
			requester, ids.value["ids"], 1 + _last_installment(Obligations.of_commitment(open, requester, request["key"])))
	var fits := Obligations.total(open + added)
	if not fits.is_ok:
		return fits
	var effect := Effect.start(team, open + added)
	effect["newIds"] = Obligations.namespaces(1)
	Effect.emit(effect, REGISTERED, {"key": request["key"], "ids": ids.value["ids"]})
	return Result.success(effect)


static func receive(team: Dictionary, slice: Dictionary, now: Dictionary, request: Dictionary) -> Result:
	var checked := Requests.check_income(request)
	if checked.is_ok:
		checked = LedgerKinds.resolve_request(request["kind"], LedgerKinds.INCOME)
	if not checked.is_ok:
		return checked
	var cash := Int64.add(team["cashCents"], request["amountCents"])
	if not cash.is_ok:
		return cash
	var effect := Effect.start(team)
	Effect.post(effect, request["kind"], request["amountCents"], request["referenceId"])
	Effect.emit(effect, RECEIVED, {"key": request["key"], "entry": team["ledger"].size() + 1, "amountCents": request["amountCents"]})
	Effect.settle_overdue(effect, cash.value, now, slice["credit"])
	return Result.success(effect)


## {allowed, reason, freeCashCents, freeMarginCents, deferredUntil}. Compromisso
## responde pelo total até 31/12, cobrança imediata pelo valor (T2). Só a data
## importa. `deferredUntil`: vencimento da despesa que seria adiada; null = à vista.
static func preview(team: Dictionary, slice: Dictionary, today: Dictionary, request: Dictionary) -> Result:
	var checked := Requests.check_preview(request)
	if checked.is_ok:
		checked = LedgerKinds.resolve_request(request["kind"], LedgerKinds.EXPENSE)
	if not checked.is_ok:
		return checked
	var season: int = today["season"]
	var amount: int = request.get("totalUntilSeasonEndCents", request["amountCents"])
	var free := Obligations.free_cash(team["cashCents"], team["section"]["obligations"], season)
	var cap := cap_summary(team, slice, season, season)
	var barrier := _barrier_for_spending(team, slice, today, request["kind"], amount)
	for r: Result in [free, cap, barrier]:
		if not r.is_ok:
			return r
	var due: Variant = Obligations.deferred_until(request["kind"], team["section"]["obligations"], today)
	var allowed: bool = due != null or barrier.value == _NONE
	return Result.success({"allowed": allowed, "reason": null if allowed else barrier.value, "freeCashCents": free.value,
			"freeMarginCents": cap.value["marginCents"], "deferredUntil": due})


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
	var mine := Obligations.of_commitment(team["section"]["obligations"], requester, request["key"])
	if not replacing and not mine.is_empty():
		return Result.failure(Result.INVALID_STATE, {"reason": "duplicate_commitment", "field": "key"})
	var cancelled := Obligations.with_status(mine, Obligations.PENDING)
	var ids := Allocator.allocate_many(team["nextEntityId"], Obligations.namespaces(request["installments"].size()))
	if not ids.is_ok:
		return ids
	var added := Obligations.from_request(request, requester, ids.value["ids"], 1 + _last_installment(mine))
	var open := Obligations.without(team["section"]["obligations"], cancelled) + added
	var fits := Obligations.total(open)
	if not fits.is_ok:
		return fits
	if request["voluntary"]:
		var barrier := _barrier_for_change(team, slice, now["instant"], cancelled, added, replacing)
		if not barrier.is_ok:
			return barrier
		if barrier.value != _NONE:
			return _turn_down(team, request, barrier.value)
	var effect := Effect.start(team, open)
	effect["newIds"] = Obligations.namespaces(added.size())
	Effect.emit(effect, REGISTERED, {"key": request["key"], "ids": ids.value["ids"]})
	return Result.success(effect)


## Só o próprio requisitante alcança o compromisso. Sem parcela pendente, nada
## muda: recusar aqui travaria quem cancela dentro de `calendar.due`.
static func cancel(team: Dictionary, requester: String, request: Dictionary) -> Result:
	var checked := Requests.check_cancellation(request)
	if not checked.is_ok:
		return checked
	var mine := Obligations.of_commitment(team["section"]["obligations"], requester, request["key"])
	return Result.success(Effect.start(team,
			Obligations.without(team["section"]["obligations"], Obligations.with_status(mine, Obligations.PENDING))))


static func _check_commitment(now: Dictionary, request: Dictionary) -> Result:
	var checked := Requests.check_commitment(request)
	if checked.is_ok:
		checked = LedgerKinds.resolve_request(request["kind"], LedgerKinds.EXPENSE)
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


## Maior parcela ainda na seção, vencidas inclusive: a troca nunca reusa número (V2).
static func _last_installment(mine: Array) -> int:
	return mine.reduce(func(last: int, o: Dictionary) -> int: return maxi(last, o["installment"]), -1)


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


## Trava do gasto voluntário de `amount` hoje. A crise vem antes: vale mesmo com caixa.
static func _barrier_for_spending(team: Dictionary, slice: Dictionary, today: Dictionary, kind: String, amount: int) -> Result:
	if Delinquency.blocks(kind, team["section"]["obligations"], today, slice["credit"]):
		return Result.success(Delinquency.REASON)
	var season: int = today["season"]
	return _barrier(team, slice, season, amount, {season: amount} if CostCap.is_inside(slice, kind) else {})


## Trava do compromisso voluntário. Na substituição, só acréscimo positivo é
## conferido: reduzir é sempre permitido, mesmo com caixa livre ou margem negativos.
## Vale também na crise, que só recusa acréscimo (DEV-017 C1).
static func _barrier_for_change(team: Dictionary, slice: Dictionary, today: Dictionary, cancelled: Array, added: Array,
		replacing: bool) -> Result:
	var season: int = today["season"]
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
	var grows: bool = not replacing or cash > 0 or not cap.is_empty() \
			or Obligations.total(added).value > Obligations.total(cancelled).value
	if grows and Delinquency.blocks(added[0]["kind"], team["section"]["obligations"], today, slice["credit"]):
		return Result.success(Delinquency.REASON)
	return _barrier(team, slice, season, cash, cap)


## Com `ifAffordable` o pedido é declinado por evento; sem ele, a recusa desfaz
## a transação inteira (B5, R2).
static func _turn_down(team: Dictionary, request: Dictionary, reason: String) -> Result:
	if not request.get("ifAffordable", false):
		return Result.failure(Result.INVALID_STATE, {"reason": reason,
				"field": "kind" if reason == Delinquency.REASON else "amountCents"})
	var effect := Effect.start(team)
	Effect.emit(effect, DECLINED, {"key": request["key"], "reason": reason})
	return Result.success(effect)


# --- Vencimento e quitação (§4.5) -----------------------------------------------

## Processa o que vence em `now` (instante e fase). Nunca recusa: o que o caixa
## não cobre vira vencido e agenda o aviso que para o turno.
static func process_due(team: Dictionary, slice: Dictionary, now: Dictionary) -> Result:
	var effect := Effect.start(team)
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
			Effect.pay(effect, o)
		else:
			late[o["id"]] = true
	section["obligations"] = Obligations.without(section["obligations"], paid).map(func(o: Dictionary) -> Dictionary:
		return o.merged({"status": Obligations.OVERDUE}, true) if late.has(o["id"]) else o)
	if not late.is_empty():
		section["noticeAt"] = instant.duplicate()
		if section["overdueSince"] == null:
			section["overdueSince"] = instant.duplicate()
	Effect.emit(effect, DUE_PROCESSED, {"at": instant.duplicate(), "phase": now["phase"], "paid": Obligations.ids(paid), "overdue": late.keys()})
	Effect.settle_overdue(effect, cash, now, slice["credit"])
	Effect.reschedule(effect, now, slice["credit"])
	if now["phase"] == Obligations.NOTICE_PHASE:
		_declare_insolvency(effect, team["categoryId"], instant, slice["credit"])
	return Result.success(effect)


## Só depois da tentativa de pagamento do instante, na última fase dele: uma
## entrada no mesmo dia ainda evita o fim (DEV-017 §4.6).
static func _declare_insolvency(effect: Dictionary, category_id: String, instant: Dictionary, rules: Dictionary) -> void:
	var obligations: Array = effect["section"]["obligations"]
	if not Delinquency.ends_career(category_id, obligations, instant, rules):
		return
	effect["endsCareer"] = true
	Effect.emit(effect, INSOLVENCY_DECLARED, {"at": instant.duplicate(), "oldestDueAt": Delinquency.oldest_due(obligations).duplicate()})
