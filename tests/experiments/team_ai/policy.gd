extends RefCounted
## A fronteira da política aceita apenas um DTO próprio e ofertas públicas.

const I := preload("res://tests/experiments/team_ai/inputs.gd")

static func plan(view: Dictionary, candidates: Array, profiles: Array = I.PROFILES) -> Dictionary:
	var selected: Array = profiles[view["profile"]]
	var orders: Array = selected[1].duplicate()
	if selected[0] == "equilibrada":
		orders.push_back(orders.pop_front())
		for _n in range(view["month"] % orders.size()):
			orders.push_back(orders.pop_front())
	if view["recovery"] or view["overdue"] > 0:
		orders = ["reestruturar", "vender", "suspender_opcionais"]
	elif view["cash_free"] < view["monthly_required"] and view["sponsor_count"] == 0:
		orders.push_front("credito")
	var best := {}
	var utility := -1
	var needs_pilot: bool = view["pilots"] < 3
	for candidate in candidates:
		var is_pilot: bool = candidate["role"] == "pilot"
		var allowed: bool = needs_pilot if is_pilot else view["engineers"] < view["engineering_capacity"]
		if not allowed:
			continue
		@warning_ignore("integer_division")
		var score: int = candidate["estimate"] + candidate["potential_estimate"] / 4
		score += posmod(candidate["serial"] * 7 + view["preference"] * (candidate["serial"] % 13 + 1), 21)
		score += 30 if candidate.get("academy", "") == view["id"] else 0
		if is_pilot:
			score += 150
		if score > utility:
			best = candidate
			utility = score
	return {"actions": orders, "candidate": best, "offer_pct": selected[3], "years": selected[4]}
