extends RefCounted
## Recorte imutável do catálogo que o módulo `commercial` recebe no descritor (DEV-015
## §4.4 e §4.5): só o que as regras leem. Puro.
##
## {slots: [{id, principal: bool}] em `order`,
##  references: {categoryId: {principalCents, secondaryCents, broadcastCents,
##               signatureBp, perRaceBp}},
##  reputation: ver reputation.gd,
##  sponsorIds: IDs ativos em ordem do texto, ou null sem `catalog:sponsors`}

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const Reputation := preload("res://core/domain/commercial/reputation.gd")

const ACTIVE := "active"
const _RULE := "reputation_rule:"
const _EVENT := "reputation_event:"


## Recebe os payloads lógicos dos catálogos; `sponsors` null = não publicado.
static func build(slots: Dictionary, references: Dictionary, reputation: Dictionary, sponsors: Variant) -> Result:
	var rules := _reputation_rules(reputation["items"])
	if not rules.is_ok:
		return rules
	var ordered: Array = (slots["items"] as Array).duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	var by_category := {}
	for r: Dictionary in references["items"]:
		var split: Dictionary = r["paymentSplitBp"]
		by_category[r["categoryId"]] = {"principalCents": r["principalAnnualCents"], "secondaryCents": r["secondaryAnnualCents"],
				"broadcastCents": r["broadcastAnnualCents"], "signatureBp": split["signature"], "perRaceBp": split["perRace"]}
	var slice := {
		"slots": ordered.map(func(s: Dictionary) -> Dictionary: return {"id": s["id"], "principal": s["kind"] == "principal"}),
		"references": by_category,
		"reputation": rules.value,
		"sponsorIds": null if sponsors == null else _active_ids(sponsors["items"]),
	}
	PlainData.seal(slice)
	return Result.success(slice)


static func _active_ids(items: Array) -> Array:
	var ids := items.filter(func(s: Dictionary) -> bool: return s["status"] == ACTIVE).map(
			func(s: Dictionary) -> String: return s["id"])
	ids.sort()
	return ids


## A conta em décimos só é exata se o multiplicador por ponto for múltiplo de 10 (C6).
static func _reputation_rules(items: Array) -> Result:
	var out := {"bands": Reputation.bands_from(items), "events": {}}
	for i: Dictionary in items:
		if i["id"].begins_with(_RULE):
			if i["commercialMultiplierPerPointBp"] % Reputation.TENTHS_PER_POINT != 0:
				return Result.failure(Result.INVALID_STATE, {"reason": "multiplier_not_exact",
						"field": "commercialMultiplierPerPointBp"})
			out["baseBp"] = i["commercialMultiplierBaseBp"]
			out["perTenthBp"] = i["commercialMultiplierPerPointBp"] / Reputation.TENTHS_PER_POINT
		elif i["id"].begins_with(_EVENT):
			out["events"][i["id"]] = {"deltaTenths": i["deltaTenths"], "status": i["status"]}
	return Result.success(out)
