extends RefCounted
## Módulo `economy` (DEV-014): único dono do caixa e do razão. Aplica à equipe do
## jogador as regras puras de core/domain/economy/, as mesmas que servirão à IA.
##
## Seção (só o que está em aberto): ver core/domain/economy/obligations.gd.
##
## Atende `calendar.due` e, de cada módulo de REQUESTS, os pedidos que ele emitir:
##   <módulo>.charge_requested       {kind, amountCents, referenceId, key, ifAffordable?}
##   <módulo>.income_requested       {kind, amountCents, referenceId, key}
##   <módulo>.obligation_requested   {kind, key, voluntary, ifAffordable?,
##                                    installments: [{amountCents, dueAt, phase, stopsTurn}]}
##   <módulo>.obligation_replaced    idem
##   <módulo>.obligation_cancelled   {key}
## Publica economy.<nome> de TeamEconomy.EVENTS. Contrato: CONTRATOS-TECNICOS §14.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")

const ID := "economy"
const SECTION_VERSION := 1
const EVT_DUE := "calendar.due"
const PREFIX := ID + "."
const QRY_BALANCE := "economy:balance"
const QRY_CAP := "economy:cap"
const QRY_OBLIGATIONS := "economy:obligations"
const QRY_PROJECTION := "economy:projection"
const QRY_CAN_CHARGE := "economy:can_charge"
const QRY_NEXT_DUE := "economy:next_due"

## Pedidos assinados em produção: o registro exige que alguém os publique, então
## cada entrega que cobrar, receber ou se comprometer acrescenta os seus (§4.4).
const REQUESTS: Array[String] = ["commercial.income_requested"]
## Consultado pela projeção e pelo limite de crédito (DEV-015 §4.11).
const DEPENDS_ON: Array[String] = ["commercial"]


## `slice` é o recorte do catálogo (CostCap.slice_from). `requests` só é
## informado por testes.
static func descriptor(slice: Dictionary, requests: Array[String] = REQUESTS) -> Dictionary:
	var subscribes := {EVT_DUE: _on_due}
	for type in requests:
		subscribes[type] = _handler_of(type, slice)
	return {
		"moduleId": ID,
		"sectionVersion": SECTION_VERSION,
		"sectionMigrations": {},
		"validateSection": _validate_section,
		"initialSection": _initial_section,
		"commands": {},
		"queries": {QRY_BALANCE: _balance, QRY_CAP: _cap.bind(slice), QRY_OBLIGATIONS: _obligations,
				QRY_PROJECTION: _projection, QRY_CAN_CHARGE: _can_charge.bind(slice), QRY_NEXT_DUE: _next_due},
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
			return _on_income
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


## Lê também o razão: tipo e sinal de cada lançamento (A5, R7).
static func _validate_section(data: Dictionary, view: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	var checked := Obligations.check_section(data, SimDate.of(career).value, career["nextEntitySequence"])
	if not checked.is_ok:
		return checked
	if career["finance"] == null:
		return checked if data == Obligations.empty_section() else _invalid("economy_before_team", "economy")
	if career["finance"]["cashCents"] < 0:
		return _invalid("cash_negative", "state.finance.cashCents")
	var unexpected := LedgerKinds.first_unexpected(career["finance"]["ledger"])
	if unexpected >= 0:
		return _invalid("ledger_kind_or_sign_invalid", "state.finance.ledger[%d]" % unexpected)
	return Result.success(null)


static func _invalid(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})


# --- Pedidos e vencimentos ------------------------------------------------------

static func _on_charge(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	return _outcome(TeamEconomy.charge(_team(ctx), slice, _now(ctx), event["payload"]))


static func _on_income(ctx: Dictionary, event: Dictionary) -> Result:
	return _outcome(TeamEconomy.receive(_team(ctx), _now(ctx), event["payload"]))


static func _on_commitment(ctx: Dictionary, event: Dictionary, slice: Dictionary, replacing: bool) -> Result:
	return _outcome(TeamEconomy.commit(_team(ctx), slice, _now(ctx), event["source"], event["payload"], replacing))


static func _on_cancellation(ctx: Dictionary, event: Dictionary) -> Result:
	return _outcome(TeamEconomy.cancel(_team(ctx), event["source"], event["payload"]))


static func _on_due(ctx: Dictionary, event: Dictionary) -> Result:
	var due: Dictionary = event["payload"]
	if not (due["items"] as Array).any(func(item: Dictionary) -> bool: return item["module"] == ID):
		return Result.success({"section": ctx["section"], "events": []})
	return _outcome(TeamEconomy.process_due(_team(ctx), {"instant": due["at"], "phase": due["phase"]}))


static func _now(ctx: Dictionary) -> Dictionary:
	return ctx["time"].position().value


## `view` ou `ctx`, com a equipe já criada.
static func _team(view: Dictionary) -> Dictionary:
	var career: Dictionary = view["career"]
	return {"cashCents": career["finance"]["cashCents"], "ledger": career["finance"]["ledger"],
			"categoryId": career["categoryId"], "nextEntityId": career["nextEntitySequence"], "section": view["section"]}


## Efeito das regras puras no formato do núcleo.
static func _outcome(done: Result) -> Result:
	if not done.is_ok:
		return done
	var ops: Array = []
	for i: int in done.value["newIds"]:
		ops.append({"op": "allocate_id", "namespace": Obligations.NAMESPACE})
	for posting: Dictionary in done.value["postings"]:
		ops.append(posting.merged({"op": "post_ledger"}))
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


## `until`: data de hoje até 31/12 da temporada seguinte.
static func _projection(view: Dictionary, query: RefCounted) -> Result:
	var ready := _ready(view, query, ["until"])
	if not ready.is_ok:
		return ready
	var until := SimDate.validate(query.params()["until"])
	if not until.is_ok:
		return until
	var today: Dictionary = SimDate.of(view["career"]).value
	if SimDate.is_before(until.value, today) or until.value["season"] > today["season"] + 1:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "until_out_of_range", "field": "params.until"})
	return Result.success({"days": TeamEconomy.projection(_team(view), today, until.value)})


static func _can_charge(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	if view["career"]["finance"] == null:
		return _not_created()
	return TeamEconomy.preview(_team(view), slice, view["career"]["season"], query.params())


static func _next_due(view: Dictionary, _query: RefCounted) -> Result:
	return Result.success(Obligations.next_due(view["section"]))


static func _ready(view: Dictionary, query: RefCounted, params: Array) -> Result:
	if query.params().keys() != params:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unexpected_params", "field": "params"})
	return Result.success(null) if view["career"]["finance"] != null else _not_created()


static func _not_created() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "career_not_created", "field": "state.phase"})
