extends RefCounted
## DEV-023+024 T08 — saves reais da DEV-021+022, migração, dezembro, dia 1,
## replay e adulterações (A10). Alvo da M14, com o T06.

const Composition := preload("res://ui/composition/career_composition.gd")
const Result := preload("res://core/contracts/result.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const Evolution := preload("res://core/domain/drivers/evolution.gd")
const Section := preload("res://core/domain/academy/academy_section.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const A := preload("res://tests/fixtures/modules/academy_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_saves.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


## Arquivos gravados pelo código da DEV-021+022 (7c35aac), no app de produção.
func test_real_saves(t) -> void:
	for name: String in ["D22_DRAFT", "D22_BEFORE", "D22_AFTER"]:
		var old := Legacy.envelope(name)
		var lab := Lab.open(M.production())
		lab.plant(1, "a", 1, old)
		var loaded: Result = lab.store.load_slot("slot:1")
		t.ok(loaded, name)
		var s: RefCounted = Composition.open(loaded.value["validated"]).value
		var got := A.snapshot(s)
		var before: Dictionary = old["payload"]["modules"]
		t.eq([before["people"]["sectionVersion"], got["payload"]["modules"]["people"]["sectionVersion"], got["payload"]["modules"]["market"]["sectionVersion"],
				got["payload"]["modules"]["academy"]["sectionVersion"], got["payload"]["state"]["catalogVersion"], Coordinator.was_converted(old, got)],
				[2, 4, 3, 1, "2.7.0", true], "%s: convertido" % name)
		for key: String in ["persons", "staff", "contracts"]:
			var now: Array = P.people(s)[key]
			if key == "contracts":  # DEV-025A: cada um ganhou a equipe, que é a do jogador
				t.is_true(now.all(func(c: Dictionary) -> bool: return c["teamId"] == F.state(s)["team"]["id"]), "%s: contratos do jogador" % name)
				now = now.map(func(c: Dictionary) -> Dictionary: return _without(c, "teamId"))
			t.eq(now, before["people"]["data"][key], "%s: %s intactos" % [name, key])
		t.eq(P.people(s)["drivers"].map(func(d: Dictionary) -> Dictionary: return _without_evolution(d)), before["people"]["data"]["drivers"], "%s: pilotos intactos" % name)
		if name == "D22_DRAFT":
			t.eq(A.section(s), Section.empty(D.at(1, 1)), "rascunho: academia vazia")
			t.ok(F.confirm(s), "a equipe é criada")
			t.eq([A.youth_ids(s).size(), A.section(s)["nextEvolutionAt"]], [12, {"season": 1, "month": 1, "day": 1}], "com os jovens")
			t.ok(D.turn(s), "joga")
			t.eq(A.section(s)["nextEvolutionAt"], {"season": 1, "month": 2, "day": 1}, "a evolução de 1/1 passa vazia")
		else:
			t.eq([A.youth_ids(s), A.section(s)["nextEvolutionAt"]], [[], {"season": 1, "month": 7, "day": 1}], "%s: sem jovens; a primeira evolução é em 1/7 (R3)" % name)
			t.ok(D.turn(s), "%s: joga" % name)
			t.eq([A.youth_ids(s).size(), P.drivers(s).size(), P.market(s)["youthsGenerated"]], [12, 29 if name == "D22_BEFORE" else P.drivers(s).size(), true], "%s: jovens no primeiro vencimento" % name)
			t.ok(A.fund(s, A.youth_ids(s)[0]), "%s: e financia" % name)
			C.go_to(s, D.at(7, 1, 1))
			t.is_true(A.youth(s, A.youth_ids(s)[0])["progress"].max() > 0, "%s: e treina em julho" % name)
		if name == "D22_AFTER":
			t.eq(P.ask(s, "people:drivers").value.size(), 2, "a proposta que esperava foi aceita, sem faixa de jovem")
		t.ok(lab.store.write_snapshot("slot:1", A.snapshot(s)), "%s: salva" % name)
		t.eq(A.snapshot(Composition.open(lab.store.load_slot("slot:1").value["validated"]).value), A.snapshot(s), "%s: reabre idêntico" % name)
		lab.close()


func _without(item: Dictionary, key: String) -> Dictionary:
	var out := item.duplicate()
	out.erase(key)
	return out


func _without_evolution(driver: Dictionary) -> Dictionary:
	var out := driver.duplicate()
	out.erase("progress")
	out.erase("gainsThisSeason")
	return out


## D1: financiamento de dezembro, ou com 1/12 já pago, não tem parcela pendente.
func test_december(t) -> void:
	var s := A.career()
	A.fund(s, A.youth_ids(s)[0])
	C.go_to(s, D.at(12, 1, 1))
	t.eq([A.fees(s, A.section(s)["fundings"][0]["id"]), A.section(s)["nextEvolutionAt"]], [[], null], "controle: tudo pago")
	A.fund(s, A.youth_ids(s)[1])
	C.go_to(s, D.at(12, 20))
	A.fund(s, A.youth_ids(s)[2])
	var saved := A.snapshot(s)
	var again := M.restore(saved, A.registry())
	t.ok(again, "abre")
	t.eq(A.snapshot(again.value), saved, "idêntico")
	t.eq(D.turn(again.value).is_ok, true, "e joga")
	var older: RefCounted = M.restore(P.as_dev022(A.snapshot(_without_fundings(s))), P.registry()).value
	t.eq(A.section(older)["nextEvolutionAt"], null, "save anterior de dezembro: nada a treinar")
	t.ok(D.turn(older), "e joga")


func _without_fundings(s: RefCounted) -> RefCounted:
	for f: Dictionary in A.section(s)["fundings"].duplicate():
		A.run(s, "end_funding", {"personId": f["personId"]})
	return s


## R3: num dia 1, financiar antes ou depois da evolução do dia, em carreira nova
## e em save anterior. O mês pago treina uma vez só.
func test_day_one(t) -> void:
	var clock := func(when: Dictionary) -> Array: return [D.owner("clock", [D.item(when, "income", "parada")])]
	var s := A.career()
	C.go_to(s, D.at(2, 28, 1))
	var saved := A.snapshot(s).duplicate(true)
	saved["payload"]["modules"]["clock"] = {"sectionVersion": 1, "data": {"items": [D.item(D.at(3, 1), "income", "parada")], "done": []}}
	s = M.restore(saved, A.registry(4, clock.call(D.at(3, 1)))).value
	D.step(s, D.at(3, 1, 5))
	t.eq(D.position(s), L.now(D.at(3, 1), "income"), "controle: 1/3 antes de `notice`")
	var id: String = A.youth_ids(s)[0]
	t.ok(A.fund(s, id), "financia")
	t.eq([A.section(s)["fundings"][0]["pendingEntryBp"], A.row(s, id)["funding"]["paidFeesCents"]], [0, A.FEE], "mês inteiro pago; a evolução de hoje o cobre")
	t.ok(M.restore(A.snapshot(s), A.registry(4, clock.call(D.at(3, 1)))), "abre")
	C.go_to(s, D.at(3, 1, 1))
	var once: Array = A.youth(s, id)["progress"]
	t.eq(once, _after(A.career(), id, 10000), "treina em 1/3 o mês cheio")
	t.ok(A.fund(s, A.youth_ids(s)[1]), "financia depois da evolução")
	t.eq(A.section(s)["fundings"][1]["pendingEntryBp"], 10000, "o mês espera 1/4")
	t.ok(M.restore(A.snapshot(s), A.registry(4, clock.call(D.at(3, 1)))), "abre")

	# Save anterior de 1/3: a evolução do dia não vem mais, com a fase passada ou não.
	for hour in [0, 5]:
		var old := A.career()
		C.go_to(old, D.at(3, 1, hour))
		var opened: RefCounted = M.restore(P.as_dev022(A.snapshot(old)), A.registry()).value
		t.eq(A.section(opened)["nextEvolutionAt"], {"season": 1, "month": 4, "day": 1}, "%dh: primeira em 1/4" % hour)
		C.go_to(opened, D.at(3, 2, 1))
		var other: String = A.youth_ids(opened)[0]
		A.fund(opened, other)
		t.eq(A.section(opened)["fundings"][0]["pendingEntryBp"], 9677, "e o pago espera")
		C.go_to(opened, D.at(4, 1, 1))
		t.is_true(A.youth(opened, other)["progress"].max() > 0, "treina em 1/4")


func _after(s: RefCounted, id: String, fraction: int) -> Array:
	return Evolution.train(A.youth(s, id), [0, 1, 2], fraction, 17, P.people_slice()["drivers"]["development"])["progress"]


## 9/6: três financiados (um só de junho), filtro, observados, titular ex-jovem e proposta.
func _busy() -> RefCounted:
	var s := A.career()
	var ids := A.youth_ids(s)
	for i in 3:
		A.fund(s, ids[i], [i, 15])
	P.hire_driver(s, P.TITULAR)
	A.run(s, "set_filter", {"minimums": [{"attributeId": A.ids([2])[0], "minEstimate": 33}]})
	A.run(s, "watch", {"personId": ids[7]})
	A.run(s, "watch", {"personId": ids[0]})
	C.go_to(s, D.at(5, 20))
	A.run(s, "end_funding", {"personId": ids[1]})
	C.go_to(s, D.at(6, 9, 7))
	A.fund(s, ids[4], [])
	P.propose_driver(s, P.RESERVE)
	return s


func test_save_and_replay(t) -> void:
	var s := _busy()
	var lab := Lab.open(A.registry())
	t.ok(lab.store.write_snapshot("slot:1", A.snapshot(s)), "grava")
	var again: RefCounted = Composition.open(lab.store.load_slot("slot:1").value["validated"], A.registry()).value
	lab.close()
	t.eq([A.snapshot(again), A.ask(again, "list").value], [A.snapshot(s), A.ask(s, "list").value], "reabre idêntico, com a academia")
	for one: RefCounted in [s, again]:
		C.go_to(one, D.at(8, 2))
		A.run(one, "end_funding", {"personId": A.youth_ids(one)[2]})
		C.go_to(one, D.at(11, 3))
	t.is_true(Codec.encode(A.snapshot(again)).value == Codec.encode(A.snapshot(s)).value, "mesmo futuro, byte a byte")
	t.eq(A.snapshot(_busy()), A.snapshot(_busy()), "replay")


func test_older_app_refuses(t) -> void:
	t.eq(L.why(M.restore(A.snapshot(A.career()), P.registry([], false))), [Result.NOT_IMPLEMENTED, "unknown_module_section"], "app anterior")


## Cada adulteração, pelo próprio motivo. `m` = {people, market, academy, economy}.
func test_tampered(t) -> void:
	var s := _busy()
	var good := A.snapshot(s)
	t.ok(M.restore(good, A.registry()), "controle")
	var next: int = F.state(s)["nextEntitySequence"]
	var ids := A.youth_ids(s)
	var first: String = A.section(s)["fundings"][0]["id"]
	var driver: String = P.people(s)["drivers"][0]["personId"]
	var date := func(month: int, day: int = 1) -> Dictionary: return {"season": 1, "month": month, "day": day}
	var owed := func(m: Dictionary, month: int) -> Dictionary: return m["economy"]["obligations"].filter(func(o: Dictionary) -> bool:
		return o["requester"] == "academy" and o["key"] == first and o["dueAt"]["month"] == month)[0]
	var cases := [
		["people_section_shape", func(m: Dictionary) -> void: m["people"].erase("youths")],
		["people_section_shape", func(m: Dictionary) -> void: m["people"]["youths"] = {}],
		["driver_shape", func(m: Dictionary) -> void: m["people"]["youths"][0]["band"] = P.ROOKIE],
		["driver_shape", func(m: Dictionary) -> void: m["people"]["youths"][0].erase("progress")],
		["driver_shape", func(m: Dictionary) -> void: m["people"]["youths"][0]["progress"].pop_back()],
		["driver_shape", func(m: Dictionary) -> void: m["people"]["youths"][0]["gainsThisSeason"][0] = 1.0],
		["driver_shape", func(m: Dictionary) -> void: m["people"]["drivers"][0].erase("gainsThisSeason")],
		["driver_progress_invalid", func(m: Dictionary) -> void: m["people"]["youths"][0]["progress"][0] = -1],
		["driver_progress_invalid", func(m: Dictionary) -> void: m["people"]["youths"][0]["progress"][0] = Evolution.UNIT],
		["driver_progress_invalid", func(m: Dictionary) -> void: m["people"]["youths"][0]["gainsThisSeason"][0] = -1],
		["driver_progress_invalid", func(m: Dictionary) -> void: m["people"]["youths"][0]["gainsThisSeason"][0] = 7],
		["driver_progress_invalid", func(m: Dictionary) -> void: m["people"]["youths"][0].merge({"gainsThisSeason": [6, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]}, true)],
		["driver_progress_invalid", func(m: Dictionary) -> void:  # no potencial e ainda com progresso
			m["people"]["youths"][0]["potentials"][0] = m["people"]["youths"][0]["values"][0]],
		["driver_attribute_invalid", func(m: Dictionary) -> void: m["people"]["youths"][0]["potentials"][0] = 101],
		["driver_offset_invalid", func(m: Dictionary) -> void: m["people"]["youths"][0]["valueOffsets"][0] = 6],
		["youth_age_invalid", func(m: Dictionary) -> void: PeopleSection.find(m["people"]["persons"], "id", ids[0])["bornDay"] = -5600],
		["youth_age_invalid", func(m: Dictionary) -> void: PeopleSection.find(m["people"]["persons"], "id", ids[0])["bornDay"] = -24 * 365],
		["person_history_invalid", func(m: Dictionary) -> void: PeopleSection.find(m["people"]["persons"], "id", ids[0])["history"] = [{}]],
		["staff_person_mismatch", func(m: Dictionary) -> void:  # jovem que também é piloto
			m["people"]["drivers"].append(m["people"]["drivers"][0].merged({"personId": ids[0]}, true))],
		["staff_person_mismatch", func(m: Dictionary) -> void: m["people"]["youths"].pop_back()],
		["staff_person_mismatch", func(m: Dictionary) -> void: m["people"]["youths"].reverse()],
		["staff_person_mismatch", func(m: Dictionary) -> void: m["people"]["youths"].append(m["people"]["youths"][-1].duplicate(true))],
		["staff_person_mismatch", func(m: Dictionary) -> void: m["people"]["youths"][0] = 7],
		["staff_contract_without_person", func(m: Dictionary) -> void: m["people"]["contracts"][0]["personId"] = ids[9]],
		["market_section_shape", func(m: Dictionary) -> void: m["market"].erase("youthsGenerated")],
		["market_section_shape", func(m: Dictionary) -> void: m["market"]["youthsGenerated"] = 1],
		["market_generation_invalid", func(m: Dictionary) -> void: m["market"]["driversGenerated"] = false],
		["market_offer_shape", func(m: Dictionary) -> void: m["market"]["offers"][0].erase("bandAtSend")],
		["market_offer_band_invalid", func(m: Dictionary) -> void: m["market"]["offers"][0]["bandAtSend"] = "x"],
		["market_offer_band_invalid", func(m: Dictionary) -> void: m["market"]["offers"][0]["bandAtSend"] = 3],
		["market_offer_band_invalid", func(m: Dictionary) -> void: m["market"]["offers"][0].merge({"bandAtSend": P.ROOKIE, "role": ""}, true)],
		["market_offers_before_generation", func(m: Dictionary) -> void:
			m["market"]["youthsGenerated"] = false
			m["market"]["offers"][0]["bandAtSend"] = P.ROOKIE],
		["academy_section_shape", func(m: Dictionary) -> void: m["academy"].erase("watchlist")],
		["academy_section_shape", func(m: Dictionary) -> void: m["academy"]["x"] = 1],
		["academy_section_shape", func(m: Dictionary) -> void: m["academy"]["fundings"] = {}],
		["academy_section_shape", func(m: Dictionary) -> void: m["academy"].erase("lastEvolutionAt")],
		["academy_dates_invalid", func(m: Dictionary) -> void: m["academy"]["nextEvolutionAt"] = date.call(8)],
		["academy_dates_invalid", func(m: Dictionary) -> void: m["academy"]["nextEvolutionAt"] = date.call(6)],
		["academy_dates_invalid", func(m: Dictionary) -> void:  # um mês pulado, com as duas datas coerentes
			m["academy"].merge({"nextEvolutionAt": date.call(8), "lastEvolutionAt": date.call(7)}, true)],
		["academy_dates_invalid", func(m: Dictionary) -> void: m["academy"]["nextEvolutionAt"] = null],
		["academy_dates_invalid", func(m: Dictionary) -> void: m["academy"]["nextEvolutionAt"] = 7],
		["academy_dates_invalid", func(m: Dictionary) -> void: m["academy"]["lastEvolutionAt"] = date.call(5)],
		["academy_dates_invalid", func(m: Dictionary) -> void: m["academy"]["lastEvolutionAt"] = date.call(6, 2)],
		["fundings_above_capacity", func(m: Dictionary) -> void:
			for i in 2:
				m["academy"]["fundings"].append(m["academy"]["fundings"][0].duplicate(true))],
		["academy_funding_shape", func(m: Dictionary) -> void: m["academy"]["fundings"][0].erase("since")],
		["academy_funding_shape", func(m: Dictionary) -> void: m["academy"]["fundings"][0] = null],
		["academy_funding_id_invalid", func(m: Dictionary) -> void: m["academy"]["fundings"].reverse()],
		["academy_funding_id_invalid", func(m: Dictionary) -> void: m["academy"]["fundings"][2]["id"] = "academy_funding:%d" % next],
		["academy_funding_id_invalid", func(m: Dictionary) -> void: m["academy"]["fundings"][0]["id"] = "person:3"],
		["academy_person_invalid", func(m: Dictionary) -> void: m["academy"]["fundings"][1]["personId"] = ids[0]],
		["academy_person_invalid", func(m: Dictionary) -> void: m["academy"]["fundings"][0]["personId"] = "person:%d" % next],
		["academy_funding_date_invalid", func(m: Dictionary) -> void: m["academy"]["fundings"][0]["since"] = date.call(6, 10)],
		["academy_funding_date_invalid", func(m: Dictionary) -> void: m["academy"]["fundings"][0]["since"] = {"season": 1, "month": 2, "day": 30}],
		["academy_priorities_invalid", func(m: Dictionary) -> void: m["academy"]["fundings"][0]["priorities"] = A.ids([0, 1, 2, 3])],
		["academy_priorities_invalid", func(m: Dictionary) -> void: m["academy"]["fundings"][0]["priorities"] = A.ids([1, 1])],
		["academy_priorities_invalid", func(m: Dictionary) -> void: m["academy"]["fundings"][0]["priorities"] = [2]],
		["academy_entry_invalid", func(m: Dictionary) -> void: m["academy"]["fundings"][0]["pendingEntryBp"] = 10001],
		["academy_entry_invalid", func(m: Dictionary) -> void: m["academy"]["fundings"][0]["pendingEntryBp"] = -1],
		["academy_filter_invalid", func(m: Dictionary) -> void: m["academy"]["filter"] = {}],
		["academy_filter_invalid", func(m: Dictionary) -> void: m["academy"]["filter"]["minimums"] = 3],
		["academy_filter_invalid", func(m: Dictionary) -> void: m["academy"]["filter"]["minimums"][0]["minEstimate"] = 101],
		["academy_filter_invalid", func(m: Dictionary) -> void:  # quatro mínimos
			m["academy"]["filter"]["minimums"] = A.ids([0, 1, 2, 3]).map(func(id: String) -> Dictionary: return {"attributeId": id, "minEstimate": 1})],
		["academy_watchlist_invalid", func(m: Dictionary) -> void: m["academy"]["watchlist"][1] = ids[7]],
		["academy_watchlist_invalid", func(m: Dictionary) -> void: m["academy"]["watchlist"][0] = "person:%d" % next],
		["academy_watchlist_invalid", func(m: Dictionary) -> void: m["academy"]["watchlist"] = range(1, 26).map(func(n: int) -> String: return "person:%d" % n)],
		["academy_person_not_youth", func(m: Dictionary) -> void: m["academy"]["fundings"][0]["personId"] = driver],
		["academy_person_not_youth", func(m: Dictionary) -> void: m["academy"]["watchlist"][0] = driver],
		["academy_fees_mismatch", func(m: Dictionary) -> void: m["economy"]["obligations"].erase(owed.call(m, 12))],
		["academy_fees_mismatch", func(m: Dictionary) -> void: owed.call(m, 12)["dueAt"]["month"] = 11],
		["academy_fees_mismatch", func(m: Dictionary) -> void: owed.call(m, 12)["dueAt"]["day"] = 2],
		["academy_fees_mismatch", func(m: Dictionary) -> void: owed.call(m, 12)["kind"] = "salary_other"],
		["academy_fees_mismatch", func(m: Dictionary) -> void: m["academy"]["fundings"].pop_front()],  # parcelas sem financiamento
		["academy_fees_mismatch", func(m: Dictionary) -> void:  # impediria o próximo financiamento
			var late: Dictionary = owed.call(m, 12)
			late["key"] = "academy_funding:%d" % next],
	]
	for i in cases.size():
		var bad: Dictionary = good.duplicate(true)
		var sections := {}
		for id: String in ["people", "market", "academy", "economy"]:
			sections[id] = bad["payload"]["modules"][id]["data"]
		cases[i][1].call(sections)
		var r := M.restore(bad, A.registry())
		t.eq([r.is_ok, L.deep(r)], [false, cases[i][0]], "caso %d (%s)" % [i, cases[i][0]])


func test_empty_section(t) -> void:
	var draft := A.snapshot(M.session(P.registry())).duplicate(true)
	draft["payload"]["modules"]["academy"]["data"]["watchlist"] = ["person:1"]
	t.eq(L.deep(M.restore(draft, P.registry())), "academy_before_team", "cheia no rascunho")


## Dado malformado da versão 2 é recusado, não quebra a migração.
func test_malformed_older_sections(t) -> void:
	var s := P.career()
	P.propose_driver(s, P.TITULAR)
	var good := P.as_dev022(A.snapshot(s))
	t.ok(M.restore(good, P.registry()), "controle")
	for case: Array in [["people", func(d: Dictionary) -> void: d["drivers"] = 3], ["people", func(d: Dictionary) -> void: d["drivers"][0] = 3],
			["people", func(d: Dictionary) -> void: d["drivers"][0]["values"] = null], ["people", func(d: Dictionary) -> void: d.erase("drivers")],
			["market", func(d: Dictionary) -> void: d["offers"] = {}], ["market", func(d: Dictionary) -> void: d["offers"][0] = null]]:
		var bad := good.duplicate(true)
		case[1].call(bad["payload"]["modules"][case[0]]["data"])
		t.eq(L.deep(M.restore(bad, P.registry())), "section_conversion_invalid", case[0])
