extends RefCounted
## Quem uma rival tenta contratar na revisão do mês (DEV-025B §4.4). Puro.
##
## `snapshot` é a fotografia do mercado, a mesma para as 41 (§4.2): {startsAt: 0h de
## amanhã, quando a resposta vale; free, all: {functionId, ou "" para piloto:
## [candidato] em ordem de ID}; costs: memória dos custos já calculados}.
##   candidato  {number, personId, teamId: equipe atual | null, feeCents, band, asking:
##              {"" ou papel: centavos}, points, potentialPoints: 0 em quem tem contrato}
## Só tem o que o jogador também lê: estimativas, pedido e multa. Nunca valor interno,
## potencial de contratado (A2) nem proposta de outra equipe.

const Result := preload("res://core/contracts/result.gd")
const Money := preload("res://core/domain/values/money.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const PayrollSchedule := preload("res://core/domain/people/payroll_schedule.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const StaffVacancies := preload("res://core/domain/people/staff_vacancies.gd")
const Generation := preload("res://core/domain/rivals/rival_generation.gd")
const Budget := preload("res://core/domain/rivals/rival_budget.gd")

const BP := 10000
const DRIVER := ""


# --- Fotografia do mercado --------------------------------------------------------

## `free_staff` e `free_drivers` de `people:free`; `contracted` de `people:contracted`,
## nas 42 equipes.
static func snapshot(free_staff: Array, free_drivers: Array, contracted: Array, starts_at: Dictionary) -> Dictionary:
	var out := {"startsAt": starts_at, "free": {}, "all": {}, "costs": {}}
	for row: Dictionary in free_staff + free_drivers:
		out["free"].get_or_add(row.get("functionId", DRIVER), []).append(_candidate(row))
	for row: Dictionary in contracted:
		out["all"].get_or_add(row.get("functionId", DRIVER), []).append(_candidate(row))
	for key: String in out["free"]:
		out["free"][key].sort_custom(_by_id)
		out["all"][key] = out["all"].get(key, []) + out["free"][key]
	for key: String in out["all"]:
		out["all"][key].sort_custom(_by_id)
	return out


static func _candidate(row: Dictionary) -> Dictionary:
	var team_id: Variant = row.get("teamId")
	var points := 0
	var potential := 0
	for a: Dictionary in row.get("attributes", []):
		points += a["value"]
		potential += a["potential"] if team_id == null else 0
	var asking := {DRIVER: row["referenceMonthlyCents"]} if row.has("referenceMonthlyCents") \
			else {Roster.TITULAR: row["titularMonthlyCents"], Roster.RESERVE: row["reserveMonthlyCents"]}
	return {"number": Allocator.entity_number(row["personId"], "person"), "personId": row["personId"], "teamId": team_id,
			"feeCents": row.get("feeCents", 0), "band": row["band"], "asking": asking, "points": points, "potentialPoints": potential}


static func _by_id(a: Dictionary, b: Dictionary) -> bool:
	return a["number"] < b["number"]


# --- Que vaga (D05) ---------------------------------------------------------------

## O papel que falta no elenco, titular antes de reserva, ou "".
static func open_role(team: Dictionary, people: Dictionary, contracts: Array) -> String:
	for row: Dictionary in Roster.summary(people, team["categoryId"], contracts):
		if row["free"] > 0:
			return row["role"]
	return ""


## {functionId: quantos faltam para o quadro-alvo}, só as que faltam, na ordem do
## catálogo. O alvo é o do nascimento: as vagas de cada instalação × ocupação do perfil.
static func shortages(team: Dictionary, slice: Dictionary, contracts: Array) -> Dictionary:
	var people: Dictionary = slice["rules"]["people"]
	var target := {}
	for f: Dictionary in team["facilities"]:
		var wanted := Generation.hired_in(f, slice["world"][team["managementProfileId"]]["occupancyBp"], people)
		for id: String in wanted:
			target[id] = target.get(id, 0) + wanted[id]
	var employed := {}
	for c: Dictionary in contracts:
		employed[c["functionId"]] = employed.get(c["functionId"], 0) + 1
	var out := {}
	for id: String in people["functionIds"]:
		var missing: int = target.get(id, 0) - employed.get(id, 0)
		if missing > 0:
			out[id] = missing
	return out


## A função com a maior falta que ainda tem vaga na instalação; empate, a ordem do
## catálogo. "" se não há.
static func open_function(team: Dictionary, slice: Dictionary, contracts: Array) -> String:
	var missing := shortages(team, slice, contracts)
	if missing.is_empty():
		return ""
	var free := {}
	var people: Dictionary = slice["rules"]["people"]
	for g: Dictionary in StaffVacancies.summary(people, team["facilities"], employed(contracts)):
		free[g["groupId"]] = g["free"]
	var best := ""
	for id: String in missing:
		if free[people["functions"][id]["groupId"]] > 0 and (best == "" or missing[id] > missing[best]):
			best = id
	return best


## {functionId: quantos}, como `StaffVacancies.summary` espera.
static func employed(contracts: Array) -> Dictionary:
	var out := {}
	for c: Dictionary in contracts:
		if c["role"] == "":
			out[c["functionId"]] = out.get(c["functionId"], 0) + 1
	return out


# --- Quem e por quanto --------------------------------------------------------------

## A proposta do mês para a vaga, ou {}: {personId, role, monthlyCents, durationSeasons,
## fromTeamId, costCents: até 31/12 com a multa, cappedCents}. Livre primeiro; só procura
## quem tem equipe se nenhum livre serve, menos a agressiva, que compara todos (R-05).
static func choose(team: Dictionary, slice: Dictionary, function_id: String, role: String, budget: Dictionary, market: Dictionary,
		draws: RefCounted) -> Result:
	var profile: Dictionary = slice["decisions"]["profiles"][team["managementProfileId"]]
	for source: String in ["all"] if profile["comparesContracted"] else ["free", "all"]:
		var options: Array = []
		for c: Dictionary in market[source].get(function_id, []):
			if c["teamId"] == team["teamId"]:
				continue
			var offer := _offer(c, slice, profile, function_id, role, market)
			if not offer.is_empty() and Budget.allows(budget, offer["costCents"], offer["cappedCents"], role != ""):
				options.append([c, offer])
		if not options.is_empty():
			return _best(options, team, slice, role, profile["valuesPotential"] and source == "free", draws)
	return Result.success({})


## {} se o salário não pode ser calculado.
static func _offer(c: Dictionary, slice: Dictionary, profile: Dictionary, function_id: String, role: String, market: Dictionary) -> Dictionary:
	var kind: String = PeopleSlice.KIND_DRIVER if role != "" else slice["rules"]["people"]["functions"][function_id]["kind"]
	var key := "%s|%d|%d" % [kind, c["asking"][role], profile["offerBonusBp"]]
	if not market["costs"].has(key):
		market["costs"][key] = _cost(kind, c["asking"][role], profile["offerBonusBp"], market["startsAt"])
	var terms: Dictionary = market["costs"][key]
	if terms.is_empty():
		return {}
	return {"personId": c["personId"], "role": role, "monthlyCents": terms["monthlyCents"], "durationSeasons": profile["offerSeasons"],
			"fromTeamId": c["teamId"], "costCents": terms["untilSeasonEndCents"] + c["feeCents"],
			"cappedCents": terms["untilSeasonEndCents"] if slice["rules"]["market"]["insideCap"][kind] else 0}


static func _cost(kind: String, asking: int, bonus_bp: int, starts_at: Dictionary) -> Dictionary:
	var monthly := Money.apply_ratio(asking, BP + bonus_bp, BP, Money.ROUND_HALF_AWAY_FROM_ZERO)
	var schedule := PayrollSchedule.of(kind, monthly.value, starts_at) if monthly.is_ok else monthly
	return {"monthlyCents": monthly.value, "untilSeasonEndCents": schedule.value["untilSeasonEndCents"]} if schedule.is_ok else {}


## A maior avaliação × fator, sorteado para cada opção em ordem de ID; empate, o menor
## ID (D19).
static func _best(options: Array, team: Dictionary, slice: Dictionary, role: String, with_potential: bool, draws: RefCounted) -> Result:
	var best := {}
	var highest := -1
	for option: Array in options:
		var drawn := factor(slice, draws)
		if not drawn.is_ok:
			return drawn
		var score: int = value_of(option[0], team["categoryId"], slice, role, with_potential) * drawn.value
		if score > highest:
			highest = score
			best = option[1]
	return Result.success(best)


## A avaliação antes do fator: o peso da faixa na categoria e, no piloto, os pontos
## estimados.
static func value_of(c: Dictionary, category_id: String, slice: Dictionary, role: String, with_potential: bool) -> int:
	var weights: Dictionary = slice["weights"][category_id]
	if role == "":
		return weights["staff"][c["band"] - 1]
	return weights["titular"][slice["bandIndex"][c["band"]]] * (c["points"] + (c["potentialPoints"] if with_potential else 0))


## Fator de 0,90 a 1,10 em pontos-base, no gerador das rivais.
static func factor(slice: Dictionary, draws: RefCounted) -> Result:
	var rules: Dictionary = slice["decisions"]
	var drawn: Result = draws.next_int(rules["factorMaxBp"] - rules["factorMinBp"] + 1)
	return drawn if not drawn.is_ok else Result.success(rules["factorMinBp"] + int(drawn.value))
