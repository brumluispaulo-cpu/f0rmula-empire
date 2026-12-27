extends RefCounted
## Módulo `market` (DEV-020, DEV-022 e DEV-023): mercado de profissionais e
## pilotos livres, jovens da academia, propostas do jogador e respostas. Aplica as regras puras de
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
## Contrato: CONTRATOS-TECNICOS §18.

const Result := preload("res://core/contracts/result.gd")
const RandomSourcePort := preload("res://core/contracts/ports/random_source_port.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const Section := preload("res://core/domain/market/market_section.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const TeamMarket := preload("res://core/domain/market/team_market.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")
const Queries := preload("res://modules/market/market_queries.gd")

const ID := "market"
const SECTION_VERSION := 3
const PREFIX := ID + "."
const EVT_TEAM_CREATED := "career.team_created"
const EVT_DUE := "calendar.due"
const CMD_OFFER := "market:offer"
const QRY_LIST := "market:list"
const QRY_OFFERS := "market:offers"
const QRY_QUOTE := "market:quote"
const QRY_NEXT_DUE := "market:next_due"
const DEPENDS_ON: Array[String] = ["economy", "people"]
const OFFER_PAYLOAD := {"personId": TYPE_STRING, "monthlyCents": TYPE_INT, "durationSeasons": TYPE_INT}


## `slice` é o recorte do catálogo (MarketSlice.build). `random_factory`:
## func(state: Dictionary) -> Result com um RandomSourcePort nesse estado.
static func descriptor(slice: Dictionary, random_factory: Callable) -> Dictionary:
	return {
		"moduleId": ID,
		"sectionVersion": SECTION_VERSION,
		"sectionMigrations": {1: _migrate_v1, 2: _migrate_v2},
		"validateSection": _validate_section.bind(slice),
		"validateRestored": _validate_restored,
		"initialSection": _initial_section,
		"commands": {CMD_OFFER: _offer.bind(slice)},
		"queries": {QRY_LIST: Queries.list, QRY_OFFERS: Queries.offers, QRY_QUOTE: Queries.quote.bind(slice), QRY_NEXT_DUE: _next_due},
		"publishes": TeamMarket.EVENTS.map(func(name: String) -> String: return PREFIX + name),
		"subscribes": {EVT_TEAM_CREATED: _on_team_created.bind(slice, random_factory), EVT_DUE: _on_due.bind(slice, random_factory)},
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
	var known: Result = view["ask"].call(Queries.QRY_HIRING, {"personIds": ids})
	if not known.is_ok or known.value["people"].has_all(ids):
		return known if not known.is_ok else Result.success(null)
	return Result.failure(Result.INVALID_STATE, {"reason": "market_offer_to_unknown_person", "field": ID})


# --- Eventos e comando ------------------------------------------------------

static func _on_team_created(ctx: Dictionary, _event: Dictionary, slice: Dictionary, random_factory: Callable) -> Result:
	return _generate(ctx["section"], slice, ctx["time"].now_instant().value, random_factory)


## Primeiro as respostas do instante, depois a geração que faltar (R8), que
## aproveita o vencimento de qualquer módulo (R2).
static func _on_due(ctx: Dictionary, event: Dictionary, slice: Dictionary, random_factory: Callable) -> Result:
	var due: Dictionary = event["payload"]
	var outcome := {"section": ctx["section"], "events": []}
	if due["items"].any(func(i: Dictionary) -> bool: return i["module"] == ID and i["key"] != Section.GENERATION_KEY):
		var answered := _respond(ctx, slice, due["at"], random_factory)
		if not answered.is_ok:
			return answered
		outcome = answered.value
	if outcome["section"]["youthsGenerated"]:
		return Result.success(outcome)
	var generated := _generate(outcome["section"], slice, due["at"], random_factory)
	if not generated.is_ok:
		return generated
	return Result.success(generated.value.merged({"events": outcome["events"] + generated.value["events"]}, true))


static func _generate(section: Dictionary, slice: Dictionary, at: Dictionary, random_factory: Callable) -> Result:
	var source := _source(section, random_factory)
	return source if not source.is_ok else _outcome(TeamMarket.open(section, slice, at, source.value))


## Consulta que falha ou gerador indisponível recusa as propostas do instante com
## `calculation_failed`: a resposta nunca para o turno (B5).
static func _respond(ctx: Dictionary, slice: Dictionary, at: Dictionary, random_factory: Callable) -> Result:
	var section: Dictionary = ctx["section"]
	var offers := TeamMarket.due_offers(section, at)
	var hiring: Result = ctx["ask"].call(Queries.QRY_HIRING, {"personIds": offers.map(func(o: Dictionary) -> String: return o["personId"])})
	var money: Result = ctx["ask"].call(Queries.QRY_CAN_CHARGE, Queries.PROBE)
	var source := _source(section, random_factory)
	if not hiring.is_ok or not money.is_ok or not source.is_ok:
		return _outcome(TeamMarket.answer(section, at, Resolution.all_refused(offers, Resolution.FAILED), {}, section["rng"]))
	var career: Dictionary = ctx["career"]
	var context := {"at": at, "people": hiring.value["people"], "teams": {career["team"]["id"]: {"freeCashCents": money.value["freeCashCents"],
			"freeMarginCents": money.value["freeMarginCents"], "reputationTenths": career["reputation"], "vacancies": hiring.value["vacancies"]}}}
	var reasons := Resolution.resolve(offers, context, slice, source.value)
	return _outcome(TeamMarket.answer(section, at, reasons, hiring.value["people"], source.value.capture_state()))


static func _offer(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	if ctx["career"]["team"] == null:
		return Queries.not_created()
	var payload: Dictionary = command.payload()
	if payload.has("role") and not Roster.is_role(payload["role"]):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_role", "field": "payload.role"})
	if payload.size() != OFFER_PAYLOAD.size() + (1 if payload.has("role") else 0) or not OFFER_PAYLOAD.keys().all(func(k: String) -> bool:
			return payload.has(k) and typeof(payload[k]) == OFFER_PAYLOAD[k]):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_payload", "field": "payload"})
	var hiring: Result = ctx["ask"].call(Queries.QRY_HIRING, {"personIds": [payload["personId"]]})
	if not hiring.is_ok:
		return hiring
	var candidate: Dictionary = hiring.value["people"].get(payload["personId"], {})
	var career: Dictionary = ctx["career"]
	return _outcome(TeamMarket.send({"teamId": career["team"]["id"], "nextEntityId": career["nextEntitySequence"], "section": ctx["section"]},
			slice, ctx["time"].now_instant().value, payload.merged({"role": ""}), candidate, hiring.value["vacancies"]))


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
