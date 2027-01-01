extends RefCounted
## Profissionais livres do mercado inicial (DEV-020 §4.4; H6 a H8, C-01). Puro.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const PersonNames := preload("res://core/domain/people/person_names.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")


## Sucesso: [{name, bornDay, countryId, functionId, band}], por função e faixa.
## Cada pessoa sorteia, nesta ordem: país, prenome, sobrenome e idade em dias.
static func generate(slice: Dictionary, today: Dictionary, draws: RefCounted) -> Result:
	var out: Array = []
	for function_id: String in slice["functionIds"]:
		for band in range(1, PeopleSlice.BANDS + 1):
			var made := of_band(slice, function_id, band, slice["freePerBand"], today, draws)
			if not made.is_ok:
				return made
			out.append_array(made.value)
	return Result.success(out)


static func of_band(slice: Dictionary, function_id: String, band: int, count: int, today: Dictionary, draws: RefCounted) -> Result:
	var out: Array = []
	for i in count:
		var who := person(slice["countries"], slice["minAge"], slice["maxAge"], today, draws)
		if not who.is_ok:
			return who
		out.append(who.value.merged({"functionId": function_id, "band": band}))
	return Result.success(out)


## {name, bornDay, countryId} com os quatro sorteios de toda pessoa gerada,
## funcionário ou piloto.
static func person(countries: Array, min_age: int, max_age: int, today: Dictionary, draws: RefCounted) -> Result:
	var identity := PersonNames.draw(countries, draws)
	if not identity.is_ok:
		return identity
	var youngest := min_age * PeopleSection.DAYS_PER_YEAR
	var days: Result = draws.next_int((max_age + 1) * PeopleSection.DAYS_PER_YEAR - youngest)
	if not days.is_ok:
		return days
	return Result.success({"name": identity.value["name"], "bornDay": SimDate.days_from_origin(today) - youngest - int(days.value),
			"countryId": identity.value["countryId"]})
