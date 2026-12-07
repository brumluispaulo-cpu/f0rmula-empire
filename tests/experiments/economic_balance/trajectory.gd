extends RefCounted

const Rules := preload("res://tests/experiments/economic_balance/economic_rules.gd")
const Inputs := preload("res://tests/experiments/economic_balance/economic_inputs.gd")
const H := preload("res://tests/experiments/economic_balance/hypotheses.gd")
const Ledger := preload("res://tests/experiments/economic_balance/ledger.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")
const Result := preload("res://core/contracts/result.gd")

var book := Ledger.new()
var category: Dictionary
var profile: Dictionary
var investor_id: String
var strategy: Dictionary
var assumptions: Dictionary
var nominal: Dictionary
var cap := 0
var reputation := 0
var position := 0
var goal_state := 0
var goals_evaluated := 0
var goals_met := 0
var expired_day := -1
var gross_assets := 0
var races := 0
var guaranteed := 0
var reserve_cap := 0
var cash_capacity := 0
var project_capacity := 0
var _day := 0
var _year := 0
var _index := 1_000_000
var _notes: Array[Dictionary] = []
var _sponsors: Array[Dictionary] = []
var _investor := {"annual": 0, "ends": 0}
var _commercial: Rng
var _sport: Rng
var _facilities := {}
var _levels: Array
var _wages: Array[int] = []
var _payroll_ends := 0
var _funding: Dictionary


func configure(data: Dictionary, category_index: int, profile_index: int,
		policy: Dictionary, hypothesis: Dictionary, seed_value: int) -> void:
	category = data["categories"][category_index]
	profile = data["investor_profiles"][profile_index]
	for investor in data["investors"]:
		if investor["initialOfferProfileId"] == profile["id"]:
			investor_id = investor["id"]
			break
	nominal = Inputs.category_economy(category["tier"])
	reputation = data["career_defaults"][0]["initialReputation"]
	strategy = policy
	assumptions = hypothesis
	_levels = data["facility_levels"]
	for facility in data["facilities"]:
		_facilities[facility["id"]] = {"record": facility, "level": 0, "ready": -1}
	for reference in profile["categoryReferences"]:
		if reference["categoryId"] == category["id"]:
			_funding = reference
	_commercial = Rng.create(seed_value).value
	_sport = Rng.create(seed_value + 1_000_000).value
	_sponsors.resize(7)
	for slot in range(7):
		_sponsors[slot] = {"annual": 0, "ends": 0, "monthly": true}


func current_day() -> int:
	return _day


func target() -> int:
	return _funding["targetConstructorsPosition"]


func debt() -> int:
	var total := 0
	for note in _notes:
		total += note["scheduled"] + note["overdue"]
	return total


func month(year: int, month_number: int) -> bool:
	book.reset_period()
	if month_number == 1:
		_open_year(year)
	var first := _day + 1
	var last: int = _day + H.DAYS[month_number - 1]
	var dates: Array[int] = [first]
	if month_number >= 3:
		dates.append(first + 7)
		dates.append(first + 17)
		if month_number <= 6:
			dates.append(first + 24)
	dates.append(last)
	for date in dates:
		var oldest := book.oldest()
		if oldest >= 0 and oldest + Rules.RECOVERY_DAYS < date:
			expired_day = oldest + Rules.RECOVERY_DAYS
			_day = expired_day
			_update_capacity(month_number)
			return false
		_complete_works(date)
		if date == first:
			_open_month(month_number, date)
		elif date == last:
			if month_number == 12:
				_close_year(date)
		else:
			_race(date)
		book.settle()
		if book.expired(date):
			expired_day = date
			_day = date
			_update_capacity(month_number)
			return false
	_day = last
	_update_capacity(month_number)
	return true


func _open_year(year: int) -> void:
	_year = year
	if year > 1:
		_index = Rules.ratio(_index, 103)
	cap = _indexed(category["annualCostCapCents"])
	book.consumed = 0
	races = 0
	goal_state = 0
	var shock := _draw(_sport, 51) - 25
	var score: int = clampi(50 + strategy["skill"] + shock, 0, 99)
	@warning_ignore("integer_division")
	position = 1 + (100 - score - 1) * category["gridSize"] / 100

	# Sorteios em slots fixos, mesmo com contratos vigentes. Sensibilidades
	# compartilham o fluxo comercial e esportivo para a mesma semente.
	var renewal := _draw(_commercial, 100)
	if year == 1:
		_investor = {"annual": _funding["capitalCents"], "ends": assumptions["investor_years"]}
	elif year > _investor["ends"]:
		var offer := 0
		if renewal < assumptions["investor_probability"]:
			offer = _commercial_offer(_funding["capitalCents"])
			offer = Rules.ratio(offer, assumptions["investor_renewal_pct"])
		_investor = {"annual": offer, "ends": year + assumptions["investor_years"] - 1 if offer > 0 else year}
	for slot in range(7):
		var roll := _draw(_commercial, 100)
		var duration := 1 + _draw(_commercial, 5)
		var monthly := _draw(_commercial, 2) == 0
		if year > _sponsors[slot]["ends"]:
			var offer := 0
			if roll < assumptions["sponsor_probability"]:
				offer = _commercial_offer(nominal["sponsor_main" if slot == 0 else "sponsor_other"])
			_sponsors[slot] = {"annual": offer, "ends": year + duration - 1 if offer > 0 else year, "monthly": monthly}
	guaranteed = _tv() + int(_investor["annual"])
	for sponsor in _sponsors:
		guaranteed += sponsor["annual"]
	if year > _payroll_ends:
		_wages.clear()
		for role in range(Inputs.GDD_WAGES.size()):
			_wages.append(_indexed(Inputs.wage(role, strategy["band"])))
		_wages.append(_indexed(assumptions["pilot_monthly_cents"]))
		_payroll_ends = year + assumptions["roster_years"] - 1


func _open_month(month_number: int, day: int) -> void:
	if month_number == 1:
		_credit("investment", _investor["annual"])
		if _year == 1:
			_buy_initial_core(day)
		_credit("tv", _tv())
	for sponsor in _sponsors:
		var annual: int = sponsor["annual"]
		if sponsor["monthly"]:
			@warning_ignore("integer_division")
			var ordinary := annual / 12
			_credit("sponsor", ordinary + (annual % 12 if month_number == 12 else 0))
		elif month_number == 1:
			_credit("sponsor", annual)
	var payroll := _payroll()
	_due("staff_in", payroll[0], day)
	_due("staff_out", payroll[1], day)
	_due("pilot_pay", payroll[2], day)
	_due("maintenance", _maintenance(), day)
	for note in _notes:
		var bill := Rules.installment(note)
		_due("interest", bill["interest"], day)
		_due("principal_due", bill["principal"], day, note)
	book.settle()
	_notes = _notes.filter(func(note: Dictionary) -> bool: return note["scheduled"] + note["overdue"] > 0)
	_update_capacity(month_number)
	if month_number == assumptions["project_year_month"]:
		_project(day)
	if month_number == assumptions["facility_month"]:
		_facility_project(day)
	if month_number == 12 and strategy["early_pay"]:
		_early_pay(day)


func _race(day: int) -> void:
	races += 1
	var grid: int = category["gridSize"] * category["carsPerTeam"]
	var midpoint := position * 2 - 1
	var first: int = clampi(midpoint + _draw(_sport, 13) - 6, 1, grid)
	var second: int = clampi(midpoint + _draw(_sport, 15) - 7, 1, grid)
	if second == first:
		second += 1 if second < grid else -1
	if assumptions["prizes_enabled"]:
		for place in [first, second]:
			if place <= nominal["race"].size():
				_credit("race_prize", _public(nominal["race"][place - 1]))
	_due("gp", _indexed(nominal["gp"]), day)


func _close_year(day: int) -> void:
	if assumptions["prizes_enabled"]:
		_credit("championship", Rules.championship(_public(nominal["champion"]), _public(nominal["last"]),
			category["gridSize"], position))
	if _investor["annual"] > 0:
		var adjustment := Rules.investor_adjustment(_investor["annual"], target(), position)
		goal_state = 1 if position <= target() else -1
		goals_evaluated += 1
		goals_met += int(goal_state == 1)
		reputation = clampi(reputation + (4 if adjustment > 0 else (2 if goal_state == 1 else -3)), 0, 100)
		if adjustment >= 0:
			_credit("investor_bonus", adjustment)
		else:
			_due("investor_fine", -adjustment, day)


func _buy_initial_core(day: int) -> void:
	for facility in _facilities.values():
		if facility["record"]["mandatoryCore"]:
			for level in range(1, category["minimumCoreFacilityLevel"] + 1):
				_build(facility, level, day, true)


func _build(facility: Dictionary, level: int, day: int, immediate: bool) -> void:
	var cost := _build_cost(facility, level)
	_due("construction", cost, day)
	book.settle()
	gross_assets += cost
	if immediate:
		facility["level"] = level
	else:
		facility["ready"] = day + int(_levels[level - 1]["buildDays"])


func _build_cost(facility: Dictionary, level: int) -> int:
	return _indexed(Rules.ratio(facility["record"]["baseBuildCents"], _levels[level - 1]["incrementalBuildPercent"]))


func _complete_works(day: int) -> void:
	for facility in _facilities.values():
		if facility["ready"] >= 0 and facility["ready"] <= day:
			facility["level"] += 1
			facility["ready"] = -1


func _facility_project(day: int) -> void:
	var research: Dictionary = _facilities["facility:research_aero"]
	var next := int(research["level"]) + 1
	if next <= mini(assumptions["facility_max_level"], research["record"]["maxLevel"]) 			and research["ready"] < 0 and _build_cost(research, next) <= cash_capacity \
			and (next > 1 or Rules.available_cap(cap, book.consumed, reserve_cap) >=
				(12 - assumptions["facility_month"]) * int(strategy["engineers"]) * _wages[5]):
		_build(research, next, day, false)


func _payroll() -> Array[int]:
	var minimum: int = category["minimumCoreFacilityLevel"]
	var research := int(_facilities["facility:research_aero"]["level"])
	var research_salary: int = mini(strategy["engineers"], 5 * research) * _wages[5]
	var included := minimum * (2 * _wages[0] + 3 * _wages[1] + _wages[2]) + research_salary
	var outside := minimum * (2 * _wages[3] + _wages[4])
	return [included, outside, category["titularSlotsPerTeam"] * _wages[6]]


func _maintenance() -> int:
	var total := 0
	for facility in _facilities.values():
		total += _indexed(facility["record"]["baseMonthlyMaintenanceCents"]) * int(facility["level"])
	return total


func _update_capacity(month_number: int) -> void:
	var payroll := _payroll()
	# Reserva de folha futura com a capacidade atual; inclui nova folha do
	# centro já contratado para manter a margem quando entrar em operação.
	var next_staff := 0
	var research: Dictionary = _facilities["facility:research_aero"]
	if research["ready"] >= 0 and research["level"] == 0:
		next_staff = int(strategy["engineers"]) * _wages[5]
	var gp := _indexed(nominal["gp"])
	reserve_cap = (12 - month_number) * (payroll[0] + next_staff) + (category["racesPerSeason"] - races) * gp
	@warning_ignore("integer_division")
	var monthly_gp := gp * int(category["racesPerSeason"]) / 12
	var reserve_cash := int(strategy["reserve"]) * (payroll[0] + payroll[1] + payroll[2] + _maintenance() + monthly_gp + _scheduled_service())
	cash_capacity = maxi(0, book.cash - reserve_cash) if book.obligations.is_empty() else 0
	project_capacity = mini(cash_capacity, Rules.available_cap(cap, book.consumed, reserve_cap))


func _project(day: int) -> void:
	var target_budget := Rules.ratio(Rules.ratio(cap, strategy["project_bp"], 10_000), assumptions["project_scale_pct"])
	var cost := mini(target_budget, Rules.available_cap(cap, book.consumed, reserve_cap))
	if cost > cash_capacity and book.obligations.is_empty():
		_open_loan(cost - cash_capacity, strategy["term"])
	cost = mini(cost, cash_capacity)
	_due("project", cost, day)
	book.settle()


func _open_loan(request: int, months: int) -> void:
	if reputation < assumptions["credit_min_reputation"]:
		return
	var principal := mini(request, maxi(0, Rules.credit_limit(guaranteed) - debt()))
	if principal <= 0:
		return
	var proposed := Rules.payment(principal, months)
	var limit := Rules.ratio(guaranteed, assumptions["service_share_pct"], 1200)
	if not proposed.is_ok or _scheduled_service() + int(proposed.value) > limit:
		return
	_credit("loan_in", principal)
	_notes.append(Rules.loan(principal, months))
	cash_capacity += principal


func _early_pay(day: int) -> void:
	for note in _notes:
		var amount: int = note["scheduled"]
		if amount <= 0 or amount > cash_capacity:
			continue
		note["scheduled"] = 0
		note["overdue"] += amount
		_due("principal_due", amount, day, note)
		book.settle()
		cash_capacity -= amount
	_notes = _notes.filter(func(note: Dictionary) -> bool: return note["scheduled"] + note["overdue"] > 0)


func _scheduled_service() -> int:
	var total := 0
	for note in _notes:
		total += note["fixed"]
	return total


func _tv() -> int:
	return _public(nominal["tv"]) if assumptions["tv_enabled"] else 0


func _public(amount: int) -> int:
	return _indexed(amount) if assumptions["public_indexed"] else amount


func _indexed(amount: int) -> int:
	return Rules.ratio(amount, _index, 1_000_000)


func _commercial_offer(amount: int) -> int:
	return Rules.ratio(_indexed(amount), 750 + 5 * reputation, 1000)


func _draw(rng: Rng, bound: int) -> int:
	return rng.next_int(bound).value


func _credit(kind: String, amount: int) -> void:
	var posted := book.credit(kind, amount)
	assert(posted.is_ok, "overflow de caixa")


func _due(kind: String, amount: int, day: int, note: Dictionary = {}) -> void:
	var posted := book.due(kind, amount, day, note)
	assert(posted.is_ok, "obrigação fora dos limites monetários")
