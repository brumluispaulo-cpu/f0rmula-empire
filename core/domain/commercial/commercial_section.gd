extends RefCounted
## Seção `commercial` de uma equipe (DEV-015 §4.1): forma, conferência do que
## foi guardado e próximo vencimento. Puro; não altera o que recebe.
##
## {offers, contracts, nextBroadcastAt: instante|null, nextOffersAt: instante|null},
## `offers` e `contracts` em ordem crescente do número do ID.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const Terms := preload("res://core/domain/commercial/commercial_terms.gd")

const OFFER_NAMESPACE := "sponsor_offer"
const CONTRACT_NAMESPACE := "sponsor_contract"
const SPONSOR_PREFIX := "sponsor:"
const FINAL_DORMANT := "dormant"
const SPONSOR_INCOME := "sponsor_income"
const BROADCAST_INCOME := "broadcast_income"
const INCOME_PHASE := "income"
const NOTICE_PHASE := "notice"
const DUE_BROADCAST := "broadcast"
const DUE_INSTALLMENTS := "installments"
const DUE_OFFERS := "offers"
const MIN_SEASONS := 1
const MAX_SEASONS := 5

const KEYS: Array[String] = ["offers", "contracts", "nextBroadcastAt", "nextOffersAt"]
const _AGREED := {"id": TYPE_STRING, "slotId": TYPE_STRING, "sponsorId": TYPE_STRING, "durationSeasons": TYPE_INT,
		"annualValueCents": TYPE_INT, "season1ValueCents": TYPE_INT}
const OFFER_KEYS := {"createdAt": TYPE_DICTIONARY, "expiresAt": TYPE_DICTIONARY}
const CONTRACT_KEYS := {"startSeason": TYPE_INT, "signedAt": TYPE_DICTIONARY, "schedule": TYPE_ARRAY,
		"finalShareCents": TYPE_INT, "finalShareStatus": TYPE_STRING}
const INSTALLMENT_KEYS := {"installment": TYPE_INT, "amountCents": TYPE_INT, "dueAt": TYPE_DICTIONARY}


static func empty() -> Dictionary:
	return {"offers": [], "contracts": [], "nextBroadcastAt": null, "nextOffersAt": null}


# --- Vencimento ---------------------------------------------------------------

## Resposta de `next_due` (DEV-013 §4.3): null ou a menor posição pendente.
## `income` vem antes de `notice` no mesmo instante. Nada aqui para o turno.
static func next_due(section: Dictionary) -> Variant:
	var installment: Variant = null
	for contract: Dictionary in section["contracts"]:
		if not (contract["schedule"] as Array).is_empty():
			installment = _earliest(installment, contract["schedule"][0]["dueAt"])
	var income: Variant = _earliest(section["nextBroadcastAt"], installment)
	var offers: Variant = section["nextOffersAt"]
	if income == null and offers == null:
		return null
	if income == null or (offers != null and SimInstant.is_before(offers, income)):
		return _due(offers, NOTICE_PHASE, [DUE_OFFERS])
	var keys: Array = []
	if section["nextBroadcastAt"] != null and SimInstant.equals(section["nextBroadcastAt"], income):
		keys.append(DUE_BROADCAST)
	if installment != null and SimInstant.equals(installment, income):
		keys.append(DUE_INSTALLMENTS)
	return _due(income, INCOME_PHASE, keys)


static func _due(at: Dictionary, phase: String, keys: Array) -> Dictionary:
	return {"at": at.duplicate(), "phase": phase,
			"items": keys.map(func(key: String) -> Dictionary: return {"key": key, "mandatory": false})}


static func _earliest(a: Variant, b: Variant) -> Variant:
	if a == null or b == null:
		return b if a == null else a
	return b if SimInstant.is_before(b, a) else a


# --- Conferência (§4.1) ---------------------------------------------------------

## A seção inteira. `career` é o estado-base: a data, o contador de IDs e o
## razão; o save não informa a hora aqui (N1).
static func check(data: Dictionary, career: Dictionary, slot_ids: Array) -> Result:
	if data.size() != KEYS.size() or not data.has_all(KEYS) or typeof(data["offers"]) != TYPE_ARRAY \
			or typeof(data["contracts"]) != TYPE_ARRAY:
		return _bad("commercial_section_shape", "commercial")
	var today: Dictionary = SimDate.of(career).value
	for field: String in ["nextBroadcastAt", "nextOffersAt"]:
		if data[field] != null and not _is_scheduled_day(data[field], today):
			return _bad("commercial_date_invalid", "commercial." + field)
	var taken := {}  # slotId e sponsorId dos contratos
	var last := 0
	for i in (data["contracts"] as Array).size():
		var contract: Variant = data["contracts"][i]
		var reason := _agreed_problem(contract, CONTRACT_KEYS, CONTRACT_NAMESPACE, last, career, slot_ids)
		if reason.is_empty():
			reason = _contract_problem(contract, today, taken)
		if not reason.is_empty():
			return _bad(reason, "commercial.contracts[%d]" % i)
		last = Allocator.entity_number(contract["id"], CONTRACT_NAMESPACE)
	last = 0
	for i in (data["offers"] as Array).size():
		var offer: Variant = data["offers"][i]
		var reason := _agreed_problem(offer, OFFER_KEYS, OFFER_NAMESPACE, last, career, slot_ids)
		if reason.is_empty():
			reason = _offer_problem(offer, today, taken)
		if not reason.is_empty():
			return _bad(reason, "commercial.offers[%d]" % i)
		last = Allocator.entity_number(offer["id"], OFFER_NAMESPACE)
	return _check_totals(data["contracts"], career)


## O que oferta e contrato têm em comum. `last` é o número do ID anterior.
static func _agreed_problem(item: Variant, keys: Dictionary, id_namespace: String, last: int, career: Dictionary,
		slot_ids: Array) -> String:
	if not _has_shape(item, _AGREED.merged(keys)):
		return "commercial_item_shape"
	var number := Allocator.entity_number(item["id"], id_namespace)
	if number < 1 or number >= career["nextEntitySequence"]:
		return "commercial_id_invalid"
	if number <= last:
		return "commercial_order_invalid"
	if not slot_ids.has(item["slotId"]):
		return "slot_unknown"
	if not (item["sponsorId"] as String).begins_with(SPONSOR_PREFIX) or not StableId.is_valid(item["sponsorId"]):
		return "sponsor_id_invalid"
	if item["durationSeasons"] < MIN_SEASONS or item["durationSeasons"] > MAX_SEASONS:
		return "duration_invalid"
	if item["annualValueCents"] <= 0 or item["season1ValueCents"] <= 0:
		return "commercial_amount_invalid"
	return ""


static func _offer_problem(offer: Dictionary, today: Dictionary, taken: Dictionary) -> String:
	if taken.has(offer["slotId"]):
		return "offer_for_occupied_slot"
	if not _is_past_instant(offer["createdAt"], today):
		return "commercial_date_invalid"
	if not SimInstant.validate(offer["expiresAt"]).is_ok \
			or not SimInstant.equals(offer["expiresAt"], Terms.month_end(offer["createdAt"])):
		return "offer_expiry_invalid"
	return ""


static func _contract_problem(contract: Dictionary, today: Dictionary, taken: Dictionary) -> String:
	for id: String in [contract["slotId"], contract["sponsorId"]]:
		if taken.has(id):
			return "slot_occupied" if id == contract["slotId"] else "sponsor_already_contracted"
		taken[id] = true
	if not _is_past_instant(contract["signedAt"], today) or contract["startSeason"] != contract["signedAt"]["season"]:
		return "commercial_date_invalid"
	if contract["finalShareCents"] <= 0 or contract["finalShareStatus"] != FINAL_DORMANT:
		return "final_share_invalid"
	return _schedule_problem(contract, today)


## As pendentes são sempre as últimas do cronograma, sem lacuna: quem saiu, saiu
## pela frente. O número da parcela determina o vencimento.
static func _schedule_problem(contract: Dictionary, today: Dictionary) -> String:
	var schedule: Array = contract["schedule"]
	var first: int = Terms.months_left(contract["signedAt"]["month"]) - schedule.size()
	if first < 1 and not schedule.is_empty():
		return "schedule_invalid"
	for i in schedule.size():
		if not _has_shape(schedule[i], INSTALLMENT_KEYS) or schedule[i]["installment"] != first + i \
				or schedule[i]["amountCents"] <= 0:
			return "schedule_invalid"
		var due: Dictionary = schedule[i]["dueAt"]
		if not SimInstant.validate(due).is_ok or not SimInstant.equals(due, Terms.due_at(contract["signedAt"], first + i)) \
				or SimDate.is_before(due, today):
			return "schedule_due_invalid"
	return ""


## Pendente + recebido no razão + parte final = valor da temporada 1 (B2).
static func _check_totals(contracts: Array, career: Dictionary) -> Result:
	if contracts.is_empty():
		return Result.success(null)
	var received := {}
	for entry: Dictionary in career["finance"]["ledger"]:
		if entry["kind"] == SPONSOR_INCOME:
			var key := "%s|%d" % [entry["referenceId"], entry["season"]]
			var paid := Int64.add(received.get(key, 0), entry["amountCents"])
			if not paid.is_ok:
				return paid
			received[key] = paid.value
	for i in contracts.size():
		var contract: Dictionary = contracts[i]
		var amounts: Array = (contract["schedule"] as Array).map(func(p: Dictionary) -> int: return p["amountCents"])
		amounts.append(received.get("%s|%d" % [contract["id"], contract["startSeason"]], 0))
		var sum := Result.success(contract["finalShareCents"])
		for amount: int in amounts:
			sum = Int64.add(sum.value, amount)
			if not sum.is_ok:
				break
		if not sum.is_ok or sum.value != contract["season1ValueCents"]:
			return _bad("contract_total_mismatch", "commercial.contracts[%d]" % i)
	return Result.success(null)


static func _has_shape(item: Variant, keys: Dictionary) -> bool:
	if typeof(item) != TYPE_DICTIONARY or item.size() != keys.size():
		return false
	for key: String in keys:
		if not item.has(key) or typeof(item[key]) != keys[key]:
			return false
	return true


## 0h de hoje em diante. "Hoje" passa: a hora fica com o calendário (N1).
static func _is_scheduled_day(v: Variant, today: Dictionary) -> bool:
	return SimInstant.validate(v).is_ok and v["hour"] == 0 and not SimDate.is_before(v, today)


static func _is_past_instant(v: Dictionary, today: Dictionary) -> bool:
	return SimInstant.validate(v).is_ok and not SimDate.is_before(today, v)


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})
