extends RefCounted
## Seção `market` do save (DEV-020 §4.1, DEV-022 §4.2, DEV-023 §4.2): forma, ordem e coerência. Puro.
##
## {offers: propostas pendentes, em ordem do ID; answers: a última resposta por
##  pessoa, em ordem da pessoa (R2); rng: {schemaVersion, algorithm, state};
##  generatedAt, generatesAt: instante|null, dos funcionários; driversGenerated,
##  youthsGenerated}
##   offer   {id, teamId, personId, role, bandAtSend, monthlyCents, durationSeasons, sentAt,
##           respondsAt}; `bandAtSend` é a faixa do jovem no envio, null para os demais
##   answer  {personId, offerId, role, monthlyCents, durationSeasons, answeredAt, reason},
##           reason "" = aceita
## `role` é o papel do piloto, "" para funcionário.
## As pessoas ficam na seção `people`; aqui só os IDs delas.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const Stream := preload("res://core/domain/market/market_stream.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")

const OFFER := "market_offer"
const PERSON := "person"
const PHASE := "notice"
const GENERATION_KEY := "market_generation"
const KEYS := {"offers": TYPE_ARRAY, "answers": TYPE_ARRAY, "rng": TYPE_DICTIONARY, "generatedAt": TYPE_NIL, "generatesAt": TYPE_NIL,
		"driversGenerated": TYPE_BOOL, "youthsGenerated": TYPE_BOOL}
const _TERMS := {"personId": TYPE_STRING, "role": TYPE_STRING, "monthlyCents": TYPE_INT, "durationSeasons": TYPE_INT}
const BAND := "bandAtSend"
const OFFER_KEYS := {"id": TYPE_STRING, "teamId": TYPE_STRING, "sentAt": TYPE_DICTIONARY, "respondsAt": TYPE_DICTIONARY}
const ANSWER_KEYS := {"offerId": TYPE_STRING, "answeredAt": TYPE_DICTIONARY, "reason": TYPE_STRING}


## Rascunho sem equipe: nada agendado (R4).
static func empty(career_id: String) -> Dictionary:
	return {"offers": [], "answers": [], "rng": Stream.initial(career_id), "generatedAt": null, "generatesAt": null,
			"driversGenerated": false, "youthsGenerated": false}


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


## Carreira que já existia: gera no dia seguinte, se ainda for desta temporada (B3).
static func for_existing(career_id: String, today: Dictionary) -> Dictionary:
	var tomorrow := next_day(SimInstant.at_hour(today, 0))
	return empty(career_id).merged({"generatesAt": tomorrow if tomorrow["season"] == today["season"] else null}, true)


## 0h do dia seguinte ao de `instant`.
static func next_day(instant: Dictionary) -> Dictionary:
	return SimInstant.add_hours(SimInstant.at_hour(instant, 0), SimInstant.HOURS_PER_DAY)


## Contrato de `<módulo>:next_due` (DEV-013): os itens da menor posição, em
## ordem do texto da chave. `career` é o estado-base. A geração que falta fica
## sempre para amanhã: acontece de fato no primeiro vencimento de qualquer módulo
## (R2), e este item só garante que haja um.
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
	if by_key.is_empty():
		return null
	var first: Dictionary = by_key.values().reduce(func(a: Dictionary, b: Dictionary) -> Dictionary:
		return b if SimInstant.is_before(b, a) else a)
	var keys := by_key.keys().filter(func(k: String) -> bool: return SimInstant.equals(by_key[k], first))
	keys.sort()
	return {"at": first.duplicate(), "phase": PHASE, "items": keys.map(func(k: String) -> Dictionary: return {"key": k, "mandatory": false})}


## `career` é o estado-base, com a equipe criada.
static func check(data: Dictionary, career: Dictionary, slice: Dictionary) -> Result:
	if data.size() != KEYS.size() or not data.has_all(KEYS.keys()) \
			or ["offers", "answers", "rng", "driversGenerated", "youthsGenerated"].any(func(k: String) -> bool: return typeof(data[k]) != KEYS[k]):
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
		if typeof(o) != TYPE_DICTIONARY or not o.has(BAND) or not _has_types(_without_band(o), OFFER_KEYS):
			return "market_offer_shape"
		if o[BAND] != null and (typeof(o[BAND]) != TYPE_STRING or not slice["drivers"]["asking"].has(o[BAND]) or o["role"] == ""):
			return "market_offer_band_invalid"
		var number := Allocator.entity_number(o["id"], OFFER)
		if number <= last or number >= career["nextEntitySequence"]:
			return "market_offer_id_invalid"
		last = number
		if o["teamId"] != career["team"]["id"]:
			return "market_offer_team_invalid"
		if asked.has(o["personId"]):
			return "market_offer_repeated"
		asked[o["personId"]] = true
		var problem := _terms_problem(o, career, slice)
		if not problem.is_empty():
			return problem
		var sent := SimInstant.validate(o["sentAt"])
		var responds := SimInstant.validate(o["respondsAt"])
		if not sent.is_ok or not responds.is_ok or SimDate.is_before(today, sent.value) or SimDate.is_before(responds.value, today) \
				or not SimInstant.equals(responds.value, next_day(sent.value)):
			return "market_offer_date_invalid"
	return ""


static func _without_band(offer: Dictionary) -> Dictionary:
	var out := offer.duplicate()
	out.erase(BAND)
	return out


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
	var number := Allocator.entity_number(item["personId"], PERSON)
	if number < 1 or number >= career["nextEntitySequence"]:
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
