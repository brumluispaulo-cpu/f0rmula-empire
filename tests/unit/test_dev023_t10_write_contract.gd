extends RefCounted
## DEV-023+024 T10 — contrato de escrita da PERF-025 (CONTRATOS-TECNICOS §12.2)
## nas regras da academia e do jovem: sobre a seção travada, cada uma troca só o
## que muda. Uma escrita dentro de um campo é erro do motor, que reprova o teste.

const PlainData := preload("res://core/domain/values/plain_data.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const MarketSection := preload("res://core/domain/market/market_section.gd")
const Section := preload("res://core/domain/academy/academy_section.gd")
const TeamAcademy := preload("res://core/domain/academy/team_academy.gd")
const Fees := preload("res://core/domain/academy/academy_fees.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const SeasonAging := preload("res://core/domain/drivers/season_aging.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


func _sealed(section: Dictionary) -> Dictionary:
	PlainData.seal(section)
	return section


## Chaves de `after` que não são o mesmo objeto de `before`.
func _changed(before: Dictionary, after: Dictionary) -> Array:
	return before.keys().filter(func(k: String) -> bool: return not is_same(before[k], after[k]))


func _new_items(before: Array, after: Array) -> int:
	return after.filter(func(a: Dictionary) -> bool: return not before.any(func(b: Dictionary) -> bool: return is_same(a, b))).size()


func test_academy_rules(t) -> void:
	var slice := P.academy_slice()
	var at := D.at(3, 5)
	var terms: Dictionary = Fees.schedule(slice, at).value
	var section := _sealed(Section.for_existing(at))
	for n in 2:
		var funded := TeamAcademy.fund({"facilities": [{"facilityId": L.TRAINING, "level": 2}], "nextEntityId": 50 + n, "section": section}, slice, at,
				{"personId": "person:%d" % (n + 1), "age": 17}, [], terms, "")
		t.ok(funded, "financia")
		t.eq([_changed(section, funded.value["section"]), _new_items(section["fundings"], funded.value["section"]["fundings"])], [["fundings"], 1], "só o novo")
		section = _sealed(funded.value["section"])
	for case: Array in [[TeamAcademy.set_priorities(section, slice, "person:1", [slice["attributeIds"][3]]), ["fundings"], 1],
			[TeamAcademy.end_funding(section, "person:1"), ["fundings"], 0], [TeamAcademy.set_filter(section, slice, [{"attributeId": slice["attributeIds"][0], "minEstimate": 40}]), ["filter"], 0],
			[TeamAcademy.watch(section, slice, {"personId": "person:1"}), ["watchlist"], 0], [TeamAcademy.leave(section, "person:9"), [], 0]]:
		t.ok(case[0], "regra")
		t.eq([_changed(section, case[0].value["section"]), _new_items(section["fundings"], case[0].value["section"]["fundings"])], [case[1], case[2]], str(case[1]))
	var evolved := TeamAcademy.evolve(section, D.at(4, 1), {"academy_funding:51": {4: true}})
	t.eq(_new_items(section["fundings"], evolved.value["section"]["fundings"]), 1, "o que não treinou é o mesmo")
	var again := TeamAcademy.evolve(_sealed(evolved.value["section"]), D.at(5, 1), {"academy_funding:51": {5: true}})
	t.eq(_new_items(evolved.value["section"]["fundings"], again.value["section"]["fundings"]), 0, "e quem não tem fração também")


func test_people_rules(t) -> void:
	var s := P.career()
	var section := _sealed(P.people(s))
	var team := {"teamId": "team:1", "categoryId": "category:f3000", "facilities": F.state(s)["facilities"], "nextEntityId": 500, "section": section}
	var id: String = section["youths"][3]["personId"]
	var trained := TeamPeople.train(team, P.people_slice(), D.at(2, 1), {"personId": id, "priorities": [], "monthFractionBp": 10000})
	t.eq([_changed(section, trained.value["section"]), _new_items(section["youths"], trained.value["section"]["youths"])], [["youths"], 1], "treino")
	t.is_true(is_same(trained.value["section"]["youths"][3]["potentials"], section["youths"][3]["potentials"]), "o potencial não é copiado")
	var ignored := TeamPeople.train(team, P.people_slice(), D.at(2, 1), {"personId": "person:1", "priorities": [], "monthFractionBp": 10000})
	t.eq(_changed(section, ignored.value["section"]), [], "pedido de quem não é jovem")
	var hired := TeamPeople.hire(team, P.people_slice(), D.at(11, 1), {"personId": id, "role": "titular", "monthlyCents": 1000000, "durationSeasons": 1, "bandAtSend": P.ELITE})
	t.ok(hired, "assina")
	t.eq([_changed(section, hired.value["section"]), _new_items(section["youths"], hired.value["section"]["youths"]), _new_items(section["drivers"], hired.value["section"]["drivers"]),
			_new_items(section["persons"], hired.value["section"]["persons"])], [["persons", "drivers", "youths", "contracts"], 0, 1, 1], "só ele muda")
	t.eq(PeopleSection.find(hired.value["section"]["drivers"], "personId", id)["band"], P.ELITE, "faixa do envio")
	t.ok(SeasonAging.close(section, 1, [], {"people": P.people_slice(), "market": P.market_slice()}, P.stream()), "fechamento")


func test_migrations(t) -> void:
	var s := P.career()
	P.propose_driver(s, P.TITULAR)
	var old: Dictionary = P.as_dev022(s.capture_snapshot().value)["payload"]["modules"]
	for case: Array in [[PeopleSection, "people"], [MarketSection, "market"]]:
		var data := _sealed(old[case[1]]["data"])
		var before := str(data)
		t.is_true(not case[0].migrate_v2(data).is_empty(), case[1])
		t.eq(str(data), before, "%s: entrada intacta" % case[1])
