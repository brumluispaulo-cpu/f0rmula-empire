extends RefCounted
## Módulo `market` (DEV-020, DEV-022 e DEV-023): mercado de profissionais e
## pilotos livres, jovens da academia, propostas das 42 equipes e respostas (DEV-025B). Aplica as regras puras de
## core/domain/market/. As pessoas são do `people`; aqui só propostas, respostas
## e o fluxo de sorteio próprio, que nunca usa `ctx.random` (O-01).
##
## Seção: ver core/domain/market/market_section.gd.
## Comando: offer {personId, role: só de piloto, monthlyCents, durationSeasons}.
## Publica market.<nome>:
##   people_generated  {people, drivers, youths}, o `people` aloca os IDs e grava. Interno:
##                     traz atributos, e a CareerSession não o entrega (C1)
##   offer_sent        {offerId, personId, role, monthlyCents, durationSeasons, respondsAt}
##   person_hired      {personId, teamId, functionId, role, monthlyCents, durationSeasons,
##                     bandAtSend: faixa do jovem no envio | null}
## Internos (DEV-025B §4.6), entre o mercado e as rivais:
##   answers_due        {at, teamIds, originIds}: E2, pede a situação das rivais do instante
##   person_moved       {personId, functionId, role, monthlyCents, durationSeasons, bandAtSend,
##                      fromTeamId | null, toTeamId, contractId | null, feeCents}: E4
##   people_replenished {people, drivers}: os livres que entram no dia 1
## Escuta rivals.offers_requested (E1) e rivals.offer_context (E3). Não consulta
## `rivals`: seria um ciclo.
## Contrato: CONTRATOS-TECNICOS §18.

const Result := preload("res://core/contracts/result.gd")
const RandomSourcePort := preload("res://core/contracts/ports/random_source_port.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const Section := preload("res://core/domain/market/market_section.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const Replenish := preload("res://core/domain/market/market_replenish.gd")
const TeamMarket := preload("res://core/domain/market/team_market.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")
const Queries := preload("res://modules/market/market_queries.gd")

const ID := "market"
const SECTION_VERSION := 4
const PREFIX := ID + "."
const EVT_TEAM_CREATED := "career.team_created"
const EVT_DUE := "calendar.due"
const EVT_RIVAL_OFFERS := "rivals.offers_requested"
const EVT_RIVAL_CONTEXT := "rivals.offer_context"
const CMD_OFFER := "market:offer"
const QRY_LIST := "market:list"
const QRY_OFFERS := "market:offers"
const QRY_QUOTE := "market:quote"
const QRY_TARGETS := "market:targets"
const QRY_NOTICES := "market:notices"
const QRY_NEXT_DUE := "market:next_due"
const DEPENDS_ON: Array[String] = ["economy", "people"]
const OFFER_PAYLOAD := {"personId": TYPE_STRING, "monthlyCents": TYPE_INT, "durationSeasons": TYPE_INT}


## `slice` é o recorte do catálogo (MarketSlice.build). `random_factory`:
## func(state: Dictionary) -> Result com um RandomSourcePort nesse estado.
static func descriptor(slice: Dictionary, random_factory: Callable) -> Dictionary:
	return {
		"moduleId": ID,
		"sectionVersion": SECTION_VERSION,
		"sectionMigrations": {1: _migrate_v1, 2: _migrate_v2, 3: _migrate_v3},
		"validateSection": _validate_section.bind(slice),
		"validateRestored": _validate_restored,
		"initialSection": _initial_section,
		"commands": {CMD_OFFER: _offer.bind(slice)},
		"queries": {QRY_LIST: Queries.list, QRY_OFFERS: Queries.offers, QRY_QUOTE: Queries.quote.bind(slice), QRY_TARGETS: Queries.targets.bind(slice), QRY_NOTICES: Queries.notices,
				QRY_NEXT_DUE: _next_due},
		"publishes": TeamMarket.EVENTS.map(func(name: String) -> String: return PREFIX + name),
		"subscribes": {EVT_TEAM_CREATED: _on_team_created.bind(slice, random_factory), EVT_DUE: _on_due.bind(slice, random_factory),
				EVT_RIVAL_OFFERS: _on_rival_offers.bind(slice), EVT_RIVAL_CONTEXT: _on_rival_context.bind(slice, random_factory)},
		"dependsOn": DEPENDS_ON.duplicate(),
		"allocatesIds": true,
	}


# --- Seção ------------------------------------------------------------------

static func _initial_section(view: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	return Result.success(Section.empty(career["careerId"]) if career["team"] == null
			else Section.for_existing(career["careerId"], SimDate.of(career).value))


static func _migrate_v1(data: Dictionary) -> Result:
	return Result.success(Section.migrate_v1(data))


static func _migrate_v2(data: Dictionary) -> Result:
	return Result.success(Section.migrate_v2(data))


static func _migrate_v3(data: Dictionary, career: Dictionary) -> Result:
	return Result.success(Section.migrate_v3(data, career))


static func _validate_section(data: Dictionary, view: Dictionary, slice: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	if career["team"] == null:
		return Result.success(null) if data == Section.empty(career["careerId"]) \
				else Result.failure(Result.INVALID_STATE, {"reason": "market_before_team", "field": ID})
	return Section.check(data, career, slice)


## Proposta, pendente ou respondida, a quem não existe (DEV-026A §4.9). Dentro da
## temporada ninguém sai da seção `people`. A virada de ano tira os aposentados
## (season_aging.gd, ainda sem uso): quem a ligar limpa as respostas deles ou muda
## esta regra, senão o save é recusado (PEND-026A-06).
static func _validate_restored(view: Dictionary) -> Result:
	var ids: Array = (view["section"]["offers"] + view["section"]["answers"]).map(func(i: Dictionary) -> String: return i["personId"])
	if ids.is_empty():
		return Result.success(null)
	var known: Result = view["ask"].call(Queries.QRY_BIDDING, {"personIds": ids})
	if not known.is_ok or known.value["people"].has_all(ids):
		return known if not known.is_ok else Result.success(null)
	return Result.failure(Result.INVALID_STATE, {"reason": "market_offer_to_unknown_person", "field": ID})


# --- Eventos e comando ------------------------------------------------------

static func _on_team_created(ctx: Dictionary, _event: Dictionary, slice: Dictionary, random_factory: Callable) -> Result:
	return _outcome(_generate(ctx["section"], slice, ctx["time"].now_instant().value, random_factory))


## Primeiro as respostas do instante, depois a geração que faltar (R8), que
## aproveita o vencimento de qualquer módulo (R2), a reposição e os avisos. Se uma
## rival participa das respostas, tudo espera os dados dela, na mesma transação.
static func _on_due(ctx: Dictionary, event: Dictionary, slice: Dictionary, random_factory: Callable) -> Result:
	var due: Dictionary = event["payload"]
	var offers: Array = TeamMarket.due_offers(ctx["section"], due["at"]) if due["items"].any(func(i: Dictionary) -> bool: return i["module"] == ID) else []
	if offers.is_empty():
		return _finish(ctx, slice, due["at"], random_factory, _no_answers(ctx["section"]))
	var bidding := _bidding(ctx, offers)
	var rivals := TeamMarket.rivals_in(offers, bidding.value["people"] if bidding.is_ok else {}, ctx["career"]["team"]["id"])
	if rivals["proponents"].is_empty() and rivals["origins"].is_empty():
		return _answer(ctx, slice, due["at"], random_factory, offers, bidding, {})
	return Result.success({"section": ctx["section"], "events": [{"type": PREFIX + TeamMarket.ANSWERS_DUE, "payload": {"at": due["at"],
			"teamIds": rivals["proponents"], "originIds": rivals["origins"]}}]})


## E3: as rivais do instante, com caixa, margem, reputação e vagas de quem propôs e a
## reputação de quem pode perder alguém.
static func _on_rival_context(ctx: Dictionary, event: Dictionary, slice: Dictionary, random_factory: Callable) -> Result:
	var at: Dictionary = event["payload"]["at"]
	var offers := TeamMarket.due_offers(ctx["section"], at)
	return _answer(ctx, slice, at, random_factory, offers, _bidding(ctx, offers), event["payload"]["teams"])


## E1: as propostas do mês das rivais.
static func _on_rival_offers(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	var requests: Array = event["payload"]["offers"]
	var bidding := _bidding(ctx, requests)
	if not bidding.is_ok:
		return bidding
	return _outcome(TeamMarket.send_all(ctx["section"], ctx["career"]["nextEntitySequence"], slice, ctx["time"].now_instant().value, requests,
			bidding.value["people"]))


static func _bidding(ctx: Dictionary, offers: Array) -> Result:
	return ctx["ask"].call(Queries.QRY_BIDDING, {"personIds": offers.map(func(o: Dictionary) -> String: return o["personId"])})


static func _no_answers(section: Dictionary) -> Dictionary:
	return {"section": section, "newIds": [], "events": []}


## O que vem depois das respostas: a geração que faltar, a reposição do dia 1, que não
## conta como livre quem acabou de aceitar (R-08), e os avisos.
static func _finish(ctx: Dictionary, slice: Dictionary, at: Dictionary, random_factory: Callable, answered: Dictionary) -> Result:
	if ctx["time"].position().value["phase"] != Section.PHASE:  # só a geração aproveita as outras fases
		return _outcome(_missing_people(ctx["section"], slice, at, random_factory))
	var section: Dictionary = TeamMarket.deliver_notices(answered["section"], at)
	var events: Array = answered["events"]
	var is_new: bool = section["generatedAt"] == null or not section["driversGenerated"]
	for step: Callable in [_missing_people.bind(slice, at, random_factory), _replenishment.bind(ctx, slice, at, random_factory, events, is_new)]:
		var done: Result = step.call(section)
		if not done.is_ok:
			return done
		section = done.value["section"]
		events = events + done.value["events"]
	return _outcome(Result.success({"section": section, "newIds": [], "events": events}))


static func _missing_people(section: Dictionary, slice: Dictionary, at: Dictionary, random_factory: Callable) -> Result:
	return Result.success(_no_answers(section)) if section["youthsGenerated"] else _generate(section, slice, at, random_factory)


static func _replenishment(section: Dictionary, ctx: Dictionary, slice: Dictionary, at: Dictionary, random_factory: Callable, events: Array,
		is_new: bool) -> Result:
	if section["nextReplenishAt"] != at:
		return Result.success(_no_answers(section))
	var source := _source(section, random_factory)
	var staff: Result = ctx["ask"].call(Queries.QRY_FREE, {})
	var drivers: Result = ctx["ask"].call(Queries.QRY_FREE, {"kind": "driver"})
	for r: Result in [source, staff, drivers]:
		if not r.is_ok:
			return r
	var hired := {}
	for e: Dictionary in events:
		if e["name"] in [TeamMarket.PERSON_HIRED, TeamMarket.PERSON_MOVED]:
			hired[e["payload"]["personId"]] = true
	return TeamMarket.replenish(section, slice, at, null if is_new else Replenish.count_free(staff.value, drivers.value, hired), source.value)


static func _generate(section: Dictionary, slice: Dictionary, at: Dictionary, random_factory: Callable) -> Result:
	var source := _source(section, random_factory)
	return source if not source.is_ok else TeamMarket.open(section, slice, at, source.value)


## Consulta que falha ou gerador indisponível recusa as propostas do instante com
## `calculation_failed`: a resposta nunca para o turno (B5).
## `rivals` = {teamId: situação}, do E3.
static func _answer(ctx: Dictionary, slice: Dictionary, at: Dictionary, random_factory: Callable, offers: Array, bidding: Result,
		rivals: Dictionary) -> Result:
	var section: Dictionary = ctx["section"]
	var career: Dictionary = ctx["career"]
	var player_id: String = career["team"]["id"]
	var money: Result = ctx["ask"].call(Queries.QRY_CAN_CHARGE, Queries.PROBE)
	var source := _source(section, random_factory)
	var answered: Result
	if not bidding.is_ok or not money.is_ok or not source.is_ok:
		answered = TeamMarket.answer(section, player_id, at, Resolution.all_refused(offers, Resolution.FAILED), {}, section["rng"])
	else:
		var people: Dictionary = bidding.value["people"]
		var context := {"at": at, "people": people, "lost": TeamMarket.lost_in(section, at),
				"teams": rivals.merged({player_id: Queries.player_team(career, money.value, bidding.value["vacancies"])})}
		var reasons := Resolution.resolve(offers, context, slice, source.value)
		answered = TeamMarket.answer(section, player_id, at, reasons, people, source.value.capture_state())
	return answered if not answered.is_ok else _finish(ctx, slice, at, random_factory, answered.value)


static func _offer(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	if ctx["career"]["team"] == null:
		return Queries.not_created()
	var payload: Dictionary = command.payload()
	if payload.has("role") and not Roster.is_role(payload["role"]):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_role", "field": "payload.role"})
	if payload.size() != OFFER_PAYLOAD.size() + (1 if payload.has("role") else 0) or not OFFER_PAYLOAD.keys().all(func(k: String) -> bool:
			return payload.has(k) and typeof(payload[k]) == OFFER_PAYLOAD[k]):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_payload", "field": "payload"})
	var bidding: Result = ctx["ask"].call(Queries.QRY_BIDDING, {"personIds": [payload["personId"]]})
	if not bidding.is_ok:
		return bidding
	var candidate: Dictionary = bidding.value["people"].get(payload["personId"], {})
	var career: Dictionary = ctx["career"]
	return _outcome(TeamMarket.send({"teamId": career["team"]["id"], "nextEntityId": career["nextEntitySequence"], "section": ctx["section"]},
			slice, ctx["time"].now_instant().value, payload.merged({"role": ""}), candidate, bidding.value["vacancies"]))


static func _source(section: Dictionary, random_factory: Callable) -> Result:
	var made: Variant = random_factory.call(section["rng"])
	if not Result.is_wellformed(made) or (made.is_ok and not made.value is RandomSourcePort):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "market_random_unavailable"})
	return made


static func _next_due(view: Dictionary, _query: RefCounted) -> Result:
	return Result.success(Section.next_due(view["section"], view["career"]))


## Efeito das regras puras no formato do núcleo.
static func _outcome(done: Result) -> Result:
	if not done.is_ok:
		return done
	return Result.success({"section": done.value["section"],
			"baseOps": done.value["newIds"].map(func(id_namespace: String) -> Dictionary: return {"op": "allocate_id", "namespace": id_namespace}),
			"events": done.value["events"].map(func(e: Dictionary) -> Dictionary: return {"type": PREFIX + e["name"], "payload": e["payload"]})})
