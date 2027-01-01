extends RefCounted
## DEV-022 T04 — quando os pilotos nascem (B4, R2, R8, S2), o fluxo de sorteio e
## o que chega à interface (C1, A03). Alvos das M2, M11, M14 e M15.

const Result := preload("res://core/contracts/result.gd")
const Schema := preload("res://core/domain/catalogs/catalog_schema.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const Drivers := preload("res://core/domain/market/driver_generation.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const INTERNAL: Array[String] = ["values", "potentials", "valueOffsets", "potentialOffsets", "reserved"]


func test_new_career(t) -> void:
	var s := P.career()
	var list := P.drivers(s)
	t.eq([list.size(), P.ask(s, "market:list").value.size(), P.market(s)["driversGenerated"], P.ask(s, "market:next_due").value], [30, 105, true,
			{"at": D.at(2, 1), "phase": "notice", "items": [{"key": "market_replenish", "mandatory": false}]}], "30 pilotos e 105 profissionais; agendada, só a reposição do dia 1 (DEV-025B)")
	var asking := {"rookie": [1000000, 400000], "prospect": [2500000, 1000000], "experienced": [6000000, 2400000], "elite": [15000000, 6000000],
			"exceptional": [35000000, 14000000]}
	for band: String in asking:
		var rows := P.drivers(s, "driver_salary_band:" + band)
		t.eq([rows.size(), rows.all(func(r: Dictionary) -> bool: return [r["titularMonthlyCents"], r["reserveMonthlyCents"]] == asking[band])], [6, true],
				"%s: 6, com 40%% para a reserva (A05)" % band)
	var staff: Array = P.people(s)["staff"]
	t.eq([staff[-1]["personId"], P.people(s)["drivers"][0]["personId"]], ["person:%d" % (int(list[0]["personId"].get_slice(":", 1)) - 1), list[0]["personId"]], "funcionários antes")
	t.eq(P.ask(s, "people:drivers").value, [], "a equipe começa sem pilotos")
	var again := P.career([], [], true, 77)
	t.eq([P.people(again), P.market(again)], [P.people(s), P.market(s)], "reprodutível pela carreira (A09)")


## A03 e A13: nenhuma consulta nem evento traz valor, potencial ou desvio.
func test_nothing_internal_reaches_the_interface(t) -> void:
	var s := M.session(P.registry())
	F.set_draft(s, F.ready_patch(F.options(s), 1))
	var made: Result = s.execute(F.cmd("career:confirm_creation"))
	t.ok(made, "criada")
	var answers: Array = [made.value]
	t.eq(made.value.keys(), ["sequence", "state", "events"], "a forma da resposta não muda")
	t.is_true(made.value["events"].any(func(e: Dictionary) -> bool: return e["type"] == "career.team_created"), "os outros eventos continuam")
	var ordinals: Array = made.value["events"].map(func(e: Dictionary) -> int: return e["ordinal"])
	t.is_true(ordinals.max() >= ordinals.size(), "controle: um evento a mais aconteceu")
	P.hire_driver(s, P.TITULAR)
	P.hire_driver(s, P.RESERVE)
	answers.append(P.offer_driver(s, P.drivers(s)[0]["personId"], P.RESERVE, 400000).value)
	answers.append(D.step(s, D.at(12, 1)).value)
	answers.append(P.terminate(s, P.people(s)["contracts"][0]["id"]).value)
	for q: Array in [["market:list", {"kind": "driver"}], ["people:drivers", {}], ["market:offers", {}], ["people:payroll", {}], ["people:hiring",
			{"personIds": [P.drivers(s)[0]["personId"]]}], ["market:quote", {"personId": P.drivers(s)[0]["personId"], "role": P.RESERVE}]]:
		var got := P.ask(s, q[0], q[1])
		t.ok(got, q[0])
		answers.append(got.value)
	for i in answers.size():
		t.eq(_keys(answers[i]).filter(func(k: Variant) -> bool: return str(k) in INTERNAL), [], "resposta %d" % i)
		t.is_true(not str(answers[i]).contains("people_generated"), "evento interno fora da resposta %d (M14)" % i)
	t.is_true(_keys(P.people(s)).has("potentials"), "controle: o save guarda")
	var estimates: Dictionary = P.ask(s, "people:drivers").value[0]
	var real: Dictionary = P.people(s)["drivers"].filter(func(d: Dictionary) -> bool: return d["personId"] == estimates["personId"])[0]
	var far := range(16).filter(func(i: int) -> bool: return maxi(absi(estimates["attributes"][i]["value"] - real["values"][i]),
			absi(estimates["attributes"][i]["potential"] - real["potentials"][i])) > 5)
	t.eq(far, [], "a no máximo 5 pontos do real")
	t.is_true(P.drivers(s).any(func(p: Dictionary) -> bool: return p["attributes"].map(func(a: Dictionary) -> int: return a["value"]) != _values(s, p["personId"])),
			"a estimativa não é o valor (M2)")
	for path in _scripts("res://ui"):
		var text := FileAccess.get_file_as_string(path)
		t.is_true(not text.contains("people_generated"), "%s não usa o evento interno" % path)


func _values(s: RefCounted, person_id: String) -> Array:
	return P.people(s)["drivers"].filter(func(d: Dictionary) -> bool: return d["personId"] == person_id)[0]["values"]


func _keys(value: Variant) -> Array:
	var out: Array = []
	if typeof(value) == TYPE_DICTIONARY:
		out.append_array(value.keys())
		for v: Variant in value.values():
			out.append_array(_keys(v))
	elif typeof(value) == TYPE_ARRAY:
		for v: Variant in value:
			out.append_array(_keys(v))
	return out


func _scripts(dir: String) -> Array:
	var out: Array = Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return f.ends_with(".gd")).map(func(f: String) -> String: return "%s/%s" % [dir, f])
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_scripts("%s/%s" % [dir, sub]))
	return out


## Save da DEV-019+020 na data `when`, aberto agora.
func _older(when: Dictionary, prepare: Callable = Callable(), others: Array = []) -> RefCounted:
	var s := P.career([], others)
	C.go_to(s, when)
	if prepare.is_valid():
		prepare.call(s)
	var opened := M.restore(P.as_dev020(s.capture_snapshot().value), P.registry(others))
	return opened.value


func test_older_save_with_staff(t) -> void:
	for case: Array in [[D.at(1, 1), D.at(1, 2)], [D.at(3, 14, 5), D.at(3, 15)], [D.at(2, 28, 23), D.at(3, 1)], [D.at(12, 30, 9), D.at(12, 31)]]:
		var s := _older(case[0])
		var before := P.people(s)
		t.eq([before["drivers"], P.market(s)["driversGenerated"], before["staff"].size()], [[], false, 105], "%s: abre sem pilotos" % case[0])
		t.eq(P.ask(s, "market:next_due").value, {"at": case[1], "phase": "notice", "items": P.generation_items(case[1])}, "amanhã, sem parar o turno")
		t.eq(D.turn(s).value["stoppedBy"], "limit" if case[0]["month"] != 12 else "season_end", "o turno anda")
		t.eq([P.drivers(s).size(), P.people(s)["staff"], P.people(s)["persons"].slice(0, 105)], [30, before["staff"], before["persons"]], "30 pilotos; os 105 intactos")
		t.eq([P.market(s)["generatedAt"], P.market(s)["driversGenerated"], P.market(s)["generatesAt"]], [D.at(1, 1), true, null], "uma vez só")
		t.ok(M.restore(s.capture_snapshot().value, P.registry()), "e o save abre")


func test_older_save_on_the_last_day(t) -> void:
	var s := _older(D.at(12, 31, 5))
	t.eq([P.ask(s, "market:next_due").value, D.turn(s).value["stoppedBy"], P.drivers(s)], [null, "season_end", []], "nada a gerar nesta temporada")
	t.ok(M.restore(s.capture_snapshot().value, P.registry()), "e o save abre")


## R2: um item de fase anterior a `notice` no mesmo dia já gera; sem isso a geração
## passaria de 31/12 e nunca viria.
func test_item_of_an_earlier_phase(t) -> void:
	var clock := D.owner("clock", [D.item(D.at(12, 31), "income", "antes")])
	var s := _older(D.at(12, 30), Callable(), [clock])
	var stepped := D.step(s, D.at(12, 31, 23))
	t.eq([D.position(s), P.drivers(s).size()], [L.now(D.at(12, 31), "income"), 30], "gerados no vencimento de outro módulo")
	t.is_true(not str(stepped.value["events"]).contains("people_generated"), "sem expor o evento")
	t.eq([P.market(s)["generatesAt"], P.ask(s, "market:next_due").value], [null, null], "nada fica para trás")
	t.eq(D.turn(s).value["stoppedBy"], "season_end", "o turno segue")


## R8: no instante da geração, a proposta pendente é respondida antes.
func test_pending_offer_at_the_same_instant(t) -> void:
	var asked := {}
	var s := _older(D.at(3, 5, 7), func(one: RefCounted) -> void:
		asked["mechanic"] = P.propose(one, P.MECHANIC)["personId"]
		asked["clerk"] = P.propose(one, P.ADMINISTRATIVE)["personId"])
	t.eq(P.ask(s, "market:next_due").value["items"].map(func(i: Dictionary) -> String: return i["key"].get_slice(":", 0)), ["market_generation", "market_offer", "market_offer"], "os três às 0h")
	t.ok(D.turn(s), "o turno anda, sem `due_in_past`")
	t.eq([P.answer(s, asked["mechanic"]), P.answer(s, asked["clerk"]), P.staff_count(s), P.drivers(s).size()], [[true, null], [true, null], 2, 30], "respostas e geração")
	var number := func(id: String) -> int: return int(id.get_slice(":", 1))
	t.is_true(number.call(P.people(s)["contracts"][-1]["id"]) < number.call(P.people(s)["drivers"][0]["personId"]), "respostas antes, geração depois")


## S2: com a geração dos funcionários ainda pendente, todos nascem juntos.
func test_nobody_generated_yet(t) -> void:
	var old := P.career([], [], false)
	C.go_to(old, D.at(6, 9, 4))
	var s: RefCounted = M.restore(old.capture_snapshot().value, P.registry([D.owner("clock", [D.item(D.at(6, 9, 20), "income", "hoje")])])).value
	t.eq(P.ask(s, "market:next_due").value["items"], [{"key": "market_generation", "mandatory": false}], "um item só")
	D.step(s, D.at(6, 12))
	t.eq([D.now(s), P.ask(s, "market:list").value.size(), P.drivers(s).size(), P.market(s)["generatedAt"], P.market(s)["generatesAt"]],
			[D.at(6, 9, 20), 105, 30, D.at(6, 9, 20), null], "no primeiro vencimento, funcionários e pilotos")
	t.eq(P.people(s)["persons"].size(), P.people(s)["staff"].size() + 30 + 12, "funcionários com os menores IDs")
	t.ok(D.turn(s), "o turno segue")
	t.eq(P.people(s)["persons"].size(), 147, "uma vez só")


func test_draft_and_common_stream(t) -> void:
	t.eq(P.ask(M.session(P.registry()), "market:next_due").value, null, "rascunho sem vencimento")
	var before := P.career([], [], false)
	var after := P.career()
	P.hire_driver(after, P.TITULAR)
	C.go_to(after, D.at(2, 2))
	C.go_to(before, D.at(2, 2))
	t.eq(after.capture_snapshot().value["payload"]["rng"], before.capture_snapshot().value["payload"]["rng"], "RNG da carreira igual ao do app sem mercado (M11)")


## K3: nenhuma combinação proibida, em 20 carreiras (600 pilotos).
func test_no_forbidden_name(t) -> void:
	var forbidden := {}
	for i: Dictionary in P.payload(Schema.PERSON_NAMES)["items"]:
		for pair: Dictionary in i["forbiddenCombinations"]:
			forbidden["%s|%s|%s" % [i["countryId"], pair["given"], pair["family"]]] = true
	var bad: Array = []
	var women := 0
	for n in 20:
		for p: Dictionary in Drivers.generate(P.market_slice(), D.at(1, 1), P.stream("carreira:%d" % n)).value:
			women += 1 if p["countryId"] in ["country:cz", "country:pl"] and p["name"]["family"].ends_with("á") or p["name"]["family"].ends_with("ska") else 0
			if forbidden.has("%s|%s|%s" % [p["countryId"], p["name"]["given"], p["name"]["family"]]):
				bad.append(p["name"])
	t.eq(bad, [], "nenhuma proibida")
	t.is_true(women > 0, "controle: %d formas femininas" % women)
