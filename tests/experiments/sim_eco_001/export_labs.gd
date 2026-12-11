extends SceneTree

const Inputs = preload("res://tests/experiments/economic_balance/economic_inputs.gd")
const Rules = preload("res://tests/experiments/economic_balance/economic_rules.gd")
const AI = preload("res://tests/experiments/team_ai/inputs.gd")
const Policy = preload("res://tests/experiments/team_ai/policy.gd")

func _initialize() -> void:
	var args = OS.get_cmdline_user_args()
	var data = Inputs.catalog_data()
	if not data.is_ok or args.size() != 1:
		quit(1)
		return
	var output = data.value
	output["economy"] = []
	output["wages"] = []
	output["profiles"] = {}
	output["fines_lab"] = []
	output["loan_payments"] = {}
	for tier in range(1, 4):
		output["economy"].append(Inputs.category_economy(tier))
	for role in range(6):
		var bands = []
		for band in range(5):
			bands.append(Inputs.wage(role, band))
		output["wages"].append(bands)
	for index in range(AI.PROFILES.size()):
		var view = {"profile": index, "month": 0, "recovery": false, "overdue": 0,
			"cash_free": 100, "monthly_required": 10, "sponsor_count": 1, "pilots": 3,
			"engineers": 1, "engineering_capacity": 2}
		var plan = Policy.plan(view, [])
		var profile = AI.PROFILES[index]
		output["profiles"][profile[0]] = {"actions": plan["actions"], "salary_pct": plan["offer_pct"],
			"years": plan["years"], "reserve_months": profile[2]}
	for position in range(1, 13):
		output["fines_lab"].append(Rules.investor_adjustment(100, 6, position))
	for term in Rules.TERMS:
		output["loan_payments"][str(term)] = Rules.payment(1000000000000, term).value
	var file = FileAccess.open(args[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(output, "\t") + "\n")
	file.close()
	quit(0)
