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
	var problem := _quote_work(out, view, team, slice, facility)
	if problem.is_ok and not facility.is_empty():
		problem = _quote_sale(out, team, slice, facility)
	return problem if not problem.is_ok else Result.success(out)


static func _quote_work(out: Dictionary, view: Dictionary, team: Dictionary, slice: Dictionary, facility: Dictionary) -> Result:
	var now := {"instant": SimInstant.at_hour(view["career"], 0), "phase": SimInstant.NO_PHASE}  # só a data importa
	var next := TeamFacilities.next_work(team, slice, now, out["facilityId"], facility)
	if not next.is_ok:
		if next.code != Result.INVALID_STATE:
			return next
		out["workReason"] = next.context["reason"]
		return Result.success(null)
	var monthly := Costs.monthly_maintenance(slice, out["facilityId"], next.value["targetLevel"])
	if not monthly.is_ok:
		return monthly
	var allowed: Result = view["ask"].call(QRY_CAN_CHARGE, {"kind": Section.PURCHASE, "amountCents": next.value["costCents"]})
	if not allowed.is_ok:
		return allowed
	out["work"] = next.value.merged({"monthlyMaintenanceCents": monthly.value})
	out["workReason"] = allowed.value["reason"]
	return Result.success(null)


static func _quote_sale(out: Dictionary, team: Dictionary, slice: Dictionary, facility: Dictionary) -> Result:
	var value := TeamFacilities.sale(team, slice, facility)
	if value.is_ok:
		out["saleCents"] = value.value
	elif value.code == Result.INVALID_STATE:
		out["saleReason"] = value.context["reason"]
	else:
		return value
	return Result.success(null)


static func ready(view: Dictionary, query: RefCounted) -> Result:
	if not query.params().is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unexpected_params", "field": "params"})
	return Result.success(null) if view["career"]["team"] != null else not_created()


static func not_created() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "career_not_created", "field": "state.phase"})
