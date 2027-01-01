extends RefCounted
## DEV-021+022 T10 — contrato de escrita da PERF-025 (CONTRATOS-TECNICOS §12.2):
## sobre a seção travada, cada regra troca o que muda, não escreve em nada do que
## recebeu e mantém o resto como o mesmo objeto. Uma escrita dentro de um campo é
## erro do motor, que reprova o teste.

const PlainData := preload("res://core/domain/values/plain_data.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const MarketSection := preload("res://core/domain/market/market_section.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const TeamMarket := preload("res://core/domain/market/team_market.gd")
const Transfer := preload("res://core/domain/people/transfer.gd")
const Generation := preload("res://core/domain/market/market_generation.gd")
const DriverGeneration := preload("res://core/domain/market/driver_generation.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")


func _sealed(section: Dictionary) -> Dictionary:
	PlainData.seal(section)
	return section


## Quantos itens de `after[key]` não são objetos de `before[key]`.
func _new_items(before: Dictionary, after: Dictionary, key: String) -> int:
	return after[key].filter(func(a: Dictionary) -> bool: return not before[key].any(func(b: Dictionary) -> bool: return is_same(a, b))).size()


func test_people_rules(t) -> void:
	var slice := P.people_slice()
	var source: RefCounted = P.stream("career:x")
	var at := D.at(3, 5)
	var staff: Array = Generation.generate(P.market_slice(), at, source).value
	var drivers: Array = DriverGeneration.generate(P.market_slice(), at, source).value
	var team := {"teamId": "team:1", "categoryId": "category:f3000", "facilities": F.state(P.career())["facilities"], "nextEntityId": 500,
			"section": _sealed(PeopleSection.empty())}
	var first := TeamPeople.receive(team, slice, staff, [])
	t.ok(first, "funcionários")
	team.merge({"section": _sealed(first.value["section"]), "nextEntityId": 700}, true)
	var born := TeamPeople.receive(team, slice, [], drivers)
	t.ok(born, "pilotos num save que já tem funcionários")
	t.eq([_new_items(team["section"], born.value["section"], "persons"), is_same(born.value["section"]["contracts"], team["section"]["contracts"])], [30, true],
			"só os 30 são novos")
	team.merge({"section": _sealed(born.value["section"]), "nextEntityId": 800}, true)
	var untouched: String = str(team["section"])
	var person_id: String = team["section"]["drivers"][0]["personId"]
	var hired := TeamPeople.hire(team, slice, at, {"personId": person_id, "role": "titular", "monthlyCents": 1000000, "durationSeasons": 1})
	t.ok(hired, "contratado")
	t.eq([_new_items(team["section"], hired.value["section"], "persons"), is_same(hired.value["section"]["drivers"], team["section"]["drivers"]),
			is_same(hired.value["section"]["staff"], team["section"]["staff"])], [1, true, true], "só a pessoa contratada muda")
	var with_contract := team.merged({"section": _sealed(hired.value["section"]), "nextEntityId": 900}, true)
	var left := TeamPeople.terminate(with_contract, slice, D.at(6, 15), "staff_contract:800")
	t.ok(left, "rescindido")
	t.eq([_new_items(with_contract["section"], left.value["section"], "persons"), is_same(left.value["section"]["drivers"], with_contract["section"]["drivers"])],
			[1, true], "só a pessoa rescindida muda")
	var moved := Transfer.resolve(with_contract, {"teamId": "team:2", "categoryId": "category:f3000", "facilities": team["facilities"], "nextEntityId": 950,
			"section": _sealed(PeopleSection.empty())}, with_contract["section"]["contracts"][0], {"role": "reserve", "monthlyCents": 400000, "durationSeasons": 2}, D.at(6, 15), slice)
	t.ok(moved, "transferido")
	t.eq([_new_items(with_contract["section"], moved.value["from"]["section"], "persons"), _new_items(with_contract["section"], moved.value["from"]["section"], "drivers")],
			[0, 0], "quem ficou na origem não muda")
	t.eq(str(team["section"]), untouched, "a seção recebida continua igual")


func test_market_rules(t) -> void:
	var slice := P.market_slice()
	var at := D.at(3, 5)
	var empty := _sealed(MarketSection.empty("career:x"))
	var opened := TeamMarket.open(empty, slice, at, P.stream("career:x"))
	t.ok(opened, "gera")
	t.is_true(is_same(opened.value["section"]["offers"], empty["offers"]), "propostas intocadas")
	var candidate := {"free": true, "functionId": "", "kind": "salary_driver", "askingCents": 1000000, "roles": {"titular": {"askingCents": 1000000, "groupId": "g"}}}
	var section := _sealed(opened.value["section"])
	for n in 2:
		var sent := TeamMarket.send({"teamId": "team:1", "nextEntityId": 600 + n, "section": section}, slice, at,
				{"personId": "person:%d" % (10 + n), "role": "titular", "monthlyCents": 1000000, "durationSeasons": 1}, candidate, {"g": 2})
		t.ok(sent, "envia")
		t.eq(_new_items(section, sent.value["section"], "offers"), 1, "só a proposta nova")
		section = _sealed(sent.value["section"])
	var answered := TeamMarket.answer(section, "team:1", D.at(3, 6), {"market_offer:600": "outbid"}, {}, section["rng"])
	t.ok(answered, "responde")
	t.eq([answered.value["section"]["offers"].size(), _new_items(section, answered.value["section"], "offers"), answered.value["section"]["answers"].size()],
			[1, 0, 1], "a que fica é a mesma")


## Na migração de um save anterior, os dados recebidos também não são alterados.
func test_migrations(t) -> void:
	var s := P.career()
	P.hire(s, P.MECHANIC)
	var old: Dictionary = P.as_dev020(s.capture_snapshot().value)["payload"]["modules"]
	for case: Array in [[PeopleSection, "people"], [MarketSection, "market"]]:
		var data := _sealed(old[case[1]]["data"])
		var before := str(data)
		t.is_true(not case[0].migrate_v1(data).is_empty(), case[1])
		t.eq(str(data), before, "%s: entrada intacta" % case[1])
