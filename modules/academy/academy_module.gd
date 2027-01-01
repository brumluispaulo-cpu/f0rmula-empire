extends RefCounted
## Módulo `academy` (DEV-023+024): financiamento dos jovens pilotos da equipe do
## jogador, atributos prioritários, pedido mensal de treino, filtro e lista de
## observação. Aplica as regras puras de core/domain/academy/. Os jovens são do
## `people`; dinheiro só por pedido ao `economy`.
##
## Seção: ver core/domain/academy/academy_section.gd.
## Comandos: fund {personId, priorities}, set_priorities {personId, priorities},
##   end_funding {personId}, set_filter {minimums}, watch {personId} e unwatch {personId}.
## Publica, além dos pedidos ao `economy` (CONTRATOS §14.1), academy.training_requested
##   {personId, priorities, monthFractionBp}, interno: o `people` treina o jovem.
## Assina market.person_hired, que encerra o financiamento de quem assinou, e
##   facilities.capacity_reduced, que recusa com `capacity_occupied` se sobrar
##   jovem financiado sem vaga.
## Contrato: CONTRATOS-TECNICOS §19.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const Section := preload("res://core/domain/academy/academy_section.gd")
const Fees := preload("res://core/domain/academy/academy_fees.gd")
const TeamAcademy := preload("res://core/domain/academy/team_academy.gd")
const Queries := preload("res://modules/academy/academy_queries.gd")

const ID := "academy"
const SECTION_VERSION := 1
const PREFIX := ID + "."
const EVT_DUE := "calendar.due"
const EVT_HIRED := "market.person_hired"
const EVT_CAPACITY := "facilities.capacity_reduced"
const CMD_FUND := "academy:fund"
const CMD_PRIORITIES := "academy:set_priorities"
const CMD_END := "academy:end_funding"
const CMD_FILTER := "academy:set_filter"
const CMD_WATCH := "academy:watch"
const CMD_UNWATCH := "academy:unwatch"
const QRY_LIST := "academy:list"
const QRY_FILTER := "academy:filter"
const QRY_CAPACITY := "academy:capacity"
const QRY_QUOTE := "academy:quote"
const QRY_NEXT_DUE := "academy:next_due"
const DEPENDS_ON: Array[String] = ["economy", "facilities", "people"]
const _PERSON := {"personId": TYPE_STRING}
const _PERSON_PRIORITIES := {"personId": TYPE_STRING, "priorities": TYPE_ARRAY}
const _MINIMUMS := {"minimums": TYPE_ARRAY}


## `slice` é o recorte do catálogo (AcademySlice.build).
static func descriptor(slice: Dictionary) -> Dictionary:
	return {
		"moduleId": ID,
		"sectionVersion": SECTION_VERSION,
		"sectionMigrations": {},
		"validateSection": _validate_section.bind(slice),
		"validateRestored": _validate_restored,
		"initialSection": _initial_section,
		"commands": {CMD_FUND: _fund.bind(slice), CMD_PRIORITIES: _set_priorities.bind(slice), CMD_END: _end_funding,
				CMD_FILTER: _set_filter.bind(slice), CMD_WATCH: _watch.bind(slice), CMD_UNWATCH: _unwatch},
		"queries": {QRY_LIST: Queries.list.bind(slice), QRY_CAPACITY: Queries.capacity.bind(slice), QRY_QUOTE: Queries.quote.bind(slice),
				QRY_FILTER: Queries.filter.bind(slice), QRY_NEXT_DUE: _next_due},
		"publishes": TeamAcademy.EVENTS.map(func(name: String) -> String: return PREFIX + name),
		"subscribes": {EVT_DUE: _on_due, EVT_HIRED: _on_hired, EVT_CAPACITY: _on_capacity_reduced.bind(slice)},
		"dependsOn": DEPENDS_ON.duplicate(),
		"allocatesIds": true,
	}


# --- Seção ------------------------------------------------------------------

static func _initial_section(view: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	var today: Dictionary = SimDate.of(career).value
	return Result.success(Section.empty(today) if career["team"] == null else Section.for_existing(today))


static func _validate_section(data: Dictionary, view: Dictionary, slice: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	if career["team"] == null:
		return Result.success(null) if data == Section.empty(SimDate.of(career).value) \
				else Result.failure(Result.INVALID_STATE, {"reason": "academy_before_team", "field": ID})
	return Section.check(data, career, slice)


## O que a seção não prova sozinha (C17): quem ela cita é jovem, e cada
## financiamento tem as mensalidades que faltam, nem mais nem menos.
static func _validate_restored(view: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	if career["team"] == null:
		return Result.success(null)
	var youths: Result = view["ask"].call(Queries.QRY_YOUTHS, {})
	var obligations: Result = view["ask"].call(Queries.QRY_OBLIGATIONS, {})
	for r: Result in [youths, obligations]:
		if not r.is_ok:
			return r
	var section: Dictionary = view["section"]
	var known := {}
	for y: Dictionary in youths.value:
		known[y["personId"]] = true
	var cited: Array = section["fundings"].map(func(f: Dictionary) -> String: return f["personId"]) + section["watchlist"]
	var reason := "" if known.has_all(cited) else "academy_person_not_youth"
	if reason.is_empty():
		reason = Fees.restored_problem(section, obligations.value, SimDate.of(career).value, career["nextEntitySequence"])
	return Result.success(null) if reason.is_empty() else Result.failure(Result.INVALID_STATE, {"reason": reason, "field": ID})


# --- Comandos ---------------------------------------------------------------

static func _fund(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	var payload: Dictionary = command.payload()
	var youth := _requested_youth(ctx, payload, _PERSON_PRIORITIES)
	if not youth.is_ok:
		return youth
	var now: Dictionary = ctx["time"].now_instant().value
	var cost := Queries.cost(ctx["ask"], slice, now)
	if not cost.is_ok:
		return cost
	return _outcome(TeamAcademy.fund(_team(ctx), slice, now, youth.value, payload["priorities"], cost.value["terms"], cost.value["problem"]))


static func _set_priorities(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	var payload: Dictionary = command.payload()
	var ready := _ready(ctx, payload, _PERSON_PRIORITIES)
	return ready if not ready.is_ok else _outcome(TeamAcademy.set_priorities(ctx["section"], slice, payload["personId"], payload["priorities"]))


static func _end_funding(ctx: Dictionary, command: RefCounted) -> Result:
	var ready := _ready(ctx, command.payload(), _PERSON)
	return ready if not ready.is_ok else _outcome(TeamAcademy.end_funding(ctx["section"], command.payload()["personId"]))


static func _set_filter(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	var ready := _ready(ctx, command.payload(), _MINIMUMS)
	return ready if not ready.is_ok else _outcome(TeamAcademy.set_filter(ctx["section"], slice, command.payload()["minimums"]))


static func _watch(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	var youth := _requested_youth(ctx, command.payload(), _PERSON)
	return youth if not youth.is_ok else _outcome(TeamAcademy.watch(ctx["section"], slice, youth.value))


static func _unwatch(ctx: Dictionary, command: RefCounted) -> Result:
	var ready := _ready(ctx, command.payload(), _PERSON)
	return ready if not ready.is_ok else _outcome(TeamAcademy.unwatch(ctx["section"], command.payload()["personId"]))


## A linha do jovem do pedido, {} se a pessoa não é um.
static func _requested_youth(ctx: Dictionary, payload: Dictionary, keys: Dictionary) -> Result:
	var ready := _ready(ctx, payload, keys)
	return ready if not ready.is_ok else Queries.youth(ctx["ask"], payload["personId"])


static func _ready(ctx: Dictionary, payload: Dictionary, keys: Dictionary) -> Result:
	if ctx["career"]["team"] == null:
		return Queries.not_created()
	if payload.size() != keys.size() or not keys.keys().all(func(k: String) -> bool: return payload.has(k) and typeof(payload[k]) == keys[k]):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_payload", "field": "payload"})
	return Result.success(null)


# --- Eventos ----------------------------------------------------------------

static func _on_due(ctx: Dictionary, event: Dictionary) -> Result:
	var due: Dictionary = event["payload"]
	if not due["items"].any(func(i: Dictionary) -> bool: return i["module"] == ID):
		return Result.success({"section": ctx["section"], "events": []})
	var open := {}
	if not ctx["section"]["fundings"].is_empty():
		var obligations: Result = ctx["ask"].call(Queries.QRY_OBLIGATIONS, {})
		if not obligations.is_ok:
			return obligations
		open = Fees.open_months(obligations.value)
	return _outcome(TeamAcademy.evolve(ctx["section"], due["at"], open))


static func _on_hired(ctx: Dictionary, event: Dictionary) -> Result:
	return _outcome(TeamAcademy.leave(ctx["section"], event["payload"]["personId"]))


## A base já está com o nível reduzido quando o evento chega.
static func _on_capacity_reduced(ctx: Dictionary, _event: Dictionary, slice: Dictionary) -> Result:
	var room := TeamAcademy.check_capacity(ctx["section"], ctx["career"]["facilities"], slice)
	return room if not room.is_ok else Result.success({"section": ctx["section"], "events": []})


static func _next_due(view: Dictionary, _query: RefCounted) -> Result:
	return Result.success(Section.next_due(view["section"]) if view["career"]["team"] != null else null)


static func _team(ctx: Dictionary) -> Dictionary:
	return {"facilities": ctx["career"]["facilities"], "nextEntityId": ctx["career"]["nextEntitySequence"], "section": ctx["section"]}


## Efeito das regras puras no formato do núcleo.
static func _outcome(done: Result) -> Result:
	if not done.is_ok:
		return done
	return Result.success({"section": done.value["section"],
			"baseOps": done.value["newIds"].map(func(id_namespace: String) -> Dictionary: return {"op": "allocate_id", "namespace": id_namespace}),
			"events": done.value["events"].map(func(e: Dictionary) -> Dictionary: return {"type": PREFIX + e["name"], "payload": e["payload"]})})
