extends RefCounted
## A obra do mês de uma rival (DEV-025B §4.5). Pura: escolhe a melhoria ou a instalação
## nova e a pede pelas regras do jogador (team_facilities.gd).

const Result := preload("res://core/contracts/result.gd")
const Recurring := preload("res://core/domain/economy/recurring.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const FacilityCapacity := preload("res://core/domain/facilities/facility_capacity.gd")
const FacilityCosts := preload("res://core/domain/facilities/facility_costs.gd")
const TeamFacilities := preload("res://core/domain/facilities/team_facilities.gd")
const Generation := preload("res://core/domain/rivals/rival_generation.gd")
const RivalTeam := preload("res://core/domain/rivals/rival_team.gd")
const Budget := preload("res://core/domain/rivals/rival_budget.gd")
const Hiring := preload("res://core/domain/rivals/rival_hiring.gd")

const REQUESTER := "facilities"
const BP := 10000


## Maior nível que uma rival busca: o mínimo da categoria + 2, sem passar do catálogo.
static func highest_level(slice: Dictionary, category_id: String, facility_id: String) -> int:
	var rules: Dictionary = slice["rules"]["facilities"]
	return mini(rules["minimumLevel"][category_id] + slice["decisions"]["levelsAboveMinimum"], rules["types"][facility_id]["maxLevel"])


## A melhor opção que cabe no disponível, ou {}: {facilityId, instanceId | null, level,
## priceCents, costCents: preço, manutenção e folha das vagas novas até 31/12}. Peso ×
## fator, sorteado para cada opção na ordem do catálogo; empate, o menor nível e depois
## essa ordem.
static func choose(at: Dictionary, slice: Dictionary, now: Dictionary, budget: Dictionary, draws: RefCounted) -> Result:
	var team: Dictionary = at["team"]
	var weights: Dictionary = slice["decisions"]["profiles"][team["managementProfileId"]]["workWeights"]
	if team["facilityState"]["works"].size() >= slice["decisions"]["maxWorks"]:
		return Result.success({})
	var best := {}
	var highest := -1
	for facility_id: String in weights:
		var option := _option(at, slice, now, facility_id) if weights[facility_id] > 0 else {}
		if option.is_empty() or not Budget.allows(budget, option["costCents"], 0):
			continue
		var drawn := Hiring.factor(slice, draws)
		if not drawn.is_ok:
			return drawn
		var score: int = weights[facility_id] * drawn.value
		if score > highest or (score == highest and option["level"] < best["level"]):
			highest = score
			best = option
	return Result.success(best)


static func _option(at: Dictionary, slice: Dictionary, now: Dictionary, facility_id: String) -> Dictionary:
	var team: Dictionary = at["team"]
	var owned := {}
	var centres := 0
	for f: Dictionary in team["facilities"]:
		if f["facilityId"] == facility_id:
			owned = f
		if f["facilityId"].begins_with(FacilityCapacity.RESEARCH_PREFIX):
			centres += 1
	if owned.is_empty() and facility_id.begins_with(FacilityCapacity.RESEARCH_PREFIX) and centres >= slice["decisions"]["maxResearchCenters"]:
		return {}
	var level: int = owned.get("level", 0) + 1
	if level > highest_level(slice, team["categoryId"], facility_id):
		return {}
	var work := TeamFacilities.next_work(RivalTeam.for_facilities(at), slice["rules"]["facilities"], now, facility_id, owned)
	if not work.is_ok:
		return {}
	var monthly := _monthly_increase(team, slice, facility_id, level)
	if monthly < 0:
		return {}
	var completes: Dictionary = work.value["completesAt"]
	var months: int = Recurring.first_days_after(completes).size() if completes["season"] == now["instant"]["season"] else 0
	return {"facilityId": facility_id, "instanceId": owned.get("id"), "level": level, "priceCents": work.value["costCents"],
			"costCents": work.value["costCents"] + monthly * months}


## O que a instalação passa a custar por mês neste nível: a manutenção a mais e a folha
## de quem o perfil vai contratar para as vagas novas, pelo pedido médio das faixas na
## categoria, para cima. -1 se não pode ser calculado.
static func _monthly_increase(team: Dictionary, slice: Dictionary, facility_id: String, level: int) -> int:
	var rules: Dictionary = slice["rules"]
	var after := FacilityCosts.monthly_maintenance(rules["facilities"], facility_id, level)
	var before := FacilityCosts.monthly_maintenance(rules["facilities"], facility_id, level - 1)
	if not after.is_ok or not before.is_ok:
		return -1
	var occupancy: int = slice["world"][team["managementProfileId"]]["occupancyBp"]
	var now := Generation.hired_in({"facilityId": facility_id, "level": level - 1}, occupancy, rules["people"])
	var then := Generation.hired_in({"facilityId": facility_id, "level": level}, occupancy, rules["people"])
	var weights: Array = slice["weights"][team["categoryId"]]["staff"]
	var sum: int = after.value - before.value
	for function_id: String in then:
		var weighted := 0
		for band in range(1, weights.size() + 1):
			weighted += weights[band - 1] * PeopleSlice.reference_cents(rules["people"], function_id, band)
		sum += (then[function_id] - now.get(function_id, 0)) * ((weighted + BP - 1) / BP)
	return sum


## Pede e paga a obra escolhida, conferida de novo pelas regras comuns. Uma recusa a
## cancela (IA-001): quem chama fica com a equipe como estava.
static func order(at: Dictionary, slice: Dictionary, now: Dictionary, option: Dictionary) -> Result:
	var rules: Dictionary = slice["rules"]
	var view := RivalTeam.for_facilities(at)
	var ordered := TeamFacilities.order_build(view, rules["facilities"], now, option["facilityId"]) if option["instanceId"] == null \
			else TeamFacilities.order_upgrade(view, rules["facilities"], now, option["instanceId"])
	if not ordered.is_ok:
		return ordered
	return RivalTeam.take_facilities(at, ordered, rules, now)
