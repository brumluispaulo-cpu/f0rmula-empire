extends RefCounted
## Regras do mercado de uma carreira (DEV-020 §4.4 e §4.5): gerar os livres,
## enviar proposta, aplicar as respostas e, desde a DEV-025B, repor os livres e avisar o
## jogador de quem saiu. Puras, iguais para o jogador e para as rivais.
##
## Sucesso: {section, newIds, events: [{name, payload}]}.

const Result := preload("res://core/contracts/result.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const MonthStart := preload("res://core/domain/time/month_start.gd")
const PayrollSchedule := preload("res://core/domain/people/payroll_schedule.gd")
const Section := preload("res://core/domain/market/market_section.gd")
const YouthGeneration := preload("res://core/domain/market/youth_generation.gd")
const DriverGeneration := preload("res://core/domain/market/driver_generation.gd")
const Generation := preload("res://core/domain/market/market_generation.gd")
const Replenish := preload("res://core/domain/market/market_replenish.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")

const PEOPLE_GENERATED := "people_generated"
const OFFER_SENT := "offer_sent"
const PERSON_HIRED := "person_hired"
## Internos (DEV-025B §4.6): a reposição, o pedido de dados às rivais (E2) e a
## contratação de que uma rival participa (E4).
const PEOPLE_REPLENISHED := "people_replenished"
const ANSWERS_DUE := "answers_due"
const PERSON_MOVED := "person_moved"
const EVENTS: Array[String] = [PEOPLE_GENERATED, OFFER_SENT, PERSON_HIRED, PEOPLE_REPLENISHED, ANSWERS_DUE, PERSON_MOVED]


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
			"generatesAt": null, "driversGenerated": true, "youthsGenerated": true,
			"nextReplenishAt": MonthStart.after(at) if is_first else section["nextReplenishAt"]}, true),
			[{"name": PEOPLE_GENERATED, "payload": {"people": people.value, "drivers": drivers.value,
					"youths": youths.value}}])


## `request` = {personId, role, monthlyCents, durationSeasons}; `candidate` é a
## pessoa segundo `people:bidding`, {} se não existe; `vacancies`, as vagas livres
## por grupo. `team` = {teamId, nextEntityId, section}. Quem tem contrato em outra equipe
## também recebe proposta, menos se ela já perdeu alguém no mês da resposta (DEV-025B).
static func send(team: Dictionary, slice: Dictionary, now: Dictionary, request: Dictionary, candidate: Dictionary, vacancies: Dictionary) -> Result:
	var section: Dictionary = team["section"]
	if candidate.is_empty():
		return _refuse(Result.INVALID_ARGUMENT, "person_not_found", "payload.personId")
	if candidate.get("underage", false):
		return _refuse(Result.INVALID_STATE, Resolution.UNDERAGE, "payload.personId")
	var terms := Resolution.terms_of(candidate, request["role"])
	if terms.is_empty():
		return _refuse(Result.INVALID_ARGUMENT, "invalid_role", "payload.role")
	var current: Variant = candidate.get("contract")
	var from: Variant = null if current == null else current["teamId"]
	if from == team["teamId"] or (from == null and not candidate["free"]):
		return _refuse(Result.INVALID_STATE, Resolution.UNAVAILABLE, "payload.personId")
	if lost_in(section, Section.next_day(now)).has(from):
		return _refuse(Result.INVALID_STATE, Resolution.LOSS_LIMIT, "payload.personId")
	if section["offers"].any(func(o: Dictionary) -> bool: return o["personId"] == request["personId"] and o["teamId"] == team["teamId"]):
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
			Section.BAND: candidate.get("band"), Section.FROM: from, Section.PRIORITY: null,
			"monthlyCents": request["monthlyCents"], "durationSeasons": request["durationSeasons"], "sentAt": now.duplicate(), "respondsAt": responds_at}
	return _effect(section.merged({"offers": section["offers"] + [offer]}, true), [{"name": OFFER_SENT, "payload": {"offerId": offer["id"],
			"personId": offer["personId"], "role": offer["role"], "monthlyCents": offer["monthlyCents"], "durationSeasons": offer["durationSeasons"],
			"respondsAt": responds_at.duplicate()}}], [Section.OFFER])


## As propostas do mês das rivais, na ordem recebida (E1), pelas mesmas regras. A que
## não passa é cancelada, nunca trocada (IA-001). Vagas e caixa a rival já conferiu e
## são conferidos de novo na resposta. Não publica `offer_sent`: o jogador não vê quem
## mais disputa.
static func send_all(section: Dictionary, next_entity: int, slice: Dictionary, now: Dictionary, requests: Array, people: Dictionary) -> Result:
	var next := section
	var new_ids: Array = []
	for r: Dictionary in requests:
		var person: Dictionary = people.get(r["personId"], {})
		if person.is_empty() or _origin(person) != r[Section.FROM]:
			continue
		var group: String = Resolution.terms_of(person, r["role"]).get("groupId", "")
		var sent := send({"teamId": r["teamId"], "nextEntityId": next_entity + new_ids.size(), "section": next}, slice, now, r, person, {group: 1})
		if sent.is_ok:
			next = sent.value["section"]
			new_ids.append_array(sent.value["newIds"])
	return _effect(next, [], new_ids)


static func _origin(person: Dictionary) -> Variant:
	return null if person.get("contract") == null else person["contract"]["teamId"]


## {teamId: true} de quem perdeu alguém no mês de `at`.
static func lost_in(section: Dictionary, at: Dictionary) -> Dictionary:
	var out := {}
	for l: Dictionary in section["losses"]:
		if MonthStart.same_month(l["at"], at):
			out[l["teamId"]] = true
	return out


## {proponents, origins}: as rivais que participam das respostas do instante, como
## proponente ou como equipe atual da pessoa, sem repetir e em ordem de proposta. Sem
## nenhuma, o mercado responde sozinho (§4.6).
static func rivals_in(offers: Array, people: Dictionary, player_id: String) -> Dictionary:
	var proponents := {}
	var origins := {}
	for o: Dictionary in offers:
		var from: Variant = _origin(people.get(o["personId"], {}))
		if o["teamId"] != player_id:
			proponents[o["teamId"]] = true
		if from != null and from != player_id:
			origins[from] = true
	return {"proponents": proponents.keys(), "origins": origins.keys()}


static func due_offers(section: Dictionary, at: Dictionary) -> Array:
	return section["offers"].filter(func(o: Dictionary) -> bool: return SimInstant.equals(o["respondsAt"], at))


## `reasons` = {offerId: motivo} de offer_resolution.gd; `people`, os candidatos
## de `people:bidding`; `rng` é o estado do gerador depois da resolução. A
## resposta ao jogador substitui a anterior da pessoa; a de uma rival não fica. Quem muda
## de equipe conta como perda da anterior e, se ela é a do jogador, vira aviso.
static func answer(section: Dictionary, player_id: String, at: Dictionary, reasons: Dictionary, people: Dictionary, rng: Dictionary) -> Result:
	var by_person := {}
	for a: Dictionary in section["answers"]:
		by_person[a["personId"]] = a
	var hired: Array = []
	for o: Dictionary in section["offers"]:
		if not reasons.has(o["id"]):
			continue
		if reasons[o["id"]] == Resolution.ACCEPTED:
			hired.append(o)
		if o["teamId"] != player_id:
			continue
		by_person[o["personId"]] = {"personId": o["personId"], "offerId": o["id"], "role": o["role"], "monthlyCents": o["monthlyCents"],
				"durationSeasons": o["durationSeasons"], "answeredAt": at.duplicate(), "reason": reasons[o["id"]]}
	var answers := by_person.values()
	answers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return Allocator.entity_number(a["personId"], Section.PERSON) < Allocator.entity_number(b["personId"], Section.PERSON))
	var losses: Array = []
	var notices: Array = []
	for o: Dictionary in hired:
		var from: Variant = _origin(people[o["personId"]])
		if from != null:
			losses.append({"teamId": from, "personId": o["personId"], "at": at.duplicate()})
		if from == player_id:
			notices.append({"kind": Section.PERSON_LOST, "personId": o["personId"], "teamId": o["teamId"],
					"amountCents": people[o["personId"]]["contract"]["feeCents"], "dueAt": Section.notice_instant(at), "done": false})
	var kept := section if losses.is_empty() else this_month(section, at)
	var next := kept.merged({"answers": answers, "rng": rng, "losses": kept["losses"] + losses, "notices": kept["notices"] + notices,
			"offers": section["offers"].filter(func(o: Dictionary) -> bool: return not reasons.has(o["id"]))}, true)
	return _effect(next, hired.map(func(o: Dictionary) -> Dictionary: return _hiring_event(o, people[o["personId"]], player_id)))


## Com uma rival numa das pontas sai o evento interno, que leva os dados dela; sem, o
## de sempre (C2).
static func _hiring_event(o: Dictionary, person: Dictionary, player_id: String) -> Dictionary:
	var terms := {"personId": o["personId"], "functionId": person["functionId"], "role": o["role"], "monthlyCents": o["monthlyCents"],
			"durationSeasons": o["durationSeasons"], "bandAtSend": o[Section.BAND]}
	var from: Variant = _origin(person)
	if o["teamId"] == player_id and from == null:
		return {"name": PERSON_HIRED, "payload": terms.merged({"teamId": o["teamId"]})}
	return {"name": PERSON_MOVED, "payload": terms.merged({"fromTeamId": from, "toTeamId": o["teamId"],
			"contractId": null if from == null else person["contract"]["contractId"], "feeCents": 0 if from == null else person["contract"]["feeCents"]})}


## Sem as perdas e os avisos de meses anteriores ao de `at`.
static func this_month(section: Dictionary, at: Dictionary) -> Dictionary:
	return section.merged({"losses": section["losses"].filter(func(l: Dictionary) -> bool: return MonthStart.same_month(l["at"], at)),
			"notices": section["notices"].filter(func(n: Dictionary) -> bool: return MonthStart.same_month(n["dueAt"], at))}, true)


## Os avisos que vencem em `at` foram dados.
static func deliver_notices(section: Dictionary, at: Dictionary) -> Dictionary:
	if not section["notices"].any(func(n: Dictionary) -> bool: return not n["done"] and SimInstant.equals(n["dueAt"], at)):
		return section
	return section.merged({"notices": section["notices"].map(func(n: Dictionary) -> Dictionary:
		return n.merged({"done": true}, true) if SimInstant.equals(n["dueAt"], at) else n)}, true)


## A reposição do dia 1, depois das respostas do instante (R-08). `free` vem de
## market_replenish.gd; null se o mercado acabou de ser gerado e nada falta.
static func replenish(section: Dictionary, slice: Dictionary, at: Dictionary, free: Variant, source: RefCounted) -> Result:
	var next := this_month(section, at).merged({"nextReplenishAt": MonthStart.after(at)}, true)
	if free == null:
		return _effect(next, [])
	var made := Replenish.generate(slice, free, at, source)
	if not made.is_ok:
		return made
	next["rng"] = source.capture_state()
	var nobody: bool = made.value["people"].is_empty() and made.value["drivers"].is_empty()
	return _effect(next, [] if nobody else [{"name": PEOPLE_REPLENISHED, "payload": made.value}])


static func _effect(section: Dictionary, events: Array, new_ids: Array = []) -> Result:
	return Result.success({"section": section, "newIds": new_ids, "events": events})


static func _refuse(code: String, reason: String, field: String) -> Result:
	return Result.failure(code, {"reason": reason, "field": field})
