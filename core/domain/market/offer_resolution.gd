extends RefCounted
## Resposta às propostas que vencem num mesmo instante (DEV-020 §4.5). Pura: a
## mesma regra para o jogador e para a IA.
##
## `context` = {at: SimInstant,
##   people: {personId: {free, askingCents, kind, groupId}}; piloto tem `roles:
##           {papel: {askingCents, groupId}}` no lugar de `groupId`; jovem traz também
##           `band` e `underage`, e quem tem equipe, `contract` de `people:bidding`,
##   teams: {teamId: {freeCashCents, freeMarginCents, reputationTenths, vacancies: {groupId: livres}}},
##           da equipe atual de alguém basta a reputação,
##   lost: {teamId: true}, quem já perdeu alguém no mês}
## Cada proposta traz `role`, "" para funcionário, e a de um jovem, `bandAtSend`:
## vale o pedido da faixa do envio, não o da de hoje (DEV-023+024 §4.5). `fromTeamId` é a
## equipe em que a pessoa estava no envio, null se livre: é essa situação que vale
## (DEV-025B §4.7). Caixa, margem do teto, vagas e perdas já aceitos no instante se
## acumulam por equipe.

const Result := preload("res://core/contracts/result.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const PayrollSchedule := preload("res://core/domain/people/payroll_schedule.gd")
const Scoring := preload("res://core/domain/market/offer_scoring.gd")

const ACCEPTED := ""
const UNAVAILABLE := "person_unavailable"
const BELOW_ASKING := "below_asking"
const OUTBID := "outbid"
const STAYED := "stayed_with_team"
const LOSS_LIMIT := "team_loss_limit"
const NO_CASH := "insufficient_free_cash"
const NO_MARGIN := "cap_margin_exceeded"
const NO_VACANCY := "capacity_exceeded"
const FAILED := "calculation_failed"
## Só no envio (§4.5): quem envia aos 18 é respondido com 18.
const UNDERAGE := "underage"
const REASONS: Array[String] = [UNAVAILABLE, BELOW_ASKING, OUTBID, NO_CASH, NO_MARGIN, NO_VACANCY, Roster.FULL, FAILED, STAYED, LOSS_LIMIT]
## O contrato atual na disputa, como se fosse uma proposta (R-06).
const _CURRENT := "current_contract"


## {offerId: motivo}, ACCEPTED se aceita. `offers` em ordem de ID. As propostas
## por uma mesma pessoa são decididas juntas, na vez da primeira delas. Falha de
## cálculo recusa a proposta; nunca é erro (B5). Sem `draws` é uma cotação: o contrato
## atual não disputa, porque o resultado depende do sorteio.
static func resolve(offers: Array, context: Dictionary, slice: Dictionary, draws: RefCounted) -> Dictionary:
	var used := {}
	for team_id: String in context["teams"]:
		used[team_id] = {"cash": 0, "margin": 0, "seats": {}}
	var lost: Dictionary = context.get("lost", {}).duplicate()
	var answers := {}
	for offer: Dictionary in offers:
		if answers.has(offer["id"]):
			continue
		var rivals := offers.filter(func(o: Dictionary) -> bool: return o["personId"] == offer["personId"])
		_resolve_person(rivals, context, slice, draws, used, lost, answers)
	return answers


## {askingCents, groupId} que valem para o papel da proposta; {} se a pessoa não
## o aceita: piloto exige papel, funcionário não tem.
static func terms_of(person: Dictionary, role: String) -> Dictionary:
	if person.has("roles"):
		return person["roles"].get(role, {})
	return {"askingCents": person["askingCents"], "groupId": person["groupId"]} if role == "" else {}


## A pessoa com o pedido que valia quando a proposta foi enviada.
static func as_sent(person: Dictionary, offer: Dictionary, slice: Dictionary) -> Dictionary:
	if offer.get("bandAtSend") == null or not person.has("band"):
		return person
	var asking: Dictionary = slice["drivers"]["asking"][offer["bandAtSend"]]
	var roles := {}
	for role: String in person["roles"]:
		roles[role] = person["roles"][role].merged({"askingCents": asking[role]}, true)
	return person.merged({"askingCents": asking[Roster.TITULAR], "roles": roles}, true)


## Todas recusadas pelo mesmo motivo.
static func all_refused(offers: Array, reason: String) -> Dictionary:
	var out := {}
	for offer: Dictionary in offers:
		out[offer["id"]] = reason
	return out


static func _resolve_person(offers: Array, context: Dictionary, slice: Dictionary, draws: RefCounted, used: Dictionary,
		lost: Dictionary, answers: Dictionary) -> void:
	var person: Dictionary = context["people"].get(offers[0]["personId"], {})
	var current: Variant = person.get("contract")
	var covering: Array = []
	for offer: Dictionary in offers:
		var terms := terms_of(as_sent(person, offer, slice), offer["role"]) if _is_reachable(person, offer) else {}
		if terms.is_empty():
			answers[offer["id"]] = UNAVAILABLE
		elif offer["monthlyCents"] < terms["askingCents"]:
			answers[offer["id"]] = BELOW_ASKING
		else:
			covering.append(offer)
	if current != null and lost.has(current["teamId"]):
		answers.merge(all_refused(covering, LOSS_LIMIT))
		return
	var competing := covering
	if current != null and draws != null and not covering.is_empty():
		competing = covering + [{"id": _CURRENT, "teamId": current["teamId"], "monthlyCents": current["monthlyCents"],
				"durationSeasons": current["seasonsLeft"]}]
	var ranked := _ranked(competing, person, context["teams"], slice, draws)
	if not ranked.is_ok:
		answers.merge(all_refused(covering, FAILED))
		return
	var hired := false
	var stays := false
	for offer: Dictionary in ranked.value:
		if offer["id"] == _CURRENT:
			stays = not hired
			continue
		answers[offer["id"]] = OUTBID if hired else STAYED if stays else _settle(offer, person, context, slice, used[offer["teamId"]])
		hired = hired or answers[offer["id"]] == ACCEPTED
	if hired and current != null:
		lost[current["teamId"]] = true


## A situação de quando a proposta foi enviada ainda permite responder? Quem estava
## livre e foi contratado, ou mudou de equipe, não está mais disponível; quem estava numa
## equipe e a deixou vale como livre.
static func _is_reachable(person: Dictionary, offer: Dictionary) -> bool:
	if person.get("free", false):
		return true
	var current: Variant = person.get("contract")
	return current != null and offer.get("fromTeamId") == current["teamId"] and offer["teamId"] != current["teamId"]


## Da melhor para a pior. O fator só é sorteado na disputa: uma vez por
## proposta, em ordem de equipe: a do jogador, depois as rivais na do catálogo
## (PEND-025A-06). Empate: fica no contrato atual; entre propostas, essa ordem. A razão do escore usa
## sempre o pedido da pessoa, que no piloto é o de titular: uma proposta de reserva
## não empata com uma de titular (C10).
static func _ranked(offers: Array, person: Dictionary, teams: Dictionary, slice: Dictionary, draws: RefCounted) -> Result:
	var scoring: Dictionary = slice["scoring"]
	if offers.size() < 2:
		return Result.success(offers)
	var by_team := offers.duplicate()
	by_team.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _place(a, slice) < _place(b, slice))
	var finals := {}
	for offer: Dictionary in by_team:
		var draw: Result = draws.next_int(scoring["factorSpan"])
		if not draw.is_ok:
			return draw
		finals[offer["id"]] = Scoring.score(scoring, offer["monthlyCents"], as_sent(person, offer, slice)["askingCents"],
				teams[offer["teamId"]]["reputationTenths"], offer["durationSeasons"]) * (scoring["factorMinBp"] + int(draw.value))
	by_team.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if finals[a["id"]] != finals[b["id"]]:
			return finals[a["id"]] > finals[b["id"]]
		return a["id"] == _CURRENT or (b["id"] != _CURRENT and _place(a, slice) < _place(b, slice)))
	return Result.success(by_team)


## Conferência única da contratação voluntária: a parte imediata, a folha até 31/12 e,
## de quem tem equipe, a multa dela contra o caixa livre e, se o tipo conta no teto, a
## folha contra a margem. A multa fica fora do teto.
static func _settle(offer: Dictionary, person: Dictionary, context: Dictionary, slice: Dictionary, used: Dictionary) -> String:
	var schedule := PayrollSchedule.of(person["kind"], offer["monthlyCents"], context["at"])
	if not schedule.is_ok:
		return FAILED
	var team: Dictionary = context["teams"][offer["teamId"]]
	var cost: int = schedule.value["untilSeasonEndCents"]
	var current: Variant = person.get("contract")
	var fee: int = 0 if current == null else current["feeCents"]
	if cost + fee > team["freeCashCents"] - used["cash"]:
		return NO_CASH
	var inside: bool = slice["insideCap"][person["kind"]]
	if inside and cost > team["freeMarginCents"] - used["margin"]:
		return NO_MARGIN
	var group: String = terms_of(person, offer["role"])["groupId"]
	var seats: int = used["seats"].get(group, 0)
	if seats >= team["vacancies"].get(group, 0):
		return no_room(offer["role"])
	used["cash"] += cost + fee
	used["margin"] += cost if inside else 0
	used["seats"][group] = seats + 1
	return ACCEPTED


## Motivo da falta de lugar: elenco para piloto, vaga para funcionário.
static func no_room(role: String) -> String:
	return NO_VACANCY if role == "" else Roster.FULL


## A do jogador não está no catálogo e vem antes de todas.
static func _place(offer: Dictionary, slice: Dictionary) -> int:
	return slice["teamOrder"].get(offer["teamId"], -1)
