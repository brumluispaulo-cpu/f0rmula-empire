extends RefCounted
## Reputação da equipe em décimos de ponto, 0 a 1.000 (DEV-015 §4.2). O catálogo
## `catalog:reputation` continua em pontos; a conversão é feita aqui. Puro: a
## mesma regra vale para o jogador e a IA.

const Result := preload("res://core/contracts/result.gd")
const InvestorAccess := preload("res://core/domain/career/investor_access.gd")

const TENTHS_PER_POINT := 10
const MIN_TENTHS := 0
const MAX_TENTHS := InvestorAccess.MAX_REPUTATION
const ACTIVE := "active"
const _BAND_PREFIX := "reputation_band:"


## Faixas em ordem crescente: [{id, namePtBr, nameEn, minimumTenths, maximumTenths}].
## Cada uma vai até o décimo anterior ao começo da seguinte.
static func bands_from(items: Array) -> Array:
	var bands := items.filter(func(i: Dictionary) -> bool: return (i["id"] as String).begins_with(_BAND_PREFIX))
	bands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	return bands.map(func(b: Dictionary) -> Dictionary:
		return {"id": b["id"], "namePtBr": b["namePtBr"], "nameEn": b["nameEn"],
				"minimumTenths": b["minimum"] * TENTHS_PER_POINT,
				"maximumTenths": mini((b["maximum"] + 1) * TENTHS_PER_POINT - 1, MAX_TENTHS)})


## Faixa de `tenths`; {} se nenhuma a contém.
static func band_of(bands: Array, tenths: int) -> Dictionary:
	for band: Dictionary in bands:
		if tenths >= band["minimumTenths"] and tenths <= band["maximumTenths"]:
			return band
	return {}


## Novo valor depois de `event` = {deltaTenths, status}, limitado à escala.
## Evento dormente é recusado: a regra que o produz ainda não existe.
static func apply_event(tenths: int, event: Dictionary) -> Result:
	if event["status"] != ACTIVE:
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "reputation_event_dormant", "field": "eventId"})
	return Result.success(clampi(tenths + event["deltaTenths"], MIN_TENTHS, MAX_TENTHS))


## Valor com uma casa, ponto decimal, sem idioma ("10.0"). A tela formata o seu.
static func decimal_text(tenths: int) -> String:
	return "%d.%d" % [tenths / TENTHS_PER_POINT, tenths % TENTHS_PER_POINT]
