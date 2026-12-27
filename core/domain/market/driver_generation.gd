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
	var out: Array = []
	for band: Dictionary in slice["drivers"]["bands"]:
		var made := of_band(slice, band, slice["drivers"]["freePerBand"], today, draws)
		if not made.is_ok:
			return made
		out.append_array(made.value)
	return Result.success(out)


static func of_band(slice: Dictionary, band: Dictionary, count: int, today: Dictionary, draws: RefCounted) -> Result:
	var rules: Dictionary = slice["drivers"]
	var out: Array = []
	for i in count:
		var who := Generation.person(slice["countries"], rules["minAge"], rules["maxAge"], today, draws)
		if not who.is_ok:
			return who
		var drawn := attributes(rules, band["minValue"], band["maxValue"], draws)
		if not drawn.is_ok:
			return drawn
		out.append(who.value.merged({"band": band["bandId"]}).merged(drawn.value))
	return Result.success(out)


## As quatro listas de um piloto ou jovem. `rules` = {attributes, uncertainty,
## minPotentialGain, maxPotentialGain}.
static func attributes(rules: Dictionary, lowest: int, highest: int, draws: RefCounted) -> Result:
	var out := {"values": [], "potentials": [], "valueOffsets": [], "potentialOffsets": []}
	var uncertainty: int = rules["uncertainty"]
	for i: int in rules["attributes"]:
		var drawn: Array[int] = []
		for bound: int in [highest - lowest + 1, rules["maxPotentialGain"] - rules["minPotentialGain"] + 1, 2 * uncertainty + 1, 2 * uncertainty + 1]:
			var draw: Result = draws.next_int(bound)
			if not draw.is_ok:
				return draw
			drawn.append(draw.value)
		var value: int = lowest + drawn[0]
		out["values"].append(value)
		out["potentials"].append(mini(value + rules["minPotentialGain"] + drawn[1], DriverEstimate.HIGHEST))
		out["valueOffsets"].append(drawn[2] - uncertainty)
		out["potentialOffsets"].append(drawn[3] - uncertainty)
	return Result.success(out)
