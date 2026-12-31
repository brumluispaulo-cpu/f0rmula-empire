extends RefCounted
## Módulo `commercial` (DEV-015): dono da reputação, dos patrocínios e da
## transmissão. Aplica à equipe do jogador as regras puras de
## core/domain/commercial/, as mesmas que servirão à IA. Dinheiro só por
## `commercial.income_requested`, atendido pelo `economy`.
##
## Seção: ver core/domain/commercial/commercial_section.gd.
## Comandos: accept_offer e decline_offer {offerId}.
## Publica commercial.<nome>:
##   income_requested    {kind, amountCents, referenceId, key}
##   offers_generated    {at, offerIds}
##   sponsor_signed      {contractId, slotId, sponsorId, season1ValueCents}
##   installments_paid   {at, items: [{contractId, installment, amountCents}]}
##   reputation_changed  {eventId, fromTenths, toTenths}
## Contrato: CONTRATOS-TECNICOS §15.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const Reputation := preload("res://core/domain/commercial/reputation.gd")
const Section := preload("res://core/domain/commercial/commercial_section.gd")
const Terms := preload("res://core/domain/commercial/sponsor_terms.gd")
const TeamCommercial := preload("res://core/domain/commercial/team_commercial.gd")

const ID := "commercial"
const SECTION_VERSION := 1
const PREFIX := ID + "."
const EVT_TEAM_CREATED := "career.team_created"
const EVT_DUE := "calendar.due"
const EVT_INCOME := PREFIX + "income_requested"
const EVT_REPUTATION := PREFIX + "reputation_changed"
const CMD_ACCEPT := "commercial:accept_offer"
const CMD_DECLINE := "commercial:decline_offer"
const QRY_REPUTATION := "commercial:reputation"
const QRY_OFFERS := "commercial:offers"
const QRY_CONTRACTS := "commercial:contracts"
const QRY_INVESTOR := "commercial:investor"
const QRY_SCHEDULED_INCOME := "commercial:scheduled_income"
const QRY_GUARANTEED_REVENUE := "commercial:guaranteed_revenue"
const QRY_NEXT_DUE := "commercial:next_due"
const SETTLEMENT_DORMANT := "dormant"

## Eventos que mudam a reputação: {tipo do evento: ID em catalog:reputation}. O
## registro exige que alguém os publique.
const REPUTATION_SOURCES := {"economy.insolvency_declared": "reputation_event:insolvency_not_settled"}


## `slice` é o recorte do catálogo (CommercialSlice.build). `reputation_sources`
## só é informado por testes.
static func descriptor(slice: Dictionary, reputation_sources: Dictionary = REPUTATION_SOURCES) -> Dictionary:
	var subscribes := {EVT_TEAM_CREATED: _on_team_created.bind(slice), EVT_DUE: _on_due.bind(slice)}
	for type: String in reputation_sources:
		subscribes[type] = _on_reputation_event.bind(reputation_sources[type], slice)
	return {
		"moduleId": ID,
		"sectionVersion": SECTION_VERSION,
		"sectionMigrations": {},
		"validateSection": _validate_section.bind(slice),
		"validateRestored": _validate_restored,
		"initialSection": _initial_section,
		"commands": {CMD_ACCEPT: _accept.bind(slice), CMD_DECLINE: _decline},
		"queries": {QRY_REPUTATION: _reputation.bind(slice), QRY_OFFERS: _offers.bind(slice), QRY_CONTRACTS: _contracts,
				QRY_INVESTOR: _investor, QRY_SCHEDULED_INCOME: _scheduled_income.bind(slice),
				QRY_GUARANTEED_REVENUE: _guaranteed_revenue.bind(slice), QRY_NEXT_DUE: _next_due},
		"publishes": [EVT_INCOME, PREFIX + TeamCommercial.OFFERS_GENERATED, PREFIX + TeamCommercial.SPONSOR_SIGNED,
				PREFIX + TeamCommercial.INSTALLMENTS_PAID, EVT_REPUTATION],
		"subscribes": subscribes,
		"dependsOn": [],
		"allocatesIds": true,
	}


# --- Seção ------------------------------------------------------------------

## No rascunho, vazia; numa carreira que já existia, a partir do dia seguinte.
static func _initial_section(view: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	return Result.success(Section.empty() if career["team"] == null else TeamCommercial.initial_section(SimDate.of(career).value))


static func _validate_section(data: Dictionary, view: Dictionary, slice: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	if career["team"] == null:
		return Result.success(null) if data == Section.empty() \
				else Result.failure(Result.INVALID_STATE, {"reason": "commercial_before_team", "field": "commercial"})
	return Section.check(data, SimDate.of(career).value, career["nextEntitySequence"], career["finance"]["ledger"],
			slice["slots"].map(func(s: Dictionary) -> String: return s["id"]))


static func _validate_restored(view: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	return Result.success(null) if career["team"] == null else Section.check_income(view["section"], career["finance"]["ledger"])


# --- Eventos e comandos --------------------------------------------------------

static func _on_team_created(ctx: Dictionary, _event: Dictionary, slice: Dictionary) -> Result:
	return _outcome(TeamCommercial.open(_team(ctx), slice, _now(ctx), ctx["random"]))


static func _on_due(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	var due: Dictionary = event["payload"]
	if not (due["items"] as Array).any(func(item: Dictionary) -> bool: return item["module"] == ID):
		return Result.success({"section": ctx["section"], "events": []})
	if due["phase"] == TeamCommercial.OFFERS_PHASE:
		return _outcome(TeamCommercial.generate(_team(ctx), slice, due["at"], ctx["random"], TeamCommercial.MONTHLY_OFFERS))
	return _outcome(TeamCommercial.collect(_team(ctx), slice, due["at"]))


static func _on_reputation_event(ctx: Dictionary, _event: Dictionary, event_id: String, slice: Dictionary) -> Result:
	var before: int = ctx["career"]["reputation"]
	var after := Reputation.apply_event(before, event_id, slice["reputation"])
	if not after.is_ok:
		return after
	return Result.success({"section": ctx["section"], "baseOps": [{"op": "set_reputation", "reputation": after.value}],
			"events": [{"type": EVT_REPUTATION, "payload": {"eventId": event_id, "fromTenths": before, "toTenths": after.value}}]})


static func _accept(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	var offer_id := _offer_id(ctx, command.payload())
	return offer_id if not offer_id.is_ok else _outcome(TeamCommercial.accept(_team(ctx), slice, _now(ctx), offer_id.value))


static func _decline(ctx: Dictionary, command: RefCounted) -> Result:
	var offer_id := _offer_id(ctx, command.payload())
	return offer_id if not offer_id.is_ok else _outcome(TeamCommercial.decline(_team(ctx), offer_id.value))


static func _offer_id(ctx: Dictionary, payload: Dictionary) -> Result:
	if ctx["career"]["team"] == null:
		return _not_created()
	if payload.keys() != ["offerId"] or typeof(payload["offerId"]) != TYPE_STRING:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_payload", "field": "payload.offerId"})
	return Result.success(payload["offerId"])


static func _now(ctx: Dictionary) -> Dictionary:
	return ctx["time"].now_instant().value


## `view` ou `ctx`, com a equipe já criada.
static func _team(view: Dictionary) -> Dictionary:
	var career: Dictionary = view["career"]
	return {"teamId": career["team"]["id"], "categoryId": career["categoryId"], "reputationTenths": career["reputation"],
			"nextEntityId": career["nextEntitySequence"], "section": view["section"]}


## Efeito das regras puras no formato do núcleo.
static func _outcome(done: Result) -> Result:
	if not done.is_ok:
		return done
	var events: Array = done.value["incomes"].map(func(i: Dictionary) -> Dictionary: return {"type": EVT_INCOME, "payload": i})
	events.append_array(done.value["events"].map(func(e: Dictionary) -> Dictionary:
		return {"type": PREFIX + e["name"], "payload": e["payload"]}))
	return Result.success({"section": done.value["section"], "events": events,
			"baseOps": done.value["newIds"].map(func(id_namespace: String) -> Dictionary:
				return {"op": "allocate_id", "namespace": id_namespace})})


# --- Consultas (§4.8) -------------------------------------------------------------

static func _reputation(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query, [])
	if not ready.is_ok:
		return ready
	var tenths: int = view["career"]["reputation"]
	var rules: Dictionary = slice["reputation"]
	var active: Array = rules["events"].keys().filter(func(id: String) -> bool: return rules["events"][id]["status"] != Reputation.DORMANT)
	return Result.success({"tenths": tenths, "points": Reputation.points(tenths), "band": Reputation.band(tenths, rules["bands"]),
			"multiplierBp": Reputation.multiplier_bp(tenths, rules), "activeEventIds": active})


## Uma linha por espaço, com as ofertas que ainda valem hoje: a oferta vence às
## 23h, a última hora do dia, então a data basta. Cada oferta leva a última temporada
## e o que o aceite faria hoje: `plan` {dueNowCents, installments, installmentCents,
## lastInstallmentCents, finalShareCents}, sem contar a parcela paga no ato.
## `nextOffersAt`: a próxima geração, igual para todos os espaços; null = nenhuma (DEV-027B).
static func _offers(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query, [])
	if not ready.is_ok:
		return ready
	var live: Array = []
	var plans := {}  # valor -> plano: os espaços secundários valem o mesmo, e o avanço lê isto a cada turno
	var reference: Dictionary = slice["references"][view["career"]["categoryId"]]
	for o: Dictionary in view["section"]["offers"]:
		if SimDate.is_before(o["expiresAt"], view["career"]):
			continue
		var value: int = o["season1ValueCents"]
		if not plans.has(value):
			var plan := Terms.plan(value, reference, view["career"])
			if not plan.is_ok:
				return plan
			plans[value] = _plan_summary(plan.value)
		var offer: Dictionary = o.duplicate()
		offer["endSeason"] = view["career"]["season"] + o["durationSeasons"] - 1
		offer["plan"] = plans[value]
		live.append(offer)
	return Result.success({"catalogMissing": slice["sponsorIds"] == null, "nextOffersAt": view["section"]["nextOffersAt"], "slots": slice["slots"].map(func(s: Dictionary) -> Dictionary:
		return {"slotId": s["id"], "offers": live.filter(func(o: Dictionary) -> bool: return o["slotId"] == s["id"])})})


static func _plan_summary(plan: Dictionary) -> Dictionary:
	var schedule: Array = plan["schedule"]
	return {"dueNowCents": plan["dueNowCents"], "installments": schedule.size(),
			"installmentCents": 0 if schedule.is_empty() else schedule[0]["amountCents"],
			"lastInstallmentCents": 0 if schedule.is_empty() else schedule[-1]["amountCents"], "finalShareCents": plan["finalShareCents"]}


## Os contratos da seção, com a última temporada e o que falta receber nesta, sem a
## parte final (DEV-027B).
static func _contracts(view: Dictionary, query: RefCounted) -> Result:
	var ready := _ready(view, query, [])
	return ready if not ready.is_ok else Result.success(view["section"]["contracts"].map(func(c: Dictionary) -> Dictionary:
		return c.merged({"endSeason": c["startSeason"] + c["durationSeasons"] - 1, "remainingCents": c["schedule"].reduce(
				func(sum: int, part: Dictionary) -> int: return sum + part["amountCents"], 0)})))


static func _investor(view: Dictionary, query: RefCounted) -> Result:
	var ready := _ready(view, query, [])
	return ready if not ready.is_ok else Result.success(
			(view["career"]["team"]["initialInvestor"] as Dictionary).merged({"settlement": SETTLEMENT_DORMANT}))


## `until`: data, inclusive.
static func _scheduled_income(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query, ["until"])
	if ready.is_ok:
		ready = SimDate.validate(query.params()["until"])
	return ready if not ready.is_ok else Result.success(TeamCommercial.scheduled_income(_team(view), slice, ready.value))


## Só a temporada corrente: as seguintes dependem da virada (Q02).
static func _guaranteed_revenue(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query, ["season"])
	if not ready.is_ok:
		return ready
	var season: Variant = query.params()["season"]
	if typeof(season) != TYPE_INT or season != view["career"]["season"]:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "season_not_available", "field": "params.season"})
	var total := TeamCommercial.guaranteed_revenue(_team(view), slice, season)
	return total if not total.is_ok else Result.success({"season": season, "amountCents": total.value})


static func _next_due(view: Dictionary, _query: RefCounted) -> Result:
	return Result.success(TeamCommercial.next_due(view["section"]))


static func _ready(view: Dictionary, query: RefCounted, params: Array) -> Result:
	if query.params().keys() != params:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unexpected_params", "field": "params"})
	return Result.success(null) if view["career"]["team"] != null else _not_created()


static func _not_created() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "career_not_created", "field": "state.phase"})
