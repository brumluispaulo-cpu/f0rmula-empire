extends RefCounted
## Uma equipe rival vista pelas regras do jogador (DEV-025A §4.2 e §4.6). Puro: não
## tem regra de dinheiro própria, só monta o que team_economy.gd, team_commercial.gd e
## team_facilities.gd leem e aplica à equipe o efeito que devolvem.
##
## `cursor` = {team, nextEntityId, newIds}: a equipe como está e os IDs já usados. As
## funções devolvem outro cursor; a equipe recebida não muda.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const TeamCommercial := preload("res://core/domain/commercial/team_commercial.gd")
const FacilitiesSection := preload("res://core/domain/facilities/facilities_section.gd")
const TeamFacilities := preload("res://core/domain/facilities/team_facilities.gd")
const Upkeep := preload("res://core/domain/facilities/upkeep.gd")
const RivalLedger := preload("res://core/domain/rivals/rival_ledger.gd")


const FACILITIES := "facilities"


static func cursor(team: Dictionary, next_entity: int) -> Dictionary:
	return {"team": team, "nextEntityId": next_entity, "newIds": []}


# --- Como cada regra vê a equipe ------------------------------------------------

static func for_economy(at: Dictionary) -> Dictionary:
	var team: Dictionary = at["team"]
	return {"cashCents": team["cashCents"], "ledger": RivalLedger.entries(team["ledger"]), "categoryId": team["categoryId"],
			"nextEntityId": at["nextEntityId"], "section": team["economy"]}


static func for_facilities(at: Dictionary) -> Dictionary:
	var team: Dictionary = at["team"]
	return {"facilities": team["facilities"], "categoryId": team["categoryId"], "nextEntityId": at["nextEntityId"],
			"section": team["facilityState"]}


static func for_commercial(at: Dictionary) -> Dictionary:
	var team: Dictionary = at["team"]
	return {"teamId": team["teamId"], "categoryId": team["categoryId"], "reputationTenths": team["reputationTenths"],
			"nextEntityId": at["nextEntityId"], "section": team["commercial"]}


# --- Aplicação --------------------------------------------------------------------

## O cursor com campos da equipe trocados e `new_ids` namespaces usados.
static func with(at: Dictionary, fields: Dictionary, new_ids: Array = []) -> Dictionary:
	return {"team": at["team"].merged(fields, true), "nextEntityId": at["nextEntityId"] + new_ids.size(), "newIds": at["newIds"] + new_ids}


## Aplica o efeito de team_economy.gd. `endsCareer` é ignorado: a insolvência de uma
## rival não encerra a carreira do jogador (§4.6). Os eventos são só para o jogador.
static func apply(at: Dictionary, effect: Result, date: Dictionary) -> Result:
	if not effect.is_ok:
		return effect
	var team: Dictionary = at["team"]
	var cash := Result.success(team["cashCents"])
	for p: Dictionary in effect.value["postings"]:
		cash = Int64.add(cash.value, p["amountCents"])
		if not cash.is_ok:
			return cash
	var ledger := RivalLedger.post(team["ledger"], date, effect.value["postings"])
	if not ledger.is_ok:
		return ledger
	return Result.success(with(at, {"cashCents": cash.value, "ledger": ledger.value, "economy": effect.value["section"]}, effect.value["newIds"]))


static func charge(at: Dictionary, rules: Dictionary, now: Dictionary, requester: String, request: Dictionary) -> Result:
	return apply(at, TeamEconomy.charge(for_economy(at), rules["economy"], now, requester, request), now["instant"])


static func receive(at: Dictionary, rules: Dictionary, now: Dictionary, request: Dictionary) -> Result:
	return apply(at, TeamEconomy.receive(for_economy(at), rules["economy"], now, request), now["instant"])


static func commit(at: Dictionary, rules: Dictionary, now: Dictionary, requester: String, request: Dictionary, replacing: bool = false) -> Result:
	return apply(at, TeamEconomy.commit(for_economy(at), rules["economy"], now, requester, request, replacing), now["instant"])


## Aplica o efeito de team_commercial.gd, com o que ele manda receber.
static func take_commercial(at: Dictionary, effect: Result, rules: Dictionary, now: Dictionary) -> Result:
	if not effect.is_ok:
		return effect
	var next := Result.success(with(at, {"commercial": effect.value["section"]}, effect.value["newIds"]))
	for income: Dictionary in effect.value["incomes"]:
		next = receive(next.value, rules, now, income)
		if not next.is_ok:
			return next
	return next


## Aplica o efeito de team_facilities.gd: a seção, as instalações e os pedidos de
## dinheiro. Numa rival `costCents` é a soma dos níveis, e as regras da DEV-018 devolvem
## zero ali: o custo do nível novo vem de `levelCosts` (DEV-025B §4.5, C11).
static func take_facilities(at: Dictionary, effect: Result, rules: Dictionary, now: Dictionary) -> Result:
	if not effect.is_ok:
		return effect
	var costs: Dictionary = effect.value["section"]["levelCosts"]
	var facilities: Array = at["team"]["facilities"]
	for op: Dictionary in effect.value["ops"]:
		match op["op"]:
			"add_facility":
				facilities = facilities + [{"id": op["id"], "facilityId": op["facilityId"], "level": TeamFacilities.OPENING_LEVEL,
						"costCents": _paid(costs[op["id"]]), "acquiredAt": now["instant"].duplicate()}]
			"set_facility_level":
				facilities = facilities.map(func(f: Dictionary) -> Dictionary:
					return f.merged({"level": op["level"], "costCents": _paid(costs[op["id"]])}, true) if f["id"] == op["id"] else f)
			"remove_facility":
				facilities = facilities.filter(func(f: Dictionary) -> bool: return f["id"] != op["id"])
	var next := Result.success(with(at, {"facilityState": effect.value["section"], "facilities": facilities}, effect.value["newIds"]))
	for e: Dictionary in effect.value["events"]:
		match e["name"]:
			TeamFacilities.CHARGE:
				next = charge(next.value, rules, now, FACILITIES, e["payload"])
			TeamFacilities.INCOME:
				next = receive(next.value, rules, now, e["payload"])
			Upkeep.REQUESTED, Upkeep.REPLACED:
				next = commit(next.value, rules, now, FACILITIES, e["payload"], e["name"] == Upkeep.REPLACED)
			Upkeep.CANCELLED:
				next = apply(next.value, TeamEconomy.cancel(for_economy(next.value), FACILITIES, e["payload"]), now["instant"])
		if not next.is_ok:
			return next
	return next


static func _paid(levels: Array) -> int:
	return levels.reduce(func(sum: int, l: Dictionary) -> int: return sum + l["costCents"], 0)


# --- Vencimentos (§4.6) -------------------------------------------------------------

## Menor posição pendente da equipe, ou {}.
static func next_position(team: Dictionary) -> Dictionary:
	var first := {}
	for due: Variant in [TeamCommercial.next_due(team["commercial"]), Obligations.next_due(team["economy"]), FacilitiesSection.next_due(team["facilityState"])]:
		if due == null:
			continue
		var position := SimInstant.position(due["at"], due["phase"])
		if first.is_empty() or SimInstant.compare_positions(position, first) < 0:
			first = position
	return first


## Processa o que vence na posição `now`: receitas na fase `income`, obras na
## `construction`, o resto nas demais.
static func process(at: Dictionary, rules: Dictionary, now: Dictionary) -> Result:
	if now["phase"] == TeamCommercial.INCOME_PHASE:
		return take_commercial(at, TeamCommercial.collect(for_commercial(at), rules["commercial"], now["instant"]), rules, now)
	if now["phase"] == FacilitiesSection.COMPLETION_PHASE:
		return take_facilities(at, TeamFacilities.complete_works(for_facilities(at), rules["facilities"], now), rules, now)
	return apply(at, TeamEconomy.process_due(for_economy(at), rules["economy"], now), now["instant"])
