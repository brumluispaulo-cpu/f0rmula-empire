extends RefCounted
## DEV-025A T11 — o que nunca sai das rivais: varredura de consultas, eventos e
## mensagens; situação só da categoria do jogador; consulta interna. Alvos das M15,
## M16, M20 e M23.

const Result := preload("res://core/contracts/result.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const DriverEstimate := preload("res://core/domain/people/driver_estimate.gd")
const Termination := preload("res://core/domain/people/termination.gd")
const Queries := preload("res://modules/rivals/rivals_queries.gd")
const Loader := preload("res://core/application/career/career_catalog_loader.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")

const ROW := ["teamId", "name", "categoryId", "managementProfileId", "reputationTenths", "countryId", "primaryColor", "secondaryColor", "symbolId", "liveryId"]
const DETAIL := ["foundedYear", "historyPtBr", "historyEn", "drivers", "financialStatus"]


## Só estes campos, em toda equipe: nada de caixa, razão, salário, faixa, potencial,
## valor interno, contrato ou sorteio.
func test_public_fields_are_closed(t) -> void:
	var s := R.career()
	var people := P.people(s)
	var drivers := {}
	for d: Dictionary in people["drivers"]:
		drivers[d["personId"]] = d
	var by_team := R.contracts(people)
	var differs := 0
	var count := 0
	for category: String in [R.BRONZE, R.SILVER, R.GOLD]:
		for row: Dictionary in R.ask(s, "teams", {"categoryId": category}).value:
			count += 1
			t.eq(row.keys(), ROW, "linha da lista")
			var team: Dictionary = R.ask(s, "team", {"teamId": row["teamId"]}).value
			t.eq(team.keys(), ROW + DETAIL, "ficha")
			t.eq(team["drivers"].map(func(d: Dictionary) -> Array: return [d.keys(), d["role"]]),
					["titular", "titular", "reserve", "reserve"].map(func(r: String) -> Array: return [["personId", "name", "age", "role", "attributes"], r]), "quatro pilotos")
			t.eq(team["financialStatus"] == null, category != R.BRONZE, "situação só na categoria do jogador (M15)")
			var signed: Array = by_team[row["teamId"]].filter(func(c: Dictionary) -> bool: return c["role"] != "")
			for i in 4:
				var driver: Dictionary = drivers[signed[i]["personId"]]
				var shown: Array = team["drivers"][i]["attributes"]
				var estimated := DriverEstimate.of(driver, P.people_slice()["drivers"]["attributeIds"])
				for k in shown.size():
					if shown[k].keys() != ["attributeId", "value"] or shown[k]["value"] != estimated[k]["value"] or absi(shown[k]["value"] - driver["values"][k]) > 5:
						t.is_true(false, "estimativa (M16)")
					differs += int(shown[k]["value"] != driver["values"][k])
	t.is_true(count == 41 and differs > 1000, "41 equipes, com desvio: %d atributos diferentes do real" % differs)


func test_internal_query_and_event(t) -> void:
	t.eq([CareerSession.INTERNAL_QUERIES, CareerSession.INTERNAL_EVENTS], [["people:team_rosters", "people:bidding", "people:contracted"],
			["market.people_generated", "academy.training_requested", "rivals.people_generated", "market.people_replenished", "rivals.month_decided",
			"rivals.offers_requested", "market.answers_due", "rivals.offer_context", "market.person_moved", "people.move_applied"]], "listas fechadas")
	var s := M.session(R.registry())
	F.set_draft(s, F.ready_patch(F.options(s), 1))
	var created := F.confirm(s)
	t.eq(created.value["events"].filter(func(e: Dictionary) -> bool: return e["type"].begins_with("rivals.") or e["type"].begins_with("market.people")), [], "criação (M20)")
	var params := {"teamIds": [R.TEAM]}
	var internal: Result = s.query(F.qry("people:team_rosters", params))
	var unknown: Result = s.query(F.qry("people:none", params))
	t.eq([internal.code, internal.context], [unknown.code, {"reason": "unknown_query", "type": "people:team_rosters"}], "como a de um tipo que não existe (M23)")
	t.eq(unknown.context, {"reason": "unknown_query", "type": "people:none"}, "que responde assim")
	for r: Result in [R.ask(s, "team", {"teamId": "rival_team:none"}), R.ask(s, "team", {"teamId": 3}), R.ask(s, "team"), R.ask(s, "teams", {"categoryId": "category:none"}),
			R.ask(s, "teams", {"categoryId": R.BRONZE, "all": true})]:
		t.eq([r.code, r.context.keys()], [Result.INVALID_ARGUMENT, ["reason", "field"]], "erro sem dado de equipe")


## Da contratada por rival saem só nome, função, faixa, pedido e multa (DEV-025B §4.7):
## a consulta de contratação continua a tratá-la como quem não existe.
func test_rival_people_answers(t) -> void:
	var s := R.career()
	var hired: Array = P.people(s)["contracts"].map(func(c: Dictionary) -> String: return c["personId"])
	t.eq(P.ask(s, "people:hiring", {"personIds": hired}).value["people"], {}, "nenhuma das 2.236")
	var known: Array = P.ask(s, "people:identify", {"personIds": hired}).value
	t.eq([known.size(), known.all(func(p: Dictionary) -> bool: return p.keys() == ["personId", "name", "functionId"])], [2236, true], "nome e função, sem equipe nem salário")
	for id: String in [hired[0], hired[-1]]:
		var contract: Dictionary = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["personId"] == id)[0]
		var quoted: Dictionary = P.ask(s, "market:quote", {"personId": id} if id == hired[0] else {"personId": id, "role": "titular"}).value
		var fee: int = Termination.penalty(contract, D.at(1, 2), P.people_slice()["terminationPenaltyBp"]).value
		t.eq([quoted["feeCents"], fee > 0], [fee, true], "a multa de amanhã")
		t.is_false(JSON.stringify(quoted).contains(contract["teamId"]) or JSON.stringify(quoted).contains(contract["id"]), "sem equipe nem contrato")
	var free: String = P.ask(s, "market:list").value[0]["personId"]
	t.eq(P.ask(s, "people:hiring", {"personIds": [free]}).value["people"].keys(), [free], "livre continua respondendo")


## Nada das rivais sai nos eventos dos turnos.
func test_turn_events(t) -> void:
	var s := R.career()
	for i in 11:  # passa por 1/2, com folha, manutenção e patrocínio das 41
		var stepped := D.step(s, D.at(2, 1, 1))
		t.is_false(JSON.stringify(stepped.value["events"]).contains("rival_team:"), "passo %d" % i)


## E-06.
func test_financial_status(t) -> void:
	var credit: Dictionary = R.slice()["rules"]["economy"]["credit"]
	var owes := func(cents: int, due: Dictionary, status: String) -> Dictionary: return {"amountCents": cents, "dueAt": due, "status": status}
	for case: Array in [["healthy", 100, []], ["healthy", 100, [owes.call(100, D.at(6, 1), "pending")]], ["attention", 99, [owes.call(100, D.at(6, 1), "pending")]],
			["attention", 100, [owes.call(1, D.at(2, 1), "overdue")]], ["attention", 100, [owes.call(1, D.at(1, 31), "overdue")]], ["crisis", 100, [owes.call(1, D.at(1, 30), "overdue")]]]:
		t.eq(Queries.financial_status(R.team(case[1], {"economy": {"obligations": case[2]}}), D.at(4, 30), credit).value, case[0], "%s" % [case])


## Os 41 nomes não entram em `career:get_catalog_names`; os seis perfis, sim.
func test_catalog_names(t) -> void:
	var names: Dictionary = R.career().query(F.qry("career:get_catalog_names")).value
	names = names.get("names", names)
	t.eq([names.has(R.TEAM), names.keys().filter(func(id: String) -> bool: return id.begins_with("management_profile:")).size()], [false, 6], "perfis sim, equipes não")
