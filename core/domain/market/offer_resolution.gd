extends RefCounted
## Resposta às propostas que vencem num mesmo instante (DEV-020 §4.5). Pura: a
## mesma regra para o jogador e para a IA.
##
## `context` = {at: SimInstant,
##   people: {personId: {free, askingCents, kind, groupId}},
##   teams: {teamId: {freeCashCents, freeMarginCents, reputationTenths, vacancies: {groupId: livres}}}}
## Caixa, margem do teto e vagas já aceitos no instante se acumulam por equipe.

const Result := preload("res://core/contracts/result.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const PayrollSchedule := preload("res://core/domain/people/payroll_schedule.gd")
const Scoring := preload("res://core/domain/market/offer_scoring.gd")

const ACCEPTED := ""
const UNAVAILABLE := "person_unavailable"
const BELOW_ASKING := "below_asking"
const OUTBID := "outbid"
const NO_CASH := "insufficient_free_cash"
const NO_MARGIN := "cap_margin_exceeded"
const NO_VACANCY := "capacity_exceeded"
const FAILED := "calculation_failed"
const REASONS: Array[String] = [UNAVAILABLE, BELOW_ASKING, OUTBID, NO_CASH, NO_MARGIN, NO_VACANCY, FAILED]


## {offerId: motivo}, ACCEPTED se aceita. `offers` em ordem de ID. As propostas
## por uma mesma pessoa são decididas juntas, na vez da primeira delas. Falha de
## cálculo recusa a proposta; nunca é erro (B5).
static func resolve(offers: Array, context: Dictionary, slice: Dictionary, draws: RefCounted) -> Dictionary:
	var used := {}
	for team_id: String in context["teams"]:
		used[team_id] = {"cash": 0, "margin": 0, "seats": {}}
	var answers := {}
	for offer: Dictionary in offers:
		if answers.has(offer["id"]):
			continue
		var rivals := offers.filter(func(o: Dictionary) -> bool: return o["personId"] == offer["personId"])
		_resolve_person(rivals, context, slice, draws, used, answers)
	return answers


## Todas recusadas pelo mesmo motivo.
static func all_refused(offers: Array, reason: String) -> Dictionary:
	var out := {}
	for offer: Dictionary in offers:
		out[offer["id"]] = reason
	return out


static func _resolve_person(offers: Array, context: Dictionary, slice: Dictionary, draws: RefCounted, used: Dictionary,
		answers: Dictionary) -> void:
	var person: Dictionary = context["people"].get(offers[0]["personId"], {})
	if not person.get("free", false):
		answers.merge(all_refused(offers, UNAVAILABLE))
		return
	var covering := offers.filter(func(o: Dictionary) -> bool: return o["monthlyCents"] >= person["askingCents"])
	answers.merge(all_refused(offers.filter(func(o: Dictionary) -> bool: return o["monthlyCents"] < person["askingCents"]), BELOW_ASKING))
	var ranked := _ranked(covering, person, context["teams"], slice["scoring"], draws)
	if not ranked.is_ok:
		answers.merge(all_refused(covering, FAILED))
		return
	var hired := false
	for offer: Dictionary in ranked.value:
		answers[offer["id"]] = OUTBID if hired else _settle(offer, person, context, slice, used[offer["teamId"]])
		hired = hired or answers[offer["id"]] == ACCEPTED


## Da melhor para a pior. O fator só é sorteado na disputa: uma vez por
## proposta, em ordem de equipe. Empate: menor ID de equipe.
static func _ranked(offers: Array, person: Dictionary, teams: Dictionary, scoring: Dictionary, draws: RefCounted) -> Result:
	if offers.size() < 2:
		return Result.success(offers)
	var by_team := offers.duplicate()
	by_team.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _team_number(a) < _team_number(b))
	var finals := {}
	for offer: Dictionary in by_team:
		var draw: Result = draws.next_int(scoring["factorSpan"])
		if not draw.is_ok:
			return draw
		finals[offer["id"]] = Scoring.score(scoring, offer["monthlyCents"], person["askingCents"],
				teams[offer["teamId"]]["reputationTenths"], offer["durationSeasons"]) * (scoring["factorMinBp"] + int(draw.value))
	by_team.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return finals[a["id"]] > finals[b["id"]] or (finals[a["id"]] == finals[b["id"]] and _team_number(a) < _team_number(b)))
	return Result.success(by_team)


## Conferência única da contratação voluntária: a parte imediata e a folha até
## 31/12 contra o caixa livre e, se o tipo conta no teto, contra a margem.
static func _settle(offer: Dictionary, person: Dictionary, context: Dictionary, slice: Dictionary, used: Dictionary) -> String:
	var schedule := PayrollSchedule.of(person["kind"], offer["monthlyCents"], context["at"])
	if not schedule.is_ok:
		return FAILED
	var team: Dictionary = context["teams"][offer["teamId"]]
	var cost: int = schedule.value["untilSeasonEndCents"]
	if cost > team["freeCashCents"] - used["cash"]:
		return NO_CASH
	var inside: bool = slice["insideCap"][person["kind"]]
	if inside and cost > team["freeMarginCents"] - used["margin"]:
		return NO_MARGIN
	var seats: int = used["seats"].get(person["groupId"], 0)
	if seats >= team["vacancies"].get(person["groupId"], 0):
		return NO_VACANCY
	used["cash"] += cost
	used["margin"] += cost if inside else 0
	used["seats"][person["groupId"]] = seats + 1
	return ACCEPTED


static func _team_number(offer: Dictionary) -> int:
	return Allocator.entity_number(offer["teamId"], "team")
