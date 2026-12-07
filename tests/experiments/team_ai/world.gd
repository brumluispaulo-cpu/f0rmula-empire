extends RefCounted
## Orquestração determinística. O mundo recebe apenas a categoria ativa.
## A vaga do jogador é uma entrada esportiva exógena, sem entidade administrativa.

const I := preload("res://tests/experiments/team_ai/inputs.gd")
const Team := preload("res://tests/experiments/team_ai/team.gd")
const Policy := preload("res://tests/experiments/team_ai/policy.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")
const Result := preload("res://core/contracts/result.gd")

var teams: Array[Team] = []
var awards := {}
var month := 0
var day := 0
var player_tier := 0
var candidates: Array[Dictionary] = []
var _sport: Rng
var _market: Rng
var _data: Dictionary
var _scenario: String
var _fixed_policy := false
var _emit: Callable
var _serial := 0
var _graduates: Array[Dictionary] = []
var _profiles: Array


func setup(data: Dictionary, public_config: Dictionary, emit_event: Callable, profiles: Array = I.PROFILES) -> Result:
	for key in public_config:
		if key not in ["seed", "scenario", "active_tier"]:
			return Result.failure(Result.INVALID_ARGUMENT, {"reason": "campo_nao_publico"})
	if typeof(public_config.get("seed")) != TYPE_INT or typeof(public_config.get("active_tier")) != TYPE_INT \
			or typeof(public_config.get("scenario")) != TYPE_STRING:
		return Result.failure(Result.INVALID_ARGUMENT)
	var seed_value: int = public_config["seed"]
	if seed_value < 1 or seed_value > Rng.STATE_MAX - 100_000 or public_config["active_tier"] not in range(3) 			or public_config["scenario"] not in I.SCENARIOS:
		return Result.failure(Result.INVALID_ARGUMENT)
	_data = data
	_scenario = public_config["scenario"]
	_fixed_policy = _scenario == "conservadora_fixa"
	player_tier = public_config["active_tier"]
	_emit = emit_event
	_profiles = profiles
	_sport = Rng.create(seed_value).value
	_market = Rng.create(seed_value + 100_000).value
	for division in data["categories"]:
		var tier: int = division["tier"] - 1
		var size: int = division["gridSize"] - int(tier == player_tier)
		for i in range(size):
			var team := Team.new()
			var funding := 2
			if _scenario == "desiguais":
				funding = (i + tier) % 5
			elif _scenario == "crise":
				funding = 0
			team.setup(data, division, "%d-%02d" % [tier + 1, i + 1], 1 if _fixed_policy else (i + tier) % profiles.size(), funding, _emit, profiles)
			teams.append(team)
	return Result.success()


func cycle(target_month: int) -> bool:
	if target_month != month + 1 or target_month > 360:
		return false
	month = target_month
	var local := (month - 1) % 12
	@warning_ignore("integer_division")
	var year := (month - 1) / 12 + 1
	var first := day + 1
	var last: int = day + I.DAYS[local]
	_prepare_market()
	for team in teams:
		team.begin_month(month, first)
		team.complete(first)
		team.recovery(first)
		_change_profile(team, first)
		_negotiate(team, year, first)
		team.recovery(first)
	_market_round(first)
	for team in teams:
		var view := team.view(month)
		view["id"] = team.id
		var plan := Policy.plan(view, [], _profiles)
		for name in plan["actions"]:
			var old_cash := team.cash
			var reason := team.action(name, month, first)
			_emit.call(team, first, name, "aceita" if reason.is_empty() else "recusada",
				"prioridade_" + _profiles[team.profile][0] if reason.is_empty() else reason, old_cash - team.cash)
			if reason.is_empty() and not team.supervised and team.overdue() == 0:
				break
		team.recovery(first)
	var race_dates: Array[int] = []
	if local >= 2:
		race_dates.assign([first + 7, first + 17])
		if local <= 5:
			race_dates.append(first + 24)
	var next_race := 0
	var cursor := first
	while cursor < last:
		var next := last
		if next_race < race_dates.size():
			next = mini(next, race_dates[next_race])
		for team in teams:
			next = mini(next, team.next_due())
			if not team.supervised and not team.arrears.is_empty():
				next = mini(next, int(team.arrears[0]["day"]) + 90)
		if next <= cursor:
			push_error("Fila de eventos do LAB-004 não avançou")
			return false
		for team in teams:
			team.complete(next)
		if next_race < race_dates.size() and next == race_dates[next_race]:
			var grid := _ranking(false)
			for team in teams:
				team.gp(grid[team.id], next)
			next_race += 1
		if next == last and local == 11:
			var grid := _ranking(true)
			for team in teams:
				team.close_year(grid[team.id], year, next)
				_graduate(team, next)
		for team in teams:
			team.recovery(next)
		cursor = next
	day = last
	for team in teams:
		if not team.invariant(month):
			push_error("Invariante de recursos violada em %s, mês %d" % [team.id, month])
			return false
	return true


func _change_profile(team: Team, date: int) -> void:
	if _fixed_policy:
		return
	var choice := team.profile
	if team.supervised or team.overdue() > 0:
		choice = 1
	elif team.misses >= 2 and (month - 1) % 12 == 0:
		choice = 4 if team.sponsor.is_empty() else (5 if team.profile != 5 else 0)
	elif team.cleared > 0 and team.profile == 1 and team.free_cash() > team.monthly_cost()[0] * 12:
		choice = 5
	if choice != team.profile:
		var reason := "inadimplencia" if team.overdue() > 0 else (
			"resultados_abaixo_da_meta" if team.misses >= 2 else "liquidez_recuperada")
		_emit.call(team, date, "mudanca_perfil", "aceita", reason + "_" + _profiles[choice][0], choice)
		team.profile = choice


func _negotiate(team: Team, year: int, date: int) -> void:
	var crisis := _scenario == "crise"
	# Consumo fixo por equipe-mês, inclusive quando a proposta está indisponível.
	var investor_roll: int = _market.next_int(100).value
	var sponsor_roll: int = _market.next_int(100).value
	if (month - 1) % 12 == 0 and month > 1 and team.investor["until"] < month:
		var chance := 74 if team.profile == 4 else 50
		var available: bool = investor_roll < chance and (not crisis or year >= 9)
		if available:
			var terms := team.investor_terms(team.investor["profile"])
			var amount := I.ratio(team.indexed(terms["capitalCents"]), 750 + team.reputation * 5, 1000)
			if not team.credit(amount):
				team.financial_error = true
				return
			team.investor = {"annual": amount, "until": month + 11, "target": terms["targetConstructorsPosition"],
				"profile": team.investor["profile"]}
			_emit.call(team, date, "investidor", "aceita", "contrato_anual_assinado", amount)
		else:
			_emit.call(team, date, "investidor", "recusada", "sem_oferta", 0)
	if (month - 1) % 3 != 0:
		return
	var free_slot := -1
	for slot in range(7):
		if not team.sponsor.any(func(contract: Dictionary) -> bool: return contract["slot"] == slot):
			free_slot = slot
			break
	var roll := sponsor_roll
	var loss := (_scenario == "perda_patrocinio" and year >= 4) or (crisis and year < 9)
	if free_slot < 0 or loss or roll >= (72 if team.profile == 4 else 42):
		var reason := "espacos_ocupados" if free_slot < 0 else ("choque_sem_ofertas" if loss else "sem_oferta")
		_emit.call(team, date, "patrocinio", "recusada", reason, 0)
		return
	var annual := I.ratio(team.indexed(team.economy(1 if free_slot == 0 else 2)), 750 + team.reputation * 5, 1000)
	var monthly := I.ratio(annual, 1, 12)
	if not team.credit(monthly):
		team.financial_error = true
		return
	team.sponsor.append({"slot": free_slot, "monthly": monthly, "until": month + 11})
	_emit.call(team, date, "patrocinio", "aceita", "espaco_" + str(free_slot), monthly)


func _prepare_market() -> void:
	candidates.clear()
	for i in range(I.MONTHLY_OPEN_SLOTS * 2):
		var serial := (month - 1) * I.MONTHLY_OPEN_SLOTS * 2 + i + 1
		var skill := 38 + int(_market.next_int(44).value)
		candidates.append({"id": "mercado-%05d" % serial, "serial": serial,
			"role": "pilot" if i < I.MONTHLY_OPEN_SLOTS else "engineer",
			"estimate": skill, "potential_estimate": mini(99, skill + 10)})
	for candidate in _graduates:
		candidates.append(candidate)
	_graduates.clear()


func _market_round(date: int) -> void:
	awards.clear()
	var offers := {}
	for i in range(teams.size()):
		var team := teams[i]
		var view := team.view(month)
		view["id"] = team.id
		view["preference"] = i
		var plan := Policy.plan(view, candidates, _profiles)
		var candidate: Dictionary = plan["candidate"]
		if candidate.is_empty():
			_emit.call(team, date, "contratacao", "recusada", "sem_candidato_para_vaga", 0)
			continue
		var base := I.ENGINEER_MONTHLY
		if candidate["role"] == "pilot":
			base = I.RESERVE_MONTHLY if team.seat() == 2 else I.TITULAR_MONTHLY
		var salary := I.ratio(team.indexed(base), plan["offer_pct"])
		var reason := team.offer_reason(candidate, salary, month)
		if not reason.is_empty():
			_emit.call(team, date, "contratacao", "recusada", reason, salary)
			continue
		var identity: String = candidate["id"]
		if not offers.has(identity):
			offers[identity] = []
		offers[identity].append({"team": team, "salary": salary, "years": plan["years"]})
	for candidate in candidates:
		var identity: String = candidate["id"]
		if not offers.has(identity):
			continue
		var proposals: Array = offers[identity]
		proposals.sort_custom(_prefers)
		var winner: Dictionary = proposals[0]
		var employer: Team = winner["team"]
		if not employer.pay(winner["salary"], candidate["role"] == "engineer"):
			push_error("Oferta vencedora perdeu cobertura")
			continue
		employer.careers.append({"id": identity, "role": candidate["role"], "salary": winner["salary"],
			"until": month + winner["years"] * 12 - 1, "seat": employer.seat() if candidate["role"] == "pilot" else -1,
			"skill": candidate["estimate"], "potential": candidate["potential_estimate"]})
		awards[identity] = employer.id
		_emit.call(employer, date, "contratacao", "aceita", identity + "_" + candidate["role"], winner["salary"])
		for loser in proposals.slice(1):
			_emit.call(loser["team"], date, "contratacao", "recusada", "concorrencia_" + identity, loser["salary"])


static func _prefers(a: Dictionary, b: Dictionary) -> bool:
	var av := _offer_score(a)
	var bv := _offer_score(b)
	if av != bv:
		return av > bv
	return a["team"].id < b["team"].id


static func _offer_score(offer: Dictionary) -> int:
	@warning_ignore("integer_division")
	return offer["salary"] / 10_000 + offer["years"] * 5 + offer["team"].reputation * 2


func _graduate(team: Team, date: int) -> void:
	for i in range(team.youth.size() - 1, -1, -1):
		var person := team.youth[i]
		if person["age"] >= 24:
			_serial += 1
			_graduates.append({"id": person["id"], "serial": 1_000_000 + _serial, "role": "pilot",
				"estimate": person["skill"], "potential_estimate": person["potential"], "academy": team.id})
			team.youth.remove_at(i)
			_emit.call(team, date, "graduacao", "executada", person["id"], person["skill"])


func _ranking(annual: bool) -> Dictionary:
	var bins := [[], [], []]
	for team in teams:
		var pilots := 0
		var sum_skill := 0
		for person in team.careers:
			if person["role"] == "pilot" and person["seat"] < 2:
				pilots += 1
				sum_skill += person["skill"]
		var weakness := 20 if _scenario == "resultado_fraco" and team.id.ends_with("01") else 0
		@warning_ignore("integer_division")
		var score := sum_skill / 2 + team.tech - weakness + int(_sport.next_int(I.SPORT_NOISE).value)
		if not annual and pilots == 0:
			score -= 200
		bins[team.tier].append({"id": team.id, "score": score})
	bins[player_tier].append({"id": "vaga_publica", "score": 55 + int(_sport.next_int(I.SPORT_NOISE).value)})
	var result := {}
	for bin in bins:
		bin.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return a["score"] > b["score"] if a["score"] != b["score"] else a["id"] < b["id"])
		for i in range(bin.size()):
			result[bin[i]["id"]] = i + 1
	return result
