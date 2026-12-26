extends RefCounted
## DEV-023+024 T09 — a mesma sequência aleatória (semente fixa) de financiamentos,
## trocas, encerramentos, observação e meses na carreira e nas regras puras de uma
## equipe sintética (A11). O desempenho está no T09 da DEV-019+020, que passou a
## ter os quatro financiados.

const Fees := preload("res://core/domain/academy/academy_fees.gd")
const TeamAcademy := preload("res://core/domain/academy/team_academy.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const A := preload("res://tests/fixtures/modules/academy_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const SEEDS: Array[int] = [7, 20261226]


func test_player_and_synthetic_team(t) -> void:
	var seen := {}
	for seed_value in SEEDS:
		var random := RandomNumberGenerator.new()
		random.seed = seed_value
		var s := A.career(2)
		var slice: Dictionary = P.academy_slice().duplicate(true)
		slice["capacity"]["byLevel"][0]["youths"] = 2
		var academy := A.section(s)
		var people := P.people(s)
		var facilities: Array = F.state(s)["facilities"]
		var ids := A.youth_ids(s)
		for month in range(2, 13):
			for _n in 6:
				var id: String = (ids + ["person:1"])[random.randi_range(0, 4) if random.randi_range(0, 9) else 12]
				var priorities: Array = A.ids(range(random.randi_range(0, 5)).map(func(_i: int) -> int: return random.randi_range(0, 15)))
				var youth: Dictionary = P.PeopleSection.find(P.ask(s, "people:youths").value, "personId", id)
				var name: String = ["fund", "set_priorities", "end_funding", "watch", "unwatch"][random.randi_range(0, 4)]
				var pure: RefCounted
				match name:
					"fund":
						pure = TeamAcademy.fund({"facilities": facilities, "nextEntityId": F.state(s)["nextEntitySequence"], "section": academy}, slice, D.now(s), youth, priorities,
								Fees.schedule(slice, D.now(s)).value, "")
					"set_priorities":
						pure = TeamAcademy.set_priorities(academy, slice, id, priorities)
					"end_funding":
						pure = TeamAcademy.end_funding(academy, id)
					"watch":
						pure = TeamAcademy.watch(academy, slice, youth)
					"unwatch":
						pure = TeamAcademy.unwatch(academy, id)
				var payload := {"personId": id}
				if name in ["fund", "set_priorities"]:
					payload["priorities"] = priorities
				t.eq(L.why(A.run(s, name, payload)), L.why(pure), name)
				seen[name if pure.is_ok else pure.context["reason"]] = true
				if pure.is_ok:
					academy = pure.value["section"]
			C.go_to(s, D.at(month, 1, 1))
			var evolved: Dictionary = TeamAcademy.evolve(academy, D.at(month, 1), {}).value
			academy = evolved["section"]
			for e: Dictionary in evolved["events"]:
				people = TeamPeople.train({"section": people}, P.people_slice(), D.at(month, 1), e["payload"]).value["section"]
				seen["treino"] = true
			if [A.section(s), P.people(s)["youths"]] != [academy, people["youths"]]:
				t.eq([A.section(s), P.people(s)["youths"]], [academy, people["youths"]], "semente %d, mês %d" % [seed_value, month])
				return
			C.go_to(s, D.at(month, random.randi_range(2, 27), random.randi_range(0, 23)))
	for name: String in ["fund", "set_priorities", "end_funding", "watch", "unwatch", "treino", "not_youth", "already_funded", "no_vacancy", "too_many_priorities", "not_funded",
			"already_watched", "not_watched"]:
		t.is_true(seen.has(name), "a sequência passa por: %s" % name)
