extends RefCounted
## DEV-025B T04 — a obra do mês: quadro completo, uma por vez, limites de nível e de
## centros, pesos e dinheiro das duas pontas. Alvos das M3, M4, M5, M6 e M45.

const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const TeamFacilities := preload("res://core/domain/facilities/team_facilities.gd")
const Works := preload("res://core/domain/rivals/rival_works.gd")
const Section := preload("res://core/domain/rivals/rivals_section.gd")
const RivalTeam := preload("res://core/domain/rivals/rival_team.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")
const V := preload("res://tests/fixtures/modules/review_lab.gd")

const PHASE := "monthly_decision"


static func _works(done: Dictionary) -> Array:
	return done["teams"][0]["facilityState"]["works"]


## Uma obra, só com o quadro completo (M6) e nenhuma em andamento (M3).
func test_one_work(t) -> void:
	var team := V.rich(V.team(2))
	var all := V.contracts(team)
	var done := V.decide(team, all, V.market([]))
	t.eq([_works(done).size(), done["newIds"], done["orders"].map(func(o: Dictionary) -> String: return o["kind"])], [1, ["facility_work"], ["work"]], "uma obra")
	t.eq(team["cashCents"] - done["teams"][0]["cashCents"], _works(done)[0]["costCents"], "paga na hora")
	t.eq(V.decide(done["teams"][0], all, V.market([]))["orders"], [], "com uma em andamento, nenhuma")
	t.eq(V.decide(team, V.without(all, func(c: Dictionary) -> bool: return c["role"] == ""), V.market([]))["orders"], [], "com uma vaga-alvo aberta, nenhuma")


## Peso zero nunca é escolhido: a conservadora não constrói; a formadora, só o que tem peso.
func test_weights(t) -> void:
	t.eq(V.decide(V.rich(V.team(4)), V.contracts(V.team(4)), V.market([]))["orders"], [], "conservadora")
	var team := V.rich(V.team(0))
	var seen := {}
	for i in 30:
		var option: Dictionary = Works.choose(R.cursor(team), R.slice(), R.now(D.at(3, 1), PHASE),
				{"freeCashCents": team["cashCents"], "reserveCents": 0, "marginCents": 0}, P.stream("obra %d" % i)).value
		seen[option["facilityId"]] = true
	var weights: Dictionary = R.slice()["decisions"]["profiles"][team["managementProfileId"]]["workWeights"]
	t.eq(seen.keys().filter(func(id: String) -> bool: return weights[id] < 6), [], "formadora: o centro de treinamento pesa o triplo do resto")


## Até o mínimo da categoria + 2 (M5) e quatro centros de pesquisa (M4). Escolhendo todo
## mês com dinheiro sem fim, a equipe para sozinha.
func test_limits(t) -> void:
	var team := V.as_profile(V.rich(V.team(2), 10000000000000), "balanced")
	var at := R.cursor(team)
	var now := R.now(D.at(3, 1), PHASE)
	var budget := {"freeCashCents": at["team"]["cashCents"], "reserveCents": 0, "marginCents": 0}
	var built := 0
	while built < 200:
		var option: Dictionary = Works.choose(at, R.slice(), now, budget, V.even()).value
		if option.is_empty():
			break
		at = Works.order(at, R.slice(), now, option).value
		var work: Dictionary = at["team"]["facilityState"]["works"][0]
		var done := RivalTeam.take_facilities(at, TeamFacilities.complete_works(RivalTeam.for_facilities(at), R.slice()["rules"]["facilities"],
				R.now(work["completesAt"], "construction")), R.slice()["rules"], now)
		t.ok(done, "conclui")
		at = done.value
		built += 1
	var minimum: int = R.slice()["rules"]["facilities"]["minimumLevel"][R.BRONZE]
	var centres := 0
	for f: Dictionary in at["team"]["facilities"]:
		centres += int(f["facilityId"].begins_with("facility:research_"))
		t.is_true(f["level"] <= mini(minimum + 2, R.slice()["rules"]["facilities"]["types"][f["facilityId"]]["maxLevel"]), "%s: nível %d" % [f["facilityId"], f["level"]])
		t.eq(f["costCents"], at["team"]["facilityState"]["levelCosts"][f["id"]].reduce(func(s: int, l: Dictionary) -> int: return s + l["costCents"], 0),
				"custo = soma dos níveis (C11, M45)")
	t.is_true(centres == 4 and built > 10, "quatro centros, %d obras" % built)


## O que entra na escolha: preço, manutenção a mais e folha das vagas novas até 31/12.
func test_cost(t) -> void:
	var at := R.cursor(V.as_profile(V.rich(V.team(2)), "balanced"))
	var now := R.now(D.at(3, 1), PHASE)
	var free := {"freeCashCents": at["team"]["cashCents"], "reserveCents": 0, "marginCents": 0}
	var option: Dictionary = Works.choose(at, R.slice(), now, free, V.even()).value
	t.is_true(option["costCents"] > option["priceCents"], "a manutenção e a folha contam")
	for case: Array in [[0, true], [1, false]]:
		var got: Dictionary = Works.choose(at, _only(option["facilityId"]), now, free.merged({"freeCashCents": option["costCents"] - case[0]}, true), V.even()).value
		t.eq(not got.is_empty(), case[1], "no limite, menos %d centavo" % case[0])


## O recorte com peso só numa instalação.
static func _only(facility_id: String) -> Dictionary:
	var slice := R.slice().duplicate()
	var decisions: Dictionary = slice["decisions"].duplicate(true)
	for p: Dictionary in decisions["profiles"].values():
		for id: String in p["workWeights"]:
			p["workWeights"][id] = int(id == facility_id)
	slice["decisions"] = decisions
	return slice


## A obra em andamento e a concluída passam nas conferências do save.
func test_saved(t) -> void:
	var e := R.created()
	var state := T.state(e)
	state.merge({"month": 3, "day": 1, "hour": 0}, true)
	var team := V.team(2)
	var at: Dictionary = R.run(R.cursor(team, state["nextEntitySequence"]), D.at(3, 1))
	var done := V.decide(at["team"], V.contracts(team), V.market([]))
	t.eq(_works(done).size(), 1, "em obra")
	var today := D.at(3, 1)
	t.eq(Section._team_problem(done["teams"][0], D.at(1, 1), today, 99999, R.slice()), "", "em andamento")
	var ends: Dictionary = _works(done)[0]["completesAt"]
	var after: Dictionary = R.run(R.cursor(done["teams"][0], 95000), ends)["team"]
	t.eq([after["facilityState"]["works"].size(), Section._team_problem(after, D.at(1, 1), ends, 99999, R.slice())], [0, ""], "concluída")


## Os mesmos limites ao abrir o save: nível, centros e uma obra por vez.
func test_limits_on_the_save(t) -> void:
	var work := func(id: String, level: int) -> Dictionary: return {"facilityId": id, "targetLevel": level}
	var highest := Works.highest_level(R.slice(), R.BRONZE, "facility:garage")
	for case: Array in [[[work.call("facility:garage", highest)], ""], [[work.call("facility:garage", highest + 1)], "rival_works_above_limit"],
			[[work.call("facility:garage", 1), work.call("facility:factory", 1)], "rival_works_above_limit"]]:
		t.eq(Section._works_problem(R.team(0, {"facilities": [], "facilityState": {"works": case[0]}}), R.slice()), case[1], "%s" % [case[0]])
	var centres: Array = R.slice()["decisions"]["profiles"]["management_profile:balanced"]["workWeights"].keys().filter(
			func(id: String) -> bool: return id.begins_with("facility:research_")).slice(0, 5).map(func(id: String) -> Dictionary: return {"facilityId": id, "level": 1})
	for count: int in [4, 5]:
		t.eq(Section._works_problem(R.team(0, {"facilities": centres.slice(0, count), "facilityState": {"works": []}}), R.slice()),
				"" if count == 4 else "rival_works_above_limit", "%d centros" % count)
