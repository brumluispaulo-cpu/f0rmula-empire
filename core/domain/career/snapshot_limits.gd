extends RefCounted
## Tetos do que um save pode trazer (SEC-020-A, PEND-SEC020-01, 03 e 04).
##
## Um save adulterado pode ter a forma certa e valores que congelam a abertura
## ou estouram uma soma dias depois. Os tetos valem para o estado, a prova e
## todas as seções, inclusive as de módulos futuros, e só na entrada e na saída
## do save (CareerSnapshot.validate): na sessão viva, passar de um teto não pode
## recusar um turno. Ficam muito acima do que uma carreira alcança.

const Result := preload("res://core/contracts/result.gd")

## US$ 100 bilhões, em centavos; vale também para contadores, parcelas e
## temporadas. A soma de tudo o que cabe em MAX_BASE_VALUES ainda cabe em int64.
const MAX_INT := 10_000_000_000_000
## Valores (cada item de lista ou de dicionário) no estado e na prova: o razão
## ocupa 8 por lançamento, logo cabem uns 125.000.
const MAX_BASE_VALUES := 1_000_000
## Valores em cada seção: uma obrigação ocupa 16.
const MAX_SECTION_VALUES := 100_000
## As que guardam as 41 rivais (DEV-025A §4.8, D04): as pessoas delas e o resto.
const MAX_VALUES_BY_SECTION := {"people": 300_000, "rivals": 300_000}


## `payload` com a forma já conferida. Dado que só um save adulterado tem: INVALID_STATE.
static func check(payload: Dictionary) -> Result:
	if payload["confirmedSequence"] > MAX_INT:
		return _bad("integer_out_of_range", "snapshot.payload.confirmedSequence")
	for part: String in ["state", "creation"]:
		var reason := _problem([payload[part]], MAX_BASE_VALUES)
		if not reason.is_empty():
			return _bad(reason, "snapshot.payload." + part)
	for id: String in payload["modules"]:
		var reason := _problem([payload["modules"][id]["data"]], MAX_VALUES_BY_SECTION.get(id, MAX_SECTION_VALUES))
		if not reason.is_empty():
			return _bad(reason, "snapshot.payload.modules.%s.data" % id)
	return Result.success(null)


## Percorre em largura e para no primeiro problema, sem ler o que passa do teto.
static func _problem(level: Array, max_values: int) -> String:
	var left := max_values
	while not level.is_empty():
		var next: Array = []
		for item: Variant in level:
			var values: Array = item.values() if item is Dictionary else item if item is Array else [item]
			left -= values.size()
			if left < 0:
				return "too_many_values"
			for v: Variant in values:
				if v is int:
					if v > MAX_INT or v < -MAX_INT:
						return "integer_out_of_range"
				elif v is Dictionary or v is Array:
					next.append(v)
		level = next
	return ""


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})
