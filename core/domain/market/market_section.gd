extends RefCounted
## Seção `market` do save (DEV-020 §4.1, DEV-022 §4.2, DEV-023 §4.2, DEV-025B §4.13): forma, ordem e coerência. Puro.
##
## {offers: propostas pendentes de todas as equipes, em ordem do ID; answers: a última
##  resposta por pessoa às do jogador, em ordem da pessoa (R2); rng: {schemaVersion, algorithm, state};
##  generatedAt, generatesAt: instante|null, dos funcionários; driversGenerated,
##  youthsGenerated; losses: quem cada equipe perdeu no mês; notices: avisos ao jogador;
##  nextReplenishAt: instante|null}
##   offer   {id, teamId, personId, role, bandAtSend, fromTeamId, priority, monthlyCents,
##           durationSeasons, sentAt, respondsAt}; `bandAtSend` é a faixa do jovem no envio,
##           null para os demais; `fromTeamId`, a equipe da pessoa no envio, null se livre;
##           `priority`, null até o segundo PR da DEV-025B
##   loss    {teamId, personId, at}
##   notice  {kind, personId, teamId: a rival, amountCents, dueAt, done}
##   answer  {personId, offerId, role, monthlyCents, durationSeasons, answeredAt, reason},
##           reason "" = aceita
## `role` é o papel do piloto, "" para funcionário.
## As pessoas ficam na seção `people`; aqui só os IDs delas.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const MonthStart := preload("res://core/domain/time/month_start.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const Stream := preload("res://core/domain/market/market_stream.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")

const OFFER := "market_offer"
const PERSON := "person"
const PHASE := "notice"
const GENERATION_KEY := "market_generation"
const REPLENISH_KEY := "market_replenish"
## O jogador perdeu alguém (DEV-025B §4.11). É o único aviso até o segundo PR.
const PERSON_LOST := "person_lost"
const KEYS := {"offers": TYPE_ARRAY, "answers": TYPE_ARRAY, "rng": TYPE_DICTIONARY, "generatedAt": TYPE_NIL, "generatesAt": TYPE_NIL,
		"driversGenerated": TYPE_BOOL, "youthsGenerated": TYPE_BOOL, "losses": TYPE_ARRAY, "notices": TYPE_ARRAY, "nextReplenishAt": TYPE_NIL}
const _TERMS := {"personId": TYPE_STRING, "role": TYPE_STRING, "monthlyCents": TYPE_INT, "durationSeasons": TYPE_INT}
const BAND := "bandAtSend"
const FROM := "fromTeamId"
const PRIORITY := "priority"
## Podem ser null: conferidos à parte.
const _OPTIONAL: Array[String] = [BAND, FROM, PRIORITY]
const OFFER_KEYS := {"id": TYPE_STRING, "teamId": TYPE_STRING, "sentAt": TYPE_DICTIONARY, "respondsAt": TYPE_DICTIONARY}
const ANSWER_KEYS := {"offerId": TYPE_STRING, "answeredAt": TYPE_DICTIONARY, "reason": TYPE_STRING}
const LOSS_KEYS := {"teamId": TYPE_STRING, "personId": TYPE_STRING, "at": TYPE_DICTIONARY}
const NOTICE_KEYS := {"kind": TYPE_STRING, "personId": TYPE_STRING, "teamId": TYPE_STRING, "amountCents": TYPE_INT, "dueAt": TYPE_DICTIONARY,
		"done": TYPE_BOOL}


## Rascunho sem equipe: nada agendado (R4).
static func empty(career_id: String) -> Dictionary:
	return {"offers": [], "answers": [], "rng": Stream.initial(career_id), "generatedAt": null, "generatesAt": null,
			"driversGenerated": false, "youthsGenerated": false, "losses": [], "notices": [], "nextReplenishAt": null}


## Seção da DEV-019+020: faltam os pilotos, e tudo que ela tem é de funcionário.
## Dado malformado segue adiante e é recusado na validação.
static func migrate_v1(data: Dictionary) -> Dictionary:
	var next := data.merged({"driversGenerated": false})
	for key: String in ["offers", "answers"]:
		if typeof(data.get(key)) == TYPE_ARRAY:
			next[key] = data[key].map(func(i: Variant) -> Variant: return i.merged({"role": ""}) if typeof(i) == TYPE_DICTIONARY else i)
	return next


## Seção da DEV-021+022: faltam os jovens, e nenhuma proposta é a um deles (D2).
static func migrate_v2(data: Dictionary) -> Dictionary:
	var next := data.merged({"youthsGenerated": false})
	if typeof(data.get("offers")) == TYPE_ARRAY:
		next["offers"] = data["offers"].map(func(o: Variant) -> Variant: return o.merged({BAND: null}) if typeof(o) == TYPE_DICTIONARY else o)
	return next


## Seção da DEV-025A: só o jogador tinha propostas, sempre a quem estava livre. A
## primeira reposição é no dia 1 seguinte.
static func migrate_v3(data: Dictionary, career: Dictionary) -> Dictionary:
	var next := data.merged({"losses": [], "notices": [],
			"nextReplenishAt": null if career["team"] == null else MonthStart.after(career)})
	if typeof(data.get("offers")) == TYPE_ARRAY:
		next["offers"] = data["offers"].map(func(o: Variant) -> Variant:
			return o.merged({FROM: null, PRIORITY: null}) if typeof(o) == TYPE_DICTIONARY else o)
	return next


## Carreira que já existia: gera no dia seguinte, se ainda for desta temporada (B3).
static func for_existing(career_id: String, today: Dictionary) -> Dictionary:
	var tomorrow := next_day(SimInstant.at_hour(today, 0))
	return empty(career_id).merged({"generatesAt": tomorrow if tomorrow["season"] == today["season"] else null,
			"nextReplenishAt": MonthStart.after(today)}, true)


## 0h do dia seguinte ao de `instant`.
static func next_day(instant: Dictionary) -> Dictionary:
	return SimInstant.add_hours(SimInstant.at_hour(instant, 0), SimInstant.HOURS_PER_DAY)


## Contrato de `<módulo>:next_due` (DEV-013): os itens da menor posição, em
## ordem do texto da chave. `career` é o estado-base. A geração que falta fica
## sempre para amanhã: acontece de fato no primeiro vencimento de qualquer módulo
## (R2), e este item só garante que haja um. Só o aviso ao jogador para o turno: uma
## proposta obrigatória revelaria que uma rival tentou (DEV-025B §4.11).
static func next_due(section: Dictionary, career: Dictionary) -> Variant:
	var by_key := {}
	if section["generatesAt"] != null:
		by_key[GENERATION_KEY] = section["generatesAt"]
	elif not section["youthsGenerated"] and career["team"] != null:
		var tomorrow := next_day(SimInstant.at_hour(career, 0))
		if tomorrow["season"] == career["season"]:
			by_key[GENERATION_KEY] = tomorrow
	for o: Dictionary in section["offers"]:
		by_key[o["id"]] = o["respondsAt"]
	if section["nextReplenishAt"] != null:
		by_key[REPLENISH_KEY] = section["nextReplenishAt"]
	var stops := {}
	for n: Dictionary in section["notices"]:
		if not n["done"]:
			var key := "%s:%s" % [n["kind"], n["personId"]]
			by_key[key] = n["dueAt"]
			stops[key] = true
	if by_key.is_empty():
		return null
	var first: Dictionary = by_key.values().reduce(func(a: Dictionary, b: Dictionary) -> Dictionary:
		return b if SimInstant.is_before(b, a) else a)
	var keys := by_key.keys().filter(func(k: String) -> bool: return SimInstant.equals(by_key[k], first))
	keys.sort()
	return {"at": first.duplicate(), "phase": PHASE, "items": keys.map(func(k: String) -> Dictionary: return {"key": k, "mandatory": stops.has(k)})}


## `career` é o estado-base, com a equipe criada.
static func check(data: Dictionary, career: Dictionary, slice: Dictionary) -> Result:
	if data.size() != KEYS.size() or not data.has_all(KEYS.keys()) \
			or ["offers", "answers", "rng", "driversGenerated", "youthsGenerated", "losses", "notices"].any(func(k: String) -> bool: return typeof(data[k]) != KEYS[k]):
		return _bad("market_section_shape")
	var rng := Stream.check(data["rng"])
	if not rng.is_ok:
		return _bad("market_rng_invalid")
	var today: Dictionary = SimDate.of(career).value
	var reason := _generation_problem(data, today)
	if reason.is_empty():
		reason = _offers_problem(data["offers"], career, today, slice)
	if reason.is_empty():
		reason = _answers_problem(data["answers"], career, today, slice)
	if reason.is_empty():
		reason = _losses_problem(data["losses"], career, today, slice)
	if reason.is_empty():
		reason = _notices_problem(data["notices"], data["losses"], career, today, slice)
	if reason.is_empty() and not MonthStart.is_next(data["nextReplenishAt"], today):
		reason = "market_replenish_invalid"
	return Result.success(null) if reason.is_empty() else _bad(reason)


static func _generation_problem(data: Dictionary, today: Dictionary) -> String:
	if data["youthsGenerated"] and not data["driversGenerated"]:
		return "market_generation_invalid"  # os jovens vêm depois dos pilotos
	if data["generatedAt"] != null:
		var done := SimInstant.validate(data["generatedAt"])
		if not done.is_ok or SimDate.is_before(today, done.value) or data["generatesAt"] != null:
			return "market_generation_invalid"
		if not data["driversGenerated"] and (data["offers"] + data["answers"]).any(func(i: Variant) -> bool:
				return typeof(i) == TYPE_DICTIONARY and Roster.is_role(i.get("role"))):
			return "market_offers_before_generation"
		if not data["youthsGenerated"] and data["offers"].any(func(o: Variant) -> bool: return typeof(o) == TYPE_DICTIONARY and o.get(BAND) != null):
			return "market_offers_before_generation"
		return ""
	if not data["offers"].is_empty() or not data["answers"].is_empty():
		return "market_offers_before_generation"
	if data["driversGenerated"]:
		return "market_generation_invalid"
	if data["generatesAt"] == null:
		return ""
	var at := SimInstant.validate(data["generatesAt"])
	if not at.is_ok or at.value["hour"] != 0 or SimDate.is_before(at.value, today) or at.value["season"] != today["season"]:
		return "market_generation_invalid"
	return ""


static func _offers_problem(offers: Array, career: Dictionary, today: Dictionary, slice: Dictionary) -> String:
	var last := 0
	var asked := {}
	for o: Variant in offers:
		if typeof(o) != TYPE_DICTIONARY or not o.has_all(_OPTIONAL) or not _has_types(_without_optional(o), OFFER_KEYS):
			return "market_offer_shape"
		if o[BAND] != null and (typeof(o[BAND]) != TYPE_STRING or not slice["drivers"]["asking"].has(o[BAND]) or o["role"] == ""):
			return "market_offer_band_invalid"
		var number := Allocator.entity_number(o["id"], OFFER)
		if number <= last or number >= career["nextEntitySequence"]:
			return "market_offer_id_invalid"
		last = number
		var is_rival: bool = slice["teamOrder"].has(o["teamId"])
		if not is_rival and o["teamId"] != career["team"]["id"]:
			return "market_offer_team_invalid"
		if o[FROM] != null and (o[FROM] == o["teamId"] or not _is_team(o[FROM], career, slice)):
			return "market_offer_origin_invalid"
		if o[PRIORITY] != null or (is_rival and o[BAND] != null):
			return "market_offer_to_youth_not_supported"
		# Por rival, uma a funcionário e uma a piloto; do jogador, uma por pessoa.
		var slot := "%s|%s" % [o["teamId"], ("driver" if o["role"] != "" else "staff") if is_rival else o["personId"]]
		if asked.has(slot):
			return "market_offer_repeated"
		asked[slot] = true
		var problem := _terms_problem(o, career, slice)
		if not problem.is_empty():
			return problem
		var sent := SimInstant.validate(o["sentAt"])
		var responds := SimInstant.validate(o["respondsAt"])
		if not sent.is_ok or not responds.is_ok or SimDate.is_before(today, sent.value) or SimDate.is_before(responds.value, today) \
				or not SimInstant.equals(responds.value, next_day(sent.value)):
			return "market_offer_date_invalid"
	return ""


static func _without_optional(offer: Dictionary) -> Dictionary:
	var out := offer.duplicate()
	for key in _OPTIONAL:
		out.erase(key)
	return out


static func _is_team(id: Variant, career: Dictionary, slice: Dictionary) -> bool:
	return typeof(id) == TYPE_STRING and (id == career["team"]["id"] or slice["teamOrder"].has(id))


## Cada equipe perde no máximo uma pessoa por mês, na 0h de uma resposta (§4.7).
static func _losses_problem(losses: Array, career: Dictionary, today: Dictionary, slice: Dictionary) -> String:
	var seen := {}
	for l: Variant in losses:
		if not _is_exactly(l, LOSS_KEYS):
			return "market_loss_shape"
		if not _is_team(l["teamId"], career, slice) or not _is_person(l["personId"], career):
			return "market_loss_invalid"
		if not SimInstant.validate(l["at"]).is_ok or l["at"]["hour"] != 0 or SimDate.is_before(today, l["at"]):
			return "market_loss_invalid"
		var month := "%s|%d|%d" % [l["teamId"], l["at"]["season"], l["at"]["month"]]
		if seen.has(month):
			return "market_loss_repeated"
		seen[month] = true
	return ""


## Um aviso para cada pessoa que o jogador perdeu, à 1h do dia da perda.
static func _notices_problem(notices: Array, losses: Array, career: Dictionary, today: Dictionary, slice: Dictionary) -> String:
	var mine := losses.filter(func(l: Dictionary) -> bool: return l["teamId"] == career["team"]["id"])
	if mine.size() != notices.size():
		return "market_notice_without_loss"
	for i in notices.size():
		var n: Variant = notices[i]
		if not _is_exactly(n, NOTICE_KEYS):
			return "market_notice_shape"
		if n["kind"] != PERSON_LOST or not slice["teamOrder"].has(n["teamId"]) or n["amountCents"] < 0 or not SimInstant.validate(n["dueAt"]).is_ok:
			return "market_notice_invalid"
		if n["personId"] != mine[i]["personId"] or not SimInstant.equals(n["dueAt"], notice_instant(mine[i]["at"])):
			return "market_notice_without_loss"
		if not n["done"] and SimDate.is_before(n["dueAt"], today):
			return "market_notice_invalid"
	return ""


## A fase da resposta já passou à 0h: o aviso dela vence na hora seguinte (§4.11).
static func notice_instant(answered_at: Dictionary) -> Dictionary:
	return SimInstant.add_hours(answered_at, 1)


static func _is_person(id: String, career: Dictionary) -> bool:
	var number := Allocator.entity_number(id, PERSON)
	return number >= 1 and number < career["nextEntitySequence"]


static func _is_exactly(value: Variant, keys: Dictionary) -> bool:
	return typeof(value) == TYPE_DICTIONARY and value.size() == keys.size() \
			and keys.keys().all(func(k: String) -> bool: return value.has(k) and typeof(value[k]) == keys[k])


static func _answers_problem(answers: Array, career: Dictionary, today: Dictionary, slice: Dictionary) -> String:
	var last := 0
	for a: Variant in answers:
		if not _has_types(a, ANSWER_KEYS):
			return "market_answer_shape"
		var number := Allocator.entity_number(a["personId"], PERSON)
		if number <= last:
			return "market_answer_repeated"
		last = number
		var offer_number := Allocator.entity_number(a["offerId"], OFFER)
		if offer_number < 1 or offer_number >= career["nextEntitySequence"]:
			return "market_offer_id_invalid"
		var problem := _terms_problem(a, career, slice)
		if not problem.is_empty():
			return problem
		var at := SimInstant.validate(a["answeredAt"])
		if not at.is_ok or SimDate.is_before(today, at.value):
			return "market_answer_date_invalid"
		if a["reason"] != Resolution.ACCEPTED and not Resolution.REASONS.has(a["reason"]):
			return "market_answer_reason_unknown"
	return ""


static func _terms_problem(item: Dictionary, career: Dictionary, slice: Dictionary) -> String:
	if not _is_person(item["personId"], career):
		return "market_person_invalid"
	if item["role"] != "" and not Roster.is_role(item["role"]):
		return "market_role_invalid"
	if item["monthlyCents"] <= 0 or item["durationSeasons"] < slice["minSeasons"] or item["durationSeasons"] > slice["maxSeasons"]:
		return "market_terms_invalid"
	return ""


static func _has_types(value: Variant, own: Dictionary) -> bool:
	if typeof(value) != TYPE_DICTIONARY or value.size() != own.size() + _TERMS.size():
		return false
	return own.merged(_TERMS).keys().all(func(k: String) -> bool: return value.has(k) and typeof(value[k]) == own.get(k, _TERMS.get(k)))


static func _bad(reason: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": "market"})
