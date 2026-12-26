extends RefCounted
## Regras do mercado de uma carreira (DEV-020 §4.4 e §4.5): gerar os livres,
## enviar proposta e aplicar as respostas. Puras.
##
## Sucesso: {section, newIds, events: [{name, payload}]}.

const Result := preload("res://core/contracts/result.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const PayrollSchedule := preload("res://core/domain/people/payroll_schedule.gd")
const Section := preload("res://core/domain/market/market_section.gd")
const YouthGeneration := preload("res://core/domain/market/youth_generation.gd")
const DriverGeneration := preload("res://core/domain/market/driver_generation.gd")
const Generation := preload("res://core/domain/market/market_generation.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")

const PEOPLE_GENERATED := "people_generated"
const OFFER_SENT := "offer_sent"
const PERSON_HIRED := "person_hired"
const EVENTS: Array[String] = [PEOPLE_GENERATED, OFFER_SENT, PERSON_HIRED]


## Gera o que ainda falta, uma vez por carreira e no mesmo fluxo: funcionários,
## pilotos e jovens, nesta ordem. Num save anterior falta só o fim da lista.
## `source` é o gerador do mercado, já no estado da seção.
static func open(section: Dictionary, slice: Dictionary, at: Dictionary, source: RefCounted) -> Result:
	if section["youthsGenerated"]:
		return _refuse(Result.INVALID_STATE, "market_already_generated", "youthsGenerated")
	var is_first: bool = section["generatedAt"] == null
	var people := Generation.generate(slice, at, source) if is_first else Result.success([])
	if not people.is_ok:
		return people
	var drivers := DriverGeneration.generate(slice, at, source) if not section["driversGenerated"] else Result.success([])
	if not drivers.is_ok:
		return drivers
	var youths := YouthGeneration.generate(slice, at, source)
	if not youths.is_ok:
		return youths
	return _effect(section.merged({"rng": source.capture_state(), "generatedAt": at.duplicate() if is_first else section["generatedAt"],
			"generatesAt": null, "driversGenerated": true, "youthsGenerated": true}, true),
			[{"name": PEOPLE_GENERATED, "payload": {"people": people.value, "drivers": drivers.value,
					"youths": youths.value}}])


## `request` = {personId, role, monthlyCents, durationSeasons}; `candidate` é a
## pessoa segundo `people:hiring`, {} se não existe; `vacancies`, as vagas livres
## por grupo. `team` = {teamId, nextEntityId, section}.
static func send(team: Dictionary, slice: Dictionary, now: Dictionary, request: Dictionary, candidate: Dictionary, vacancies: Dictionary) -> Result:
	var section: Dictionary = team["section"]
	if candidate.is_empty():
		return _refuse(Result.INVALID_ARGUMENT, "person_not_found", "payload.personId")
	if candidate.get("underage", false):
		return _refuse(Result.INVALID_STATE, Resolution.UNDERAGE, "payload.personId")
	var terms := Resolution.terms_of(candidate, request["role"])
	if terms.is_empty():
		return _refuse(Result.INVALID_ARGUMENT, "invalid_role", "payload.role")
	if not candidate["free"]:
		return _refuse(Result.INVALID_STATE, Resolution.UNAVAILABLE, "payload.personId")
	if section["offers"].any(func(o: Dictionary) -> bool: return o["personId"] == request["personId"]):
		return _refuse(Result.INVALID_STATE, "offer_already_pending", "payload.personId")
	if request["durationSeasons"] < slice["minSeasons"] or request["durationSeasons"] > slice["maxSeasons"]:
		return _refuse(Result.INVALID_ARGUMENT, "invalid_duration", "payload.durationSeasons")
	if request["monthlyCents"] <= 0:
		return _refuse(Result.INVALID_ARGUMENT, "amount_not_positive", "payload.monthlyCents")
	var responds_at := Section.next_day(now)
	var schedule := PayrollSchedule.of(candidate["kind"], request["monthlyCents"], responds_at)
	if not schedule.is_ok:
		return schedule
	if vacancies.get(terms["groupId"], 0) < 1:
		return _refuse(Result.INVALID_STATE, Resolution.no_room(request["role"]), "payload.personId")
	var id := Allocator.allocate(team["nextEntityId"], Section.OFFER)
	if not id.is_ok:
		return id
	var offer := {"id": id.value["id"], "teamId": team["teamId"], "personId": request["personId"], "role": request["role"],
			Section.BAND: candidate.get("band"),
			"monthlyCents": request["monthlyCents"], "durationSeasons": request["durationSeasons"], "sentAt": now.duplicate(), "respondsAt": responds_at}
	return _effect(section.merged({"offers": section["offers"] + [offer]}, true), [{"name": OFFER_SENT, "payload": {"offerId": offer["id"],
			"personId": offer["personId"], "role": offer["role"], "monthlyCents": offer["monthlyCents"], "durationSeasons": offer["durationSeasons"],
			"respondsAt": responds_at.duplicate()}}], [Section.OFFER])


static func due_offers(section: Dictionary, at: Dictionary) -> Array:
	return section["offers"].filter(func(o: Dictionary) -> bool: return SimInstant.equals(o["respondsAt"], at))


## `reasons` = {offerId: motivo} de offer_resolution.gd; `people`, os candidatos
## de `people:hiring`; `rng` é o estado do gerador depois da resolução. A
## resposta substitui a anterior da pessoa.
static func answer(section: Dictionary, at: Dictionary, reasons: Dictionary, people: Dictionary, rng: Dictionary) -> Result:
	var by_person := {}
	for a: Dictionary in section["answers"]:
		by_person[a["personId"]] = a
	var hired: Array = []
	for o: Dictionary in section["offers"]:
		if not reasons.has(o["id"]):
			continue
		by_person[o["personId"]] = {"personId": o["personId"], "offerId": o["id"], "role": o["role"], "monthlyCents": o["monthlyCents"],
				"durationSeasons": o["durationSeasons"], "answeredAt": at.duplicate(), "reason": reasons[o["id"]]}
		if reasons[o["id"]] == Resolution.ACCEPTED:
			hired.append(o)
	var answers := by_person.values()
	answers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return Allocator.entity_number(a["personId"], Section.PERSON) < Allocator.entity_number(b["personId"], Section.PERSON))
	var next := section.merged({"answers": answers, "rng": rng,
			"offers": section["offers"].filter(func(o: Dictionary) -> bool: return not reasons.has(o["id"]))}, true)
	return _effect(next, hired.map(func(o: Dictionary) -> Dictionary: return {"name": PERSON_HIRED, "payload": {"personId": o["personId"],
			"teamId": o["teamId"], "functionId": people[o["personId"]]["functionId"], "role": o["role"], "monthlyCents": o["monthlyCents"],
			"durationSeasons": o["durationSeasons"], "bandAtSend": o[Section.BAND]}}))


static func _effect(section: Dictionary, events: Array, new_ids: Array = []) -> Result:
	return Result.success({"section": section, "newIds": new_ids, "events": events})


static func _refuse(code: String, reason: String, field: String) -> Result:
	return Result.failure(code, {"reason": reason, "field": field})
