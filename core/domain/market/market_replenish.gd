extends RefCounted
## Reposição mensal dos livres (DEV-025B §4.6, D17 e R-08). Pura. Passa pelas faixas na
## ordem do catálogo e completa cada uma até o tamanho da geração inicial, parando no
## total da função ou dos pilotos. Mesmo gerador e mesma ordem de sorteio do mercado;
## ninguém sai da lista.

const Result := preload("res://core/contracts/result.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const DriverGeneration := preload("res://core/domain/market/driver_generation.gd")
const Generation := preload("res://core/domain/market/market_generation.gd")


## {functionId: {faixa: livres}, "": {faixa de piloto: livres}} de `staff` e `drivers`,
## as linhas de `people:free`, sem quem está em `hired` {personId: true}: aceitou agora
## e ainda não assinou.
static func count_free(staff: Array, drivers: Array, hired: Dictionary) -> Dictionary:
	var out := {}
	for row: Dictionary in staff + drivers:
		if not hired.has(row["personId"]):
			var bands: Dictionary = out.get_or_add(row.get("functionId", ""), {})
			bands[row["band"]] = bands.get(row["band"], 0) + 1
	return out


## Sucesso: {people, drivers}, nas formas de market_generation.gd e driver_generation.gd.
static func generate(slice: Dictionary, free: Dictionary, today: Dictionary, draws: RefCounted) -> Result:
	var out := {"people": [], "drivers": []}
	for function_id: String in slice["functionIds"]:
		var missing := _missing(range(1, PeopleSlice.BANDS + 1), free.get(function_id, {}), slice["freePerBand"], slice["replenish"]["staffPerFunction"])
		for band: int in missing:
			var made := Generation.of_band(slice, function_id, band, missing[band], today, draws)
			if not made.is_ok:
				return made
			out["people"].append_array(made.value)
	var bands: Array = slice["drivers"]["bands"]
	var wanted := _missing(bands.map(func(b: Dictionary) -> String: return b["bandId"]), free.get("", {}), slice["drivers"]["freePerBand"],
			slice["replenish"]["drivers"])
	for band: Dictionary in bands:
		if wanted.has(band["bandId"]):
			var made := DriverGeneration.of_band(slice, band, wanted[band["bandId"]], today, draws)
			if not made.is_ok:
				return made
			out["drivers"].append_array(made.value)
	return Result.success(out)


## {faixa: quantos faltam}, só as que recebem alguém.
static func _missing(bands: Array, have: Dictionary, per_band: int, limit: int) -> Dictionary:
	var total: int = have.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	var out := {}
	for band: Variant in bands:
		var count := mini(per_band - have.get(band, 0), limit - total)
		if count > 0:
			out[band] = count
			total += count
	return out
