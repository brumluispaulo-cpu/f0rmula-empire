extends RefCounted
## Módulo `rivals` (DEV-025A): as 41 equipes rivais — dinheiro, obrigações,
## patrocínios e instalações, com as regras e os números do jogador. As pessoas e os
## contratos delas ficam em `people`.
##
## Seção: ver core/domain/rivals/rivals_section.gd. Nascem quando a equipe do jogador
## é criada; em carreira salva antes, na 0h do dia seguinte. Vencimento de rival nunca
## para o turno nem publica evento, e nada delas passa pelo `economy` do jogador.
##
## Evento: rivals.people_generated {people, drivers}, pessoas já contratadas (valores
## internos: CareerSession.INTERNAL_EVENTS).

const Result := preload("res://core/contracts/result.gd")
const RandomSourcePort := preload("res://core/contracts/ports/random_source_port.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Section := preload("res://core/domain/rivals/rivals_section.gd")
const Generation := preload("res://core/domain/rivals/rival_generation.gd")
const RivalTeam := preload("res://core/domain/rivals/rival_team.gd")
const Queries := preload("res://modules/rivals/rivals_queries.gd")

const ID := "rivals"
const SECTION_VERSION := 1
const EVT_TEAM_CREATED := "career.team_created"
const EVT_DUE := "calendar.due"
const EVT_PEOPLE := ID + ".people_generated"
const QRY_TEAMS := "rivals:teams"
const QRY_TEAM := "rivals:team"
const QRY_NEXT_DUE := "rivals:next_due"
const DEPENDS_ON: Array[String] = ["people"]
## Única chave de vencimento: o nascimento ou o que vence nas equipes.
const DUE_KEY := ID


## `slice` é o recorte do catálogo (RivalSlice.build). `random_factory`:
## func(state: Dictionary) -> Result com um RandomSourcePort nesse estado.
static func descriptor(slice: Dictionary, random_factory: Callable) -> Dictionary:
	return {
		"moduleId": ID,
		"sectionVersion": SECTION_VERSION,
		"sectionMigrations": {},
		"validateSection": _validate_section.bind(slice),
		"validateRestored": _validate_restored.bind(slice),
		"initialSection": _initial_section,
		"commands": {},
		"queries": {QRY_TEAMS: Queries.teams.bind(slice), QRY_TEAM: Queries.team.bind(slice), QRY_NEXT_DUE: _next_due},
		"publishes": [EVT_PEOPLE],
		"subscribes": {EVT_TEAM_CREATED: _on_team_created.bind(slice, random_factory), EVT_DUE: _on_due.bind(slice, random_factory)},
		"dependsOn": DEPENDS_ON.duplicate(),
		"allocatesIds": true,
	}


static func _initial_section(view: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	return Result.success(Section.empty(career["careerId"]) if career["team"] == null else Section.for_existing(career))


static func _validate_section(data: Dictionary, view: Dictionary, slice: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	if career["team"] == null:
		return Result.success(null) if data == Section.empty(career["careerId"]) \
				else Result.failure(Result.INVALID_STATE, {"reason": "rivals_before_team", "field": ID})
	return Section.check(data, career, slice, view.get("approved"))


static func _validate_restored(view: Dictionary, slice: Dictionary) -> Result:
	if view["career"]["team"] == null:
		return Result.success(null)
	var rosters: Result = view["ask"].call(Queries.QRY_ROSTERS, {"teamIds": slice["byId"].keys()})
	if not rosters.is_ok:
		return rosters
	var reason := Section.rosters_problem(view["section"], rosters.value, SimDate.of(view["career"]).value, slice)
	return Result.success(null) if reason.is_empty() else Result.failure(Result.INVALID_STATE, {"reason": reason, "field": ID})


# --- Eventos ------------------------------------------------------------------

static func _on_team_created(ctx: Dictionary, _event: Dictionary, slice: Dictionary, random_factory: Callable) -> Result:
	return _birth(ctx, slice, ctx["time"].position().value, random_factory)


## Na posição de cada vencimento, processa todas as rivais que têm algo nela, em
## ordem de catálogo. Quem não tem continua o mesmo objeto (PERF-025).
static func _on_due(ctx: Dictionary, event: Dictionary, slice: Dictionary, random_factory: Callable) -> Result:
	var due: Dictionary = event["payload"]
	var section: Dictionary = ctx["section"]
	if not due["items"].any(func(i: Dictionary) -> bool: return i["module"] == ID):
		return Result.success({"section": section, "events": []})
	var now := SimInstant.position(due["at"], due["phase"])
	if section["bornsAt"] != null:
		return _birth(ctx, slice, now, random_factory)
	var teams: Array = section["teams"].duplicate()
	var new_ids: Array = []
	for i in teams.size():
		var position := RivalTeam.next_position(teams[i])
		if position.is_empty() or SimInstant.compare_positions(position, now) != 0:
			continue
		var done := RivalTeam.process(RivalTeam.cursor(teams[i], ctx["career"]["nextEntitySequence"] + new_ids.size()), slice["rules"], now)
		if not done.is_ok:
			return done
		teams[i] = done.value["team"]
		new_ids += done.value["newIds"]
	return _outcome(section.merged({"teams": teams}, true), new_ids, [])


## Tudo ou nada: qualquer recusa desfaz a transação inteira.
static func _birth(ctx: Dictionary, slice: Dictionary, now: Dictionary, random_factory: Callable) -> Result:
	var section: Dictionary = ctx["section"]
	if not section["teams"].is_empty():
		return Result.failure(Result.INVALID_STATE, {"reason": "rivals_already_generated", "field": ID})
	var source: Variant = random_factory.call(section["rng"])
	if not Result.is_wellformed(source) or (source.is_ok and not source.value is RandomSourcePort):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "rivals_random_unavailable"})
	if not source.is_ok:
		return source
	var made := Generation.generate(slice, now, ctx["career"]["nextEntitySequence"], source.value)
	if not made.is_ok:
		return made
	return _outcome({"teams": made.value["teams"], "rng": source.value.capture_state(), "bornAt": now["instant"], "bornsAt": null},
			made.value["newIds"], [{"type": EVT_PEOPLE, "payload": {"people": made.value["people"], "drivers": made.value["drivers"]}}])


static func _next_due(view: Dictionary, _query: RefCounted) -> Result:
	var first := Section.next_position(view["section"])
	if first.is_empty() or view["career"]["endedAt"] != null:
		return Result.success(null)
	return Result.success({"at": first["instant"], "phase": first["phase"], "items": [{"key": DUE_KEY, "mandatory": false}]})


static func _outcome(section: Dictionary, new_ids: Array, events: Array) -> Result:
	return Result.success({"section": section, "events": events,
			"baseOps": new_ids.map(func(id_namespace: String) -> Dictionary: return {"op": "allocate_id", "namespace": id_namespace})})
