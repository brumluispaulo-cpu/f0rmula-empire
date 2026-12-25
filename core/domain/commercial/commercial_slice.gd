extends RefCounted
## Recorte imutável do catálogo que as regras comerciais usam (DEV-015 §4.4 e
## §4.5). Puro: recebe payloads lógicos já validados pelo leitor.
##
## {slots: [{id, kind}] na ordem do catálogo,
##  references: {categoryId: {principalCents, secondaryCents, broadcastCents, signatureBp, perRaceBp}},
##  multiplier: {baseBp, perTenthBp}, bands: [...], events: {eventId: {deltaTenths, status}},
##  sponsorIds: ativos em ordem crescente do texto do ID, ou null sem o catálogo}

const Result := preload("res://core/contracts/result.gd")
const Reputation := preload("res://core/domain/commercial/reputation.gd")

const ACTIVE := "active"
const DORMANT := "dormant"
const _RULE_PREFIX := "reputation_rule:"
const _EVENT_PREFIX := "reputation_event:"


## `sponsors` null: ainda sem `catalog:sponsors`; nenhuma oferta é gerada.
static func from_catalogs(slots: Dictionary, references: Dictionary, reputation: Dictionary, sponsors: Variant) -> Result:
	var by_category := _references(references["items"])
	if not by_category.is_ok:
		return by_category
	var multiplier := {}
	var events := {}
	for item: Dictionary in reputation["items"]:
		if (item["id"] as String).begins_with(_RULE_PREFIX):
			if item["commercialMultiplierPerPointBp"] % Reputation.TENTHS_PER_POINT != 0:
				return Result.failure(Result.INVALID_STATE, {"reason": "multiplier_not_exact", "field": "commercialMultiplierPerPointBp"})
			multiplier = {"baseBp": item["commercialMultiplierBaseBp"],
					"perTenthBp": item["commercialMultiplierPerPointBp"] / Reputation.TENTHS_PER_POINT}
		elif (item["id"] as String).begins_with(_EVENT_PREFIX):
			events[item["id"]] = {"deltaTenths": item["deltaTenths"], "status": item["status"]}
	var slice := {"slots": _slots(slots["items"]), "references": by_category.value, "multiplier": multiplier,
			"bands": Reputation.bands_from(reputation["items"]), "events": events,
			"sponsorIds": null if sponsors == null else _active_ids(sponsors["items"])}
	_lock(slice)
	return Result.success(slice)


static func _slots(items: Array) -> Array:
	var out := items.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	return out.map(func(s: Dictionary) -> Dictionary: return {"id": s["id"], "kind": s["kind"]})


## Só a divisão que esta entrega sabe pagar: assinatura e parcelas ativas, parte
## final dormente. Outra situação no catálogo é regra nova, não silêncio.
static func _references(items: Array) -> Result:
	var out := {}
	for item: Dictionary in items:
		var split: Dictionary = item["paymentSplitBp"]
		if item["status"] != ACTIVE or split["status"] != ACTIVE or split["finalStatus"] != DORMANT:
			return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "payment_split_unsupported", "field": item["id"]})
		out[item["categoryId"]] = {"principalCents": item["principalAnnualCents"], "secondaryCents": item["secondaryAnnualCents"],
				"broadcastCents": item["broadcastAnnualCents"], "signatureBp": split["signature"], "perRaceBp": split["perRace"]}
	return Result.success(out)


static func _active_ids(items: Array) -> Array:
	var ids := items.filter(func(s: Dictionary) -> bool: return s["status"] == ACTIVE).map(
			func(s: Dictionary) -> String: return s["id"])
	ids.sort()
	return ids


static func _lock(value: Variant) -> void:
	if typeof(value) == TYPE_DICTIONARY:
		for child: Variant in (value as Dictionary).values():
			_lock(child)
		(value as Dictionary).make_read_only()
	elif typeof(value) == TYPE_ARRAY:
		for child: Variant in (value as Array):
			_lock(child)
		(value as Array).make_read_only()
