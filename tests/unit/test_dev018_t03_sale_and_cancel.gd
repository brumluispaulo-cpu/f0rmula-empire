extends RefCounted
## DEV-018 T03 — regras puras das obras, da venda e do cancelamento: valores,
## efeitos e recusas (§4.2, §4.4; A03, A05, A07, A08, M5, M6, M7, M8, M12).

const Result := preload("res://core/contracts/result.gd")
const Rules := preload("res://core/domain/facilities/team_facilities.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")

const GARAGE := "facility:garage"
const WAREHOUSE := "facility:warehouse"


func test_order(t) -> void:
	var team := L.team({GARAGE: 1})
	var done := Rules.order_upgrade(team, L.slice(), L.now(D.at(1, 10, 7)), "facility_instance:1")
	var work := {"id": "facility_work:100", "kind": "upgrade", "facilityId": GARAGE, "instanceId": "facility_instance:1", "targetLevel": 2,
			"costCents": 39375000, "orderedAt": D.at(1, 10, 7), "completesAt": D.at(1, 30)}
	t.eq(done.value["section"], team["section"].merged({"works": [work]}, true), "só a obra entra; o nível não muda (M3)")
	t.eq([done.value["ops"], done.value["newIds"]], [[], ["facility_work"]], "nada na base, um ID")
	t.eq(done.value["events"], [{"name": "charge_requested", "payload": {"kind": "facility_purchase", "amountCents": 39375000,
			"referenceId": "facility_work:100", "key": "facility_work:100"}}], "cobrança voluntária do custo inteiro")
	done = Rules.order_build(team, L.slice(), L.now(D.at(1, 10, 7)), L.TRAINING)
	t.eq(done.value["section"]["works"], [{"id": "facility_work:100", "kind": "build", "facilityId": L.TRAINING, "instanceId": null, "targetLevel": 1,
			"costCents": 20000000, "orderedAt": D.at(1, 10, 7), "completesAt": D.at(1, 25)}], "construção")


func test_order_refusals(t) -> void:
	var slice := L.slice()
	var now := L.now(D.at(2, 1, 3))
	var team := L.team({GARAGE: 10, WAREHOUSE: 5, L.HEADQUARTERS: 1})
	var busy := L.apply(L.apply(team, Rules.order_build(team, slice, now, L.TRAINING)), Result.success({"section": team["section"], "newIds": [], "ops": []}))
	busy["section"] = Rules.order_build(team, slice, now, L.TRAINING).value["section"]
	busy["section"] = Rules.order_upgrade(busy.merged({"nextEntityId": 101}, true), slice, now, "facility_instance:3").value["section"]
	for case: Array in [
			[Rules.order_build(team, slice, now, GARAGE), Result.INVALID_STATE, "facility_owned"],
			[Rules.order_build(team, slice, now, "facility:casino"), Result.NOT_FOUND, "unknown_facility"],
			[Rules.order_upgrade(team, slice, now, "facility_instance:1"), Result.INVALID_STATE, "max_level"],
			[Rules.order_upgrade(team, slice, now, "facility_instance:2"), Result.INVALID_STATE, "max_level"],
			[Rules.order_upgrade(team, slice, now, "facility_instance:9"), Result.NOT_FOUND, "unknown_instance"],
			[Rules.order_build(busy, slice, now, L.TRAINING), Result.INVALID_STATE, "work_in_progress"],
			[Rules.order_upgrade(busy, slice, now, "facility_instance:3"), Result.INVALID_STATE, "work_in_progress"],
			[Rules.sell_level(busy, slice, now, "facility_instance:3", 0), Result.INVALID_STATE, "activity_in_progress"],
			[Rules.sell_level(team, slice, now, "facility_instance:9", 0), Result.NOT_FOUND, "unknown_instance"],
			[Rules.cancel_work(team, slice, "facility_work:1"), Result.NOT_FOUND, "unknown_work"]]:
		t.eq(L.why(case[0]), [case[1], case[2]], case[2])
	t.ok(Rules.order_build(busy, slice, now, L.AERO), "sem limite total de obras (F2)")


func test_completion(t) -> void:
	var slice := L.slice()
	var team := L.team({GARAGE: 1})
	var now := L.now(D.at(3, 1))
	team = L.apply(team, Rules.order_upgrade(team, slice, L.now(D.at(2, 9)), "facility_instance:1"))
	team = L.apply(team, Rules.order_build(team, slice, L.now(D.at(2, 14)), L.TRAINING))
	team = L.apply(team, Rules.order_build(team, slice, L.now(D.at(2, 15)), L.AERO))
	t.eq(team["section"]["works"].map(func(w: Dictionary) -> Dictionary: return w["completesAt"]), [D.at(3, 1), D.at(3, 1), D.at(3, 2)], "duas no mesmo instante")
	var done := Rules.complete_works(team, slice, L.now(D.at(3, 1), "construction"))
	t.eq(done.value["ops"], [{"op": "set_facility_level", "id": "facility_instance:1", "level": 2, "costCents": 0},
			{"op": "add_facility", "id": "facility_instance:103", "facilityId": L.TRAINING, "costCents": 0}], "custo zero na base (M12)")
	t.eq(L.requests(done, "work_completed"), [{"workId": "facility_work:100", "instanceId": "facility_instance:1", "level": 2},
			{"workId": "facility_work:101", "instanceId": "facility_instance:103", "level": 1}], "na ordem do ID")
	t.eq([done.value["section"]["works"].size(), done.value["section"]["levelCosts"]["facility_instance:1"][1], done.value["section"]["levelCosts"]["facility_instance:103"]],
			[1, {"costCents": 39375000, "workId": "facility_work:100"}, [{"costCents": 20000000, "workId": "facility_work:101"}]], "custo por nível")
	t.eq([L.requests(done, "obligation_replaced")[0]["installments"][0]["dueAt"], L.requests(done, "obligation_requested")[0]["installments"][0]["dueAt"]],
			[D.at(4, 1), D.at(4, 1)], "manutenção nova desde abril")
	t.eq(team["section"]["levelCosts"]["facility_instance:1"].size(), 1, "a entrada não muda")
	t.is_true(now["instant"] == D.at(3, 1), "instante")


func test_sale(t) -> void:
	var slice := L.slice()
	var team := L.team({GARAGE: 3, L.TRAINING: 1})
	var now := L.now(D.at(4, 10))
	var done := Rules.sell_level(team, slice, now, "facility_instance:1", 0)
	t.eq(L.requests(done, "income_requested"), [{"kind": "facility_sale", "amountCents": 31500000, "referenceId": "facility_instance:1", "key": "facility_instance:1"}],
			"60% do nível 3 (US$ 525.000), não do nível 1 (M6)")
	t.eq(done.value["ops"], [{"op": "set_facility_level", "id": "facility_instance:1", "level": 2, "costCents": 0}], "um nível por vez")
	t.eq([done.value["section"]["levelCosts"]["facility_instance:1"].size(), team["section"]["levelCosts"]["facility_instance:1"].size()], [2, 3], "o último custo sai")
	t.eq(L.requests(done, "capacity_reduced"), [{"instanceId": "facility_instance:1", "facilityId": GARAGE, "level": 2}], "aviso")
	done = Rules.sell_level(team, slice, now, "facility_instance:2", 0)
	t.eq([done.value["ops"], done.value["section"]["levelCosts"].has("facility_instance:2"), L.requests(done, "capacity_reduced")[0]["level"],
			L.requests(done, "obligation_cancelled")], [[{"op": "remove_facility", "id": "facility_instance:2"}], false, 0, [{"key": "facility_instance:2"}]],
			"nível 1 não obrigatório sai inteiro")
	team["section"]["maintenanceFrom"] = D.at(4, 11)
	for id: String in ["facility_instance:1", "facility_instance:2"]:
		done = Rules.sell_level(team, slice, now, id, 0)
		t.eq(done.value["events"].map(func(e: Dictionary) -> String: return e.get("name", e.get("type", ""))).filter(func(n: String) -> bool: return n.contains("obligation")), [],
				"registro pendente: a venda não mexe em obrigações (M14)")


func test_category_minimum(t) -> void:
	for case: Array in [["category:f3000", 1], ["category:f2000", 3], ["category:f1000", 5]]:
		for type: String in ["facility:headquarters", "facility:factory", GARAGE, WAREHOUSE]:
			var at_minimum := L.team({type: case[1]}, {"categoryId": case[0]})
			t.eq(L.why(Rules.sell_level(at_minimum, L.slice(), L.now(D.at(1, 5)), "facility_instance:1", 0)), [Result.INVALID_STATE, "below_category_minimum"],
					"%s no mínimo da %s" % [type, case[0]])
			if case[1] < 5:
				var above := L.team({type: case[1] + 1}, {"categoryId": case[0]})
				t.ok(Rules.sell_level(above, L.slice(), L.now(D.at(1, 5)), "facility_instance:1", 0), "um acima do mínimo")
	t.ok(Rules.sell_level(L.team({L.AERO: 1}, {"categoryId": "category:f1000"}), L.slice(), L.now(D.at(1, 5)), "facility_instance:1", 0), "opcional não tem mínimo")


## 50% do custo no primeiro e no último dia; a instalação segue como está.
func test_cancel(t) -> void:
	var team := L.team({GARAGE: 1})
	team = L.apply(team, Rules.order_upgrade(team, L.slice(), L.now(D.at(1, 10)), "facility_instance:1"))
	var done := Rules.cancel_work(team, L.slice(), "facility_work:100")
	t.eq(done.value, {"section": team["section"].merged({"works": []}, true), "newIds": [], "ops": [], "events": [{"name": "income_requested", "payload": {
			"kind": "facility_cancel_refund", "amountCents": 19687500, "referenceId": "facility_work:100", "key": "facility_work:100"}}]}, "metade, e nada mais muda")
