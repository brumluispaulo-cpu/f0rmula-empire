extends RefCounted
## Reputação comercial em décimos de ponto, 0 a 1.000 (DEV-015 §4.2). Puro; a
## mesma regra vale para o jogador e para a IA.
##
## `rules` (de CommercialSlice): {baseBp, perTenthBp, bands: [{id, namePtBr,
## nameEn, minimumTenths}] em ordem crescente, events: {eventId: {deltaTenths,
## status}}}.

const Result := preload("res://core/contracts/result.gd")

const TENTHS_PER_POINT := 10
const MAX_TENTHS := 1000
const DORMANT := "dormant"


## Valor em pontos, para exibir com uma casa decimal.
static func points(tenths: int) -> float:
	return tenths / float(TENTHS_PER_POINT)


## Multiplicador comercial em pontos-base: 0,75 + 0,005 por ponto (029D.26).
static func multiplier_bp(tenths: int, rules: Dictionary) -> int:
	return rules["baseBp"] + rules["perTenthBp"] * tenths


## Última faixa cujo mínimo foi alcançado.
static func band(tenths: int, bands: Array) -> Dictionary:
	var found: Dictionary = {}
	for b: Dictionary in bands:
		if tenths >= b["minimumTenths"]:
			found = b
	return {"id": found["id"], "namePtBr": found["namePtBr"], "nameEn": found["nameEn"]}


## Faixas a partir dos registros `reputation_band` do catálogo, que estão em pontos.
static func bands_from(items: Array) -> Array:
	var out := items.filter(func(i: Dictionary) -> bool: return i["id"].begins_with("reputation_band:")).map(
			func(i: Dictionary) -> Dictionary: return {"id": i["id"], "namePtBr": i["namePtBr"], "nameEn": i["nameEn"],
					"minimumTenths": i["minimum"] * TENTHS_PER_POINT})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["minimumTenths"] < b["minimumTenths"])
	return out


## Novo valor, limitado a 0–1.000. Evento dormente ou desconhecido é recusado.
static func apply_event(tenths: int, event_id: String, rules: Dictionary) -> Result:
	var event: Variant = rules["events"].get(event_id)
	if event == null:
		return Result.failure(Result.NOT_FOUND, {"reason": "unknown_reputation_event", "field": "eventId"})
	if event["status"] == DORMANT:
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "reputation_event_dormant", "field": "eventId"})
	return Result.success(clampi(tenths + event["deltaTenths"], 0, MAX_TENTHS))
