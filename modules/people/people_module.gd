extends RefCounted
## Módulo `people` (DEV-019, DEV-021 a DEV-024): dono de todas as pessoas da
## carreira, livres e contratadas, dos funcionários, dos pilotos, dos jovens e dos
## contratos. Aplica as regras puras de core/domain/people/. Dinheiro só por pedido ao
## `economy`.
##
## Seção: ver core/domain/people/people_section.gd. Quem cria pessoa e contratação é
## o `market`, por evento; as das rivais, já contratadas, vêm de `rivals`.
## Comando: terminate {contractId}.
## Assina market.people_generated {people, drivers, youths}, market.person_hired
## {personId, teamId, functionId, role, monthlyCents, durationSeasons, bandAtSend},
## academy.training_requested {personId, priorities, monthFractionBp},
## rivals.people_generated {people, drivers} e
## facilities.capacity_reduced, que recusa com `capacity_occupied` se sobrar
## gente sem vaga (desfaz a venda).
## Contrato: CONTRATOS-TECNICOS §18.

const Result := preload("res://core/contracts/result.gd")
const Section := preload("res://core/domain/people/people_section.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const TerminationDebt := preload("res://core/domain/people/termination_debt.gd")
const Queries := preload("res://modules/people/people_queries.gd")

const ID := "people"
const SECTION_VERSION := 4
const PREFIX := ID + "."
const EVT_GENERATED := "market.people_generated"
const EVT_HIRED := "market.person_hired"
const EVT_TRAINING := "academy.training_requested"
const EVT_RIVALS := "rivals.people_generated"
const EVT_CAPACITY := "facilities.capacity_reduced"
const CMD_TERMINATE := "people:terminate"
const QRY_DRIVERS := "people:drivers"
const QRY_TERMINATE_QUOTE := "people:terminate_quote"
const QRY_STAFF := "people:staff"
const QRY_CAPACITY := "people:capacity"
const QRY_PAYROLL := "people:payroll"
const QRY_FREE := "people:free"
const QRY_HIRING := "people:hiring"
const QRY_YOUTHS := "people:youths"
const QRY_IDENTIFY := "people:identify"
const QRY_HISTORY := "people:history"
const QRY_ROSTER := "people:roster"
const QRY_DRIVER_BANDS := "people:driver_bands"
## Só entre módulos: CareerSession.INTERNAL_QUERIES.
const QRY_ROSTERS := "people:team_rosters"
const DEPENDS_ON: Array[String] = ["economy", "facilities"]


## `slice` é o recorte do catálogo (PeopleSlice.build).
static func descriptor(slice: Dictionary) -> Dictionary:
	return {
		"moduleId": ID,
		"sectionVersion": SECTION_VERSION,
		"sectionMigrations": {1: _migrate_v1, 2: _migrate_v2, 3: _migrate_v3},
		"validateSection": _validate_section.bind(slice),
		"validateRestored": _validate_restored,
		"initialSection": _initial_section,
		"commands": {CMD_TERMINATE: _terminate.bind(slice)},
		"queries": {QRY_STAFF: Queries.staff.bind(slice), QRY_CAPACITY: Queries.capacity.bind(slice), QRY_PAYROLL: Queries.payroll.bind(slice),
				QRY_FREE: Queries.available.bind(slice), QRY_HIRING: Queries.hiring.bind(slice),
				QRY_DRIVERS: Queries.drivers.bind(slice), QRY_TERMINATE_QUOTE: Queries.terminate_quote.bind(slice),
				QRY_YOUTHS: Queries.youths.bind(slice), QRY_ROSTERS: Queries.team_rosters.bind(slice), QRY_IDENTIFY: Queries.identify,
				QRY_HISTORY: Queries.history, QRY_ROSTER: Queries.roster.bind(slice), QRY_DRIVER_BANDS: Queries.driver_bands.bind(slice)},
		"publishes": TeamPeople.EVENTS.map(func(name: String) -> String: return PREFIX + name),
		"subscribes": {EVT_GENERATED: _on_generated.bind(slice), EVT_HIRED: _on_hired.bind(slice), EVT_TRAINING: _on_training.bind(slice),
				EVT_RIVALS: _on_rivals_generated.bind(slice), EVT_CAPACITY: _on_capacity_reduced.bind(slice)},
		"dependsOn": DEPENDS_ON.duplicate(),
		"allocatesIds": true,
	}


## Carreira nova ou save anterior: ninguém. As pessoas chegam pelo `market`.
static func _initial_section(_view: Dictionary) -> Result:
	return Result.success(Section.empty())


static func _migrate_v1(data: Dictionary) -> Result:
	return Result.success(Section.migrate_v1(data))


static func _migrate_v2(data: Dictionary) -> Result:
	return Result.success(Section.migrate_v2(data))


static func _migrate_v3(data: Dictionary) -> Result:
	return Result.success(Section.migrate_v3(data))


static func _validate_section(data: Dictionary, view: Dictionary, slice: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	if career["team"] == null:
		return Result.success(null) if data == Section.empty() \
				else Result.failure(Result.INVALID_STATE, {"reason": "people_before_team", "field": ID})
	return Result.success(null) if Section.still_valid(data, career, view.get("approved")) else Section.check(data, career, slice)


## As obrigações do `people` contra a seção, ao abrir e ao salvar: as multas em
## aberto têm rescisão no histórico (DEV-021C §4.6), e nenhum contrato existe sem
## dinheiro por trás (DEV-026A §4.9), pois a contratação lança o salário no ato e,
## fora de dezembro, registra a folha até 31/12.
static func _validate_restored(view: Dictionary) -> Result:
	if view["career"]["team"] == null:
		return Result.success(null)
	var open: Result = view["ask"].call(Queries.QRY_OBLIGATIONS, {})
	if not open.is_ok:
		return open
	var reason := TerminationDebt.restored_problem(view["section"], open.value)
	if not reason.is_empty():
		return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": ID})
	return Section.check_salaries(view["section"], view["career"]["team"]["id"], view["career"]["finance"]["ledger"], open.value, ID)


static func _terminate(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	if ctx["career"]["team"] == null:
		return Queries.not_created()
	var payload: Dictionary = command.payload()
	if payload.keys() != ["contractId"] or typeof(payload["contractId"]) != TYPE_STRING:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_payload", "field": "payload"})
	return _outcome(TeamPeople.terminate(_team(ctx), slice, ctx["time"].now_instant().value, payload["contractId"]))


static func _on_generated(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	return _outcome(TeamPeople.receive(_team(ctx), slice, event["payload"]["people"], event["payload"]["drivers"], event["payload"]["youths"]))


static func _on_rivals_generated(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	return _outcome(TeamPeople.receive_rivals(_team(ctx), slice, ctx["time"].now_instant().value, event["payload"]["people"],
			event["payload"]["drivers"]))


static func _on_hired(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	return _outcome(TeamPeople.hire(_team(ctx), slice, ctx["time"].now_instant().value, event["payload"]))


static func _on_training(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	return _outcome(TeamPeople.train(_team(ctx), slice, ctx["career"], event["payload"]))


## A base já está com o nível reduzido quando o evento chega.
static func _on_capacity_reduced(ctx: Dictionary, _event: Dictionary, slice: Dictionary) -> Result:
	var room := TeamPeople.check_vacancies(_team(ctx), ctx["section"], slice, "capacity_occupied")
	return room if not room.is_ok else Result.success({"section": ctx["section"], "events": []})


static func _team(ctx: Dictionary) -> Dictionary:
	var career: Dictionary = ctx["career"]
	return {"teamId": career["team"]["id"], "categoryId": career["categoryId"], "facilities": career["facilities"], "nextEntityId": career["nextEntitySequence"],
			"section": ctx["section"]}


## Efeito das regras puras no formato do núcleo.
static func _outcome(done: Result) -> Result:
	if not done.is_ok:
		return done
	return Result.success({"section": done.value["section"],
			"baseOps": done.value["newIds"].map(func(id_namespace: String) -> Dictionary: return {"op": "allocate_id", "namespace": id_namespace}),
			"events": done.value["events"].map(func(e: Dictionary) -> Dictionary: return {"type": PREFIX + e["name"], "payload": e["payload"]})})
