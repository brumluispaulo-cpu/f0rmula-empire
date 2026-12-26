extends RefCounted
## Jovens da academia (DEV-023+024 §4.2; L2). Pura.

const Result := preload("res://core/contracts/result.gd")
const Generation := preload("res://core/domain/market/market_generation.gd")
const DriverGeneration := preload("res://core/domain/market/driver_generation.gd")


## Sucesso: [{name, bornDay, countryId, values, potentials, valueOffsets,
## potentialOffsets}], com os mesmos sorteios de um piloto, na mesma ordem.
static func generate(slice: Dictionary, today: Dictionary, draws: RefCounted) -> Result:
	var rules: Dictionary = slice["youths"]
	var out: Array = []
	for i: int in rules["count"]:
		var who := Generation.person(slice["countries"], rules["minAge"], rules["maxAge"], today, draws)
		if not who.is_ok:
			return who
		var attributes := DriverGeneration.attributes(rules, rules["minValue"], rules["maxValue"], draws)
		if not attributes.is_ok:
			return attributes
		out.append(who.value.merged(attributes.value))
	return Result.success(out)
