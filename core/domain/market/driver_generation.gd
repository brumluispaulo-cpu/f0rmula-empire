extends RefCounted
## Pilotos livres do mercado inicial (DEV-022 §4.2; J1 a J4). Puro.

const Result := preload("res://core/contracts/result.gd")
const DriverEstimate := preload("res://core/domain/people/driver_estimate.gd")
const Generation := preload("res://core/domain/market/market_generation.gd")


## Sucesso: [{name, bornDay, countryId, band, values, potentials, valueOffsets,
## potentialOffsets}], por faixa. Cada piloto sorteia os quatro da pessoa e, para
## cada atributo na ordem do catálogo: valor, ganho até o potencial e os dois
## desvios da estimativa.
static func generate(slice: Dictionary, today: Dictionary, draws: RefCounted) -> Result:
	var rules: Dictionary = slice["drivers"]
	var out: Array = []
	for band: Dictionary in rules["bands"]:
		for i: int in rules["freePerBand"]:
			var who := Generation.person(slice["countries"], rules["minAge"], rules["maxAge"], today, draws)
			if not who.is_ok:
				return who
			var attributes := _attributes(rules, band, draws)
			if not attributes.is_ok:
				return attributes
			out.append(who.value.merged({"band": band["bandId"]}).merged(attributes.value))
	return Result.success(out)


static func _attributes(rules: Dictionary, band: Dictionary, draws: RefCounted) -> Result:
	var out := {"values": [], "potentials": [], "valueOffsets": [], "potentialOffsets": []}
	var uncertainty: int = rules["uncertainty"]
	for i: int in rules["attributes"]:
		var drawn: Array[int] = []
		for bound: int in [band["maxValue"] - band["minValue"] + 1, rules["maxPotentialGain"] + 1, 2 * uncertainty + 1, 2 * uncertainty + 1]:
			var draw: Result = draws.next_int(bound)
			if not draw.is_ok:
				return draw
			drawn.append(draw.value)
		var value: int = band["minValue"] + drawn[0]
		out["values"].append(value)
		out["potentials"].append(mini(value + drawn[1], DriverEstimate.HIGHEST))
		out["valueOffsets"].append(drawn[2] - uncertainty)
		out["potentialOffsets"].append(drawn[3] - uncertainty)
	return Result.success(out)
