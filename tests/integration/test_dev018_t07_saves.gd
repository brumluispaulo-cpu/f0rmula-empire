extends RefCounted
## DEV-018 T07 — save anterior ao módulo (em data avançada, 31/1 e 31/12), save e
## replay com obras em andamento, app anterior e seção adulterada (§4.1, §4.3;
## A10, A11, A12, M11, M14, M16).

const Composition := preload("res://ui/composition/career_composition.gd")
const Result := preload("res://core/contracts/result.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_saves.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


## Carreira do app da DEV-017 em `when`, aberta pelo app atual.
func _opened(when: Dictionary) -> RefCounted:
	var old := L.career([L.AERO], [], false)
	C.go_to(old, when)
	return M.restore(old.capture_snapshot().value, L.registry()).value


func _maintenance_months(s: RefCounted) -> Array:
	return C.ledger(s, "facility_maintenance").map(func(e: Dictionary) -> int: return e["month"])


func test_older_save_at_any_date(t) -> void:
	# [data do save, maintenanceFrom, primeiro mês pago]
	for case: Array in [[D.at(1, 1), D.at(1, 2), 2], [D.at(3, 14, 5), D.at(3, 15), 4], [D.at(1, 31, 20), D.at(2, 1), 2], [D.at(2, 28, 23), D.at(3, 1), 3],
			[D.at(6, 1, 0), D.at(6, 2), 7], [D.at(11, 30, 1), D.at(12, 1), 12], [D.at(12, 1, 1), D.at(12, 2), 13], [D.at(12, 30), D.at(12, 31), 13]]:
		var s := _opened(case[0])
		var costs := {}
		for f: Dictionary in F.state(s)["facilities"]:
			costs[f["id"]] = [{"costCents": f["costCents"], "workId": null}]
		t.eq(L.section(s), {"levelCosts": costs, "works": [], "maintenanceFrom": case[1]}, "%s: custos da abertura e registro agendado" % case[0])
		t.eq(L.ask(s, "next_due").value, {"at": case[1], "phase": "income", "items": [{"key": "maintenance", "mandatory": false}]}, "vencimento que não para o turno")
		t.eq(L.upkeep(s, L.of(s, L.AERO)["id"]), [], "nada registrado ao abrir")
		t.ok(D.turn(s), "o turno anda, sem agendar no passado (M11)")
		t.eq([L.section(s)["maintenanceFrom"], _maintenance_months(s) if case[2] < 13 else []], [null, [case[2], case[2], case[2], case[2], case[2]]
				if D.now(s)["month"] == case[2] and case[2] < 13 else []], "%s: registrado" % case[0])
		C.go_to(s, D.at(12, 31))
		var expected: Array = []
		for month in range(case[2], 13):
			expected.append_array([month, month, month, month, month])
		t.eq(_maintenance_months(s), expected, "%s: cada mês uma vez, desde %d" % [case[0], case[2]])


func test_older_save_on_the_last_day(t) -> void:
	var s := _opened(D.at(12, 31))
	t.eq([L.section(s)["maintenanceFrom"], L.ask(s, "next_due").value], [null, null], "nada a registrar nesta temporada")
	t.eq(D.turn(s).value["stoppedBy"], "season_end", "e o turno para em 31/12")


## Venda antes do registro: não mexe em obrigações; vale o nível do momento (B4).
func test_sale_on_the_day_the_save_opens(t) -> void:
	var s := _opened(D.at(1, 31, 20))
	var aero: String = L.of(s, L.AERO)["id"]
	t.ok(L.upgrade(s, "facility:garage"), "obra no mesmo dia")
	t.ok(L.sell(s, L.AERO), "venda no mesmo dia")
	t.eq([E.open(s), L.section(s)["maintenanceFrom"], L.section(s)["levelCosts"].has(aero)], [[], D.at(2, 1), false], "sem compromissos ainda")
	C.go_to(s, D.at(2, 1, 1))
	t.eq(_maintenance_months(s), [2, 2, 2, 2], "fevereiro só das quatro que ficaram (M14)")
	C.go_to(s, D.at(2, 20))
	t.eq(L.upkeep(s, L.of(s, "facility:garage")["id"]), L.months(3, 1600000), "a melhoria substitui o compromisso registrado")


## Arquivos gravados pelo código da DEV-017.
func test_real_saves(t) -> void:
	for name: String in ["V5_DRAFT", "V5_TEAM", "V4_TEAM", "V2_TEAM_FULL"]:
		var old := Legacy.envelope(name)
		var lab := Lab.open(M.production())
		lab.plant(1, "a", 1, old)
		var loaded: Result = lab.store.load_slot("slot:1")
		t.ok(loaded, name)
		var s: RefCounted = Composition.open(loaded.value["validated"]).value
		var got: Dictionary = s.capture_snapshot().value
		t.eq([got["payload"]["state"]["catalogVersion"], got["payload"]["modules"]["facilities"]["sectionVersion"], Coordinator.was_converted(old, got)],
				["2.8.0", 1, true], "%s: convertido" % name)
		if name == "V5_DRAFT":
			t.eq(L.section(s), {"levelCosts": {}, "works": [], "maintenanceFrom": null}, "rascunho: vazia")
			t.ok(F.confirm(s), "e a equipe é criada")
			t.eq(L.upkeep(s, L.of(s, L.AERO)["id"]), L.months(1, 600000), "com a manutenção desde janeiro")
		else:
			for key: String in ["finance", "facilities", "nextEntitySequence", "reputation"]:
				if name == "V5_TEAM":
					t.eq(got["payload"]["state"][key], old["payload"]["state"][key], "%s intacto" % key)
			t.ok(L.build(s, "facility:wind_tunnel"), "%s: obra" % name)
			t.ok(D.turn(s), "%s: joga" % name)
		if name == "V5_TEAM":
			t.eq(_maintenance_months(s), [2, 2, 2, 2, 2], "save de 31/1: fevereiro pago (R2)")
			t.eq(got["payload"]["modules"]["economy"]["data"], old["payload"]["modules"]["economy"]["data"], "empréstimo intacto")
		t.ok(lab.store.write_snapshot("slot:1", s.capture_snapshot().value), "%s: salva" % name)
		t.ok(lab.store.load_slot("slot:1"), "%s: reabre" % name)
		lab.close()


## 5/3: aero no nível 2 por obra, almoxarifado com obra cancelada, garagem em
## obra e centro de treinamento em construção.
func _busy() -> RefCounted:
	var s := L.career([L.AERO])
	C.go_to(s, D.at(1, 10, 9))
	L.upgrade(s, L.AERO)
	L.upgrade(s, "facility:warehouse")
	L.cancel(s, L.section(s)["works"][1]["id"])
	C.go_to(s, D.at(3, 1, 4))
	L.upgrade(s, "facility:garage")
	L.build(s, L.TRAINING)
	C.go_to(s, D.at(3, 5))
	return s


func test_save_and_replay(t) -> void:
	var s := _busy()
	t.eq(L.section(s)["works"].size(), 2, "cenário")
	var lab := Lab.open(L.registry())
	t.ok(lab.store.write_snapshot("slot:1", s.capture_snapshot().value), "grava")
	var again: RefCounted = Composition.open(lab.store.load_slot("slot:1").value["validated"], L.registry()).value
	lab.close()
	t.eq(again.capture_snapshot().value, s.capture_snapshot().value, "reabre idêntico")
	for one: RefCounted in [s, again]:
		C.go_to(one, D.at(3, 30))
		L.sell(one, L.TRAINING)
		L.upgrade(one, "facility:garage")
		C.go_to(one, D.at(7, 2))
	t.eq([L.of(s, "facility:garage")["level"], L.of(s, L.TRAINING)], [3, {}], "as obras terminaram")
	t.is_true(Codec.encode(again.capture_snapshot().value).value == Codec.encode(s.capture_snapshot().value).value, "mesmo futuro, byte a byte")
	t.eq(_busy().capture_snapshot().value, _busy().capture_snapshot().value, "replay desde a criação")


## Salvar no próprio dia da conclusão, antes de processá-la, é válido.
func test_save_on_the_completion_day(t) -> void:
	var s := L.career([], [D.owner("clock", [D.item(D.at(1, 21), "income", "parada")])])
	L.upgrade(s, "facility:garage")
	C.go_to(s, D.at(1, 20))
	t.ok(D.step(s, D.at(1, 21)), "primeira fase de 21/1")
	t.eq([D.position(s), L.section(s)["works"][0]["completesAt"]], [L.now(D.at(1, 21), "income"), D.at(1, 21)], "obra de hoje ainda por concluir")
	var again: Result = M.restore(s.capture_snapshot().value, L.registry([D.owner("clock", [])]))
	t.ok(again, "reabre")
	C.go_to(again.value, D.at(1, 21))
	t.eq(L.of(again.value, "facility:garage")["level"], 2, "e conclui")


func test_older_app_refuses(t) -> void:
	var r := M.restore(_busy().capture_snapshot().value, L.registry([], false))
	t.eq(L.why(r), [Result.NOT_IMPLEMENTED, "unknown_module_section"], "app da DEV-017")


## Cada adulteração, pelo próprio motivo.
func test_tampered(t) -> void:
	var reg := L.registry()
	var s := _busy()
	var good: Dictionary = s.capture_snapshot().value
	t.ok(M.restore(good, reg), "controle")
	var aero: String = L.of(s, L.AERO)["id"]
	var head: String = L.of(s, L.HEADQUARTERS)["id"]
	var cancelled: String = L.entries(s, "facility_cancel_refund")[0][1]
	var works: Array = L.section(s)["works"]
	var costs := func(edit: Callable) -> Callable: return func(d: Dictionary) -> void: edit.call(d["levelCosts"])
	var work := func(edit: Callable, index: int = 0) -> Callable: return func(d: Dictionary) -> void: edit.call(d["works"][index])
	var cases := [
		["facilities_section_shape", func(d: Dictionary) -> void: d.erase("works")],
		["facilities_section_shape", func(d: Dictionary) -> void: d["extra"] = 1],
		["facilities_section_shape", func(d: Dictionary) -> void: d["levelCosts"] = []],
		["facilities_section_shape", func(d: Dictionary) -> void: d["works"] = {}],
		["level_costs_mismatch", costs.call(func(c: Dictionary) -> void: c.erase(head))],
		["level_costs_mismatch", costs.call(func(c: Dictionary) -> void: c["facility_instance:99"] = [])],
		["level_costs_mismatch", costs.call(func(c: Dictionary) -> void:
			c["facility_instance:99"] = c[head]
			c.erase(head))],
		["level_costs_mismatch", costs.call(func(c: Dictionary) -> void: c[aero].pop_back())],
		["level_costs_mismatch", costs.call(func(c: Dictionary) -> void: c[head].append({"costCents": 1, "workId": null}))],
		["level_costs_mismatch", costs.call(func(c: Dictionary) -> void: c[aero] = "x")],
		["level_cost_shape", costs.call(func(c: Dictionary) -> void: c[aero][1] = 5)],
		["level_cost_shape", costs.call(func(c: Dictionary) -> void: c[aero][1].erase("workId"))],
		["level_cost_shape", costs.call(func(c: Dictionary) -> void: c[aero][1]["costCents"] = 39375000.0)],
		["level_cost_not_the_opening", costs.call(func(c: Dictionary) -> void: c[head][0]["costCents"] += 1)],
		["level_cost_not_the_opening", costs.call(func(c: Dictionary) -> void: c[head][0]["workId"] = works[0]["id"])],
		["level_cost_not_paid", costs.call(func(c: Dictionary) -> void: c[aero][1]["costCents"] += 1)],
		["level_cost_not_paid", costs.call(func(c: Dictionary) -> void: c[aero][1]["workId"] = null)],
		["level_cost_not_paid", costs.call(func(c: Dictionary) -> void: c[aero][1]["workId"] = 7)],
		["level_cost_not_paid", costs.call(func(c: Dictionary) -> void: c[aero][1]["workId"] = "facility_work:9999")],
		["level_cost_not_paid", costs.call(func(c: Dictionary) -> void: c[aero][1]["workId"] = head)],
		["level_cost_not_paid", costs.call(func(c: Dictionary) -> void: c[aero][1] = {"workId": cancelled, "costCents": 16875000})],
		["facility_work_not_paid", costs.call(func(c: Dictionary) -> void: c[aero][1] = {"workId": works[0]["id"], "costCents": works[0]["costCents"]})],
		["facility_work_shape", work.call(func(w: Dictionary) -> void: w.erase("kind"))],
		["facility_work_shape", work.call(func(w: Dictionary) -> void: w["costCents"] = "x")],
		["facility_work_shape", work.call(func(w: Dictionary) -> void: w["instanceId"] = 3)],
		["facility_work_shape", func(d: Dictionary) -> void: d["works"][0] = null],
		["facility_work_id_invalid", work.call(func(w: Dictionary) -> void: w["id"] = "facility_work:9999")],
		["facility_work_id_invalid", work.call(func(w: Dictionary) -> void: w["id"] = "loan:3")],
		["facility_work_id_invalid", func(d: Dictionary) -> void: d["works"].reverse()],
		["facility_work_id_invalid", func(d: Dictionary) -> void: d["works"].insert(0, d["works"][0].duplicate(true))],
		["facility_work_repeated", work.call(func(w: Dictionary) -> void: w["facilityId"] = "facility:garage", 1)],
		["facility_work_target_invalid", work.call(func(w: Dictionary) -> void: w["targetLevel"] = 3)],
		["facility_work_target_invalid", work.call(func(w: Dictionary) -> void: w["instanceId"] = head)],
		["facility_work_target_invalid", work.call(func(w: Dictionary) -> void: w["kind"] = "build")],
		["facility_work_target_invalid", work.call(func(w: Dictionary) -> void: w["facilityId"] = "facility:casino", 1)],
		["facility_work_target_invalid", work.call(func(w: Dictionary) -> void: w["targetLevel"] = 2, 1)],
		["facility_work_target_invalid", work.call(func(w: Dictionary) -> void: w["kind"] = "upgrade", 1)],
		["facility_work_not_paid", work.call(func(w: Dictionary) -> void: w["costCents"] -= 1)],
		["facility_work_not_paid", work.call(func(w: Dictionary) -> void: w["id"] = cancelled)],
		["facility_work_date_invalid", work.call(func(w: Dictionary) -> void: w["completesAt"] = D.at(3, 5))],
		["facility_work_date_invalid", work.call(func(w: Dictionary) -> void: w["completesAt"] = D.at(2, 30))],
		["facility_work_date_invalid", work.call(func(w: Dictionary) -> void: w["orderedAt"] = null)],
		["facility_work_date_invalid", work.call(func(w: Dictionary) -> void: w.merge({"orderedAt": D.at(2, 14), "completesAt": D.at(3, 6)}, true))],
		["facility_work_date_invalid", work.call(func(w: Dictionary) -> void: w.merge({"orderedAt": D.at(1, 14), "completesAt": D.at(2, 3)}, true))],
		["maintenance_from_invalid", func(d: Dictionary) -> void: d["maintenanceFrom"] = D.at(3, 4)],
		["maintenance_from_invalid", func(d: Dictionary) -> void: d["maintenanceFrom"] = D.at(3, 7)],
		["maintenance_from_invalid", func(d: Dictionary) -> void: d["maintenanceFrom"] = D.at(3, 6, 1)],
		["maintenance_from_invalid", func(d: Dictionary) -> void: d["maintenanceFrom"] = "amanhã"],
	]
	for i in cases.size():
		var bad: Dictionary = good.duplicate(true)
		cases[i][1].call(bad["payload"]["modules"]["facilities"]["data"])
		var r := M.restore(bad, reg)
		t.eq([r.is_ok, L.deep(r)], [false, cases[i][0]], "caso %d" % i)
	var draft: Dictionary = M.session(reg).capture_snapshot().value
	draft["payload"]["modules"]["facilities"]["data"]["maintenanceFrom"] = D.at(1, 2)
	t.eq(L.deep(M.restore(draft, reg)), "facilities_before_team", "seção cheia no rascunho")


## Obra paga com data vencida: as duas datas mudam juntas e o razão ainda acusa;
## com o razão adulterado também, o passado é recusado.
func test_completion_in_the_past(t) -> void:
	var s := L.career()
	L.upgrade(s, "facility:garage")
	C.go_to(s, D.at(1, 20, 23))
	var bad: Dictionary = s.capture_snapshot().value.duplicate(true)
	var state: Dictionary = bad["payload"]["state"]
	t.ok(M.restore(bad, L.registry()), "véspera")
	state["day"] = 22
	bad["payload"]["modules"]["calendar"]["data"].merge({"hour": 0}, true)
	t.eq(L.deep(M.restore(bad, L.registry())), "facility_work_date_invalid", "conclusão ontem")
