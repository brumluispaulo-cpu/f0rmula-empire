extends RefCounted
## Transferência entre duas equipes (DEV-021 §4.5; J6, B6). Regra pura, ainda sem
## ligação com `market:offer` nem com o `economy`: quem liga é a DEV-025.
##
## A equipe de destino paga à de origem a multa de rescisão do instante; a pessoa
## muda de seção com contrato novo, e continua com um contrato só (GP-04).
## `team_from` e `team_to` são o `team` de team_people.gd; os IDs novos saem do
## contador de `team_to`. `offer` = {role, monthlyCents, durationSeasons}.
## Sucesso: {from, to}, cada um {section, newIds, events}, para aplicar juntos.
## Caixa e teto são conferidos pelo `economy` de cada equipe ao receber os pedidos.

const Result := preload("res://core/contracts/result.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Section := preload("res://core/domain/people/people_section.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const Termination := preload("res://core/domain/people/termination.gd")

const INCOME := "income_requested"


static func resolve(team_from: Dictionary, team_to: Dictionary, contract: Dictionary, offer: Dictionary, instant: Dictionary, slice: Dictionary) -> Result:
	if team_from["teamId"] == team_to["teamId"]:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "same_team", "field": "teamTo"})
	var origin: Dictionary = team_from["section"]
	if Section.find(origin["contracts"], "id", contract["id"]) != contract:
		return TeamPeople.contract_not_found("contract")
	if offer["durationSeasons"] < slice["minSeasons"] or offer["durationSeasons"] > slice["maxSeasons"]:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_duration", "field": "offer.durationSeasons"})
	var fee := Termination.penalty(contract, instant, slice["terminationPenaltyBp"])
	if not fee.is_ok:
		return fee
	var person_id: String = contract["personId"]
	var left := TeamPeople.with_entry(origin, person_id,
			Section.transferred_entry(instant, team_from["teamId"], team_to["teamId"], contract["id"], fee.value))
	var arrived: Dictionary = team_to["section"].duplicate()
	for list: Array in [["persons", "id"], ["staff", "personId"], ["drivers", "personId"]]:
		var moved := Section.find(left[list[0]], list[1], person_id)
		if moved.is_empty():
			continue
		left[list[0]] = left[list[0]].filter(func(i: Dictionary) -> bool: return i[list[1]] != person_id)
		arrived[list[0]] = _inserted(arrived[list[0]], moved, list[1])
	left["contracts"] = origin["contracts"].filter(func(c: Dictionary) -> bool: return c["id"] != contract["id"])
	var hired := TeamPeople.hire(team_to.merged({"section": arrived}, true), slice, instant, offer.merged({"personId": person_id}))
	if not hired.is_ok:
		return hired
	var received: Array = [{"name": TeamPeople.CANCELLATION, "payload": {"key": contract["id"]}}]
	var to_pay: Array = []
	if fee.value > 0:
		received.append(TeamPeople.charge_event(LedgerKinds.TRANSFER_INCOME, fee.value, contract["id"]).merged({"name": INCOME}, true))
		to_pay.append(TeamPeople.charge_event(LedgerKinds.TRANSFER_FEE, fee.value, hired.value["section"]["contracts"].back()["id"]))
	return Result.success({"from": {"section": left, "newIds": [], "events": received},
			"to": hired.value.merged({"events": to_pay + hired.value["events"]}, true)})


## Em ordem do número da pessoa.
static func _inserted(items: Array, item: Dictionary, id_field: String) -> Array:
	var number := Allocator.entity_number(item[id_field], Section.PERSON)
	var before := items.filter(func(i: Dictionary) -> bool: return Allocator.entity_number(i[id_field], Section.PERSON) < number)
	return before + [item] + items.slice(before.size())
