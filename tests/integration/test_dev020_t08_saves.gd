extends RefCounted
## DEV-019+020 T08 — saves: carreiras que já existiam (B2, B3), arquivos reais
## da DEV-018, salvar e reabrir, replay e adulterações. Alvos das M6, M13 e M14.

const Composition := preload("res://ui/composition/career_composition.gd")
const Result := preload("res://core/contracts/result.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const MonthStart := preload("res://core/domain/time/month_start.gd")
const MarketSection := preload("res://core/domain/market/market_section.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_saves.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


## Carreira do app da DEV-018 em `when`, aberta pelo app atual.
func _opened(when: Dictionary) -> RefCounted:
	var old := P.career([], [], false)
	C.go_to(old, when)
	return M.restore(old.capture_snapshot().value, P.registry()).value


## B3: o mercado nasce no dia seguinte, sem agendar no passado (M14) nem parar.
func test_older_save_at_any_date(t) -> void:
	for case: Array in [[D.at(1, 1), D.at(1, 2)], [D.at(3, 14, 5), D.at(3, 15)], [D.at(1, 31, 20), D.at(2, 1)], [D.at(2, 28, 23), D.at(3, 1)], [D.at(12, 30), D.at(12, 31)],
			[D.at(12, 30, 23), D.at(12, 31)]]:
		var s := _opened(case[0])
		t.eq([P.people(s), P.market(s)], [PeopleSection.empty(), MarketSection.empty(F.CAREER_ID).merged({"generatesAt": case[1], "nextReplenishAt": MonthStart.after(case[0])}, true)], "%s: vazio e agendado" % case[0])
		t.eq(P.ask(s, "market:next_due").value, {"at": case[1], "phase": "notice", "items": P.generation_items(case[1])}, "vencimento que não para o turno")
		t.eq(P.ask(s, "market:list").value, [], "ninguém ainda")
		t.ok(D.turn(s), "o turno anda")
		t.eq([P.people(s)["persons"].size(), P.market(s)["generatedAt"], P.market(s)["generatesAt"]], [147, case[1], null], "%s: 105, os 30 pilotos e os 12 jovens no dia seguinte" % case[0])
		t.is_true(P.ask(s, "market:list").value.all(func(p: Dictionary) -> bool: return p["age"] >= 22 and p["age"] <= 60), "idades contadas do dia da geração")
	var s := _opened(D.at(3, 14, 5))
	C.go_to(s, D.at(3, 15, 1))
	P.hire(s, P.MECHANIC)
	t.eq(P.staff_count(s), 1, "e contrata")
	C.go_to(s, D.at(12, 31))
	t.eq(P.people(s)["persons"].size(), 147 + 1, "uma vez só (M13); a mais, quem repôs o contratado (DEV-025B)")


func test_older_save_on_the_last_day(t) -> void:
	var s := _opened(D.at(12, 31))
	t.eq([P.market(s)["generatesAt"], P.ask(s, "market:next_due").value], [null, null], "nada a gerar nesta temporada")
	t.eq([D.turn(s).value["stoppedBy"], P.people(s)["persons"]], ["season_end", []], "o turno para em 31/12")
	t.ok(M.restore(s.capture_snapshot().value, P.registry()), "e o save abre")


## Arquivos gravados pelo código da DEV-018 (e um da DEV-014).
func test_real_saves(t) -> void:
	for name: String in ["D18_DRAFT", "D18_TEAM", "V4_TEAM"]:
		var old := Legacy.envelope(name)
		var lab := Lab.open(M.production())
		lab.plant(1, "a", 1, old)
		var loaded: Result = lab.store.load_slot("slot:1")
		t.ok(loaded, name)
		var s: RefCounted = Composition.open(loaded.value["validated"]).value
		var got: Dictionary = s.capture_snapshot().value
		t.eq([got["payload"]["state"]["catalogVersion"], got["payload"]["modules"]["people"]["sectionVersion"], got["payload"]["modules"]["market"]["sectionVersion"],
				Coordinator.was_converted(old, got)], ["2.8.0", 5, 4, true], "%s: convertido" % name)
		if name == "D18_DRAFT":
			t.eq([P.people(s), P.market(s)], [PeopleSection.empty(), MarketSection.empty(got["payload"]["state"]["careerId"])], "rascunho: vazias")
			t.ok(F.confirm(s), "e a equipe é criada")
			t.eq(P.ask(s, "market:list").value.size(), 105, "com o mercado de 1/1")
		else:
			for key: String in ["finance", "facilities", "nextEntitySequence", "reputation"]:
				if name == "D18_TEAM":
					t.eq(got["payload"]["state"][key], old["payload"]["state"][key], "%s intacto" % key)
			t.ok(D.turn(s), "%s: joga" % name)
			t.eq(P.people(s)["persons"].size(), 147 + 2236, "%s: mercado gerado, e as pessoas das rivais (DEV-025A)" % name)
			t.ok(P.offer(s, P.available(s, P.ENGINEER)[0]["personId"], 400000) if name == "D18_TEAM" else P.offer(s, P.available(s, P.MECHANIC)[0]["personId"], 250000), "%s: propõe" % name)
		if name == "D18_TEAM":
			t.eq([got["payload"]["modules"]["facilities"]["data"], P.market(s)["generatedAt"]], [old["payload"]["modules"]["facilities"]["data"], D.at(3, 15)], "obra intacta; geração em 15/3")
		t.ok(lab.store.write_snapshot("slot:1", s.capture_snapshot().value), "%s: salva" % name)
		t.ok(lab.store.load_slot("slot:1"), "%s: reabre" % name)
		lab.close()


## 5/3 às 7h: três contratados, uma recusa e duas propostas por responder.
func _busy() -> RefCounted:
	var s := P.career([L.AERO])
	P.hire(s, P.ENGINEER)
	P.hire(s, P.MECHANIC, 1, 2)
	C.go_to(s, D.at(3, 3))
	P.offer(s, P.available(s, P.TECHNICIAN, 5)[0]["personId"], 1, 5)
	P.hire(s, P.ADMINISTRATIVE, 1, 5)
	C.go_to(s, D.at(3, 5, 7))
	P.propose(s, P.ENGINEER, 3, 2)
	P.propose(s, P.COMMERCIAL, 1, 5)
	return s


## R2: a resposta e o motivo continuam visíveis depois de salvar e reabrir.
func test_save_and_replay(t) -> void:
	var s := _busy()
	var before: Dictionary = P.ask(s, "market:offers").value
	t.eq([P.staff_count(s), before["pending"].size(), before["answers"].size(), before["answers"].filter(func(a: Dictionary) -> bool: return not a["accepted"]).map(
			func(a: Dictionary) -> String: return a["reason"])], [3, 2, 4, ["below_asking"]], "cenário")
	var lab := Lab.open(P.registry())
	t.ok(lab.store.write_snapshot("slot:1", s.capture_snapshot().value), "grava")
	var again: RefCounted = Composition.open(lab.store.load_slot("slot:1").value["validated"], P.registry()).value
	lab.close()
	t.eq([again.capture_snapshot().value, P.ask(again, "market:offers").value], [s.capture_snapshot().value, before], "reabre idêntico, com as respostas")
	for one: RefCounted in [s, again]:
		C.go_to(one, D.at(3, 7))
		P.hire(one, P.MECHANIC, 2, 4)
		C.go_to(one, D.at(6, 2))
	t.eq(P.staff_count(s), 7, "mais quatro contratações")
	t.is_true(Codec.encode(again.capture_snapshot().value).value == Codec.encode(s.capture_snapshot().value).value, "mesmo futuro, byte a byte")
	t.eq(_busy().capture_snapshot().value, _busy().capture_snapshot().value, "replay desde a criação")


## Salvar às 0h do dia da resposta, antes de processá-la, é válido.
func test_save_on_the_answer_day(t) -> void:
	var stop := [D.owner("clock", [D.item(D.at(1, 2), "income", "parada")])]
	var s := P.career([], stop)
	var person: String = P.propose(s, P.MECHANIC)["personId"]
	for _i in 4:
		if D.now(s) == D.at(1, 1):
			D.step(s, D.at(1, 2))
	t.eq([D.position(s), P.staff_count(s)], [L.now(D.at(1, 2), "income"), 0], "resposta de hoje por processar")
	var again: Result = M.restore(s.capture_snapshot().value, P.registry([D.owner("clock", [])]))
	t.ok(again, "reabre")
	C.go_to(again.value, D.at(1, 2, 1))
	t.eq(P.answer(again.value, person), [true, null], "e responde")


func test_older_app_refuses(t) -> void:
	t.eq(L.why(M.restore(_busy().capture_snapshot().value, P.registry([], false))), [Result.NOT_IMPLEMENTED, "unknown_module_section"], "app da DEV-018")


## Cada adulteração, pelo próprio motivo. `p` é a seção `people`, `m` a `market`.
func test_tampered(t) -> void:
	var reg := P.registry()
	var s := _busy()
	var good: Dictionary = s.capture_snapshot().value
	t.ok(M.restore(good, reg), "controle")
	var next: int = F.state(s)["nextEntitySequence"]
	var staff: Array = P.people(s)["contracts"]
	var hired_at := {}
	for i: int in P.people(s)["persons"].size():
		hired_at[P.people(s)["persons"][i]["id"]] = i
	var one: int = hired_at[staff[0]["personId"]]
	var free: Dictionary = P.available(s, P.ENGINEER, 5)[0]
	var answers: Array = P.market(s)["answers"]
	var cases := [
		["people_section_shape", func(p: Dictionary, _m) -> void: p.erase("staff")],
		["people_section_shape", func(p: Dictionary, _m) -> void: p["extra"] = 1],
		["people_section_shape", func(p: Dictionary, _m) -> void: p["contracts"] = {}],
		["person_shape", func(p: Dictionary, _m) -> void: p["persons"][3].erase("history")],
		["person_shape", func(p: Dictionary, _m) -> void: p["persons"][3]["bornDay"] = -9000.0],
		["person_shape", func(p: Dictionary, _m) -> void: p["persons"][3]["name"] = {"given": "x"}],
		["person_shape", func(p: Dictionary, _m) -> void: p["persons"][3] = null],
		["person_id_invalid", func(p: Dictionary, _m) -> void: p["persons"][4] = p["persons"][3].duplicate(true)],
		["person_id_invalid", func(p: Dictionary, _m) -> void: p["persons"].reverse()],
		["person_id_invalid", func(p: Dictionary, _m) -> void: p["persons"][134]["id"] = "person:%d" % next],
		["person_id_invalid", func(p: Dictionary, _m) -> void: p["persons"][0]["id"] = "driver:5"],
		["person_name_invalid", func(p: Dictionary, _m) -> void: p["persons"][0]["name"]["family"] = ""],
		["person_birth_invalid", func(p: Dictionary, _m) -> void: p["persons"][0]["bornDay"] = 500],
		["person_birth_invalid", func(p: Dictionary, _m) -> void: p["persons"][0]["bornDay"] = -90000],
		["person_country_unknown", func(p: Dictionary, _m) -> void: p["persons"][0]["countryId"] = "country:zz"],
		["staff_person_mismatch", func(p: Dictionary, _m) -> void: p["staff"].pop_back()],
		["staff_person_mismatch", func(p: Dictionary, _m) -> void: p["staff"].reverse()],
		["staff_shape", func(p: Dictionary, _m) -> void: p["staff"][0]["band"] = "1"],
		["staff_function_invalid", func(p: Dictionary, _m) -> void: p["staff"][0]["functionId"] = "staff_function:x"],
		["staff_function_invalid", func(p: Dictionary, _m) -> void: p["staff"][0]["departmentId"] = "department:commercial"],
		["staff_band_invalid", func(p: Dictionary, _m) -> void: p["staff"][0]["band"] = 6],
		["staff_attributes_blocked", func(p: Dictionary, _m) -> void: p["staff"][0]["attributes"] = {"ability": 80}],
		["staff_contract_shape", func(p: Dictionary, _m) -> void: p["contracts"][0].erase("endSeason")],
		["staff_contract_id_invalid", func(p: Dictionary, _m) -> void: p["contracts"].reverse()],
		["staff_contract_id_invalid", func(p: Dictionary, _m) -> void: p["contracts"][2]["id"] = "staff_contract:%d" % next],
		["staff_contract_without_person", func(p: Dictionary, _m) -> void: p["contracts"][0]["personId"] = "person:1"],
		["person_with_two_contracts", func(p: Dictionary, _m) -> void: p["contracts"][1].merge({"personId": staff[0]["personId"], "functionId": P.ENGINEER}, true)],
		["staff_contract_function_invalid", func(p: Dictionary, _m) -> void: p["contracts"][0]["functionId"] = P.MECHANIC],
		["staff_contract_amount_invalid", func(p: Dictionary, _m) -> void: p["contracts"][0]["monthlyCents"] = 0],
		["staff_contract_start_invalid", func(p: Dictionary, _m) -> void: p["contracts"][0]["startDate"] = {"season": 1, "month": 3, "day": 6}],
		["staff_contract_start_invalid", func(p: Dictionary, _m) -> void: p["contracts"][0]["startDate"] = {"season": 1, "month": 2, "day": 30}],
		["staff_contract_duration_invalid", func(p: Dictionary, _m) -> void: p["contracts"][0]["endSeason"] = 0],
		["staff_contract_duration_invalid", func(p: Dictionary, _m) -> void: p["contracts"][0]["endSeason"] = 6],
		["person_history_invalid", func(p: Dictionary, _m) -> void: p["contracts"][0]["monthlyCents"] += 1],
		["person_history_invalid", func(p: Dictionary, _m) -> void: p["persons"][one]["history"] = []],
		["person_history_invalid", func(p: Dictionary, _m) -> void: p["persons"][one]["history"].append(p["persons"][one]["history"][0])],
		["person_history_invalid", func(p: Dictionary, _m) -> void: p["persons"][one]["history"][0]["at"]["day"] += 1],
		["person_history_invalid", func(p: Dictionary, _m) -> void: p["persons"][one]["history"][0]["kind"] = "fired"],
		["person_history_invalid", func(p: Dictionary, _m) -> void: p["persons"][hired_at[free["personId"]]]["history"] = [{"at": D.at(1, 2)}]],
		["person_history_invalid", func(p: Dictionary, _m) -> void: p["contracts"].pop_front()],
		["market_section_shape", func(_p, m: Dictionary) -> void: m.erase("rng")],
		["market_section_shape", func(_p, m: Dictionary) -> void: m["answers"] = {}],
		["market_rng_invalid", func(_p, m: Dictionary) -> void: m["rng"]["state"] = 0],
		["market_rng_invalid", func(_p, m: Dictionary) -> void: m["rng"]["algorithm"] = "x"],
		["market_rng_invalid", func(_p, m: Dictionary) -> void: m["rng"].erase("schemaVersion")],
		["market_generation_invalid", func(_p, m: Dictionary) -> void: m["generatedAt"] = D.at(3, 6)],
		["market_generation_invalid", func(_p, m: Dictionary) -> void: m["generatedAt"] = "x"],
		["market_generation_invalid", func(_p, m: Dictionary) -> void: m["generatesAt"] = D.at(3, 6)],
		["market_offers_before_generation", func(_p, m: Dictionary) -> void: m["generatedAt"] = null],
		["market_generation_invalid", func(_p, m: Dictionary) -> void: m.merge({"generatedAt": null, "offers": [], "answers": [], "generatesAt": D.at(3, 4)}, true)],
		["market_generation_invalid", func(_p, m: Dictionary) -> void: m.merge({"generatedAt": null, "offers": [], "answers": [], "generatesAt": D.at(3, 6, 1)}, true)],
		["market_generation_invalid", func(_p, m: Dictionary) -> void: m.merge({"generatedAt": null, "offers": [], "answers": [], "generatesAt": D.at(1, 1, 0, 2)}, true)],
		["market_offer_shape", func(_p, m: Dictionary) -> void: m["offers"][0].erase("teamId")],
		["market_offer_shape", func(_p, m: Dictionary) -> void: m["offers"][0] = 7],
		["market_offer_id_invalid", func(_p, m: Dictionary) -> void: m["offers"].reverse()],
		["market_offer_id_invalid", func(_p, m: Dictionary) -> void: m["offers"][1]["id"] = "market_offer:%d" % next],
		["market_offer_team_invalid", func(_p, m: Dictionary) -> void: m["offers"][0]["teamId"] = "team:2"],
		["market_offer_repeated", func(_p, m: Dictionary) -> void: m["offers"][1]["personId"] = m["offers"][0]["personId"]],
		["market_person_invalid", func(_p, m: Dictionary) -> void: m["offers"][0]["personId"] = "person:%d" % next],
		["market_terms_invalid", func(_p, m: Dictionary) -> void: m["offers"][0]["monthlyCents"] = 0],
		["market_terms_invalid", func(_p, m: Dictionary) -> void: m["offers"][0]["durationSeasons"] = 6],
		["market_offer_date_invalid", func(_p, m: Dictionary) -> void: m["offers"][0]["respondsAt"] = D.at(3, 7)],
		["market_offer_date_invalid", func(_p, m: Dictionary) -> void: m["offers"][0]["respondsAt"] = D.at(3, 6, 1)],
		["market_offer_date_invalid", func(_p, m: Dictionary) -> void: m["offers"][0].merge({"sentAt": D.at(3, 3), "respondsAt": D.at(3, 4)}, true)],
		["market_offer_date_invalid", func(_p, m: Dictionary) -> void: m["offers"][0].merge({"sentAt": D.at(3, 6), "respondsAt": D.at(3, 7)}, true)],
		["market_answer_shape", func(_p, m: Dictionary) -> void: m["answers"][0]["extra"] = 1],
		["market_answer_repeated", func(_p, m: Dictionary) -> void: m["answers"].append(m["answers"][0].duplicate(true))],
		["market_answer_repeated", func(_p, m: Dictionary) -> void: m["answers"].reverse()],
		["market_offer_id_invalid", func(_p, m: Dictionary) -> void: m["answers"][0]["offerId"] = answers[0]["personId"]],
		["market_terms_invalid", func(_p, m: Dictionary) -> void: m["answers"][0]["durationSeasons"] = 0],
		["market_answer_date_invalid", func(_p, m: Dictionary) -> void: m["answers"][0]["answeredAt"] = D.at(3, 6)],
		# SEC-020-A: resposta de hoje às 0h, com o relógio às 7h, travaria o turno.
		["due_in_past", func(_p, m: Dictionary) -> void: m["offers"][0].merge({"sentAt": D.at(3, 4), "respondsAt": D.at(3, 5)}, true)],
		["market_answer_reason_unknown", func(_p, m: Dictionary) -> void: m["answers"][0]["reason"] = "x"],
	]
	for i in cases.size():
		var bad: Dictionary = good.duplicate(true)
		cases[i][1].call(bad["payload"]["modules"]["people"]["data"], bad["payload"]["modules"]["market"]["data"])
		var r := M.restore(bad, reg)
		t.eq([r.is_ok, L.deep(r)], [false, cases[i][0]], "caso %d" % i)


## Mais gente que vagas no save, e seções cheias antes da equipe.
func test_tampered_capacity_and_draft(t) -> void:
	var s := P.career()
	P.hire(s, P.TECHNICIAN, 3)
	var crowded: Dictionary = s.capture_snapshot().value.duplicate(true)
	var people: Dictionary = crowded["payload"]["modules"]["people"]["data"]
	var extra: Dictionary = P.available(s, P.TECHNICIAN, 2)[0]
	var number: int = F.state(s)["nextEntitySequence"]
	crowded["payload"]["state"]["nextEntitySequence"] = number + 1
	var contract := {"id": "staff_contract:%d" % number, "teamId": F.state(s)["team"]["id"], "personId": extra["personId"], "functionId": P.TECHNICIAN, "role": "", "monthlyCents": 425000,
			"startDate": {"season": 1, "month": 1, "day": 2}, "endSeason": 1}
	people["contracts"].append(contract)
	PeopleSection.find(people["persons"], "id", extra["personId"])["history"].append(PeopleSection.hired_entry(D.at(1, 2), F.state(s)["team"]["id"], contract))
	t.eq(L.deep(M.restore(crowded, P.registry())), "staff_above_capacity", "quarto técnico em três vagas")
	for case: Array in [["people", "people_before_team", P.people(s)], ["market", "market_before_team", P.market(s)]]:
		var draft: Dictionary = M.session(P.registry()).capture_snapshot().value.duplicate(true)
		draft["payload"]["modules"][case[0]]["data"] = case[2].duplicate(true)
		t.eq(L.deep(M.restore(draft, P.registry())), case[1], "%s no rascunho" % case[0])
