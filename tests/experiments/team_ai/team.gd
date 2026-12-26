extends RefCounted

const I := preload("res://tests/experiments/team_ai/inputs.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Money := preload("res://core/domain/values/money.gd")
const NEVER := 999_999

var id := ""
var category: Dictionary
var tier := 0
var profile := 0
var reputation := I.STARTING_REPUTATION
var cash := 0
var cap := 0
var used := 0
var index := 1_000_000
var assets := {}
var buildings: Array[Dictionary] = []
var careers: Array[Dictionary] = []
var youth: Array[Dictionary] = []
var projects: Array[Dictionary] = []
var versions := [0, 0, 0]
var tech := 0
var material_units := 0
var material_purchased := 0
var produced := 0
var _project_sequence := 0
var titles := 0
var position := 0
var misses := 0
var arrears: Array[Dictionary] = []
var supervised := false
var cleared := 0
var loans: Array[Dictionary] = []
var sponsor: Array[Dictionary] = []
var investor := {"annual": 0, "until": 0, "target": 0, "profile": 0}
var history: Array[Dictionary] = []
var month_open := 0
var credits := 0
var debits := 0
var debt_open := 0
var overdue_open := 0
var cap_open := 0
var regulated_spent := 0
var borrowed := 0
var principal_paid := 0
var billed := 0
var settled := 0
var financial_error := false
var initial_profile := 0
var investment := 0
var event: Callable
var _data: Dictionary
var _rules: Array
var _future_gp := 0
var _future_months := 0


func setup(data: Dictionary, division: Dictionary, identity: String, policy: int, funding: int,
		emit_event: Callable, profiles: Array = I.PROFILES) -> void:
	_data = data
	_rules = profiles
	id = identity
	category = division
	tier = category["tier"] - 1
	profile = policy
	initial_profile = policy
	cap = category["annualCostCapCents"]
	reputation = data["career_defaults"][0]["initialReputation"]
	event = emit_event
	var reference := investor_terms(funding)
	investor = {"annual": reference["capitalCents"], "until": 12,
		"target": reference["targetConstructorsPosition"], "profile": funding}
	_credit_required(investor["annual"])
	var minimum: int = category["minimumCoreFacilityLevel"]
	for facility in I.MANDATORY:
		for level in range(1, minimum + 1):
			var cost := build_cost(facility, level)
			if not pay(cost, false):
				push_error("Capital inicial insuficiente para infraestrutura")
				return
			_add_level(facility, cost)
	for i in range(3):
		var salary := I.TITULAR_MONTHLY if i < 2 else I.RESERVE_MONTHLY
		careers.append({"id": "%s-inicial-%d" % [id, i], "role": "pilot", "salary": salary,
			"until": 12, "seat": i, "skill": 50, "potential": 58})


func investor_terms(funding: int) -> Dictionary:
	for value in _data["investor_profiles"][funding]["categoryReferences"]:
		if value["categoryId"] == category["id"]:
			return value
	return {}


func indexed(cents: int) -> int:
	return I.ratio(cents, index, 1_000_000)


func economy(field: int) -> int:
	return I.ECONOMY[tier][field] * 100


func level(key: String) -> int:
	return assets[key]["level"] if assets.has(key) else 0


func _facility(key: String) -> Dictionary:
	return _data["facilities"][key]


func build_cost(key: String, next: int) -> int:
	return indexed(I.ratio(_facility(key)["baseBuildCents"],
		_data["facility_levels"][next - 1]["incrementalBuildPercent"]))


func _add_level(key: String, cost: int) -> void:
	if not assets.has(key):
		assets[key] = {"level": 0, "basis": 0}
	assets[key]["level"] += 1
	# Base histórica convertida a preços do ano 1, para venda indexada.
	assets[key]["basis"] += I.ratio(cost, 1_000_000, index)


func credit(amount: int) -> bool:
	if not _fits(cash, amount) or not _fits(credits, amount):
		return false
	cash += amount
	credits += amount
	return true


func _credit_required(amount: int) -> void:
	if not credit(amount):
		financial_error = true


static func _fits(current: int, amount: int) -> bool:
	# Todos os saldos e acumuladores monetários deste livro são não negativos.
	return current >= 0 and amount >= 0 and current <= I.MAX_MONEY and amount <= I.MAX_MONEY - current


func pay(amount: int, regulated: bool) -> bool:
	if not _fits(debits, amount) or amount > cash or (regulated and not _can_regulate(amount)):
		return false
	cash -= amount
	debits += amount
	_regulate(amount if regulated else 0)
	return true


func _can_regulate(amount: int) -> bool:
	return _fits(used, amount) and _fits(regulated_spent, amount) and amount <= cap - used


func _regulate(amount: int) -> void:
	used += amount
	regulated_spent += amount


func _can_bill(amount: int, regulated: bool, day: int) -> bool:
	return day >= 0 and _fits(billed, amount) and _fits(overdue(), amount) \
		and (not regulated or _can_regulate(amount))


func bill(amount: int, regulated: bool, day: int, note: Dictionary = {}) -> bool:
	if not _can_bill(amount, regulated, day):
		return false
	if not note.is_empty() and (typeof(note.get("overdue")) != TYPE_INT or note["overdue"] < amount):
		return false
	if amount > 0:
		_regulate(amount if regulated else 0)
		billed += amount
		arrears.append({"cents": amount, "day": day, "note": note})
	return true


func _bill_required(amount: int, regulated: bool, day: int) -> void:
	if not bill(amount, regulated, day):
		financial_error = true


func settle() -> void:
	while cash > 0 and not arrears.is_empty():
		var row := arrears[0]
		var amount := mini(cash, row["cents"])
		var loan: Dictionary = row["note"]
		if not _fits(settled, amount) or (not loan.is_empty() and
				(not _fits(principal_paid, amount) or amount > loan["overdue"])) or not pay(amount, false):
			financial_error = true
			return
		settled += amount
		row["cents"] -= amount
		if not loan.is_empty():
			loan["overdue"] -= amount
			principal_paid += amount
		if row["cents"] == 0:
			arrears.pop_front()


func overdue() -> int:
	var amount := 0
	for row in arrears:
		amount += row["cents"]
	return amount


func debt() -> int:
	var total := 0
	for loan in loans:
		total += loan["scheduled"] + loan["overdue"]
	return total


func people(role: String) -> int:
	var count := 0
	for candidate in careers:
		count += int(candidate["role"] == role)
	return count


func seat() -> int:
	for slot in range(3):
		if not careers.any(func(person: Dictionary) -> bool: return person["role"] == "pilot" and person["seat"] == slot):
			return slot
	return -1


func monthly_cost() -> Array[int]:
	var regulated := indexed(I.TECHNICIAN_MONTHLY + I.RACE_ENGINEER_MONTHLY)
	var external := indexed(I.ADMIN_MONTHLY)
	for key in assets:
		external += indexed(_facility(key)["baseMonthlyMaintenanceCents"]) * level(key)
	if level("facility:training_center") > 0:
		external += indexed(I.INSTRUCTOR_MONTHLY)
	for person in careers:
		if person["role"] == "engineer":
			regulated += person["salary"]
		else:
			external += person["salary"]
	return [regulated, external + indexed(I.YOUTH_MONTHLY) * youth.size()]


func committed_projects() -> int:
	var value := 0
	for project in projects:
		value += project["manufacture"] if project["phase"] == "desenvolvimento" else 0
	return value


func guaranteed(month: int) -> int:
	var revenue := economy(0)
	var season_end := (month - 1) / 12 * 12 + 12
	if investor["until"] >= month:
		revenue += investor["annual"]
	for contract in sponsor:
		revenue += maxi(0, mini(contract["until"], season_end) - month + 1) * contract["monthly"]
	return revenue


func service() -> int:
	var total := 0
	for loan in loans:
		total += loan["payment"] if loan["scheduled"] > 0 else 0
	return total


func cap_reserved(month: int) -> int:
	var remaining: int = 12 - (month - 1) % 12 - 1
	return remaining * monthly_cost()[0] + _future_gp * indexed(economy(5)) + committed_projects()


func free_cash() -> int:
	if not arrears.is_empty():
		return 0
	var cost := monthly_cost()
	var cushion: int = _rules[profile][2]
	return maxi(0, cash - committed_projects() - _future_gp * indexed(economy(5))
		- cushion * (cost[0] + cost[1] + service()))


func begin_month(absolute_month: int, day: int) -> void:
	month_open = cash
	credits = 0
	debits = 0
	investment = 0
	debt_open = debt()
	overdue_open = overdue()
	borrowed = 0
	principal_paid = 0
	billed = 0
	settled = 0
	regulated_spent = 0
	var month := (absolute_month - 1) % 12 + 1
	_future_months = 12 - month
	if month == 1:
		if absolute_month > 1:
			index = I.ratio(index, 103)
		cap = indexed(category["annualCostCapCents"])
		used = 0
		_future_gp = category["racesPerSeason"]
		_credit_required(economy(0))
		if absolute_month > 1 and investor["until"] >= absolute_month:
			_credit_required(investor["annual"])
	cap_open = used
	careers = careers.filter(func(person: Dictionary) -> bool: return person["until"] >= absolute_month)
	sponsor = sponsor.filter(func(contract: Dictionary) -> bool: return contract["until"] >= absolute_month)
	for contract in sponsor:
		_credit_required(contract["monthly"])
	# Contratos juvenis são mensais nesta hipótese; suspende novos
	# desembolsos de academia durante supervisão.
	if supervised:
		youth.clear()
	var monthly := monthly_cost()
	_bill_required(monthly[0], true, day)
	_bill_required(monthly[1], false, day)
	for loan in loans:
		var interest := I.ratio(loan["scheduled"] + loan["overdue"], 1)
		var principal: int = loan["scheduled"] if loan["months"] == 1 else 			mini(loan["scheduled"], maxi(0, loan["payment"] - interest))
		if not _can_bill(interest + principal, false, day):
			financial_error = true
			return
		loan["scheduled"] -= principal
		loan["overdue"] += principal
		loan["months"] = maxi(0, loan["months"] - 1)
		if not bill(interest, false, day) or not bill(principal, false, day, loan):
			financial_error = true
			return
	settle()
	loans = loans.filter(func(note: Dictionary) -> bool: return note["scheduled"] + note["overdue"] > 0)


func view(month: int) -> Dictionary:
	return {"month": month, "profile": profile, "cash_free": free_cash(), "overdue": overdue(),
		"recovery": supervised, "monthly_required": monthly_cost()[0] + monthly_cost()[1],
		"sponsor_count": sponsor.size(), "pilots": people("pilot"), "engineers": people("engineer"),
		"engineering_capacity": level("facility:research_aero") * 5}


func offer_reason(candidate: Dictionary, salary: int, month: int) -> String:
	if supervised or not arrears.is_empty():
		return "recuperacao"
	if candidate["role"] == "pilot":
		if people("pilot") >= 3:
			return "assentos_ocupados"
	elif people("engineer") >= level("facility:research_aero") * 5:
		return "capacidade_engenharia"
	var hiring_reserve := (1 + _future_months) * salary
	if hiring_reserve > free_cash():
		return "caixa_reservado"
	if candidate["role"] == "engineer" and hiring_reserve > cap - used - cap_reserved(month):
		return "teto_reservado"
	return ""


func action(name: String, month: int, day: int) -> String:
	match name:
		"projeto":
			return _start_project(month, day)
		"jovem":
			var limit := mini(4, level("facility:training_center"))
			if youth.size() >= limit:
				return "capacidade_academia"
			if indexed(I.YOUTH_MONTHLY) * (1 + int(_rules[profile][2])) > free_cash():
				return "caixa_reservado"
			pay(indexed(I.YOUTH_MONTHLY), false)
			investment += indexed(I.YOUTH_MONTHLY)
			youth.append({"id": id + "-jovem-" + str(month), "age": 16, "skill": 43, "potential": 72})
		"vender":
			return _sell_asset()
		"reestruturar":
			for loan in loans:
				if not loan["restructured"] and loan["scheduled"] > 0:
					loan["months"] = 24
					loan["payment"] = installment_amount(loan["scheduled"], 24)
					loan["restructured"] = true
					return ""
			return "sem_credito_reestruturavel"
		"suspender_opcionais":
			youth.clear()
			return ""
		"credito":
			return _borrow(month)
		_:
			return _start_build(I.WORK[name], day)
	return ""


func _start_build(key: String, day: int) -> String:
	var current := level(key)
	if current >= mini(I.FACILITY_EXPERIMENTAL_LIMIT, _facility(key)["maxLevel"]):
		return "limite_instalacao"
	for work in buildings:
		if work["key"] == key:
			return "obra_em_andamento"
	var cost := build_cost(key, current + 1)
	var extra := indexed(_facility(key)["baseMonthlyMaintenanceCents"])
	if key == "facility:training_center" and current == 0:
		extra += indexed(I.INSTRUCTOR_MONTHLY)
	if cost + extra * int(_rules[profile][2]) > free_cash():
		return "caixa_reservado"
	if not pay(cost, false):
		return "caixa_insuficiente"
	investment += cost
	buildings.append({"key": key, "cost": cost,
		"due": day + _data["facility_levels"][current]["buildDays"]})
	return ""


func _start_project(month: int, day: int) -> String:
	if (month - 1) % 12 < 2:
		return "pre_temporada"
	var center := level("facility:research_aero")
	if center == 0 or people("engineer") == 0:
		return "infraestrutura_ou_engenheiro"
	if projects.size() >= mini(mini(center, level("facility:factory")), people("engineer")):
		return "capacidade_produtiva"
	var component := versions.find(versions.min())
	for project in projects:
		if project["component"] == component:
			return "componente_em_desenvolvimento"
	var spec: Array = I.COMPONENTS[component]
	var units: int = spec[5][tier]
	if material_units + units + 1 > level("facility:warehouse") * 145:
		return "capacidade_almoxarifado"
	var development := indexed(spec[1] * 100 * I.MULTIPLIERS[tier])
	var manufacture := indexed(spec[2] * 100 * I.MULTIPLIERS[tier]) + units * indexed(I.MATERIAL_UNIT)
	if development + manufacture > cap - used - cap_reserved(month):
		return "teto_reservado"
	if development + manufacture > free_cash():
		return "caixa_reservado"
	if not pay(development, true):
		return "caixa_insuficiente"
	investment += development
	_project_sequence += 1
	var project_id := "%s-p%04d" % [id, _project_sequence]
	event.call(self, day, "projeto_iniciado", "executada", project_id + "_" + spec[0], development)
	projects.append({"id": project_id, "component": component, "phase": "desenvolvimento", "due": day + spec[3],
		"manufacture": manufacture, "units": units, "year": (month - 1) / 12 + 1})
	return ""


func _sell_asset() -> String:
	for key in ["facility:training_center", "facility:research_aero"]:
		if level(key) == 0 or (key == "facility:training_center" and not youth.is_empty()) 				or (key == "facility:research_aero" and (not projects.is_empty() or people("engineer") > 0)):
			continue
		if buildings.any(func(work: Dictionary) -> bool: return work["key"] == key):
			continue
		var proceeds := I.ratio(indexed(assets[key]["basis"]), 60)
		if not credit(proceeds):
			return "credito_fora_da_faixa"
		assets.erase(key)
		return ""
	return "sem_ativo_ocioso_vendavel"


func _borrow(month: int) -> String:
	if reputation < 5 or not arrears.is_empty():
		return "elegibilidade"
	var guarantee := guaranteed(month)
	var limit := Money.apply_ratio(guarantee, 30, 100, Money.ROUND_FLOOR)
	var principal := mini(int(limit.value) - debt(), monthly_cost()[0] + monthly_cost()[1])
	if principal <= 0:
		return "limite_divida"
	var payment := installment_amount(principal, 12)
	if service() + payment > I.ratio(guarantee, 25, 1200):
		return "servico_divida"
	if not _fits(debt(), principal) or not _fits(borrowed, principal) or not credit(principal):
		return "credito_fora_da_faixa"
	borrowed += principal
	loans.append({"scheduled": principal, "overdue": 0, "months": 12, "payment": payment, "restructured": false})
	return ""


static func installment_amount(principal: int, term: int) -> int:
	var factor := 100_000_000
	var total := 0
	for _i in range(term):
		factor = I.ratio(factor, 100, 101)
		total += factor
	@warning_ignore("integer_division")
	return maxi(1, principal / total * 100_000_000 + I.ratio(principal % total, 100_000_000, total))


func next_due() -> int:
	var next := NEVER
	for work in buildings:
		next = mini(next, work["due"])
	for project in projects:
		next = mini(next, project["due"])
	return next


func complete(day: int) -> void:
	for i in range(buildings.size() - 1, -1, -1):
		var work := buildings[i]
		if work["due"] == day:
			_add_level(work["key"], work["cost"])
			event.call(self, day, "obra_concluida", "executada", work["key"], work["cost"])
			buildings.remove_at(i)
	for i in range(projects.size() - 1, -1, -1):
		var project := projects[i]
		if project["due"] != day:
			continue
		var spec: Array = I.COMPONENTS[project["component"]]
		if project["phase"] == "desenvolvimento":
			if not arrears.is_empty() or not pay(project["manufacture"], true):
				event.call(self, day, "fabricacao", "recusada", "compromisso_sem_cobertura", project["manufacture"])
				projects.remove_at(i)
				continue
			material_units += project["units"]
			material_purchased += project["units"]
			material_units -= project["units"]
			investment += project["manufacture"]
			project["phase"] = "fabricacao"
			project["due"] = day + spec[4]
			event.call(self, day, "fabricacao", "executada", project["id"] + "_" + spec[0], project["manufacture"])
		else:
			versions[project["component"]] += 1
			produced += 1
			tech = mini(100, tech + 2)
			event.call(self, day, "projeto_concluido", "executada", project["id"] + "_" + spec[0], project["year"])
			projects.remove_at(i)


func gp(rank: int, day: int) -> void:
	_future_gp -= 1
	_bill_required(indexed(economy(5)), true, day)
	var multiplier: int = I.MULTIPLIERS[tier]
	for person in careers:
		if person["role"] != "pilot" or person["seat"] >= 2:
			continue
		var position_index: int = rank * 2 - 2 + person["seat"]
		if position_index < I.GP_PRIZES.size():
			_credit_required(I.GP_PRIZES[position_index] * 100 * multiplier)
		if position_index <= 2:
			_bill_required(I.ratio(person["salary"], [30, 20, 10][position_index]), false, day)


func close_year(rank: int, year: int, day: int) -> void:
	position = rank
	titles += int(rank == 1)
	if rank == 1:
		for person in careers:
			if person["role"] == "pilot" and person["seat"] < 2:
				_bill_required(person["salary"], false, day)
	_credit_required(economy(4) + I.ratio(economy(3) - economy(4), category["gridSize"] - rank, category["gridSize"] - 1))
	if investor["until"] >= year * 12:
		var gap: int = rank - investor["target"]
		var penalties := [0, 5, 10, 20, 30, 40, 50]
		if gap > 0:
			_bill_required(I.ratio(investor["annual"], penalties[mini(gap, 6)]), false, day)
		elif gap < 0:
			_credit_required(I.ratio(investor["annual"], mini(-gap * 5, 25)))
		misses = misses + 1 if gap > 0 else 0
		reputation = clampi(reputation + (-3 if gap > 0 else (4 if gap < 0 else 2)), 0, 100)
	else:
		misses = misses + 1 if rank > category["gridSize"] / 2 else 0
	history.append({"year": year, "rank": rank, "titles": titles, "profile": profile,
		"pilots": careers.filter(func(p: Dictionary) -> bool: return p["role"] == "pilot").map(func(p: Dictionary) -> String: return p["id"])})
	for person in youth:
		person["age"] += 1
		person["skill"] = mini(person["potential"], person["skill"] + 2)


func recovery(day: int) -> void:
	settle()
	if arrears.is_empty() and supervised:
		supervised = false
		cleared += 1
		event.call(self, day, "recuperacao", "executada", "obrigacoes_regularizadas", 0)
	elif not arrears.is_empty() and day - int(arrears[0]["day"]) >= 90 and not supervised:
		supervised = true
		event.call(self, day, "recuperacao", "executada", "prazo_90_dias", overdue())


func invariant(month: int) -> bool:
	return not financial_error and cash == month_open + credits - debits and cash >= 0 and used >= 0 \
		and debt() == debt_open + borrowed - principal_paid \
		and overdue() == overdue_open + billed - settled and used == cap_open + regulated_spent 		and used + cap_reserved(month) <= cap and material_units >= 0 		and material_units <= level("facility:warehouse") * 145 and people("pilot") <= 3 		and projects.size() <= level("facility:factory")
