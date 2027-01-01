extends RefCounted
## Revisão mensal das rivais (DEV-025B §4.2 a §4.5). Pura: as 41 decidem em ordem de
## catálogo, sobre a mesma fotografia do mercado. Nenhuma vê a proposta das outras nem a
## do jogador.
##
## A ordem de cada uma é a da D05: 1) com conta vencida, nenhum gasto voluntário; 2)
## completar o elenco 2 + 2; 3) um funcionário; 4) a obra do perfil. No segundo PR
## entram as medidas de recuperação, em 1, e o jovem das formadoras, antes da obra.

const Result := preload("res://core/contracts/result.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const RivalTeam := preload("res://core/domain/rivals/rival_team.gd")
const Budget := preload("res://core/domain/rivals/rival_budget.gd")
const Hiring := preload("res://core/domain/rivals/rival_hiring.gd")
const Works := preload("res://core/domain/rivals/rival_works.gd")

const DRIVER := "driver"
const STAFF := "staff"
const WORK := "work"


## `rosters` = {teamId: {contracts}} de `people:team_rosters`. Sucesso: {teams, newIds,
## offers: as propostas ao mercado (E1), orders: [{teamId, kind, targetId, maxCents,
## reason}], o valor máximo e o motivo de cada decisão}. Quem não fez obra continua o
## mesmo objeto.
static func decide(teams: Array, slice: Dictionary, now: Dictionary, next_entity: int, rosters: Dictionary, market: Dictionary,
		draws: RefCounted) -> Result:
	var out := {"teams": teams.duplicate(), "newIds": [], "offers": [], "orders": []}
	for i in teams.size():
		var decided := _decide_team(RivalTeam.cursor(teams[i], next_entity + out["newIds"].size()), slice, now,
				rosters.get(teams[i]["teamId"], {}).get("contracts", []), market, draws, out)
		if not decided.is_ok:
			return decided
		out["teams"][i] = decided.value["team"]
		(out["newIds"] as Array).append_array(decided.value["newIds"])
	return Result.success(out)


static func _decide_team(at: Dictionary, slice: Dictionary, now: Dictionary, contracts: Array, market: Dictionary, draws: RefCounted,
		out: Dictionary) -> Result:
	var team: Dictionary = at["team"]
	if not Obligations.with_status(team["economy"]["obligations"], Obligations.OVERDUE).is_empty():
		return Result.success(at)
	var opened := Budget.of(at, slice, contracts, now["instant"])
	if not opened.is_ok:
		return opened
	var budget: Dictionary = opened.value
	var decisions: Dictionary = slice["decisions"]
	var role := Hiring.open_role(team, slice["rules"]["people"], contracts) if decisions["driverOffersPerMonth"] > 0 else ""
	var function_id := Hiring.open_function(team, slice, contracts) if decisions["staffOffersPerMonth"] > 0 else ""
	for seat: Array in [[DRIVER, Hiring.DRIVER, role, role], [STAFF, function_id, "", function_id]]:
		if seat[3] == "":
			continue
		var chosen := Hiring.choose(team, slice, seat[1], seat[2], budget, market, draws)
		if not chosen.is_ok:
			return chosen
		if chosen.value.is_empty():
			continue
		var offer: Dictionary = chosen.value
		budget = Budget.spend(budget, offer["costCents"], offer["cappedCents"])
		out["offers"].append({"teamId": team["teamId"], "personId": offer["personId"], "role": offer["role"], "monthlyCents": offer["monthlyCents"],
				"durationSeasons": offer["durationSeasons"], "fromTeamId": offer["fromTeamId"]})
		out["orders"].append(_order(team, seat[0], offer["personId"], offer["costCents"], "open_seat:" + seat[3]))
	if not Hiring.shortages(team, slice, contracts).is_empty():
		return Result.success(at)  # obra só com o quadro-alvo completo (R-03)
	var work := Works.choose(at, slice, now, budget, draws)
	if not work.is_ok or work.value.is_empty():
		return work if not work.is_ok else Result.success(at)
	var ordered := Works.order(at, slice, now, work.value)
	if not ordered.is_ok:
		return Result.success(at)
	out["orders"].append(_order(team, WORK, work.value["facilityId"], work.value["costCents"], "profile_priority"))
	return ordered


static func _order(team: Dictionary, kind: String, target_id: String, max_cents: int, reason: String) -> Dictionary:
	return {"teamId": team["teamId"], "kind": kind, "targetId": target_id, "maxCents": max_cents, "reason": reason}
