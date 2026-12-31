extends RefCounted
## DEV-021+022 T08 — saves reais da DEV-019+020, migração das seções, salvar e
## reabrir, replay e adulterações (A10, A11). Alvos das M1, M3, M4 e M10.

const Composition := preload("res://ui/composition/career_composition.gd")
const Result := preload("res://core/contracts/result.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const MarketSection := preload("res://core/domain/market/market_section.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_saves.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


## Arquivos gravados pelo código da DEV-019+020 (5668d4f), no app de produção.
func test_real_saves(t) -> void:
	for name: String in ["D20_DRAFT", "D20_TEAM", "D20_WAITING"]:
		var old := Legacy.envelope(name)
		var lab := Lab.open(M.production())
		lab.plant(1, "a", 1, old)
		var loaded: Result = lab.store.load_slot("slot:1")
		t.ok(loaded, name)
		var s: RefCounted = Composition.open(loaded.value["validated"]).value
		var got: Dictionary = s.capture_snapshot().value
		var before: Dictionary = old["payload"]["modules"]
		t.eq([before["people"]["sectionVersion"], got["payload"]["modules"]["people"]["sectionVersion"], got["payload"]["modules"]["market"]["sectionVersion"],
				got["payload"]["state"]["catalogVersion"], Coordinator.was_converted(old, got)], [1, 4, 3, "2.7.0", true], "%s: convertido" % name)
		for key: String in ["persons", "staff"]:
			t.eq(P.people(s)[key], before["people"]["data"][key], "%s: %s intactos" % [name, key])
		t.eq([P.people(s)["drivers"], P.market(s)["driversGenerated"], P.market(s)["rng"]], [[], false, before["market"]["data"]["rng"]], "%s: sem pilotos ainda" % name)
		match name:
			"D20_DRAFT":
				t.ok(F.confirm(s), "a equipe é criada")
				t.eq([P.ask(s, "market:list").value.size(), P.drivers(s).size()], [105, 30], "com os dois mercados")
			"D20_TEAM":
				t.eq([P.staff_count(s), P.people(s)["contracts"].map(func(c: Dictionary) -> String: return c["role"])], [3, ["", "", ""]], "contratos de funcionário")
				var offers: Dictionary = P.ask(s, "market:offers").value
				t.eq([offers["pending"].size(), offers["answers"].size()], [2, 4], "propostas e respostas")
				t.ok(D.turn(s), "joga")
				t.eq([_own(s).size(), P.drivers(s).size(), P.market(s)["generatedAt"]], [5, 30, D.at(1, 1)], "as duas respondidas às 0h de 6/3 e, no mesmo instante, os pilotos (R8)")
				P.hire_driver(s, P.RESERVE)
				t.ok(P.terminate(s, P.people(s)["contracts"][0]["id"]), "e rescinde o contrato antigo")
			"D20_WAITING":
				t.eq(P.ask(s, "market:next_due").value, {"at": D.at(3, 15), "phase": "notice", "items": [{"key": "market_generation", "mandatory": false}]}, "um item só (S2)")
				t.ok(D.turn(s), "joga")
				t.eq([P.ask(s, "market:list").value.size(), P.drivers(s).size()], [105, 30], "todos juntos")
		t.ok(lab.store.write_snapshot("slot:1", s.capture_snapshot().value), "%s: salva" % name)
		var again: Result = lab.store.load_slot("slot:1")
		t.eq(Composition.open(again.value["validated"]).value.capture_snapshot().value, s.capture_snapshot().value, "%s: reabre idêntico" % name)
		lab.close()


## Contratos do jogador: com as rivais (DEV-025A), `people` tem os das 42 equipes.
func _own(s: RefCounted) -> Array:
	return PeopleSection.contracts_of(P.people(s), F.state(s)["team"]["id"])


## Dado malformado da versão 1 é recusado, não quebra a migração.
func test_malformed_older_sections(t) -> void:
	var s := P.career()
	P.hire(s, P.MECHANIC)
	P.propose(s, P.MECHANIC)
	var good := P.as_dev020(s.capture_snapshot().value)
	t.ok(M.restore(good, P.registry()), "controle")
	for case: Array in [["people", func(d: Dictionary) -> void: d["contracts"] = 3], ["people", func(d: Dictionary) -> void: d["contracts"][0] = 3],
			["people", func(d: Dictionary) -> void: d.erase("contracts")], ["market", func(d: Dictionary) -> void: d["offers"] = {}],
			["market", func(d: Dictionary) -> void: d["offers"][0] = null], ["market", func(d: Dictionary) -> void: d.erase("answers")]]:
		var bad := good.duplicate(true)
		case[1].call(bad["payload"]["modules"][case[0]]["data"])
		t.eq(L.deep(M.restore(bad, P.registry())), "section_conversion_invalid", case[0])


## 9/3 às 7h: titular, dois reservas (um rescindido e trocado), recusa e proposta pendente.
func _busy() -> RefCounted:
	var s := P.career()
	P.hire(s, P.MECHANIC)
	P.hire_driver(s, P.TITULAR, 1, P.ROOKIE, 3)
	P.hire_driver(s, P.RESERVE, 2)
	C.go_to(s, D.at(3, 3))
	P.terminate(s, P.people(s)["contracts"][-1]["id"])
	P.offer_driver(s, P.drivers(s, P.ELITE)[0]["personId"], P.TITULAR, 1)
	P.hire_driver(s, P.RESERVE, 1, P.PROSPECT)
	C.go_to(s, D.at(3, 9, 7))
	P.propose_driver(s, P.TITULAR)
	return s


func test_save_and_replay(t) -> void:
	var s := _busy()
	t.eq([P.ask(s, "people:drivers").value.map(func(d: Dictionary) -> String: return d["role"]), P.market(s)["offers"].size()], [["titular", "reserve", "reserve"], 1], "cenário")
	var lab := Lab.open(P.registry())
	t.ok(lab.store.write_snapshot("slot:1", s.capture_snapshot().value), "grava")
	var again: RefCounted = Composition.open(lab.store.load_slot("slot:1").value["validated"], P.registry()).value
	lab.close()
	t.eq([again.capture_snapshot().value, P.ask(again, "people:drivers").value], [s.capture_snapshot().value, P.ask(s, "people:drivers").value], "reabre idêntico, com o elenco")
	for one: RefCounted in [s, again]:
		C.go_to(one, D.at(4, 7))
		P.terminate(one, P.people(one)["contracts"][1]["id"])
		P.hire_driver(one, P.TITULAR)
		C.go_to(one, D.at(6, 2))
	t.is_true(Codec.encode(again.capture_snapshot().value).value == Codec.encode(s.capture_snapshot().value).value, "mesmo futuro, byte a byte")
	t.eq(_busy().capture_snapshot().value, _busy().capture_snapshot().value, "replay desde a criação")


## Cada adulteração, pelo próprio motivo. `p` é a seção `people`, `m` a `market`.
func test_tampered(t) -> void:
	var s := _busy()
	var good: Dictionary = s.capture_snapshot().value
	t.ok(M.restore(good, P.registry()), "controle")
	var next: int = F.state(s)["nextEntitySequence"]
	var ended := -1  # o rescindido
	for i: int in P.people(s)["persons"].size():
		if P.people(s)["persons"][i]["history"].size() == 2:
			ended = i
	t.is_true(ended >= 0, "controle: há um rescindido livre")
	var first_driver: String = P.people(s)["drivers"][0]["personId"]
	var history := func(p: Dictionary) -> Array: return p["persons"][ended]["history"]
	var cases := [
		["people_section_shape", func(p: Dictionary, _m) -> void: p.erase("drivers")],
		["people_section_shape", func(p: Dictionary, _m) -> void: p["drivers"] = {}],
		["driver_shape", func(p: Dictionary, _m) -> void: p["drivers"][0]["overall"] = 80],
		["driver_shape", func(p: Dictionary, _m) -> void: p["drivers"][0]["values"].pop_back()],
		["driver_shape", func(p: Dictionary, _m) -> void: p["drivers"][0]["values"][3] = 40.0],
		["driver_shape", func(p: Dictionary, _m) -> void: p["drivers"][0]["potentialOffsets"][3] = null],
		["driver_band_invalid", func(p: Dictionary, _m) -> void: p["drivers"][0]["band"] = "driver_salary_band:x"],
		["driver_attribute_invalid", func(p: Dictionary, _m) -> void: p["drivers"][0]["values"][0] = p["drivers"][0]["potentials"][0] + 1],
		["driver_attribute_invalid", func(p: Dictionary, _m) -> void: p["drivers"][0]["values"][0] = -1],
		["driver_attribute_invalid", func(p: Dictionary, _m) -> void: p["drivers"][0]["potentials"][0] = 101],
		["driver_offset_invalid", func(p: Dictionary, _m) -> void: p["drivers"][0]["valueOffsets"][15] = 6],
		["driver_offset_invalid", func(p: Dictionary, _m) -> void: p["drivers"][0]["potentialOffsets"][15] = -6],
		["driver_reserved_state", func(p: Dictionary, _m) -> void: p["drivers"][0]["reserved"]["fatigue"] = 3],
		["driver_reserved_state", func(p: Dictionary, _m) -> void: p["drivers"][0]["reserved"] = {}],
		["staff_person_mismatch", func(p: Dictionary, _m) -> void: p["drivers"].reverse()],
		["staff_person_mismatch", func(p: Dictionary, _m) -> void: p["drivers"].pop_back()],
		["staff_person_mismatch", func(p: Dictionary, _m) -> void: p["drivers"][0] = 7],
		["staff_person_mismatch", func(p: Dictionary, _m) -> void: p["drivers"].append(p["drivers"][-1].duplicate(true))],  # sobra um registro
		["staff_person_mismatch", func(p: Dictionary, _m) -> void: p["staff"].append(p["staff"][0].merged({"personId": first_driver}, true))],
		["staff_person_mismatch", func(p: Dictionary, _m) -> void:
			p["drivers"].pop_back()
			p["staff"].append(p["staff"][0].merged({"personId": first_driver}, true))],
		["staff_contract_role_invalid", func(p: Dictionary, _m) -> void: p["contracts"][1]["role"] = "third"],
		["staff_contract_role_invalid", func(p: Dictionary, _m) -> void: p["contracts"][1]["role"] = ""],
		["staff_contract_role_invalid", func(p: Dictionary, _m) -> void: p["contracts"][0]["role"] = "titular"],
		["staff_contract_shape", func(p: Dictionary, _m) -> void: p["contracts"][1].erase("role")],
		["staff_contract_function_invalid", func(p: Dictionary, _m) -> void: p["contracts"][1]["functionId"] = P.MECHANIC],
		["person_with_two_contracts", func(p: Dictionary, _m) -> void: p["contracts"][2]["personId"] = p["contracts"][1]["personId"]],
		["person_history_invalid", func(p: Dictionary, _m) -> void: p["contracts"][1]["role"] = "reserve"],  # outro papel que o contratado
		["person_history_invalid", func(p: Dictionary, _m) -> void: history.call(p).pop_front()],
		["person_history_invalid", func(p: Dictionary, _m) -> void: history.call(p).pop_back()],
		["person_history_invalid", func(p: Dictionary, _m) -> void: history.call(p).reverse()],
		["person_history_invalid", func(p: Dictionary, _m) -> void: history.call(p)[1]["kind"] = "transferred"],
		["person_history_invalid", func(p: Dictionary, _m) -> void: history.call(p)[1]["at"] = D.at(3, 10)],
		["person_history_invalid", func(p: Dictionary, _m) -> void: history.call(p)[1]["at"] = D.at(1, 1)],
		["person_history_invalid", func(p: Dictionary, _m) -> void: history.call(p)[1]["data"]["penaltyCents"] = -1],
		["person_history_invalid", func(p: Dictionary, _m) -> void: history.call(p)[1]["data"]["contractId"] = "staff_contract:1"],
		["person_history_invalid", func(p: Dictionary, _m) -> void: history.call(p)[1]["data"].erase("teamId")],
		["person_history_invalid", func(p: Dictionary, _m) -> void: history.call(p)[0]["data"]["role"] = "third"],
		["person_history_invalid", func(p: Dictionary, _m) -> void:  # contrato nunca alocado
			for entry: Dictionary in history.call(p):
				entry["data"]["contractId"] = "staff_contract:%d" % next],
		["person_history_invalid", func(p: Dictionary, _m) -> void: history.call(p).append_array(history.call(p).duplicate(true).map(  # o mesmo contrato outra vez
				func(e: Dictionary) -> Dictionary: return e.merged({"at": D.at(3, 4)}, true)))],
		["person_history_invalid", func(p: Dictionary, _m) -> void: history.call(p)[0]["data"]["endSeason"] = 6],
		["market_section_shape", func(_p, m: Dictionary) -> void: m.erase("driversGenerated")],
		["market_section_shape", func(_p, m: Dictionary) -> void: m["driversGenerated"] = 1],
		["market_offers_before_generation", func(_p, m: Dictionary) -> void: m.merge({"driversGenerated": false, "youthsGenerated": false}, true)],
		["market_generation_invalid", func(_p, m: Dictionary) -> void: m.merge({"generatedAt": null, "offers": [], "answers": []}, true)],
		["market_role_invalid", func(_p, m: Dictionary) -> void: m["offers"][0]["role"] = "third"],
		["market_role_invalid", func(_p, m: Dictionary) -> void: m["answers"][0]["role"] = "third"],
		["market_offer_shape", func(_p, m: Dictionary) -> void: m["offers"][0]["role"] = null],
		["market_answer_shape", func(_p, m: Dictionary) -> void: m["answers"][0].erase("role")],
	]
	for i in cases.size():
		var bad: Dictionary = good.duplicate(true)
		cases[i][1].call(bad["payload"]["modules"]["people"]["data"], bad["payload"]["modules"]["market"]["data"])
		var r := M.restore(bad, P.registry())
		t.eq([r.is_ok, L.deep(r)], [false, cases[i][0]], "caso %d" % i)


## A11: elencos 3 + 0 e 2 + 3 com tudo o mais coerente.
func test_tampered_roster(t) -> void:
	for roles: Array in [["titular", "titular", "titular"], ["titular", "titular", "reserve", "reserve", "reserve"], ["titular", "titular", "reserve", "reserve"]]:
		var bad: Dictionary = P.career().capture_snapshot().value.duplicate(true)
		var state: Dictionary = bad["payload"]["state"]
		var people: Dictionary = bad["payload"]["modules"]["people"]["data"]
		for i in roles.size():
			var contract := {"id": "staff_contract:%d" % state["nextEntitySequence"], "teamId": state["team"]["id"], "personId": people["drivers"][i]["personId"], "functionId": "", "role": roles[i],
					"monthlyCents": 1000000, "startDate": {"season": 1, "month": 1, "day": 1}, "endSeason": 1}
			state["nextEntitySequence"] += 1
			people["contracts"].append(contract)
			PeopleSection.find(people["persons"], "id", contract["personId"])["history"].append(PeopleSection.hired_entry(D.at(1, 1), state["team"]["id"], contract))
			T.post(bad, "salary_driver", contract["id"], -1000000)
		var r := M.restore(bad, P.registry())
		t.eq("ok" if r.is_ok else L.deep(r), "ok" if roles.size() == 4 else "drivers_above_roster", str(roles))


## Proposta de papel errado para a pessoa só apareceria num arquivo editado: é
## recusada na resposta, sem parar o turno (B5).
func test_role_that_does_not_fit_the_person(t) -> void:
	var s := P.career()
	var driver: String = P.propose_driver(s, P.TITULAR)["personId"]
	var mechanic: String = P.propose(s, P.MECHANIC)["personId"]
	var edited: Dictionary = s.capture_snapshot().value.duplicate(true)
	var offers: Array = edited["payload"]["modules"]["market"]["data"]["offers"]
	offers[0]["role"] = ""
	offers[1]["role"] = "reserve"
	var opened: RefCounted = M.restore(edited, P.registry()).value
	t.ok(D.turn(opened), "o turno segue")
	t.eq([P.answer(opened, driver), P.answer(opened, mechanic), P.staff_count(opened)], [[false, "person_unavailable"], [false, "person_unavailable"], 0], "recusadas")


func test_empty_sections(t) -> void:
	var draft: Dictionary = M.session(P.registry()).capture_snapshot().value
	t.eq([draft["payload"]["modules"]["people"]["data"], draft["payload"]["modules"]["market"]["data"]], [PeopleSection.empty(), MarketSection.empty(F.CAREER_ID)], "rascunho")
	var bad := draft.duplicate(true)
	bad["payload"]["modules"]["market"]["data"]["driversGenerated"] = true
	t.eq(L.deep(M.restore(bad, P.registry())), "market_before_team", "marca no rascunho")
