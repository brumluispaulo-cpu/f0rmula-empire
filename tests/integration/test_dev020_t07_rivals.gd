extends RefCounted
## DEV-020 T07 — várias propostas sintéticas pela mesma pessoa, com o gerador
## real (§4.5 e §4.9). O módulo só envia as do jogador; a regra vale para todos.

const Resolution := preload("res://core/domain/market/offer_resolution.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const DRAWS := 400


## Mesma pessoa, reputação e duração: 5% a mais quase sempre basta, mas não sempre.
func test_salary_weighs_but_does_not_decide(t) -> void:
	var s := P.career()
	var person: Dictionary = P.available(s, P.MECHANIC, 3)[0]
	var people := {person["personId"]: P.candidate(s, person["personId"])}
	t.eq([people.values()[0]["askingCents"], people.values()[0]["free"]], [600000, true], "pessoa da carreira")
	var stream := P.stream()
	var wins := {"team:1": 0, "team:2": 0, "team:3": 0}
	var bids := [P.bid(1, "team:3", person["personId"], 600000, 2), P.bid(2, "team:1", person["personId"], 630000, 2), P.bid(3, "team:2", person["personId"], 599999, 5)]
	for i in DRAWS:
		var got := Resolution.resolve(bids, P.context(D.at(3, 5), people, {"team:1": {}, "team:2": {}, "team:3": {}}), P.market_slice(), stream)
		var hired: Array = got.keys().filter(func(id: String) -> bool: return got[id] == "")
		if hired.size() != 1 or got["market_offer:3"] != "below_asking":
			t.eq(got, null, "uma contratação por disputa, rodada %d" % i)
			return
		wins["team:1" if hired[0] == "market_offer:2" else "team:3"] += 1
	t.is_true(wins["team:1"] > wins["team:3"] and wins["team:3"] > DRAWS / 10, "a maior oferta vence mais, não sempre: %s" % wins)


## Duas equipes iguais em papéis trocados: o mesmo resultado, trocado (A11).
func test_no_team_is_special(t) -> void:
	var person := {"free": true, "askingCents": 400000, "kind": "salary_other", "groupId": "facility:headquarters", "functionId": P.ADMINISTRATIVE}
	var stats := [{"reputationTenths": 300, "freeCashCents": 5000000}, {"reputationTenths": 100, "freeCashCents": 9000000}]
	var seen := {}
	for i in 60:
		var offers := [[400000 + i * 3000, 1 + i % 5], [440000, 3]]
		var results: Array = []
		for order: Array in [[0, 1], [1, 0]]:
			var bids: Array = order.map(func(who: int) -> Dictionary: return P.bid(who + 1, "team:%d" % (order.find(who) + 1), "person:1", offers[who][0], offers[who][1]))
			var teams := {"team:1": stats[order[0]], "team:2": stats[order[1]]}
			# O sorteio acompanha o papel, não o número da equipe.
			var draws := P.C.ScriptedDraws.new(order.map(func(who: int) -> int: return (i * 37 + who * 911) % 2001))
			var got := Resolution.resolve(bids, P.context(D.at(2, 10), {"person:1": person}, teams), P.market_slice(), draws)
			results.append([got["market_offer:1"], got["market_offer:2"]])
		if results[0] != results[1]:
			t.eq(results[0], results[1], "rodada %d" % i)
			return
		seen[results[0]] = true
	t.is_true(seen.size() >= 2, "os dois vencem em alguma rodada: %s" % [seen.keys()])


## Um leilão por pessoa; recursos e resultado de uma pessoa valem na seguinte.
func test_several_people_and_teams(t) -> void:
	var person := {"free": true, "askingCents": 250000, "kind": "salary_capped", "groupId": "facility:garage", "functionId": P.MECHANIC}
	var people := {"person:1": person, "person:2": person, "person:3": person}
	var one_seat := {"vacancies": {"facility:garage": 1}}
	var bids := [P.bid(1, "team:1", "person:2", 375000, 5), P.bid(2, "team:2", "person:1", 375000, 5), P.bid(3, "team:2", "person:2", 250000),
			P.bid(4, "team:1", "person:1", 250000), P.bid(5, "team:1", "person:3", 250000)]
	var got := Resolution.resolve(bids, P.context(D.at(12, 1), people, {"team:1": one_seat, "team:2": one_seat}), P.market_slice(), P.stream())
	t.eq(got, {"market_offer:1": "", "market_offer:3": "outbid", "market_offer:2": "", "market_offer:4": "outbid", "market_offer:5": "capacity_exceeded"},
			"cada equipe com a sua vaga")
