extends RefCounted
## O próximo dia 1 de uma rotina mensal (DEV-025B §4.13): revisão das rivais e
## reposição do mercado. Puro. Nesta versão a temporada é o limite: depois de 1/12 não
## há próximo (Q02).

const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")


## 0h do primeiro dia 1 estritamente depois de `date`, na mesma temporada, ou null.
static func after(date: Dictionary) -> Variant:
	if date["month"] == SimDate.MONTHS:
		return null
	return {"season": date["season"], "month": date["month"] + 1, "day": 1, "hour": 0}


## `value` pode estar guardado em `today`? O próximo dia 1, ou hoje se hoje é dia 1 e a
## fase ainda não passou; null só quando já não há próximo.
static func is_next(value: Variant, today: Dictionary) -> bool:
	if value == null:
		return after(today) == null
	if not SimInstant.validate(value).is_ok or value["hour"] != 0:
		return false
	return value == after(today) or (today["day"] == 1 and value == SimInstant.at_hour(today, 0))


static func same_month(a: Dictionary, b: Dictionary) -> bool:
	return a["season"] == b["season"] and a["month"] == b["month"]
