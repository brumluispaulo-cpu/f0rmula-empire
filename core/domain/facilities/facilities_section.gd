extends RefCounted
## Seção `facilities` do save (DEV-018 §4.1): forma, vencimentos e coerência com
## as instalações da base e com o razão. Puro.
##
## {levelCosts: {instanceId: [{costCents, workId: String|null}, ...]}, índice 0 = nível 1,
##  works: [{id, kind, facilityId, instanceId: String|null, targetLevel,
##           costCents, orderedAt, completesAt}] em ordem do número do ID,
##  maintenanceFrom: instante|null}

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Costs := preload("res://core/domain/facilities/facility_costs.gd")

const WORK := "facility_work"
const INSTANCE := "facility_instance"
const BUILD := "build"
const UPGRADE := "upgrade"
const PURCHASE := "facility_purchase"
const MAINTENANCE_KEY := "maintenance"
const REGISTRATION_PHASE := "income"
const COMPLETION_PHASE := "construction"
const KEYS: Array[String] = ["levelCosts", "works", "maintenanceFrom"]
const WORK_KEYS: Array[String] = ["id", "kind", "facilityId", "instanceId", "targetLevel", "costCents", "orderedAt", "completesAt"]


static func empty() -> Dictionary:
	return {"levelCosts": {}, "works": [], "maintenanceFrom": null}


## Só com as instalações da abertura: o nível 1 custou o que está na base.
static func for_opening(facilities: Array) -> Dictionary:
	var out := empty()
	for f: Dictionary in facilities:
		out["levelCosts"][f["id"]] = [{"costCents": f["costCents"], "workId": null}]
	return out


## Níveis comprados todos na abertura: {instanceId: [centavos por nível]}.
static func for_levels(level_costs: Dictionary) -> Dictionary:
	var out := empty()
	for id: String in level_costs:
		out["levelCosts"][id] = level_costs[id].map(func(cents: int) -> Dictionary: return {"costCents": cents, "workId": null})
	return out


## Carreira anterior ao módulo, na data `today`: a manutenção é registrada na 0h
## do dia seguinte; em 31/12 não sobra nenhuma nesta temporada (B4).
static func for_existing(facilities: Array, today: Dictionary) -> Dictionary:
	var out := for_opening(facilities)
	var tomorrow := _tomorrow(today)
	if tomorrow["season"] == today["season"]:
		out["maintenanceFrom"] = tomorrow
	return out


## Obra em andamento do tipo, {} se não há: cada tipo existe uma vez por equipe.
static func work_of(section: Dictionary, facility_id: String) -> Dictionary:
	for work: Dictionary in section["works"]:
		if work["facilityId"] == facility_id:
			return work
	return {}


## Resposta de `next_due` (DEV-013 §4.3): o registro da manutenção ou as obras
## que terminam primeiro.
static func next_due(section: Dictionary) -> Variant:
	var first := {}
	if section["maintenanceFrom"] != null:
		first = {"at": section["maintenanceFrom"], "phase": REGISTRATION_PHASE, "items": [{"key": MAINTENANCE_KEY, "mandatory": false}]}
	for work: Dictionary in section["works"]:
		var order := -1 if first.is_empty() else SimInstant.compare_positions(
				SimInstant.position(work["completesAt"], COMPLETION_PHASE), SimInstant.position(first["at"], first["phase"]))
		if order < 0:
			first = {"at": work["completesAt"], "phase": COMPLETION_PHASE, "items": []}
		if order <= 0:
			first["items"].append({"key": work["id"], "mandatory": true})
	if first.is_empty():
		return null
	first["items"].sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["key"] < b["key"])
	return first


# --- Validação do que foi guardado ------------------------------------------

## `career` já validada pelo núcleo. O save não informa a hora aqui: o que vence
## hoje pode ainda não ter sido processado, e é aceito.
static func check(data: Dictionary, career: Dictionary, slice: Dictionary) -> Result:
	if data.size() != KEYS.size() or not data.has_all(KEYS) or typeof(data["levelCosts"]) != TYPE_DICTIONARY or typeof(data["works"]) != TYPE_ARRAY:
		return _bad("facilities_section_shape", "facilities")
	var today: Dictionary = SimDate.of(career).value
	var paid := _paid_works(career["finance"]["ledger"])
	var used := {}
	var reason := _costs_problem(data["levelCosts"], career["facilities"], paid, used)
	if not reason.is_empty():
		return _bad(reason, "facilities.levelCosts")
	reason = _works_problem(data["works"], career, today, slice, paid, used)
	if not reason.is_empty():
		return _bad(reason, "facilities.works")
	var from: Variant = data["maintenanceFrom"]
	if from != null and (not SimInstant.validate(from).is_ok or from["hour"] != 0 or from["season"] != today["season"]
			or not (SimDate.equals(from, today) or SimDate.equals(from, _tomorrow(today)))):
		return _bad("maintenance_from_invalid", "facilities.maintenanceFrom")
	return Result.success(null)


## O mesmo para uma rival, cujo razão resumido não liga lançamento a instalação
## (DEV-025A §4.8, DEV-025B §4.13): todo nível com custo positivo, a soma deles igual a
## `costCents`, e a da equipe com as obras em andamento, a `purchased_cents`. Só o prazo
## da obra vem do catálogo; preço, nenhum.
static func check_summarized(data: Dictionary, facilities: Array, purchased_cents: int, today: Dictionary, next_entity: int, slice: Dictionary) -> Result:
	if data.size() != KEYS.size() or not data.has_all(KEYS) or typeof(data["levelCosts"]) != TYPE_DICTIONARY or typeof(data["works"]) != TYPE_ARRAY:
		return _bad("facilities_section_shape", "facilities")
	if data["maintenanceFrom"] != null:
		return _bad("maintenance_from_invalid", "facilities.maintenanceFrom")
	var costs: Dictionary = data["levelCosts"]
	if costs.size() != facilities.size():
		return _bad("level_costs_mismatch", "facilities.levelCosts")
	var total := Result.success(0)
	var used := {}
	for f: Dictionary in facilities:
		var levels: Variant = costs.get(f["id"])
		if not _has_a_cost_per_level(levels, f):
			return _bad("level_costs_mismatch", "facilities.levelCosts")
		var sum := Result.success(0)
		for level: Variant in levels:
			if not _is_level_cost(level):
				return _bad("level_cost_shape", "facilities.levelCosts")
			if level["costCents"] <= 0 or (level["workId"] != null and not _is_new_work(level["workId"], next_entity, used)):
				return _bad("level_cost_invalid", "facilities.levelCosts")
			sum = Int64.add(sum.value, level["costCents"])
			if not sum.is_ok:
				return _bad("level_costs_not_reconciled", "facilities.levelCosts")
		total = Int64.add(total.value, sum.value)
		if not total.is_ok or sum.value != f["costCents"]:
			return _bad("level_costs_not_reconciled", "facilities.levelCosts")
	var reason := _rival_works_problem(data["works"], facilities, today, next_entity, slice, used)
	if not reason.is_empty():
		return _bad(reason, "facilities.works")
	for work: Dictionary in data["works"]:
		total = Int64.add(total.value, work["costCents"])
		if not total.is_ok:
			return _bad("level_costs_not_reconciled", "facilities.works")
	return Result.success(null) if total.value == purchased_cents else _bad("level_costs_not_reconciled", "facilities.levelCosts")


## As obras de uma rival, como as do jogador, menos o pagamento: o razão resumido não o
## liga a uma obra, e a soma da equipe o confere.
static func _rival_works_problem(works: Array, facilities: Array, today: Dictionary, next_entity: int, slice: Dictionary, used: Dictionary) -> String:
	var owned := {}
	for f: Dictionary in facilities:
		owned[f["facilityId"]] = f
	var last := 0
	var types := {}
	for work: Variant in works:
		if not _is_work(work) or work["costCents"] <= 0:
			return "facility_work_shape"
		if not _is_new_work(work["id"], next_entity, used) or Allocator.entity_number(work["id"], WORK) <= last:
			return "facility_work_id_invalid"
		last = Allocator.entity_number(work["id"], WORK)
		if types.has(work["facilityId"]):
			return "facility_work_repeated"
		types[work["facilityId"]] = true
		if not slice["types"].has(work["facilityId"]) or not _fits(work, owned.get(work["facilityId"], {}), slice["types"][work["facilityId"]]["maxLevel"]):
			return "facility_work_target_invalid"
		if not _is_scheduled(work, today, slice, work["orderedAt"]) or SimDate.is_before(today, work["orderedAt"]):
			return "facility_work_date_invalid"
	return ""


static func _is_new_work(id: Variant, next_entity: int, used: Dictionary) -> bool:
	var number: int = Allocator.entity_number(id, WORK) if typeof(id) == TYPE_STRING else 0
	if number < 1 or number >= next_entity or used.has(id):
		return false
	used[id] = true
	return true


## O razão paga os níveis que existem (DEV-026A §4.9, 07b)? Instalações da abertura
## + obras pagas e não canceladas − vendas = níveis atuais + obras em andamento. A
## conta é da equipe inteira: o razão não liga a obra vendida à instalação.
static func levels_reconciled(data: Dictionary, facilities: Array, ledger: Array) -> bool:
	var sales := 0
	for entry: Dictionary in ledger:
		if entry["kind"] == LedgerKinds.FACILITY_SALE:
			sales += 1
	var levels := 0
	for f: Dictionary in facilities:
		levels += f["level"]
	return _paid_works(ledger).size() - sales == levels + data["works"].size()


## {instanceId: true} das instalações com nível vendido, mesmo as que já saíram.
static func sold_instances(ledger: Array) -> Dictionary:
	var out := {}
	for entry: Dictionary in ledger:
		if entry["kind"] == LedgerKinds.FACILITY_SALE:
			out[entry["referenceId"]] = true
	return out


## {workId: {costCents, date}} das obras pagas e das instalações da abertura, segundo o razão. Obra cancelada
## não comprova nada: sai da lista (B7).
static func _paid_works(ledger: Array) -> Dictionary:
	var paid := {}
	for entry: Dictionary in ledger:
		var kind: String = entry["kind"]
		if kind == PURCHASE:
			paid[entry["referenceId"]] = {"costCents": -entry["amountCents"], "date": entry}
		elif kind == LedgerKinds.FACILITY_CANCEL_REFUND:
			paid.erase(entry["referenceId"])
	return paid


## Um item por nível de cada instalação. Só o nível 1 comprado na abertura, com
## custo na base, vem sem obra (B1). "" = sem problema.
static func _costs_problem(costs: Dictionary, facilities: Array, paid: Dictionary, used: Dictionary) -> String:
	if costs.size() != facilities.size():
		return "level_costs_mismatch"
	for f: Dictionary in facilities:
		var levels: Variant = costs.get(f["id"])
		if not _has_a_cost_per_level(levels, f):
			return "level_costs_mismatch"
		for i: int in levels.size():
			var level: Variant = levels[i]
			if not _is_level_cost(level):
				return "level_cost_shape"
			if i == 0 and f["costCents"] > 0:
				if level["workId"] != null or level["costCents"] != f["costCents"]:
					return "level_cost_not_the_opening"
			elif not _claim(level["workId"], level["costCents"], paid, used):
				return "level_cost_not_paid"
	return ""


static func _has_a_cost_per_level(levels: Variant, facility: Dictionary) -> bool:
	return typeof(levels) == TYPE_ARRAY and levels.size() == facility["level"]


static func _is_level_cost(level: Variant) -> bool:
	return typeof(level) == TYPE_DICTIONARY and level.size() == 2 and level.has_all(["costCents", "workId"]) and typeof(level["costCents"]) == TYPE_INT


static func _works_problem(works: Array, career: Dictionary, today: Dictionary, slice: Dictionary, paid: Dictionary, used: Dictionary) -> String:
	var levels := {}
	for f: Dictionary in career["facilities"]:
		levels[f["facilityId"]] = f
	var last := 0
	var types := {}
	for work: Variant in works:
		if not _is_work(work):
			return "facility_work_shape"
		var number := Allocator.entity_number(work["id"], WORK)
		if number <= last or number >= career["nextEntitySequence"]:
			return "facility_work_id_invalid"
		last = number
		if types.has(work["facilityId"]):
			return "facility_work_repeated"
		types[work["facilityId"]] = true
		if not slice["types"].has(work["facilityId"]) or not _fits(work, levels.get(work["facilityId"], {}), slice["types"][work["facilityId"]]["maxLevel"]):
			return "facility_work_target_invalid"
		if not _claim(work["id"], work["costCents"], paid, used):
			return "facility_work_not_paid"
		if not _is_scheduled(work, today, slice, paid[work["id"]]["date"]):
			return "facility_work_date_invalid"
	return ""


static func _is_work(work: Variant) -> bool:
	return typeof(work) == TYPE_DICTIONARY and work.size() == WORK_KEYS.size() and work.has_all(WORK_KEYS) \
			and typeof(work["id"]) == TYPE_STRING and typeof(work["kind"]) == TYPE_STRING and typeof(work["facilityId"]) == TYPE_STRING \
			and typeof(work["targetLevel"]) == TYPE_INT and typeof(work["costCents"]) == TYPE_INT \
			and (work["instanceId"] == null or typeof(work["instanceId"]) == TYPE_STRING)


## Construção de tipo que a equipe não tem, ou melhoria para o nível seguinte.
static func _fits(work: Dictionary, owned: Dictionary, max_level: int) -> bool:
	if owned.is_empty():
		return work["kind"] == BUILD and work["instanceId"] == null and work["targetLevel"] == 1
	return work["kind"] == UPGRADE and work["instanceId"] == owned["id"] and work["targetLevel"] == owned["level"] + 1 \
			and work["targetLevel"] <= max_level


## Pedida no dia em que foi paga e concluída no prazo do catálogo, de hoje em diante.
static func _is_scheduled(work: Dictionary, today: Dictionary, slice: Dictionary, paid_on: Dictionary) -> bool:
	for key: String in ["orderedAt", "completesAt"]:
		if not SimInstant.validate(work[key]).is_ok:
			return false
	return SimDate.equals(work["orderedAt"], paid_on) and not SimDate.is_before(work["completesAt"], today) \
			and SimInstant.equals(work["completesAt"], Costs.completes_at(slice, work["orderedAt"], work["targetLevel"]))


## A obra `id` foi paga por `cost`, não foi cancelada e não comprova outra coisa.
static func _claim(id: Variant, cost: int, paid: Dictionary, used: Dictionary) -> bool:
	if typeof(id) != TYPE_STRING or used.has(id) or not paid.has(id) or paid[id]["costCents"] != cost \
			or Allocator.entity_number(id, WORK) == 0:
		return false
	used[id] = true
	return true


static func _tomorrow(today: Dictionary) -> Dictionary:
	return SimInstant.add_hours(SimInstant.at_hour(today, 0), SimInstant.HOURS_PER_DAY)


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})
