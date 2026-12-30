extends RefCounted
## Consultas do módulo `facilities` (DEV-018 §4.7). Só montam a resposta: as
## contas e as recusas são as de core/domain/facilities/.

const Result := preload("res://core/contracts/result.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Capacity := preload("res://core/domain/facilities/facility_capacity.gd")
const Costs := preload("res://core/domain/facilities/facility_costs.gd")
const Section := preload("res://core/domain/facilities/facilities_section.gd")
const TeamFacilities := preload("res://core/domain/facilities/team_facilities.gd")

const QRY_CAN_CHARGE := "economy:can_charge"
const NO_CASH := "insufficient_free_cash"  # motivo da trava de caixa do `economy`


## [{instanceId, facilityId, level, maxLevel, monthlyMaintenanceCents,
## levelCostsCents: pago por nível, workId: obra em andamento | null}].
static func list(team: Dictionary, slice: Dictionary) -> Result:
	var out: Array = []
	for f: Dictionary in team["facilities"]:
		var monthly := Costs.monthly_maintenance(slice, f["facilityId"], f["level"])
		if not monthly.is_ok:
			return monthly
		var work := Section.work_of(team["section"], f["facilityId"])
		out.append({"instanceId": f["id"], "facilityId": f["facilityId"], "level": f["level"],
				"maxLevel": slice["types"][f["facilityId"]]["maxLevel"], "monthlyMaintenanceCents": monthly.value,
				"levelCostsCents": team["section"]["levelCosts"][f["id"]].map(func(c: Dictionary) -> int: return c["costCents"]),
				"workId": work.get("id")})
	return Result.success(out)


## As obras da seção, com o que cada uma devolve se for cancelada.
static func works(team: Dictionary, slice: Dictionary) -> Result:
	var out: Array = []
	for work: Dictionary in team["section"]["works"]:
		var refund := Costs.cancel_value(slice, work["costCents"])
		if not refund.is_ok:
			return refund
		out.append(work.merged({"cancelRefundCents": refund.value}))
	return Result.success(out)


## [{instanceId, facilityId, level, staff, engineers, fundedYouths}].
static func capacity(team: Dictionary, slice: Dictionary) -> Result:
	return Result.success(team["facilities"].map(func(f: Dictionary) -> Dictionary:
		return {"instanceId": f["id"], "facilityId": f["facilityId"], "level": f["level"]}.merged(
				Capacity.of(slice, f["facilityId"], f["level"]))))


## `params`: {facilityId} para construir ou {instanceId} para melhorar e vender.
## {facilityId, instanceId, level, work, workReason, saleCents, saleReason}:
## `work` = {targetLevel, costCents, buildDays, completesAt,
## monthlyMaintenanceCents} da próxima obra, null se ela não existe; com
## `workReason`, a obra seria recusada agora. A ocupação das vagas não aparece
## em `saleReason` (§4.6). Em construção não há venda: saleCents e saleReason null.
static func quote(view: Dictionary, team: Dictionary, slice: Dictionary, params: Dictionary) -> Result:
	var facility := {}
	if params.keys() == ["instanceId"] and typeof(params["instanceId"]) == TYPE_STRING:
		facility = TeamFacilities.find(team, params["instanceId"])
		if facility.is_empty():
			return Result.failure(Result.NOT_FOUND, {"reason": "unknown_instance", "field": "params.instanceId"})
	elif params.keys() != ["facilityId"] or typeof(params["facilityId"]) != TYPE_STRING:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unexpected_params", "field": "params"})
	var facility_id: String = params["facilityId"] if facility.is_empty() else facility["facilityId"]
	var out := {"facilityId": facility_id, "instanceId": facility.get("id"), "level": facility.get("level", 0),
			"work": null, "workReason": null, "saleCents": null, "saleReason": null}
	var next := _next_work(view, team, slice, facility_id, facility)
	if not next.is_ok:
		return next
	out["work"] = next.value["work"]
	out["workReason"] = next.value["reason"]
	if not facility.is_empty():
		var sale := _sale(team, slice, facility)
		if not sale.is_ok:
			return sale
		out["saleCents"] = sale.value["valueCents"]
		out["saleReason"] = sale.value["reason"]
	return Result.success(out)


## Uma linha por tipo do catálogo, tenha a equipe a instalação ou não (DEV-027B §4.1):
## {facilityId, instanceId, level: 0 = não tem, maxLevel, monthlyMaintenanceCents,
## capacity, work, next, nextReason, missingCents, sale, saleReason}. A próxima obra e
## a venda são as de `quote`. `missingCents`: quanto falta de caixa livre, se é esse o
## motivo; senão, 0.
static func overview(view: Dictionary, team: Dictionary, slice: Dictionary) -> Result:
	var owned := {}
	for f: Dictionary in team["facilities"]:
		owned[f["facilityId"]] = f
	var ordered := works(team, slice)
	if not ordered.is_ok:
		return ordered
	var work_of := {}
	for work: Dictionary in ordered.value:
		work_of[work["facilityId"]] = {"id": work["id"], "kind": work["kind"], "targetLevel": work["targetLevel"], "costCents": work["costCents"],
				"completesAt": work["completesAt"], "cancelRefundCents": work["cancelRefundCents"]}
	var out: Array = []
	for facility_id: String in slice["types"]:
		var facility: Dictionary = owned.get(facility_id, {})
		var row := _operation(slice, facility_id, facility.get("level", 0))
		var next := _next_work(view, team, slice, facility_id, facility)
		var sale := Result.success({"valueCents": null, "reason": null}) if facility.is_empty() else _sale(team, slice, facility)
		for r: Result in [row, next, sale]:
			if not r.is_ok:
				return r
		out.append(row.value.merged({"facilityId": facility_id, "instanceId": facility.get("id"), "level": facility.get("level", 0),
				"maxLevel": slice["types"][facility_id]["maxLevel"], "work": work_of.get(facility_id)}))
		var problem := _add_next(out[-1], slice, next.value)
		if problem.is_ok:
			problem = _add_sale(out[-1], slice, sale.value)
		if not problem.is_ok:
			return problem
	return Result.success(out)


static func _add_next(row: Dictionary, slice: Dictionary, next: Dictionary) -> Result:
	row.merge({"next": null, "nextReason": next["reason"], "missingCents": 0})
	if next["work"] == null:
		return Result.success(null)
	var after := _operation(slice, row["facilityId"], next["work"]["targetLevel"])
	if not after.is_ok:
		return after
	row["next"] = next["work"].merged({"capacity": after.value["capacity"]})
	if next["reason"] == NO_CASH:
		row["missingCents"] = next["work"]["costCents"] - next["freeCashCents"]
	return after


static func _add_sale(row: Dictionary, slice: Dictionary, sale: Dictionary) -> Result:
	row.merge({"sale": null, "saleReason": sale["reason"]})
	if sale["valueCents"] == null:
		return Result.success(null)
	var after := _operation(slice, row["facilityId"], row["level"] - 1)
	if after.is_ok:
		row["sale"] = after.value.merged({"levelAfter": row["level"] - 1, "valueCents": sale["valueCents"]})
	return after


## {monthlyMaintenanceCents, capacity} de uma instalação no nível; 0 = não existe.
static func _operation(slice: Dictionary, facility_id: String, level: int) -> Result:
	var monthly := Costs.monthly_maintenance(slice, facility_id, level)
	return monthly if not monthly.is_ok else Result.success(
			{"monthlyMaintenanceCents": monthly.value, "capacity": Capacity.of(slice, facility_id, level)})


## {work, reason, freeCashCents}: a próxima obra, por que seria recusada e o caixa livre
## que deu esse motivo (null se não chegou a ser perguntado).
static func _next_work(view: Dictionary, team: Dictionary, slice: Dictionary, facility_id: String, facility: Dictionary) -> Result:
	var now := {"instant": SimInstant.at_hour(view["career"], 0), "phase": SimInstant.NO_PHASE}  # só a data importa
	var next := TeamFacilities.next_work(team, slice, now, facility_id, facility)
	if not next.is_ok:
		if next.code != Result.INVALID_STATE:
			return next
		return Result.success({"work": null, "reason": next.context["reason"], "freeCashCents": null})
	var monthly := Costs.monthly_maintenance(slice, facility_id, next.value["targetLevel"])
	if not monthly.is_ok:
		return monthly
	var allowed: Result = view["ask"].call(QRY_CAN_CHARGE, {"kind": Section.PURCHASE, "amountCents": next.value["costCents"]})
	if not allowed.is_ok:
		return allowed
	return Result.success({"work": next.value.merged({"monthlyMaintenanceCents": monthly.value}), "reason": allowed.value["reason"],
			"freeCashCents": allowed.value["freeCashCents"]})


## {valueCents, reason}: um dos dois é null.
static func _sale(team: Dictionary, slice: Dictionary, facility: Dictionary) -> Result:
	var value := TeamFacilities.sale(team, slice, facility)
	if value.is_ok:
		return Result.success({"valueCents": value.value, "reason": null})
	return value if value.code != Result.INVALID_STATE else Result.success({"valueCents": null, "reason": value.context["reason"]})


static func ready(view: Dictionary, query: RefCounted) -> Result:
	if not query.params().is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unexpected_params", "field": "params"})
	return Result.success(null) if view["career"]["team"] != null else not_created()


static func not_created() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "career_not_created", "field": "state.phase"})
