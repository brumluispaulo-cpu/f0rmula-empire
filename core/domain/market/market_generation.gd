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
	var now := SimDate.days_from_origin(today)
	var youngest: int = slice["minAge"] * PeopleSection.DAYS_PER_YEAR
	var span: int = (slice["maxAge"] + 1) * PeopleSection.DAYS_PER_YEAR - youngest
	var out: Array = []
	for function_id: String in slice["functionIds"]:
		for band in range(1, PeopleSlice.BANDS + 1):
			for i: int in slice["freePerBand"]:
				var identity := PersonNames.draw(slice["countries"], draws)
				if not identity.is_ok:
					return identity
				var days: Result = draws.next_int(span)
				if not days.is_ok:
					return days
				out.append({"name": identity.value["name"], "bornDay": now - youngest - int(days.value), "countryId": identity.value["countryId"],
						"functionId": function_id, "band": band})
	return Result.success(out)
