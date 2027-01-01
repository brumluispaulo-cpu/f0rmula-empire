extends RefCounted
## Contratação em que alguma rival participa (DEV-021 §4.5, J6 e B6; DEV-025B §4.7):
## quem está livre assina com uma rival, ou quem tem contrato muda de equipe. Pura.
##
## Na transferência a equipe de destino paga à de origem a multa de rescisão do
## instante; a pessoa fica na mesma lista, com contrato novo e um contrato só (GP-04).
## `section` é a seção `people`, com as pessoas de todas as equipes; `team_to` =
## {teamId, categoryId, nextEntityId}; `offer` = {role, monthlyCents, durationSeasons,
## bandAtSend}. Sucesso: {section, newIds, contract, kind, feeCents, from: [pedidos da
## origem], to: [pedidos do destino]}; cada lado é aplicado só se for o jogador, porque
## a rival lança por conta própria. Na origem a folha sai antes de a multa entrar (M16).
## Caixa, teto e vagas são conferidos por quem aceita a proposta.

const Result := preload("res://core/contracts/result.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Section := preload("res://core/domain/people/people_section.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const Termination := preload("res://core/domain/people/termination.gd")


static func resolve(section: Dictionary, team_from: String, team_to: Dictionary, contract: Dictionary, offer: Dictionary, instant: Dictionary,
		slice: Dictionary) -> Result:
	if team_from == team_to["teamId"]:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "same_team", "field": "teamTo"})
	if contract["teamId"] != team_from or Section.find(section["contracts"], "id", contract["id"]) != contract:
		return TeamPeople.contract_not_found("contract")
	if offer["durationSeasons"] < slice["minSeasons"] or offer["durationSeasons"] > slice["maxSeasons"]:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_duration", "field": "offer.durationSeasons"})
	var fee := Termination.penalty(contract, instant, slice["terminationPenaltyBp"])
	if not fee.is_ok:
		return fee
	var left := TeamPeople.with_entry(section, contract["personId"],
			Section.transferred_entry(instant, team_from, team_to["teamId"], contract["id"], fee.value))
	left["contracts"] = section["contracts"].filter(func(c: Dictionary) -> bool: return c["id"] != contract["id"])
	var signed := sign_free(left, team_to, offer.merged({"personId": contract["personId"]}), instant, slice)
	if not signed.is_ok:
		return signed
	var from: Array = [{"name": TeamPeople.CANCELLATION, "payload": {"key": contract["id"]}}]
	var to: Array = signed.value["to"]
	if fee.value > 0:
		from.append(TeamPeople.charge_event(LedgerKinds.TRANSFER_INCOME, fee.value, contract["id"]).merged({"name": TeamPeople.INCOME}, true))
		to = [TeamPeople.charge_event(LedgerKinds.TRANSFER_FEE, fee.value, signed.value["contract"]["id"])] + to
	return Result.success(signed.value.merged({"feeCents": fee.value, "from": from, "to": to}, true))


## O mesmo, para quem está livre: sem multa e sem origem.
static func sign_free(section: Dictionary, team_to: Dictionary, offer: Dictionary, instant: Dictionary, slice: Dictionary) -> Result:
	var signed := TeamPeople.sign_contract(team_to.merged({"section": section}, true), slice, instant, offer)
	if not signed.is_ok:
		return signed
	var contract: Dictionary = signed.value["contract"]
	return Result.success({"section": signed.value["section"], "newIds": [Section.CONTRACT], "contract": contract, "kind": signed.value["kind"],
			"feeCents": 0, "from": [], "to": TeamPeople.salary_requests(contract["id"], signed.value["kind"], signed.value["schedule"])})
