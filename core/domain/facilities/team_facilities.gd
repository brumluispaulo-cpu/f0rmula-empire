extends RefCounted
## Obras, venda e manutenção das instalações de UMA equipe, do jogador ou da IA
## (DEV-018 §4.2 a §4.4). Puro: devolve o efeito, sem aplicar nada.
##
##   team = {facilities: [{id, facilityId, level, costCents, ...}], categoryId,
##           nextEntityId, section}
##   now  = posição {instant, phase} (SimInstant)
##   today_cents = parcela de manutenção de hoje ainda por processar, da
##                 instalação em causa; 0 se não há (Upkeep.is_open_today)
##
## Sucesso: {section, newIds: [namespace, ...] usados a partir de nextEntityId,
## ops: pedidos ao estado-base, events: [{name, payload}] na ordem}. O dinheiro
## vai por evento: quem recusa o pedido desfaz tudo.
##
## A obra é paga no pedido e a conclusão entra na base com custo zero (O-01);
## o custo pago por nível fica em `levelCosts`.

const Result := preload("res://core/contracts/result.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Costs := preload("res://core/domain/facilities/facility_costs.gd")
const Section := preload("res://core/domain/facilities/facilities_section.gd")
const Upkeep := preload("res://core/domain/facilities/upkeep.gd")

const CHARGE := "charge_requested"
const INCOME := "income_requested"
const WORK_COMPLETED := "work_completed"
const CAPACITY_REDUCED := "capacity_reduced"
const EVENTS: Array[String] = [CHARGE, INCOME, Upkeep.REQUESTED, Upkeep.REPLACED, Upkeep.CANCELLED, WORK_COMPLETED, CAPACITY_REDUCED]
const OPENING_LEVEL := 1


# --- Início -----------------------------------------------------------------

## Equipe recém-criada: custos da abertura e manutenção desde o dia 1 (B6, C1).
## `level_costs`: {instanceId: [centavos por nível]} de quem nasce acima do nível 1
## (DEV-025A §4.4); sem ele, vale o custo que está na base.
static func open(team: Dictionary, slice: Dictionary, now: Dictionary, level_costs: Dictionary = {}) -> Result:
	return _register_all(team, slice, now, Section.for_opening(team["facilities"]) if level_costs.is_empty() else Section.for_levels(level_costs))


## Item `maintenance` de um save anterior ao módulo: registra pelo nível de agora (B4).
static func start_maintenance(team: Dictionary, slice: Dictionary, now: Dictionary) -> Result:
	return _register_all(team, slice, now, team["section"].merged({"maintenanceFrom": null}, true))


static func _register_all(team: Dictionary, slice: Dictionary, now: Dictionary, section: Dictionary) -> Result:
	var effect := _effect(section)
	for f: Dictionary in team["facilities"]:
		var requests := Upkeep.register(slice, f, now["instant"], true)
		if not requests.is_ok:
			return requests
		effect["events"].append_array(requests.value)
	return Result.success(effect)


# --- Obras (F1, F2) ---------------------------------------------------------

## Próxima obra de um tipo (`facility` {}) ou de uma instalação: {targetLevel,
## costCents, buildDays, completesAt}. Falha com o motivo da recusa.
static func next_work(team: Dictionary, slice: Dictionary, now: Dictionary, facility_id: String, facility: Dictionary) -> Result:
	if not slice["types"].has(facility_id):
		return _refused(Result.NOT_FOUND, "unknown_facility", "facilityId")
	if facility.is_empty() and team["facilities"].any(func(f: Dictionary) -> bool: return f["facilityId"] == facility_id):
		return _refused(Result.INVALID_STATE, "facility_owned", "facilityId")
	var target: int = OPENING_LEVEL if facility.is_empty() else facility["level"] + 1
	if target > slice["types"][facility_id]["maxLevel"]:
		return _refused(Result.INVALID_STATE, "max_level", "instanceId")
	if not Section.work_of(team["section"], facility_id).is_empty():
		return _refused(Result.INVALID_STATE, "work_in_progress", "instanceId" if not facility.is_empty() else "facilityId")
	var cost := Costs.build_cost(slice, facility_id, target)
	if not cost.is_ok:
		return cost
	return Result.success({"targetLevel": target, "costCents": cost.value, "buildDays": Costs.build_days(slice, target),
			"completesAt": Costs.completes_at(slice, now["instant"], target)})


static func order_build(team: Dictionary, slice: Dictionary, now: Dictionary, facility_id: String) -> Result:
	return _order(team, slice, now, facility_id, {})


static func order_upgrade(team: Dictionary, slice: Dictionary, now: Dictionary, instance_id: String) -> Result:
	var facility := find(team, instance_id)
	return _unknown_instance() if facility.is_empty() else _order(team, slice, now, facility["facilityId"], facility)


static func _order(team: Dictionary, slice: Dictionary, now: Dictionary, facility_id: String, facility: Dictionary) -> Result:
	var next := next_work(team, slice, now, facility_id, facility)
	if not next.is_ok:
		return next
	var id := Allocator.allocate(team["nextEntityId"], Section.WORK)
	if not id.is_ok:
		return id
	var work := {"id": id.value["id"], "kind": Section.BUILD if facility.is_empty() else Section.UPGRADE, "facilityId": facility_id,
			"instanceId": null if facility.is_empty() else facility["id"], "targetLevel": next.value["targetLevel"],
			"costCents": next.value["costCents"], "orderedAt": now["instant"].duplicate(), "completesAt": next.value["completesAt"]}
	var effect := _effect(team["section"].merged({"works": team["section"]["works"] + [work]}, true))
	effect["newIds"].append(Section.WORK)
	_emit(effect, CHARGE, {"kind": Section.PURCHASE, "amountCents": work["costCents"], "referenceId": work["id"], "key": work["id"]})
	return Result.success(effect)


## Conclui as obras que vencem em `now`, na ordem do ID. A fase da manutenção já
## passou: o nível novo conta a partir do dia 1 seguinte (F3).
static func complete_works(team: Dictionary, slice: Dictionary, now: Dictionary) -> Result:
	var at: Dictionary = now["instant"]
	var section: Dictionary = team["section"]
	var due: Array = section["works"].filter(func(w: Dictionary) -> bool: return SimInstant.equals(w["completesAt"], at))
	var costs: Dictionary = section["levelCosts"].duplicate()
	var effect := _effect(section.merged({"levelCosts": costs, "works": section["works"].filter(
			func(w: Dictionary) -> bool: return not SimInstant.equals(w["completesAt"], at))}, true))
	var next_entity: int = team["nextEntityId"]
	for work: Dictionary in due:
		var facility: Dictionary
		if work["kind"] == Section.BUILD:
			var id := Allocator.allocate(next_entity, Section.INSTANCE)
			if not id.is_ok:
				return id
			next_entity = id.value["next"]
			facility = {"id": id.value["id"], "facilityId": work["facilityId"], "level": OPENING_LEVEL}
			effect["newIds"].append(Section.INSTANCE)
			effect["ops"].append({"op": "add_facility", "id": facility["id"], "facilityId": facility["facilityId"], "costCents": 0})
		else:
			facility = find(team, work["instanceId"])
			effect["ops"].append({"op": "set_facility_level", "id": facility["id"], "level": work["targetLevel"], "costCents": 0})
		costs[facility["id"]] = costs.get(facility["id"], []) + [{"costCents": work["costCents"], "workId": work["id"]}]
		if section["maintenanceFrom"] == null:
			var upkeep := Upkeep.register(slice, facility, at, false) if work["kind"] == Section.BUILD \
					else Upkeep.change(slice, facility, work["targetLevel"], at, 0)
			if not upkeep.is_ok:
				return upkeep
			effect["events"].append_array(upkeep.value)
		_emit(effect, WORK_COMPLETED, {"workId": work["id"], "instanceId": facility["id"], "level": work["targetLevel"]})
	return Result.success(effect)


## Devolve metade do custo e a instalação segue no nível em que está (F5).
static func cancel_work(team: Dictionary, slice: Dictionary, work_id: String) -> Result:
	var found: Array = team["section"]["works"].filter(func(w: Dictionary) -> bool: return w["id"] == work_id)
	if found.is_empty():
		return _refused(Result.NOT_FOUND, "unknown_work", "workId")
	var refund := Costs.cancel_value(slice, found[0]["costCents"])
	if not refund.is_ok:
		return refund
	var effect := _effect(team["section"].merged({"works": team["section"]["works"].filter(
			func(w: Dictionary) -> bool: return w["id"] != work_id)}, true))
	_emit(effect, INCOME, {"kind": LedgerKinds.FACILITY_CANCEL_REFUND, "amountCents": refund.value, "referenceId": work_id, "key": work_id})
	return Result.success(effect)


# --- Venda (F4) -------------------------------------------------------------

## Valor de venda do nível mais alto. Falha com o motivo da recusa; a ocupação
## das vagas não é vista aqui (§4.6).
static func sale(team: Dictionary, slice: Dictionary, facility: Dictionary) -> Result:
	if not Section.work_of(team["section"], facility["facilityId"]).is_empty():
		return _refused(Result.INVALID_STATE, "activity_in_progress", "instanceId")
	if slice["types"][facility["facilityId"]]["mandatoryCore"] and facility["level"] <= slice["minimumLevel"][team["categoryId"]]:
		return _refused(Result.INVALID_STATE, "below_category_minimum", "instanceId")
	return Costs.sale_value(slice, team["section"]["levelCosts"][facility["id"]][-1]["costCents"])


## Vende o nível mais alto; o nível 1 leva a instalação inteira.
static func sell_level(team: Dictionary, slice: Dictionary, now: Dictionary, instance_id: String, today_cents: int) -> Result:
	var facility := find(team, instance_id)
	if facility.is_empty():
		return _unknown_instance()
	var value := sale(team, slice, facility)
	if not value.is_ok:
		return value
	var level: int = facility["level"] - 1
	var costs: Dictionary = team["section"]["levelCosts"].duplicate()
	costs[instance_id] = costs[instance_id].slice(0, level)
	if level == 0:
		costs.erase(instance_id)
	var effect := _effect(team["section"].merged({"levelCosts": costs}, true))
	effect["ops"].append({"op": "remove_facility", "id": instance_id} if level == 0
			else {"op": "set_facility_level", "id": instance_id, "level": level, "costCents": 0})
	_emit(effect, CAPACITY_REDUCED, {"instanceId": instance_id, "facilityId": facility["facilityId"], "level": level})
	if team["section"]["maintenanceFrom"] == null:
		var upkeep := Upkeep.change(slice, facility, level, now["instant"], today_cents)
		if not upkeep.is_ok:
			return upkeep
		effect["events"].append_array(upkeep.value)
	_emit(effect, INCOME, {"kind": LedgerKinds.FACILITY_SALE, "amountCents": value.value, "referenceId": instance_id, "key": instance_id})
	return Result.success(effect)


# --- Apoio ------------------------------------------------------------------

static func find(team: Dictionary, instance_id: String) -> Dictionary:
	for f: Dictionary in team["facilities"]:
		if f["id"] == instance_id:
			return f
	return {}


static func _effect(section: Dictionary) -> Dictionary:
	return {"section": section, "newIds": [], "ops": [], "events": []}


static func _emit(effect: Dictionary, name: String, payload: Dictionary) -> void:
	(effect["events"] as Array).append({"name": name, "payload": payload})


static func _unknown_instance() -> Result:
	return _refused(Result.NOT_FOUND, "unknown_instance", "instanceId")


static func _refused(code: String, reason: String, field: String) -> Result:
	return Result.failure(code, {"reason": reason, "field": field})
