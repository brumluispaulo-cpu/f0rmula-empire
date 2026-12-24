extends RefCounted
## Data simulada da carreira (DEV-011 §5.7). Valor em dados simples:
## {season: int >= 1, month: 1-12, day: 1 até os dias do mês}. Puro.
##
## Única fonte da tabela de dias por mês (a mesma do DEV-005; CareerState a
## reexporta). Hora, soma e dia da semana ficam em sim_instant.gd (DEV-013); aqui
## só a contagem de dias que elas usam. Consumidores comparam só por esta API,
## nunca pelos campos.

const Result := preload("res://core/contracts/result.gd")

const KEYS: Array[String] = ["season", "month", "day"]
const MONTHS := 12
const DAYS_IN_MONTH: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
const DAYS_PER_SEASON := 365


## Sucesso: cópia só com as três chaves, na ordem canônica.
static func validate(v: Variant) -> Result:
	if typeof(v) != TYPE_DICTIONARY:
		return _bad("date_not_dictionary", "date")
	var d: Dictionary = v
	if d.size() != KEYS.size():
		return _bad("invalid_date_shape", "date")
	for k in KEYS:
		if not d.has(k):
			return _bad("invalid_date_shape", "date")
		if typeof(d[k]) != TYPE_INT:
			return _bad("wrong_type", "date." + k)
	if d["season"] < 1:
		return _bad("invalid_date", "date.season")
	if d["month"] < 1 or d["month"] > MONTHS:
		return _bad("invalid_date", "date.month")
	if d["day"] < 1 or d["day"] > DAYS_IN_MONTH[d["month"] - 1]:
		return _bad("invalid_date", "date.day")
	return Result.success({"season": d["season"], "month": d["month"], "day": d["day"]})


## -1, 0 ou 1 (ordem total). Só para datas já validadas.
static func compare(a: Dictionary, b: Dictionary) -> int:
	for k in KEYS:
		if a[k] != b[k]:
			return -1 if a[k] < b[k] else 1
	return 0


static func is_before(a: Dictionary, b: Dictionary) -> bool:
	return compare(a, b) < 0


static func equals(a: Dictionary, b: Dictionary) -> bool:
	return compare(a, b) == 0


## Dias desde 1/1 da mesma temporada (0 a 364). Só para datas já validadas.
static func day_of_season(date: Dictionary) -> int:
	var days: int = date["day"] - 1
	for m: int in date["month"] - 1:
		days += DAYS_IN_MONTH[m]
	return days


## Inversa de `day_of_season`, com `days` de 0 a 364.
static func from_day_of_season(season: int, days: int) -> Dictionary:
	var month := 0
	while days >= DAYS_IN_MONTH[month]:
		days -= DAYS_IN_MONTH[month]
		month += 1
	return {"season": season, "month": month + 1, "day": days + 1}


## Dias desde 1/1 da temporada 1. Só para datas já validadas.
static func days_from_origin(date: Dictionary) -> int:
	return (date["season"] - 1) * DAYS_PER_SEASON + day_of_season(date)


## Data contida num dicionário maior com as mesmas três chaves (estado-base,
## lançamento do razão). Falha como `validate`.
static func of(source: Dictionary) -> Result:
	return validate({"season": source.get("season"), "month": source.get("month"), "day": source.get("day")})


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason, "field": field})
