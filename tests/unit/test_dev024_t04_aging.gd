extends RefCounted
## DEV-023+024 T04 — declínio, aposentadoria, geração anual e ordem do fechamento
## (§4.6, A07). Regras puras. Alvos das M6 e M7.

const Evolution := preload("res://core/domain/drivers/evolution.gd")
const SeasonAging := preload("res://core/domain/drivers/season_aging.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const Drivers := preload("res://core/domain/market/driver_generation.gd")
const Youths := preload("res://core/domain/market/youth_generation.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const REFLEXES := 6
const STAMINA := 11


func _rules() -> Dictionary:
	return P.people_slice()["drivers"]["development"]


func _slices() -> Dictionary:
	return {"people": P.people_slice(), "market": P.market_slice()}


func _driver(value: int) -> Dictionary:
	var values: Array = []
	values.resize(16)
	values.fill(value)
	return {"values": values, "potentials": values.duplicate()}.merged(PeopleSection.no_evolution(16))


## Só Reflexos e Resistência física, 1 a 3 pontos, a partir dos 33 (GP-01).
func test_decline(t) -> void:
	t.eq(Evolution.decline(_driver(50), 32, C.ScriptedDraws.new([]), _rules()).value, _driver(50), "aos 32, nada")
	var draws := C.ScriptedDraws.new([0, 2])
	var old: Dictionary = Evolution.decline(_driver(50), 33, draws, _rules()).value
	var expected := _driver(50)
	expected["values"][REFLEXES] = 49
	expected["values"][STAMINA] = 47
	t.eq([old, draws.bounds], [expected, [3, 3]], "um sorteio por atributo; o potencial fica")
	t.eq(Evolution.decline(_driver(1), 40, C.ScriptedDraws.new([2, 2]), _rules()).value["values"][REFLEXES], 0, "nunca abaixo de zero")


func test_retirement_curve(t) -> void:
	t.eq([20, 34, 35, 36, 40, 48, 49, 50, 60].map(func(a: int) -> int: return Evolution.retirement_chance(a, _rules())), [0, 0, 500, 1000, 3000, 7000, 7500, 7500, 7500],
			"5% aos 35, +5 por ano, até 75% (L5)")
	var said: Dictionary = Evolution.announce_retirement(_driver(50), 35, 2, C.ScriptedDraws.new([499]), _rules()).value
	t.eq([said.get("retirementAnnouncedSeason"), Evolution.retires(said, 2), Evolution.retires(said, 3)], [2, false, true], "anuncia num ano e para no seguinte")
	t.eq(Evolution.announce_retirement(_driver(50), 35, 2, C.ScriptedDraws.new([500]), _rules()).value, _driver(50), "no limite, não anuncia")
	var none := C.ScriptedDraws.new([])
	t.eq([Evolution.announce_retirement(said, 36, 3, none, _rules()).value, none.bounds], [said, []], "sorteio único (C8)")


## Dois livres e um contratado de 35 anos, um jovem que completa 24 e outro não.
func _world() -> Dictionary:
	var section := PeopleSection.empty()
	var ages := {1: 35, 2: 35, 3: 30, 4: 23, 5: 17}
	for n: int in ages:
		section["persons"].append({"id": "person:%d" % n, "name": {"given": "Ana", "family": "Teste"}, "bornDay": 364 - ages[n] * 365, "countryId": "country:br", "history": []})
		var one := _driver(40).merged({"personId": "person:%d" % n})
		one["potentials"][0] = 60
		one["gainsThisSeason"][0] = 6 if n > 3 else 0
		if n > 3:
			section["youths"].append(one)
		else:
			section["drivers"].append(one.merged({"band": P.ROOKIE, "reserved": PeopleSection.RESERVED.duplicate(true)}))
	section["contracts"].append({"id": "staff_contract:9", "personId": "person:1"})
	return section


func test_closing_order(t) -> void:
	t.eq(Evolution.AGING_ORDER, ["reset_season_gains", "gains", "decline", "retirements", "youths_leave", "annual_generation"] as Array[String], "LAC-16, 031A.30")
	var section := _world()
	section["drivers"][0]["retirementAnnouncedSeason"] = 1
	var before := section.duplicate(true)
	# declínio de dois pilotos (o que sai já perdeu os pontos), depois o anúncio do 2º.
	var draws := Spy.new([0, 0, 1, 1, 0], P.stream())
	var gain := {"personId": "person:5", "priorities": ["driver_attribute:pace"], "monthFractionBp": 10000}
	gain["priorities"] = [P.people_slice()["drivers"]["attributeIds"][0]]
	var out: Dictionary = SeasonAging.close(section, 2, [gain], _slices(), draws).value
	t.eq(section, before, "a seção recebida não muda")
	t.eq([out["retired"], out["section"]["contracts"], out["section"]["persons"].map(func(p: Dictionary) -> String: return p["id"])],
			[["person:1"], [], ["person:2", "person:3", "person:4", "person:5"]], "quem anunciou para, e o contrato acaba")
	t.eq([out["left"], out["section"]["youths"].map(func(y: Dictionary) -> String: return y["personId"]), out["section"]["drivers"].map(func(d: Dictionary) -> String: return d["personId"])],
			[["person:4"], ["person:5"], ["person:2", "person:3", "person:4"]], "o de 24 sai para o mercado, como piloto livre")
	t.eq([out["section"]["drivers"][0]["values"][REFLEXES], out["section"]["drivers"][0]["retirementAnnouncedSeason"], out["section"]["drivers"][1]["values"][REFLEXES]], [38, 2, 40],
			"declínio e anúncio de quem tem 36; o de 31, nada")
	t.eq([out["section"]["youths"][0]["gainsThisSeason"][0], out["section"]["youths"][0]["progress"][0] > 0], [0, true], "o consumo zera antes do ganho do ano novo")
	# Livres: 3, todos iniciantes. Faltam 3 iniciantes e 6 das outras faixas.
	var bands := {}
	for d: Dictionary in out["generated"]["drivers"]:
		bands[d["band"]] = bands.get(d["band"], 0) + 1
	t.eq([out["generated"]["drivers"].size(), bands[P.ROOKIE], bands[P.ELITE], out["generated"]["youths"].size()], [27, 3, 6, 12], "30 livres e 12 jovens (LAC-14, C7)")


## Faixa com gente sobrando: o total ainda para em 30.
func test_generation_never_above_thirty(t) -> void:
	var section := PeopleSection.empty()
	for i in 28:
		section["drivers"].append({"personId": "person:%d" % (i + 1), "band": P.ROOKIE})
	var made: Dictionary = SeasonAging.annual_generation(section, {"season": 2, "month": 1, "day": 1}, P.market_slice(), P.stream()).value
	t.eq(made["drivers"].map(func(d: Dictionary) -> String: return d["band"]), [P.PROSPECT, P.PROSPECT], "28 livres: chegam dois, na primeira faixa com falta")
	for i in 4:
		section["drivers"].append({"personId": "person:%d" % (i + 40), "band": P.ROOKIE})
	t.eq(SeasonAging.annual_generation(section, {"season": 2, "month": 1, "day": 1}, P.market_slice(), P.stream()).value["drivers"], [], "32 livres: nenhum")


## Roteiro para os primeiros sorteios, e um fluxo de verdade para a geração.
class Spy extends RefCounted:
	var _script: Array
	var _stream: RefCounted

	func _init(script: Array, stream: RefCounted) -> void:
		_script = script
		_stream = stream

	func next_int(bound: int) -> RefCounted:
		var drawn: RefCounted = _stream.next_int(bound)
		return drawn if _script.is_empty() else P.Result.success(_script.pop_front())
