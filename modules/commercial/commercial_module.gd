extends RefCounted
## Módulo `commercial` (DEV-015): patrocínio, transmissão, investidor da criação e
## reputação. Aplica à equipe do jogador as regras puras de
## core/domain/commercial/, as mesmas que servirão à IA.
##
## Seção: ver core/domain/commercial/commercial_section.gd.
## Comandos: commercial:accept_offer e commercial:decline_offer {offerId}. Não há
## comando de reputação: ela só muda por evento de um módulo em REPUTATION_SOURCES.
##
## Publica:
##   commercial.offers_generated    {at, offerIds}
##   commercial.income_requested    {kind, amountCents, referenceId, key} (atendido pelo `economy`)
##   commercial.sponsor_signed      {contractId, slotId, sponsorId, season1ValueCents}
##   commercial.installments_paid   {at, items: [{contractId, installment, amountCents}]}
##   commercial.reputation_changed  {eventId, fromTenths, toTenths}
## Contrato: CONTRATOS-TECNICOS §15.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const Reputation := preload("res://core/domain/commercial/reputation.gd")
const Terms := preload("res://core/domain/commercial/commercial_terms.gd")
const Section := preload("res://core/domain/commercial/commercial_section.gd")
const TeamCommercial := preload("res://core/domain/commercial/team_commercial.gd")

const ID := "commercial"
const SECTION_VERSION := 1
const PREFIX := ID + "."
const EVT_TEAM_CREATED := "career.team_created"
const EVT_DUE := "calendar.due"
const REPUTATION_CHANGED := "reputation_changed"
const CMD_ACCEPT := "commercial:accept_offer"
const CMD_DECLINE := "commercial:decline_offer"
const QRY_REPUTATION := "commercial:reputation"
const QRY_OFFERS := "commercial:offers"
const QRY_CONTRACTS := "commercial:contracts"
const QRY_INVESTOR := "commercial:investor"
const QRY_SCHEDULED_INCOME := "commercial:scheduled_income"
const QRY_GUARANTEED_REVENUE := "commercial:guaranteed_revenue"
const QRY_NEXT_DUE := "commercial:next_due"
const EVENTS: Array[String] = [TeamCommercial.OFFERS_GENERATED, TeamCommercial.INCOME_REQUESTED,
		TeamCommercial.SPONSOR_SIGNED, TeamCommercial.INSTALLMENTS_PAID, REPUTATION_CHANGED]
## O acerto do investidor depende de resultado oficial (D6).
const SETTLEMENT_BLOCKED_BY: Array[String] = ["GP-06"]

## Tipos de evento {eventId} que mudam a reputação. O registro exige que alguém os
## publique: cada entrega com regra de reputação acrescenta o seu (§4.2).
const REPUTATION_SOURCES: Array[String] = []


## `slice` é o recorte do catálogo (CommercialSlice.from_catalogs).
## `reputation_sources` só é informado por testes.
static func descriptor(slice: Dictionary, reputation_sources: Array[String] = REPUTATION_SOURCES) -> Dictionary:
	var subscribes := {EVT_TEAM_CREATED: _on_team_created.bind(slice), EVT_DUE: _on_due.bind(slice)}
	for type in reputation_sources:
		subscribes[type] = _on_reputation_event.bind(slice)
	return {
		"moduleId": ID,
		"sectionVersion": SECTION_VERSION,
		"sectionMigrations": {},
		"validateSection": _validate_section.bind(slice),
		"initialSection": _initial_section,
		"commands": {CMD_ACCEPT: _accept.bind(slice), CMD_DECLINE: _decline},
		"queries": {QRY_REPUTATION: _reputation.bind(slice), QRY_OFFERS: _offers.bind(slice), QRY_CONTRACTS: _contracts,
				QRY_INVESTOR: _investor, QRY_SCHEDULED_INCOME: _scheduled_income.bind(slice),
				QRY_GUARANTEED_REVENUE: _guaranteed_revenue.bind(slice), QRY_NEXT_DUE: _next_due},
		"publishes": EVENTS.map(func(name: String) -> String: return PREFIX + name),
		"subscribes": subscribes,
		"dependsOn": [],
		"allocatesIds": true,
	}


# --- Seção ------------------------------------------------------------------

static func _initial_section(view: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	if career["phase"] != CareerState.PHASE_TEAM_CREATED:
		return Result.success(Section.empty())
	return Result.success(TeamCommercial.section_for_existing_team(SimDate.of(career).value))


static func _validate_section(data: Dictionary, view: Dictionary, slice: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	if career["phase"] != CareerState.PHASE_TEAM_CREATED:
		return Result.success(null) if data == Section.empty() else _failure(Result.INVALID_STATE, "commercial_before_team", "commercial")
	return Section.check(data, career, slice["slots"].map(func(s: Dictionary) -> String: return s["id"]))


# --- Comandos e eventos -------------------------------------------------------

static func _accept(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	var offer_id := _offer_id(ctx, command)
	if not offer_id.is_ok:
		return offer_id
	return _outcome(TeamCommercial.accept(_team(ctx), slice, _now(ctx), offer_id.value))


static func _decline(ctx: Dictionary, command: RefCounted) -> Result:
	var offer_id := _offer_id(ctx, command)
	return offer_id if not offer_id.is_ok else _outcome(TeamCommercial.decline(_team(ctx), offer_id.value))


static func _offer_id(ctx: Dictionary, command: RefCounted) -> Result:
	if ctx["career"]["phase"] != CareerState.PHASE_TEAM_CREATED:
		return _not_created()
	var payload: Dictionary = command.payload()
	if payload.size() != 1 or not payload.has("offerId"):
		return _failure(Result.INVALID_ARGUMENT, "unexpected_field", "payload")
	if typeof(payload["offerId"]) != TYPE_STRING:
		return _failure(Result.INVALID_ARGUMENT, "wrong_type", "payload.offerId")
	return Result.success(payload["offerId"])


static func _on_team_created(ctx: Dictionary, _event: Dictionary, slice: Dictionary) -> Result:
	return _outcome(TeamCommercial.open(_team(ctx), slice, _now(ctx), ctx["random"]))


static func _on_due(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	var due: Dictionary = event["payload"]
	if not (due["items"] as Array).any(func(item: Dictionary) -> bool: return item["module"] == ID):
		return Result.success({"section": ctx["section"], "events": []})
	return _outcome(TeamCommercial.process_due(_team(ctx), slice, {"instant": due["at"], "phase": due["phase"]}, ctx["random"]))


static func _on_reputation_event(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	var payload: Dictionary = event["payload"]
	if payload.size() != 1 or typeof(payload.get("eventId")) != TYPE_STRING:
		return _failure(Result.INVALID_ARGUMENT, "unexpected_field", "payload")
	var id: String = payload["eventId"]
	if not slice["events"].has(id):
		return _failure(Result.INVALID_ARGUMENT, "reputation_event_unknown", "payload.eventId")
	var before: int = ctx["career"]["reputation"]
	var after := Reputation.apply_event(before, slice["events"][id])
	if not after.is_ok:
		return after
	return Result.success({"section": ctx["section"], "baseOps": [{"op": "set_reputation", "reputation": after.value}],
			"events": [{"type": PREFIX + REPUTATION_CHANGED,
					"payload": {"eventId": id, "fromTenths": before, "toTenths": after.value}}]})


static func _now(ctx: Dictionary) -> Dictionary:
	return ctx["time"].position().value


## `view` ou `ctx`, com a equipe já criada.
static func _team(view: Dictionary) -> Dictionary:
	var career: Dictionary = view["career"]
	return {"teamId": career["team"]["id"], "categoryId": career["categoryId"], "reputation": career["reputation"],
			"nextEntityId": career["nextEntitySequence"], "section": view["section"]}


## Efeito das regras puras no formato do núcleo.
static func _outcome(done: Result) -> Result:
	if not done.is_ok:
		return done
	return Result.success({
		"section": done.value["section"],
		"events": done.value["events"].map(func(e: Dictionary) -> Dictionary:
			return {"type": PREFIX + e["name"], "payload": e["payload"]}),
		"baseOps": done.value["newIds"].map(func(id_namespace: String) -> Dictionary:
			return {"op": "allocate_id", "namespace": id_namespace}),
	})


# --- Consultas (§4.8) -------------------------------------------------------------

static func _reputation(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query, [])
	if not ready.is_ok:
		return ready
	var tenths: int = view["career"]["reputation"]
	var active: Array = slice["events"].keys().filter(
			func(id: String) -> bool: return slice["events"][id]["status"] == Reputation.ACTIVE)
	return Result.success({"tenths": tenths, "value": Reputation.decimal_text(tenths),
			"band": Reputation.band_of(slice["bands"], tenths).duplicate(), "multiplierBp": Terms.multiplier_bp(slice, tenths),
			"activeEvents": active.map(func(id: String) -> Dictionary:
				return {"eventId": id, "deltaTenths": slice["events"][id]["deltaTenths"]})})


## Vivas por data: toda oferta vence às 23h, então o dia inteiro ainda vale.
static func _offers(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query, [])
	if not ready.is_ok:
		return ready
	var occupied: Array = view["section"]["contracts"].map(func(c: Dictionary) -> String: return c["slotId"])
	var live: Array = view["section"]["offers"].filter(
			func(o: Dictionary) -> bool: return not SimDate.is_before(o["expiresAt"], view["career"]))
	return Result.success({"catalogMissing": slice["sponsorIds"] == null,
			"slots": slice["slots"].map(func(s: Dictionary) -> Dictionary:
				return {"slotId": s["id"], "occupied": occupied.has(s["id"]),
						"offers": live.filter(func(o: Dictionary) -> bool: return o["slotId"] == s["id"])})})


## `schedule` tem só as parcelas pendentes: as pagas estão no razão.
static func _contracts(view: Dictionary, query: RefCounted) -> Result:
	var ready := _ready(view, query, [])
	return ready if not ready.is_ok else Result.success(view["section"]["contracts"])


static func _investor(view: Dictionary, query: RefCounted) -> Result:
	var ready := _ready(view, query, [])
	return ready if not ready.is_ok else Result.success((view["career"]["team"]["initialInvestor"] as Dictionary).merged(
			{"settlement": Section.FINAL_DORMANT, "settlementBlockedBy": SETTLEMENT_BLOCKED_BY.duplicate()}))


## `until`: data, de hoje em diante.
static func _scheduled_income(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query, ["until"])
	if not ready.is_ok:
		return ready
	var until := SimDate.validate(query.params()["until"])
	if not until.is_ok:
		return until
	if SimDate.is_before(until.value, view["career"]):
		return _failure(Result.INVALID_ARGUMENT, "until_out_of_range", "params.until")
	return Result.success({"items": TeamCommercial.scheduled_income(_team(view), slice, until.value)})


## Receita certa de uma temporada já iniciada: transmissão (paga ou agendada) e
## patrocínio assinado, sem a parte final. As seguintes dependem da virada (Q02).
static func _guaranteed_revenue(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(view, query, ["season"])
	if not ready.is_ok:
		return ready
	var season: Variant = query.params()["season"]
	var career: Dictionary = view["career"]
	if typeof(season) != TYPE_INT or season < 1 or season > career["season"]:
		return _failure(Result.INVALID_ARGUMENT, "season_out_of_range", "params.season")
	var broadcast := Result.success(0)
	var scheduled: Variant = view["section"]["nextBroadcastAt"]
	if scheduled != null and scheduled["season"] == season:
		broadcast = Result.success(slice["references"][career["categoryId"]]["broadcastCents"])
	for entry: Dictionary in career["finance"]["ledger"]:
		if broadcast.is_ok and entry["kind"] == Section.BROADCAST_INCOME and entry["season"] == season:
			broadcast = Int64.add(broadcast.value, entry["amountCents"])
	var sponsors := Result.success(0)
	for contract: Dictionary in view["section"]["contracts"]:
		if sponsors.is_ok and contract["startSeason"] == season:
			sponsors = Int64.add(sponsors.value, contract["season1ValueCents"] - contract["finalShareCents"])
	for part: Result in [broadcast, sponsors]:
		if not part.is_ok:
			return part
	var total := Int64.add(broadcast.value, sponsors.value)
	return total if not total.is_ok else Result.success({"season": season, "broadcastCents": broadcast.value,
			"sponsorsCents": sponsors.value, "totalCents": total.value})


static func _next_due(view: Dictionary, _query: RefCounted) -> Result:
	return Result.success(Section.next_due(view["section"]))


static func _ready(view: Dictionary, query: RefCounted, params: Array) -> Result:
	if query.params().keys() != params:
		return _failure(Result.INVALID_ARGUMENT, "unexpected_params", "params")
	return Result.success(null) if view["career"]["phase"] == CareerState.PHASE_TEAM_CREATED else _not_created()


static func _not_created() -> Result:
	return _failure(Result.INVALID_STATE, "career_not_created", "state.phase")


static func _failure(code: String, reason: String, field: String) -> Result:
	return Result.failure(code, {"reason": reason, "field": field})
