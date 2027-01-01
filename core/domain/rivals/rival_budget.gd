extends RefCounted
## Quanto uma rival pode gastar na revisão do mês (DEV-025B §4.3). Puro. Só lê o que a
## equipe já tem e já deve: receita futura não entra (INV-02).
##
## {freeCashCents, reserveCents: meses do perfil × custo fixo, marginCents: do teto}.
## O disponível é o caixa livre menos a reserva; só quem completa o elenco 2 + 2 pode
## usar a reserva (B3). A parcela de empréstimo ou dívida entra no custo fixo no segundo
## PR, com o crédito das rivais: até lá nenhuma tem (rivals_section.gd).

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const FacilityCosts := preload("res://core/domain/facilities/facility_costs.gd")
const RivalTeam := preload("res://core/domain/rivals/rival_team.gd")


## `contracts` = os da equipe, com `monthlyCents`.
static func of(at: Dictionary, slice: Dictionary, contracts: Array, today: Dictionary) -> Result:
	var team: Dictionary = at["team"]
	var season: int = today["season"]
	var free := Obligations.free_cash(team["cashCents"], team["economy"]["obligations"], season)
	var fixed := fixed_cents(team, slice["rules"]["facilities"], contracts)
	var cap := TeamEconomy.cap_summary(RivalTeam.for_economy(at), slice["rules"]["economy"], season, season)
	for r: Result in [free, fixed, cap]:
		if not r.is_ok:
			return r
	var reserve := Int64.multiply(fixed.value, slice["decisions"]["profiles"][team["managementProfileId"]]["reserveMonths"])
	if not reserve.is_ok:
		return reserve
	return Result.success({"freeCashCents": free.value, "reserveCents": reserve.value, "marginCents": cap.value["marginCents"]})


## Custo fixo de um mês: a folha vigente e a manutenção.
static func fixed_cents(team: Dictionary, facility_rules: Dictionary, contracts: Array) -> Result:
	var sum := Result.success(0)
	for c: Dictionary in contracts:
		sum = Int64.add(sum.value, c["monthlyCents"])
		if not sum.is_ok:
			return sum
	for f: Dictionary in team["facilities"]:
		var monthly := FacilityCosts.monthly_maintenance(facility_rules, f["facilityId"], f["level"])
		if not monthly.is_ok:
			return monthly
		sum = Int64.add(sum.value, monthly.value)
		if not sum.is_ok:
			return sum
	return sum


static func available(budget: Dictionary) -> int:
	return budget["freeCashCents"] - budget["reserveCents"]


## Cabe? `capped_cents` é a parte do custo que conta no teto; `to_roster`, a exceção do
## elenco 2 + 2.
static func allows(budget: Dictionary, cost_cents: int, capped_cents: int, to_roster: bool = false) -> bool:
	return cost_cents <= (budget["freeCashCents"] if to_roster else available(budget)) and (capped_cents == 0 or capped_cents <= budget["marginCents"])


## O que sobra para a decisão seguinte do mesmo mês.
static func spend(budget: Dictionary, cost_cents: int, capped_cents: int) -> Dictionary:
	return budget.merged({"freeCashCents": budget["freeCashCents"] - cost_cents, "marginCents": budget["marginCents"] - capped_cents}, true)
