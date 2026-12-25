extends RefCounted
## Módulo `people` (DEV-019): dono de todas as pessoas da carreira, livres e
## contratadas, dos funcionários e dos contratos deles. Aplica as regras puras
## de core/domain/people/. Dinheiro só por pedido ao `economy`.
##
## Seção: ver core/domain/people/people_section.gd. Sem comandos: quem cria
## pessoa e contratação é o `market`, por evento.
## Assina market.people_generated {people}, market.person_hired {personId,
## teamId, functionId, monthlyCents, durationSeasons} e
## facilities.capacity_reduced, que recusa com `capacity_occupied` se sobrar
## gente sem vaga (desfaz a venda).
## Contrato: CONTRATOS-TECNICOS §18.

const Result := preload("res://core/contracts/result.gd")
const Section := preload("res://core/domain/people/people_section.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const Queries := preload("res://modules/people/people_queries.gd")

const ID := "people"
const SECTION_VERSION := 1
const PREFIX := ID + "."
const EVT_GENERATED := "market.people_generated"
const EVT_HIRED := "market.person_hired"
const EVT_CAPACITY := "facilities.capacity_reduced"
const QRY_STAFF := "people:staff"
const QRY_CAPACITY := "people:capacity"
const QRY_PAYROLL := "people:payroll"
const QRY_FREE := "people:free"
const QRY_HIRING := "people:hiring"
const DEPENDS_ON: Array[String] = ["economy", "facilities"]


## `slice` é o recorte do catálogo (PeopleSlice.build).
static func descriptor(slice: Dictionary) -> Dictionary:
	return {
		"moduleId": ID,
		"sectionVersion": SECTION_VERSION,
		"sectionMigrations": {},
		"validateSection": _validate_section.bind(slice),
		"initialSection": _initial_section,
		"commands": {},
		"queries": {QRY_STAFF: Queries.staff.bind(slice), QRY_CAPACITY: Queries.capacity.bind(slice), QRY_PAYROLL: Queries.payroll.bind(slice),
				QRY_FREE: Queries.available.bind(slice), QRY_HIRING: Queries.hiring.bind(slice)},
		"publishes": TeamPeople.EVENTS.map(func(name: String) -> String: return PREFIX + name),
		"subscribes": {EVT_GENERATED: _on_generated.bind(slice), EVT_HIRED: _on_hired.bind(slice), EVT_CAPACITY: _on_capacity_reduced.bind(slice)},
		"dependsOn": DEPENDS_ON.duplicate(),
		"allocatesIds": true,
	}


## Carreira nova ou save anterior: ninguém. As pessoas chegam pelo `market`.
static func _initial_section(_view: Dictionary) -> Result:
	return Result.success(Section.empty())


static func _validate_section(data: Dictionary, view: Dictionary, slice: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	if career["team"] == null:
		return Result.success(null) if data == Section.empty() \
				else Result.failure(Result.INVALID_STATE, {"reason": "people_before_team", "field": ID})
	return Section.check(data, career, slice)


static func _on_generated(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	return _outcome(TeamPeople.receive(_team(ctx), slice, event["payload"]["people"]))


static func _on_hired(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	return _outcome(TeamPeople.hire(_team(ctx), slice, ctx["time"].now_instant().value, event["payload"]))


## A base já está com o nível reduzido quando o evento chega.
static func _on_capacity_reduced(ctx: Dictionary, _event: Dictionary, slice: Dictionary) -> Result:
	var room := TeamPeople.check_vacancies(ctx["career"]["facilities"], ctx["section"], slice, "capacity_occupied")
	return room if not room.is_ok else Result.success({"section": ctx["section"], "events": []})


static func _team(ctx: Dictionary) -> Dictionary:
	var career: Dictionary = ctx["career"]
	return {"teamId": career["team"]["id"], "facilities": career["facilities"], "nextEntityId": career["nextEntitySequence"],
			"section": ctx["section"]}


## Efeito das regras puras no formato do núcleo.
static func _outcome(done: Result) -> Result:
	if not done.is_ok:
		return done
	return Result.success({"section": done.value["section"],
			"baseOps": done.value["newIds"].map(func(id_namespace: String) -> Dictionary: return {"op": "allocate_id", "namespace": id_namespace}),
			"events": done.value["events"].map(func(e: Dictionary) -> Dictionary: return {"type": PREFIX + e["name"], "payload": e["payload"]})})
