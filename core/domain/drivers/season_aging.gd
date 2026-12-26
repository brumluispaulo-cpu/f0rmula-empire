extends RefCounted
## Fechamento da temporada para pilotos e jovens (DEV-023+024 §4.6; LAC-14,
## LAC-16, C7 e C8). Puro e ainda sem ligação: quem o chama é a entrega da virada
## (Q02, PEND-024-01).

const Result := preload("res://core/contracts/result.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const Evolution := preload("res://core/domain/drivers/evolution.gd")
const DriverGeneration := preload("res://core/domain/market/driver_generation.gd")
const YouthGeneration := preload("res://core/domain/market/youth_generation.gd")


## Fecha `season` na ordem de Evolution.AGING_ORDER. `section` é a do `people`;
## `slices` = {people, market}; `gains`, os pedidos de treino já do ano novo, como
## os de academy.training_requested. Sucesso: {section, retired: [personId], left:
## [personId], generated: {drivers, youths}}, estes ainda sem ID.
static func close(section: Dictionary, season: int, gains: Array, slices: Dictionary, draws: RefCounted) -> Result:
	var out := {"section": section, "retired": [], "left": [], "generated": {"drivers": [], "youths": []}}
	for step in Evolution.AGING_ORDER:
		var done := _run(step, out, season, gains, slices, draws)
		if not done.is_ok:
			return done
	return Result.success(out)


static func _run(step: String, out: Dictionary, season: int, gains: Array, slices: Dictionary, draws: RefCounted) -> Result:
	var section: Dictionary = out["section"]
	var rules: Dictionary = slices["people"]["drivers"]["development"]
	var new_year := {"season": season + 1, "month": 1, "day": 1}
	match step:
		"reset_season_gains":
			var reset := func(d: Dictionary) -> Dictionary:
				return d.merged({"gainsThisSeason": PeopleSection.no_evolution(d["values"].size())["gainsThisSeason"]}, true)
			out["section"] = section.merged({"drivers": section["drivers"].map(reset), "youths": section["youths"].map(reset)}, true)
		"gains":
			for request: Dictionary in gains:
				out["section"] = TeamPeople.train({"section": out["section"]}, slices["people"], new_year, request).value["section"]
		"decline":
			var older := _each_driver(section, season, func(d: Dictionary, age: int) -> Result: return Evolution.decline(d, age, draws, rules))
			if not older.is_ok:
				return older
			out["section"] = older.value
		"retirements":
			var staying := _without_retired(out, season)
			var announced := _each_driver(staying, season, func(d: Dictionary, age: int) -> Result:
				return Evolution.announce_retirement(d, age, season, draws, rules))
			if not announced.is_ok:
				return announced
			out["section"] = announced.value
		"youths_leave":
			for youth: Dictionary in section["youths"]:
				var person := PeopleSection.find(section["persons"], "id", youth["personId"])
				if PeopleSection.age(person, new_year) > slices["people"]["drivers"]["youth"]["maxAge"]:
					out["left"].append(youth["personId"])
					out["section"] = TeamPeople.turn_professional(out["section"], youth, null, slices["people"])
		"annual_generation":
			var generated := annual_generation(out["section"], new_year, slices["market"], draws)
			if not generated.is_ok:
				return generated
			out["generated"] = generated.value
	return Result.success(null)


## {drivers, youths} novos do ano: os livres voltam a 30, completando em ordem as
## faixas com menos de 6, e chegam 12 jovens (LAC-14, C7).
static func annual_generation(section: Dictionary, today: Dictionary, market_slice: Dictionary, draws: RefCounted) -> Result:
	var rules: Dictionary = market_slice["drivers"]
	var hired: Array = section["contracts"].map(func(c: Dictionary) -> String: return c["personId"])
	var free: Array = section["drivers"].filter(func(d: Dictionary) -> bool: return not hired.has(d["personId"]))
	var room: int = rules["freePerBand"] * rules["bands"].size() - free.size()
	var drivers: Array = []
	for band: Dictionary in rules["bands"]:
		var missing: int = rules["freePerBand"] - free.filter(func(d: Dictionary) -> bool: return d["band"] == band["bandId"]).size()
		var made := DriverGeneration.of_band(market_slice, band, clampi(missing, 0, maxi(room - drivers.size(), 0)), today, draws)
		if not made.is_ok:
			return made
		drivers.append_array(made.value)
	var youths := YouthGeneration.generate(market_slice, today, draws)
	return youths if not youths.is_ok else Result.success({"drivers": drivers, "youths": youths.value})


## A seção com `change(piloto, idade em 31/12)` aplicada a cada um.
static func _each_driver(section: Dictionary, season: int, change: Callable) -> Result:
	var last_day := {"season": season, "month": 12, "day": 31}
	var drivers: Array = []
	for d: Dictionary in section["drivers"]:
		var changed: Result = change.call(d, PeopleSection.age(PeopleSection.find(section["persons"], "id", d["personId"]), last_day))
		if not changed.is_ok:
			return changed
		drivers.append(changed.value)
	return Result.success(section.merged({"drivers": drivers}, true))


## Quem anunciou no ano anterior para agora: sai com o contrato, sem multa.
static func _without_retired(out: Dictionary, season: int) -> Dictionary:
	var section: Dictionary = out["section"]
	var gone: Array = section["drivers"].filter(func(d: Dictionary) -> bool: return Evolution.retires(d, season)).map(
			func(d: Dictionary) -> String: return d["personId"])
	out["retired"] = gone
	var stays := func(item: Dictionary) -> bool: return not gone.has(item["personId"])
	return section.merged({"persons": section["persons"].filter(func(p: Dictionary) -> bool: return not gone.has(p["id"])),
			"drivers": section["drivers"].filter(stays), "contracts": section["contracts"].filter(stays)}, true)
