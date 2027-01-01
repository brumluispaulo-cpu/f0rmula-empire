extends RefCounted
## Módulo `economy` (DEV-014, DEV-016 e DEV-017): único dono do caixa, do razão e
## do fim da carreira. Aplica à equipe do jogador as regras puras de
## core/domain/economy/, as mesmas que servirão à IA. Crédito em credit/,
## relatório e projeção em cashflow/.
##
## Seção (só o que está em aberto): ver core/domain/economy/obligations.gd.
## Comandos: take_loan {amountCents, termMonths} e repay_loan {loanId}.
##
## Atende `calendar.due` e, de cada módulo de REQUESTS, os pedidos que ele emitir:
##   <módulo>.charge_requested       {kind, amountCents, referenceId, key, ifAffordable?}
##   <módulo>.income_requested       {kind, amountCents, referenceId, key}
##   <módulo>.obligation_requested   {kind, key, voluntary, ifAffordable?,
##                                    installments: [{amountCents, dueAt, phase, stopsTurn}]}
##   <módulo>.obligation_replaced    idem
##   <módulo>.obligation_cancelled   {key}
## Publica economy.<nome> de TeamEconomy.EVENTS. Contrato: CONTRATOS-TECNICOS
## §14 e §16.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const Loans := preload("res://core/domain/economy/loans.gd")
const LedgerReferences := preload("res://core/domain/economy/ledger_references.gd")
const Delinquency := preload("res://core/domain/economy/delinquency.gd")
const CashflowQueries := preload("res://modules/economy/cashflow/cashflow_queries.gd")
const CreditHandlers := preload("res://modules/economy/credit/credit_handlers.gd")

const ID := "economy"
const SECTION_VERSION := 2
const EVT_DUE := "calendar.due"
const PREFIX := ID + "."
const QRY_BALANCE := "economy:balance"
const QRY_CAP := "economy:cap"
const QRY_OBLIGATIONS := "economy:obligations"
const QRY_PROJECTION := "economy:projection"
const QRY_CAN_CHARGE := "economy:can_charge"
const QRY_NEXT_DUE := "economy:next_due"
const QRY_MONTHLY_REPORT := "economy:monthly_report"
const QRY_MOVEMENTS := "economy:movements"
const QRY_LOANS := "economy:loans"
const QRY_LOAN_QUOTE := "economy:loan_quote"
const QRY_DEBT_LIMIT := "economy:debt_limit"
const QRY_DELINQUENCY := "economy:delinquency"
const CMD_TAKE_LOAN := "economy:take_loan"
const CMD_REPAY_LOAN := "economy:repay_loan"

## Pedidos assinados em produção: o registro exige que alguém os publique, então
## cada entrega que cobrar, receber ou se comprometer acrescenta os seus (§4.4).
const REQUESTS: Array[String] = ["commercial.income_requested", "facilities.charge_requested",
		"facilities.income_requested", "facilities.obligation_requested", "facilities.obligation_replaced",
		"facilities.obligation_cancelled", "people.charge_requested", "people.income_requested",
		"people.obligation_requested", "people.obligation_cancelled",
		"academy.charge_requested", "academy.obligation_requested", "academy.obligation_cancelled"]
## Consultado pela projeção e pelo limite de crédito (DEV-015 §4.11).
const DEPENDS_ON: Array[String] = ["commercial"]


## `slice` é o recorte do catálogo: o de CostCap.slice_from mais `credit`, de
## CreditRules.slice_from. `requests` só é informado por testes.
static func descriptor(slice: Dictionary, requests: Array[String] = REQUESTS) -> Dictionary:
	var subscribes := {EVT_DUE: _on_due.bind(slice)}
	for type in requests:
		subscribes[type] = _handler_of(type, slice)
	return {
		"moduleId": ID,
		"sectionVersion": SECTION_VERSION,
		"sectionMigrations": {1: _migrate_v1.bind(slice)},
		"validateSection": _validate_section.bind(slice),
		"validateRestored": _validate_restored,
		"initialSection": _initial_section,
		"commands": {CMD_TAKE_LOAN: _take_loan.bind(slice), CMD_REPAY_LOAN: _repay_loan.bind(slice)},
		"queries": {QRY_BALANCE: _balance, QRY_CAP: _cap.bind(slice), QRY_OBLIGATIONS: _obligations,
				QRY_PROJECTION: _projection, QRY_CAN_CHARGE: _can_charge.bind(slice), QRY_NEXT_DUE: _next_due,
				QRY_MONTHLY_REPORT: _monthly_report.bind(slice), QRY_LOANS: _loans.bind(slice),
				QRY_LOAN_QUOTE: _loan_quote.bind(slice), QRY_DEBT_LIMIT: _debt_limit.bind(slice),
				QRY_DELINQUENCY: _delinquency.bind(slice), QRY_MOVEMENTS: _movements},
		"publishes": TeamEconomy.EVENTS.map(func(name: String) -> String: return PREFIX + name),
		"subscribes": subscribes,
		"dependsOn": DEPENDS_ON.duplicate(),
		"allocatesIds": true,
	}


## Callable() para um sufixo que não é pedido: o registro recusa o descritor.
static func _handler_of(type: String, slice: Dictionary) -> Callable:
	match type.get_slice(".", 1):
		"charge_requested":
			return _on_charge.bind(slice)
		"income_requested":
			return _on_income.bind(slice)
		"obligation_requested":
			return _on_commitment.bind(slice, false)
		"obligation_replaced":
			return _on_commitment.bind(slice, true)
		"obligation_cancelled":
			return _on_cancellation
	return Callable()


# --- Seção ------------------------------------------------------------------

static func _initial_section(_view: Dictionary) -> Result:
	return Result.success(Obligations.empty_section())


## Seção da DEV-014, sem empréstimos nem marco (N3). O migrador não conhece a
## data: com vencida, supõe o marco da crise, e a validação confere. Dado malformado
## segue adiante e é recusado lá.
static func _migrate_v1(data: Dictionary, slice: Dictionary) -> Result:
	var overdue: Array = []
	if typeof(data.get("obligations")) == TYPE_ARRAY:
		overdue = data["obligations"].filter(func(o: Variant) -> bool:
			return typeof(o) == TYPE_DICTIONARY and typeof(o.get("status")) == TYPE_STRING and o["status"] == Obligations.OVERDUE \
					and SimInstant.validate(o.get("dueAt")).is_ok)
	var oldest := Delinquency.oldest_due(overdue)
	return Result.success(data.merged({"loans": [],
			"nextMilestoneAt": null if oldest.is_empty() else Delinquency.milestone_at(oldest, slice["credit"]["crisisDays"])}))


## Lê também o razão: tipo e sinal de cada lançamento (A5, R7), e os empréstimos
## nos dois sentidos (DEV-017 C2). O fim da carreira precisa da insolvência.
## Com `view.approved`, o que é o mesmo objeto não é conferido de novo (PERF-025);
## o resultado é o mesmo da conferência inteira.
static func _validate_section(data: Dictionary, view: Dictionary, slice: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	var today: Dictionary = SimDate.of(career).value
	var before: Variant = view.get("approved")
	if before != null and before["career"]["finance"] == null:
		before = null  # equipe criada agora: nada do razão foi aprovado
	var before_today: Dictionary = SimDate.of(before["career"]).value if before != null else {}
	var checked := Obligations.check_section(data, today, career["nextEntitySequence"]) if before == null else \
			Obligations.check_change(data, today, career["nextEntitySequence"], before["section"], before_today,
					before["career"]["nextEntitySequence"])
	if not checked.is_ok:
		return checked
	if career["finance"] == null:
		return checked if data == Obligations.empty_section() else _invalid("economy_before_team", "economy")
	if career["finance"]["cashCents"] < 0:
		return _invalid("cash_negative", "state.finance.cashCents")
	var ledger: Array = career["finance"]["ledger"]
	var known := LedgerKinds.known_entries(ledger, before["career"]["finance"]["ledger"]) if before != null else 0
	var unexpected := LedgerKinds.first_unexpected(ledger, known)
	if unexpected >= 0:
		return _invalid("ledger_kind_or_sign_invalid", "state.finance.ledger[%d]" % unexpected)
	if _has_rival_only(ledger, known) or _has_rival_only(data["obligations"]):
		return _invalid("kind_only_for_rivals", "economy")
	if before == null or not Loans.is_unaffected(data, before["section"], ledger, known, today, before_today):
		checked = Loans.check(data, career, slice["credit"])
	return checked if not checked.is_ok else Delinquency.check(data, today, career["categoryId"],
			career["endedAt"], slice["credit"])


## Algum item, do `known` em diante, é de um tipo que só as rivais têm (DEV-025B §4.9)?
static func _has_rival_only(items: Array, known: int = 0) -> bool:
	for i in range(known, items.size()):
		if LedgerKinds.RIVAL_ONLY.has(items[i]["kind"]):
			return true
	return false


## Ao carregar e ao salvar (DEV-026A §4.9, 08 e 11): referência de cada lançamento
## conforme o tipo e limites fixos dos empréstimos.
static func _validate_restored(view: Dictionary) -> Result:
	var finance: Variant = view["career"]["finance"]
	if finance == null:
		return Result.success(null)
	var unexpected := LedgerReferences.first_unexpected(finance["ledger"], finance["infrastructureCostCents"])
	if unexpected >= 0:
		return _invalid("ledger_reference_not_of_kind", "state.finance.ledger[%d].referenceId" % unexpected)
	return Loans.check_limits(view["section"]["loans"])


static func _invalid(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})


# --- Pedidos e vencimentos ------------------------------------------------------

static func _on_charge(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	return _outcome(TeamEconomy.charge(_team(ctx), slice, _now(ctx), event["source"], event["payload"]))


static func _on_income(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	return _outcome(TeamEconomy.receive(_team(ctx), slice, _now(ctx), event["payload"]))


static func _on_commitment(ctx: Dictionary, event: Dictionary, slice: Dictionary, replacing: bool) -> Result:
	return _outcome(TeamEconomy.commit(_team(ctx), slice, _now(ctx), event["source"], event["payload"], replacing))


static func _on_cancellation(ctx: Dictionary, event: Dictionary) -> Result:
	return _outcome(TeamEconomy.cancel(_team(ctx), event["source"], event["payload"]))


static func _on_due(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	var due: Dictionary = event["payload"]
	if not (due["items"] as Array).any(func(item: Dictionary) -> bool: return item["module"] == ID):
		return Result.success({"section": ctx["section"], "events": []})
	return _outcome(TeamEconomy.process_due(_team(ctx), slice, {"instant": due["at"], "phase": due["phase"]}), due["at"])


static func _take_loan(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	if ctx["career"]["finance"] == null:
		return _not_created()
	return _outcome(CreditHandlers.take_loan(ctx, _team(ctx), slice, command.payload()))


static func _repay_loan(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	if ctx["career"]["finance"] == null:
		return _not_created()
	return _outcome(CreditHandlers.repay_loan(ctx, _team(ctx), slice, command.payload()))


static func _now(ctx: Dictionary) -> Dictionary:
	return ctx["time"].position().value


## `view` ou `ctx`, com a equipe já criada.
static func _team(view: Dictionary) -> Dictionary:
	var career: Dictionary = view["career"]
	return {"cashCents": career["finance"]["cashCents"], "ledger": career["finance"]["ledger"],
			"categoryId": career["categoryId"], "nextEntityId": career["nextEntitySequence"], "section": view["section"]}


## Efeito das regras puras no formato do núcleo. `at`: instante do vencimento, o
## único momento em que a carreira pode terminar.
static func _outcome(done: Result, at: Dictionary = {}) -> Result:
	if not done.is_ok:
		return done
	var ops: Array = []
	for id_namespace: String in done.value["newIds"]:
		ops.append({"op": "allocate_id", "namespace": id_namespace})
	for posting: Dictionary in done.value["postings"]:
		ops.append(posting.merged({"op": "post_ledger"}))
	if done.value["endsCareer"]:
		ops.append({"op": "end_career", "at": at})
	var events: Array = done.value["events"].map(func(e: Dictionary) -> Dictionary:
		return {"type": PREFIX + e["name"], "payload": e["payload"]})
	return Result.success({"section": done.value["section"], "events": events, "baseOps": ops})


# --- Consultas (§4.6) -------------------------------------------------------------

static func _balance(view: Dictionary, query: RefCounted) -> Result:
	var ready := _ready(view, query, [])
	if not ready.is_ok:
		return ready
	var obligations: Array = view["section"]["obligations"]
	var cash: int = view["career"]["finance"]["cashCents"]
	var free := Obligations.free_cash(cash, obligations, view["career"]["season"])
	return free if not free.is_ok else Result.success({"cashCents": cash, "freeCashCents": free.value,
			"pendingCents": Obligations.total(Obligations.with_status(obligations, Obligations.PENDING)).value,
			"overdueCents": Obligations.total(Obligations.with_status(obligations, Obligations.OVERDUE)).value})


static func _cap(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query, [])
	if not ready.is_ok:
		return ready
	var season: int = view["career"]["season"]
	return TeamEconomy.cap_summary(_team(view), slice, season, season)


static func _obligations(view: Dictionary, query: RefCounted) -> Result:
	var ready := _ready(view, query, [])
	return ready if not ready.is_ok else Result.success(Obligations.sorted(view["section"]["obligations"]))


static func _projection(view: Dictionary, query: RefCounted) -> Result:
	var ready := _ready(view, query, ["until"])
	return ready if not ready.is_ok else CashflowQueries.projection(view, _team(view), query.params())


static func _monthly_report(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query, ["season", "month"])
	return ready if not ready.is_ok else CashflowQueries.monthly_report(view, _team(view), slice, query.params())


static func _movements(view: Dictionary, query: RefCounted) -> Result:
	var ready := _ready(view, query, ["season", "month"])
	return ready if not ready.is_ok else CashflowQueries.movements(view, _team(view), query.params())


static func _loans(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query, [])
	return ready if not ready.is_ok else CreditHandlers.loans(view, _team(view), slice)


static func _loan_quote(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query, ["amountCents", "termMonths"])
	return ready if not ready.is_ok else CreditHandlers.loan_quote(view, _team(view), slice, query.params())


static func _debt_limit(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query, [])
	return ready if not ready.is_ok else CreditHandlers.debt_limit(view, _team(view), slice)


static func _delinquency(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query, [])
	return ready if not ready.is_ok else CreditHandlers.delinquency(view["career"], _team(view), slice)


static func _can_charge(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	if view["career"]["finance"] == null:
		return _not_created()
	return TeamEconomy.preview(_team(view), slice, SimDate.of(view["career"]).value, query.params())


static func _next_due(view: Dictionary, _query: RefCounted) -> Result:
	return Result.success(Obligations.next_due(view["section"]))


static func _ready(view: Dictionary, query: RefCounted, params: Array) -> Result:
	if query.params().size() != params.size() or not query.params().has_all(params):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unexpected_params", "field": "params"})
	return Result.success(null) if view["career"]["finance"] != null else _not_created()


static func _not_created() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "career_not_created", "field": "state.phase"})
