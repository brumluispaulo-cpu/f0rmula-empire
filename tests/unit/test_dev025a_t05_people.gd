extends RefCounted
## DEV-025A T05 — `people` com várias equipes: migração do contrato, vagas e elenco
## por equipe, histórico, contrato duplo, segunda geração e rescisão. Alvos das M9,
## M10, M11, M19 e M24.

const Result := preload("res://core/contracts/result.gd")
const Section := preload("res://core/domain/people/people_section.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")

const OTHER := "rival_team:kolvanen"


## Carreira só com as rivais em `people`: o jogador ainda não contratou.
func _career(e: Dictionary) -> Dictionary:
	return e["payload"]["state"]


func _people(e: Dictionary) -> Dictionary:
	return e["payload"]["modules"]["people"]["data"]


func _check(e: Dictionary) -> String:
	var r := Section.check(_people(e), _career(e), P.people_slice().duplicate(true).merged({"rivalCategories": _categories()}, true))
	return "" if r.is_ok else r.context["reason"]


func _categories() -> Dictionary:
	var out := {}
	for t: Dictionary in R.slice()["teams"]:
		out[t["id"]] = t["categoryId"]
	return out


func test_generated_contracts(t) -> void:
	var e := R.created()
	var people := _people(e)
	var by_team := R.contracts(people)
	t.eq([_check(e), people["contracts"].size(), by_team.size()], ["", 2236, 41], "um contrato por pessoa de rival, nenhum do jogador")
	var persons := {}
	for p: Dictionary in people["persons"]:
		persons[p["id"]] = p
	t.is_true(people["contracts"].all(func(c: Dictionary) -> bool:
		return persons[c["personId"]]["history"] == [Section.hired_entry(D.at(1, 1), c["teamId"], c)] and c["startDate"] == {"season": 1, "month": 1, "day": 1}),
			"contratação no histórico, no dia do nascimento")


## A equipe do contrato é a da última contratação, não a primeira nem a do jogador (M19).
func test_migration(t) -> void:
	var e := R.created()
	var old := _people(e).duplicate(true)
	for c: Dictionary in old["contracts"]:
		c.erase("teamId")
	t.eq(Section.migrate_v3(old), _people(e), "a mesma seção")
	var contract: Dictionary = old["contracts"][0]
	var person := Section.find(old["persons"], "id", contract["personId"])
	person["history"] = [Section.hired_entry(D.at(1, 1), OTHER, contract), Section.terminated_entry(D.at(1, 1), OTHER, contract["id"], 5)] + person["history"]
	t.eq(Section.migrate_v3(old)["contracts"][0]["teamId"], R.TEAM, "a última contratação")
	for bad: Variant in [{}, {"contracts": 1, "persons": []}, {"contracts": [1, {}], "persons": [{"id": "person:1", "history": [3, {"kind": 1}, {"kind": "hired"}]}, 7]}]:
		t.eq(Section.migrate_v3(bad), bad, "malformada segue adiante, para o validador recusar")


## Uma adulteração por regra de equipe.
func test_section_refusals(t) -> void:
	for case: Array in [
			["person_history_invalid", func(_e: Dictionary, p: Dictionary) -> void: p["contracts"][0]["teamId"] = OTHER],
			["person_history_invalid", func(_e: Dictionary, p: Dictionary) -> void:
				p["contracts"][0]["teamId"] = "rival_team:none"
				_of(p, 0)["history"][0]["data"]["teamId"] = "rival_team:none"],
			["staff_contract_shape", func(_e: Dictionary, p: Dictionary) -> void: p["contracts"][0].erase("teamId")],
			["drivers_above_roster", func(_e: Dictionary, p: Dictionary) -> void: _move(p, "titular", 1, R.TEAM)],
			["staff_above_capacity", func(e: Dictionary, p: Dictionary) -> void: _to_player(e, p)]]:
		var e := R.created()
		case[1].call(e, _people(e))
		var got := _check(e)
		t.eq(got, case[0], case[0])


func _of(p: Dictionary, contract: int) -> Dictionary:
	return Section.find(p["persons"], "id", p["contracts"][contract]["personId"])


## Passa um piloto da rival `from` para a equipe `to`, com o histórico coerente.
func _move(p: Dictionary, role: String, from: int, to: String) -> void:
	var team: String = R.slice()["teams"][from]["id"]
	for i in p["contracts"].size():
		var c: Dictionary = p["contracts"][i]
		if c["teamId"] == team and c["role"] == role:
			c["teamId"] = to
			_of(p, i)["history"][0]["data"]["teamId"] = to
			return


## Dá ao jogador todos os funcionários de uma rival da Gold.
func _to_player(e: Dictionary, p: Dictionary) -> void:
	for i in p["contracts"].size():
		var c: Dictionary = p["contracts"][i]
		if c["teamId"] == R.slice()["teams"][40]["id"] and c["role"] == "":
			c["teamId"] = _career(e)["team"]["id"]
			_of(p, i)["history"][0]["data"]["teamId"] = c["teamId"]


## O elenco é de cada equipe (M9): com as 41 cheias, o jogador ainda contrata.
func test_player_still_hires(t) -> void:
	var s := R.career()
	P.C.go_to(s, D.at(1, 1, 1))
	P.hire_driver(s, "titular", 2)
	P.hire(s, P.MECHANIC)
	var people := P.people(s)
	var team: String = F.state(s)["team"]["id"]
	t.eq([people["contracts"].size(), Section.contracts_of(people, team).size()], [2239, 3], "três do jogador, ao lado das rivais")
	t.eq([P.ask(s, "people:staff").value.reduce(func(sum: int, d: Dictionary) -> int: return sum + d["staff"].size(), 0), P.ask(s, "people:drivers").value.size()], [1, 2], "as listas são só do jogador")
	t.eq(P.ask(s, "people:payroll").value["monthlyCents"], Section.contracts_of(people, team).reduce(func(sum: int, c: Dictionary) -> int:
		return sum + c["monthlyCents"], 0), "a folha também")


## Ninguém de rival é livre (M10); proposta, rescisão e cotação são recusadas (M24).
func test_rival_people_are_out_of_reach(t) -> void:
	var s := R.career()
	P.C.go_to(s, D.at(1, 1, 1))
	var people := P.people(s)
	var hired := {}
	for c: Dictionary in people["contracts"]:
		hired[c["personId"]] = true
	var listed: Array = P.ask(s, "market:list").value
	t.eq([listed.size(), listed.any(func(p: Dictionary) -> bool: return hired.has(p["personId"]))], [105, false], "mercado sem ninguém das rivais")
	t.is_false(P.drivers(s).any(func(p: Dictionary) -> bool: return hired.has(p["personId"])), "nem pilotos")
	var staff: Dictionary = people["contracts"][0]
	var sent := P.offer(s, staff["personId"], 10000000)
	t.eq([sent.is_ok, P.market(s)["offers"][0]["fromTeamId"]], [true, staff["teamId"]], "proposta aceita no envio, com a equipe de origem (DEV-025B §4.7)")
	var ended := P.terminate(s, staff["id"])
	t.eq([ended.is_ok, ended.context.get("reason")], [false, "contract_not_found"], "rescisão recusada")
	var quoted := P.ask(s, "people:terminate_quote", {"contractId": staff["id"]})
	t.eq([quoted.is_ok, quoted.context.get("reason")], [false, "contract_not_found"], "cotação recusada, com a resposta de um contrato que não existe")
	t.eq(P.ask(s, "people:terminate_quote", {"contractId": "staff_contract:99999"}).context, quoted.context, "a mesma resposta")


func test_generation_only_once(t) -> void:
	var e := R.created()
	var world := R.world()
	var team := {"teamId": _career(e)["team"]["id"], "nextEntityId": _career(e)["nextEntitySequence"], "section": _people(e)}
	var again := TeamPeople.receive_rivals(team, P.people_slice(), D.at(1, 1), world["people"], world["drivers"])
	t.eq([again.is_ok, again.context.get("reason")], [false, "rivals_already_generated"], "segunda geração recusada")
	team["section"] = Section.empty()
	var made := TeamPeople.receive_rivals(team, P.people_slice(), D.at(1, 1), world["people"], world["drivers"])
	t.eq([made.value["section"]["contracts"].size(), made.value["events"], made.value["newIds"].size()], [2236, [], 4472], "nenhum pedido ao economy do jogador (M11)")


## A seção que não mudou só deixa de ser conferida quando a base não a pode invalidar.
func test_unchanged_section_is_not_checked_again(t) -> void:
	var e := R.created()
	var data := _people(e)
	var before := _career(e)
	var approved := {"section": data, "career": before}
	var later := func(edit: Callable) -> Dictionary:
		var out := before.duplicate(true)
		edit.call(out)
		return out
	var next_day := func(c: Dictionary) -> void: c["day"] = 2
	t.is_true(Section.still_valid(data, later.call(next_day), approved), "outro dia")
	t.is_true(Section.still_valid(data, later.call(func(c: Dictionary) -> void: c["nextEntitySequence"] += 5), approved), "mais IDs")
	t.is_false(Section.still_valid(data, before, null), "nada aprovado")
	t.is_false(Section.still_valid(data.duplicate(), before, approved), "outro objeto")
	for edit: Callable in [func(c: Dictionary) -> void: c["season"] = 2, func(c: Dictionary) -> void: c["categoryId"] = R.SILVER,
			func(c: Dictionary) -> void: c["team"]["id"] = "team:9", func(c: Dictionary) -> void: c["nextEntitySequence"] -= 1,
			func(c: Dictionary) -> void: c["facilities"].pop_back()]:
		t.is_false(Section.still_valid(data, later.call(edit), approved), "a base mudou")
	t.is_false(Section.still_valid(data, before, {"section": data, "career": later.call(next_day)}), "voltou no tempo")
	var aged := data.duplicate(true)
	var limit := P.PeopleSection.CatalogSchema.MAX_AGE * Section.DAYS_PER_YEAR
	aged["persons"][0]["bornDay"] = P.PeopleSection.SimDate.days_from_origin(D.at(1, 1)) - limit
	t.is_true(Section.still_valid(aged, before, {"section": aged, "career": before}), "na idade máxima")
	t.is_false(Section.still_valid(aged, later.call(next_day), {"section": aged, "career": before}), "passou dela no dia seguinte")
