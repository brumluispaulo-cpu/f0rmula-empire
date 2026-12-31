extends RefCounted
## Seção `commercial` do save (DEV-015 §4.1): forma, ordem e coerência. Puro.
##
## {offers: [...], contracts: [...], nextBroadcastAt: instante|null,
##  nextOffersAt: instante|null}. Parcela paga sai de `schedule`: o histórico é
## o razão. Listas em ordem crescente do número do ID.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const Terms := preload("res://core/domain/commercial/sponsor_terms.gd")

const OFFER := "sponsor_offer"
const CONTRACT := "sponsor_contract"
const SPONSOR := "sponsor"
const INCOME_KIND := "sponsor_income"
const BROADCAST_KIND := "broadcast_income"
const FINAL_SHARE_DORMANT := "dormant"
const MIN_SEASONS := 1
const MAX_SEASONS := 5
const KEYS := {"offers": TYPE_ARRAY, "contracts": TYPE_ARRAY, "nextBroadcastAt": TYPE_NIL, "nextOffersAt": TYPE_NIL}
const OFFER_KEYS := {"id": TYPE_STRING, "slotId": TYPE_STRING, "sponsorId": TYPE_STRING, "durationSeasons": TYPE_INT,
		"annualValueCents": TYPE_INT, "season1ValueCents": TYPE_INT, "createdAt": TYPE_DICTIONARY, "expiresAt": TYPE_DICTIONARY}
const CONTRACT_KEYS := {"id": TYPE_STRING, "slotId": TYPE_STRING, "sponsorId": TYPE_STRING, "startSeason": TYPE_INT,
		"durationSeasons": TYPE_INT, "annualValueCents": TYPE_INT, "season1ValueCents": TYPE_INT, "signedAt": TYPE_DICTIONARY,
		"schedule": TYPE_ARRAY, "finalShareCents": TYPE_INT, "finalShareStatus": TYPE_STRING}
const INSTALLMENT_KEYS := {"installment": TYPE_INT, "amountCents": TYPE_INT, "dueAt": TYPE_DICTIONARY}


static func empty() -> Dictionary:
	return {"offers": [], "contracts": [], "nextBroadcastAt": null, "nextOffersAt": null}


## `today` é a data da carreira; o save não informa a hora aqui: ela fica com o
## calendário (N1). `slot_ids` são os espaços do catálogo.
static func check(data: Dictionary, today: Dictionary, next_entity: int, ledger: Array, slot_ids: Array) -> Result:
	return _check(data, today, next_entity, slot_ids, ledger)


## O mesmo para uma rival, cujo razão resumido não liga lançamento a contrato
## (DEV-025A §4.8): cada contrato já recebeu algo, e o recebido dos assinados numa
## temporada soma `income_by_season` {temporada: centavos}. Não lê preço do catálogo.
static func check_summarized(data: Dictionary, today: Dictionary, next_entity: int, income_by_season: Dictionary, slot_ids: Array) -> Result:
	var shape := _check(data, today, next_entity, slot_ids, null)
	if not shape.is_ok:
		return shape
	var received := {}
	for c: Dictionary in data["contracts"]:
		var paid := Int64.subtract(c["season1ValueCents"], c["finalShareCents"])
		if paid.is_ok:
			paid = Int64.subtract(paid.value, _scheduled_total(c, today).value)
		if not paid.is_ok or paid.value <= 0:
			return _bad("sponsor_schedule_not_reconciled")
		var sum := Int64.add(received.get(c["startSeason"], 0), paid.value)
		if not sum.is_ok:
			return _bad("sponsor_schedule_not_reconciled")
		received[c["startSeason"]] = sum.value
	return Result.success(null) if received == income_by_season else _bad("sponsor_income_not_reconciled")


## A forma, igual para todos, e a conciliação do jogador; `ledger` null = sem ela.
static func _check(data: Dictionary, today: Dictionary, next_entity: int, slot_ids: Array, ledger: Variant) -> Result:
	if data.size() != KEYS.size() or not data.has_all(KEYS.keys()) or typeof(data["offers"]) != TYPE_ARRAY \
			or typeof(data["contracts"]) != TYPE_ARRAY:
		return _bad("commercial_section_shape")
	var reason := _list_problem(data["contracts"], CONTRACT, CONTRACT_KEYS, next_entity, slot_ids)
	if reason.is_empty():
		reason = _list_problem(data["offers"], OFFER, OFFER_KEYS, next_entity, slot_ids)
	if reason.is_empty():
		reason = _contracts_problem(data["contracts"], today, ledger)
	if reason.is_empty():
		reason = _offers_problem(data, today)
	for key: String in ["nextBroadcastAt", "nextOffersAt"]:
		if reason.is_empty() and data[key] != null and not _is_midnight_from(data[key], today):
			reason = "commercial_schedule_invalid"
	return Result.success(null) if reason.is_empty() else _bad(reason)


## Ao carregar e ao salvar (DEV-026A §4.9, 07a e 09): a transmissão da temporada
## entra uma vez só; todo contrato recebeu a assinatura no ato; nenhum valor da
## temporada 1 passa do anual. Só vê contratos que estão na seção, de onde hoje
## nenhum sai: quem os encerrar revê a regra (PEND-026A-06).
static func check_income(data: Dictionary, ledger: Array) -> Result:
	var signed := {}
	for entry: Dictionary in ledger:
		if entry["kind"] == BROADCAST_KIND and data["nextBroadcastAt"] != null and entry["season"] == data["nextBroadcastAt"]["season"]:
			return _bad("broadcast_already_received")
		if entry["kind"] == INCOME_KIND and not signed.has(entry["referenceId"]):
			signed[entry["referenceId"]] = entry
	for item: Dictionary in data["offers"] + data["contracts"]:
		if item["season1ValueCents"] > item["annualValueCents"]:
			return _bad("sponsor_season1_above_annual")
	for c: Dictionary in data["contracts"]:
		if not signed.has(c["id"]) or not SimDate.equals(signed[c["id"]], c["signedAt"]):
			return _bad("sponsor_signature_not_received")
	return Result.success(null)


## Forma, faixas comuns e ordem canônica. "" = sem problema.
static func _list_problem(items: Array, id_namespace: String, keys: Dictionary, next_entity: int, slot_ids: Array) -> String:
	var last := 0
	for item: Variant in items:
		if not _has_types(item, keys):
			return id_namespace + "_shape"
		var number := Allocator.entity_number(item["id"], id_namespace)
		if number <= last or number >= next_entity:
			return id_namespace + "_id_invalid"
		last = number
		if not slot_ids.has(item["slotId"]):
			return "unknown_sponsor_slot"
		if not StableId.is_valid(item["sponsorId"]) or StableId.namespace_of(item["sponsorId"]) != SPONSOR:
			return "sponsor_id_invalid"
		if item["durationSeasons"] < MIN_SEASONS or item["durationSeasons"] > MAX_SEASONS:
			return "sponsor_duration_invalid"
		if item["annualValueCents"] <= 0 or item["season1ValueCents"] <= 0:
			return "sponsor_amount_invalid"
	return ""


static func _contracts_problem(contracts: Array, today: Dictionary, ledger: Variant) -> String:
	if contracts.is_empty():
		return ""
	var slots := {}
	var sponsors := {}
	var paid := {} if ledger == null else _paid_by_contract(contracts, ledger)
	if ledger != null and paid.is_empty():
		return "sponsor_schedule_not_reconciled"
	for c: Dictionary in contracts:
		if slots.has(c["slotId"]):
			return "sponsor_slot_repeated"
		if sponsors.has(c["sponsorId"]):
			return "sponsor_repeated"
		slots[c["slotId"]] = true
		sponsors[c["sponsorId"]] = true
		var signed := SimInstant.validate(c["signedAt"])
		if not signed.is_ok or SimDate.is_before(today, signed.value) or c["startSeason"] != signed.value["season"]:
			return "sponsor_signature_invalid"
		if c["finalShareStatus"] != FINAL_SHARE_DORMANT or c["finalShareCents"] < 0:
			return "sponsor_final_share_invalid"
		var due := _scheduled_total(c, today)
		if not due.is_ok:
			return due.context["reason"]
		if ledger == null:
			continue
		var total := Int64.add(due.value, paid[c["id"]])
		if total.is_ok:
			total = Int64.add(total.value, c["finalShareCents"])
		if not total.is_ok or total.value != c["season1ValueCents"]:
			return "sponsor_schedule_not_reconciled"
	return ""


## O que cada contrato já recebeu na própria temporada 1, segundo o razão. {} se
## a soma não cabe em int64, o que só um save adulterado produz.
static func _paid_by_contract(contracts: Array, ledger: Array) -> Dictionary:
	var season := {}
	var paid := {}
	for c: Dictionary in contracts:
		season[c["id"]] = c["startSeason"]
		paid[c["id"]] = 0
	for entry: Dictionary in ledger:
		if entry["kind"] == INCOME_KIND and season.get(entry["referenceId"]) == entry["season"]:
			var sum := Int64.add(paid[entry["referenceId"]], entry["amountCents"])
			if not sum.is_ok:
				return {}
			paid[entry["referenceId"]] = sum.value
	return paid


## Soma das parcelas em aberto, que são sempre as últimas do contrato.
static func _scheduled_total(contract: Dictionary, today: Dictionary) -> Result:
	var schedule: Array = contract["schedule"]
	var signed: Dictionary = contract["signedAt"]
	var sum := Result.success(0)
	for i in schedule.size():
		var part: Variant = schedule[i]
		if not _has_types(part, INSTALLMENT_KEYS) or part["amountCents"] <= 0 \
				or part["installment"] != Terms.months_left(signed["month"]) - schedule.size() + i or part["installment"] < 1:
			return _bad("sponsor_installment_invalid")
		if not SimInstant.validate(part["dueAt"]).is_ok or SimDate.is_before(part["dueAt"], today) \
				or not SimInstant.equals(part["dueAt"], Terms.due_at(signed, part["installment"])):
			return _bad("sponsor_installment_invalid")
		sum = Int64.add(sum.value, part["amountCents"])
		if not sum.is_ok:
			return _bad("sponsor_schedule_not_reconciled")
	return sum


static func _offers_problem(data: Dictionary, today: Dictionary) -> String:
	var occupied := (data["contracts"] as Array).map(func(c: Dictionary) -> String: return c["slotId"])
	for o: Dictionary in data["offers"]:
		if occupied.has(o["slotId"]):
			return "offer_for_occupied_slot"
		var created := SimInstant.validate(o["createdAt"])
		if not created.is_ok or SimDate.is_before(today, created.value):
			return "offer_date_invalid"
		if not SimInstant.validate(o["expiresAt"]).is_ok \
				or not SimInstant.equals(o["expiresAt"], Terms.expires_at(created.value)):
			return "offer_expiry_invalid"
	return ""


static func _is_midnight_from(v: Variant, today: Dictionary) -> bool:
	var at := SimInstant.validate(v)
	return at.is_ok and at.value["hour"] == 0 and not SimDate.is_before(at.value, today)


static func _has_types(v: Variant, keys: Dictionary) -> bool:
	if typeof(v) != TYPE_DICTIONARY or v.size() != keys.size():
		return false
	for key: String in keys:
		if not v.has(key) or typeof(v[key]) != keys[key]:
			return false
	return true


static func _bad(reason: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": "commercial"})
