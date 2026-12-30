extends RefCounted
## DEV-018 T05 — criação da equipe com o módulo (B6), obra que cruza 31/12 (C4) e
## um ano com construção, melhoria, conclusão no turno, manutenção nova, venda e
## cancelamento: razão, obrigações, relatório e consultas conferem.

const Result := preload("res://core/contracts/result.gd")
const CareerHandlers := preload("res://core/application/career/career_handlers.gd")
const Overview := CareerHandlers.QRY_GET_OVERVIEW
const Section := preload("res://core/domain/facilities/facilities_section.gd")
const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const BASE := {"facility:headquarters": 500000, "facility:factory": 1200000, "facility:garage": 800000, "facility:warehouse": 300000, "facility:research_aero": 600000}


func test_team_creation(t) -> void:
	var s := L.career([L.AERO])
	var facilities: Array = F.state(s)["facilities"]
	var costs := {}
	for f: Dictionary in facilities:
		costs[f["id"]] = [{"costCents": f["costCents"], "workId": null}]
		t.eq(L.upkeep(s, f["id"]), L.months(1, BASE[f["facilityId"]]), "%s: janeiro a dezembro" % f["facilityId"])
	t.eq([facilities.size(), L.section(s)], [5, {"levelCosts": costs, "works": [], "maintenanceFrom": null}], "seção")
	t.eq(L.ask(s, "next_due").value, null, "nada a processar")
	C.go_to(s, D.at(1, 1, 1))
	t.eq(L.entries(s, "facility_maintenance").map(func(e: Array) -> int: return e[0]), [-500000, -1200000, -800000, -300000, -600000], "janeiro pago no primeiro turno (C1)")


func test_before_the_team(t) -> void:
	var s := M.session(L.registry())
	t.eq(L.section(s), {"levelCosts": {}, "works": [], "maintenanceFrom": null}, "rascunho: seção vazia")
	for r: Result in [L.build(s, L.TRAINING), s.execute(F.cmd("facilities:cancel_work", {"workId": "facility_work:1"})), L.ask(s, "list"), L.ask(s, "works"),
			L.ask(s, "capacity"), L.ask(s, "quote", {"facilityId": L.TRAINING})]:
		t.eq(L.why(r), [Result.INVALID_STATE, "career_not_created"], "sem equipe")
	t.eq(L.ask(s, "next_due").value, null, "sem vencimento")


func test_refused_orders_change_nothing(t) -> void:
	var s := L.career()
	C.go_to(s, D.at(1, 5))
	var before := M.fingerprint(s)
	for payload: Dictionary in [{}, {"facilityId": 3}, {"facilityId": L.TRAINING, "x": 1}, {"instanceId": L.TRAINING}]:
		t.eq(L.why(s.execute(F.cmd("facilities:order_build", payload))), [Result.INVALID_ARGUMENT, "invalid_payload"], str(payload))
	for command: String in ["order_upgrade", "sell_level", "cancel_work"]:
		t.eq(L.why(s.execute(F.cmd("facilities:" + command, {"facilityId": L.AERO}))), [Result.INVALID_ARGUMENT, "invalid_payload"], command)
	t.eq(L.why(L.build(s, "facility:garage")), [Result.INVALID_STATE, "facility_owned"], "tipo repetido")
	t.eq(L.why(L.sell(s, "facility:garage")), [Result.INVALID_STATE, "below_category_minimum"], "mínimo")
	t.eq(L.why(L.ask(s, "list", {"x": 1})), [Result.INVALID_ARGUMENT, "unexpected_params"], "consulta com parâmetro")
	t.eq(L.why(L.ask(s, "quote", {})), [Result.INVALID_ARGUMENT, "unexpected_params"], "cotação sem alvo")
	t.eq(L.why(L.ask(s, "quote", {"facilityId": "facility:casino"})), [Result.NOT_FOUND, "unknown_facility"], "tipo inexistente")
	t.eq(L.why(L.ask(s, "quote", {"instanceId": "facility_instance:99"})), [Result.NOT_FOUND, "unknown_instance"], "instalação inexistente")
	t.eq(M.fingerprint(s), before, "nada mudou")
	E.emit(s, [["charge_requested", E.charge("marketing", E.balance(s)["freeCashCents"] - 19999999, "ajuste")]])
	before = M.fingerprint(s)
	t.eq(L.why(L.build(s, L.TRAINING)), [Result.INVALID_STATE, "insufficient_free_cash"], "falta um centavo: o economy recusa e o pedido é desfeito")
	t.eq(M.fingerprint(s), before, "nem obra, nem ID, nem lançamento")
	var quote: Dictionary = L.ask(s, "quote", {"facilityId": L.TRAINING}).value
	t.eq([quote["workReason"], quote["work"]["costCents"]], ["insufficient_free_cash", 20000000], "a cotação já avisa")
	E.emit(s, [["income_requested", E.charge("sponsor_income", 1, "um")]])
	t.ok(L.build(s, L.TRAINING), "com o caixa livre exato")
	t.eq(E.balance(s)["freeCashCents"], 0, "o caixa livre foi todo")


## O nível anterior opera até a 0h do dia de conclusão, que para o turno.
func test_completion_stops_the_turn(t) -> void:
	var s := L.career()
	C.go_to(s, D.at(1, 10, 9))
	var garage: String = L.of(s, "facility:garage")["id"]
	t.ok(L.upgrade(s, "facility:garage"), "pedido em 10/1 às 9h")
	t.eq([L.why(L.upgrade(s, "facility:garage")), L.why(L.sell(s, "facility:garage"))], [[Result.INVALID_STATE, "work_in_progress"], [Result.INVALID_STATE, "activity_in_progress"]], "uma obra por vez")
	t.eq(L.entries(s, "facility_purchase").back(), [-39375000, L.section(s)["works"][0]["id"]], "pago à vista")
	C.go_to(s, D.at(1, 29, 20))
	t.eq([L.of(s, "facility:garage")["level"], L.ask(s, "capacity").value[2]["staff"]], [1, 6], "véspera: nível 1")
	var turn: Dictionary = D.turn(s).value
	t.eq([turn["stoppedBy"], turn["to"], D.trace(turn["steps"])], ["mandatory", D.at(1, 30), ["construction:facilities/" + _last_work(s)]], "para na 0h de 30/1")
	t.eq([L.of(s, "facility:garage")["level"], L.of(s, "facility:garage")["costCents"], L.ask(s, "capacity").value[2]["staff"]], [2, 35000000, 12], "nível 2; o custo da base não muda")
	t.eq(L.upkeep(s, garage), L.months(2, 1600000), "manutenção nova desde 1/2")
	t.eq(L.ask(s, "works").value, [], "nada em andamento")


func _last_work(s: RefCounted) -> String:
	return L.entries(s, "facility_purchase").back()[1]


func test_the_year(t) -> void:
	var s := L.career([L.AERO])
	var aero: String = L.of(s, L.AERO)["id"]
	C.go_to(s, D.at(2, 14, 6))
	t.ok(L.build(s, L.TRAINING), "construção: 1/3")
	t.ok(L.upgrade(s, L.AERO), "melhoria: 6/3")
	t.ok(L.upgrade(s, "facility:factory"), "melhoria a cancelar")
	var factory_work := _last_work(s)
	C.go_to(s, D.at(3, 5))
	var training: Dictionary = L.of(s, L.TRAINING)
	t.eq([training["level"], training["costCents"], L.upkeep(s, training["id"])], [1, 0, L.months(4, 400000)], "concluída em 1/3: paga desde abril")
	t.ok(L.cancel(s, factory_work), "cancela na véspera da conclusão")
	t.eq([L.entries(s, "facility_cancel_refund"), L.of(s, "facility:factory")["level"]], [[[36562500, factory_work]], 1], "metade, sem proporção (M8)")
	t.eq(L.why(L.cancel(s, factory_work)), [Result.NOT_FOUND, "unknown_work"], "uma vez só")
	C.go_to(s, D.at(3, 6))
	t.ok(L.upgrade(s, L.AERO), "nível 3: 31/3")
	C.go_to(s, D.at(4, 1))
	t.eq([L.of(s, L.AERO)["level"], L.upkeep(s, aero)], [3, L.months(5, 1800000)], "abril já saiu pelo nível 3")
	C.go_to(s, D.at(5, 20))
	t.ok(L.sell(s, L.AERO), "vende o nível 3")
	t.eq([L.entries(s, "facility_sale"), L.of(s, L.AERO)["level"], L.upkeep(s, aero)], [[[31500000, aero]], 2, L.months(6, 1200000)], "60% do nível 3")
	t.ok(L.upgrade(s, L.AERO), "e pode voltar a subir")
	C.go_to(s, D.at(8, 3))
	for level in [2, 1, 0]:
		t.ok(L.sell(s, L.AERO), "vende até %d" % level)
	t.eq([L.of(s, L.AERO), L.upkeep(s, aero), L.section(s)["levelCosts"].has(aero)], [{}, [], false], "saiu inteira")
	t.eq(L.entries(s, "facility_sale").map(func(e: Array) -> int: return e[0]), [31500000, 31500000, 23625000, 21000000], "60% de cada nível pago")
	t.ok(L.build(s, L.AERO), "o tipo pode ser construído de novo")
	C.go_to(s, D.at(9, 2))
	t.is_true(L.of(s, L.AERO)["id"] != aero, "com outro ID")
	C.go_to(s, D.at(12, 31))
	# Conferência por conta própria: razão, obrigações, relatório e visão geral.
	var state := F.state(s)
	t.eq([E.ledger_sum(s), E.open(s)], [state["finance"]["cashCents"], []], "razão = caixa; nada em aberto")
	var paid := {}
	for e: Dictionary in C.ledger(s, "facility_maintenance"):
		paid[e["month"]] = paid.get(e["month"], 0) - e["amountCents"]
	var core := 2800000  # sede, fábrica, garagem e almoxarifado no nível 1
	t.eq(paid, {1: core + 600000, 2: core + 600000, 3: core + 600000, 4: core + 400000 + 1800000, 5: core + 400000 + 1800000, 6: core + 400000 + 1200000,
			7: core + 400000 + 1800000, 8: core + 400000 + 1800000, 9: core + 400000 + 600000, 10: core + 1000000, 11: core + 1000000, 12: core + 1000000},
			"manutenção de cada mês pelo nível em operação no dia 1")
	for month in range(1, 13):
		var report: Dictionary = s.query(F.qry("economy:monthly_report", {"season": 1, "month": month})).value
		var sold: int = C.total(C.ledger(s, "facility_sale").filter(func(e: Dictionary) -> bool: return e["month"] == month))
		var back: int = C.total(C.ledger(s, "facility_cancel_refund").filter(func(e: Dictionary) -> bool: return e["month"] == month))
		var upto: int = C.total(state["finance"]["ledger"].filter(func(e: Dictionary) -> bool: return e["month"] <= month))
		t.eq([report["assets"], report["closingCashCents"]], [{"saleCents": sold, "cancelRefundCents": back, "netCents": sold + back}, upto], "patrimônio e fechamento de %d" % month)
		t.is_false(report["income"].any(func(line: Dictionary) -> bool: return (line["kind"] as String).begins_with("facility_")), "venda não é receita")
	var overview: Result = s.query(F.qry(Overview))
	t.ok(overview, "a visão geral abre com obras e instalação vendida (C5)")
	t.ok(M.restore(s.capture_snapshot().value, L.registry()), "e o save reabre")


func test_work_across_the_season(t) -> void:
	var s := L.career()
	C.go_to(s, D.at(12, 20, 3))
	t.ok(L.build(s, L.TRAINING), "15 dias: 4/1 da temporada 2")
	t.ok(L.upgrade(s, "facility:garage"), "20 dias: 9/1")
	t.eq(L.ask(s, "next_due").value, {"at": D.at(1, 4, 0, 2), "phase": "construction", "items": [{"key": L.section(s)["works"][0]["id"], "mandatory": true}]}, "vencimento na temporada seguinte")
	var turn := D.turn(s)
	for _turn in 5:
		if turn.is_ok and turn.value["stoppedBy"] != "season_end":
			turn = D.turn(s)
	t.eq([D.now(s), L.section(s)["works"].size(), L.of(s, L.TRAINING)], [turn.value["to"], 2, {}], "a trava de 31/12 para antes; as obras seguem")
	t.ok(M.restore(s.capture_snapshot().value, L.registry()), "o save reabre com elas")
	t.ok(L.cancel(s, L.section(s)["works"][0]["id"]), "e ainda se cancela")


func test_queries(t) -> void:
	var s := L.career([L.AERO])
	C.go_to(s, D.at(1, 3, 5))
	L.upgrade(s, L.AERO)
	L.build(s, L.TRAINING)
	var works: Array = L.section(s)["works"]
	var aero := L.of(s, L.AERO)
	t.eq(L.ask(s, "list").value[4], {"instanceId": aero["id"], "facilityId": L.AERO, "level": 1, "maxLevel": 10, "monthlyMaintenanceCents": 600000,
			"levelCostsCents": [35000000], "workId": works[0]["id"]}, "lista")
	t.eq(L.ask(s, "list").value[0]["workId"], null, "sem obra")
	t.eq(L.ask(s, "works").value, [works[0].merged({"cancelRefundCents": 19687500}), works[1].merged({"cancelRefundCents": 10000000})], "obras")
	t.eq(L.ask(s, "next_due").value, {"at": D.at(1, 18), "phase": "construction", "items": [{"key": works[1]["id"], "mandatory": true}]}, "a que termina antes")
	t.eq(L.ask(s, "capacity").value[4], {"instanceId": aero["id"], "facilityId": L.AERO, "level": 1, "staff": 0, "engineers": 5, "fundedYouths": 0}, "vagas")
	t.eq(L.ask(s, "quote", {"instanceId": aero["id"]}).value, {"facilityId": L.AERO, "instanceId": aero["id"], "level": 1, "work": null,
			"workReason": "work_in_progress", "saleCents": null, "saleReason": "activity_in_progress"}, "em obra")
	t.eq(L.ask(s, "quote", {"facilityId": L.TRAINING}).value["workReason"], "work_in_progress", "construção em andamento")
	t.eq(L.ask(s, "quote", {"facilityId": "facility:garage"}).value["workReason"], "facility_owned", "tipo que já tem")
	t.eq(L.ask(s, "quote", {"facilityId": "facility:wind_tunnel"}).value, {"facilityId": "facility:wind_tunnel", "instanceId": null, "level": 0,
			"work": {"targetLevel": 1, "costCents": 120000000, "buildDays": 15, "completesAt": D.at(1, 18), "monthlyMaintenanceCents": 2000000},
			"workReason": null, "saleCents": null, "saleReason": null}, "construção possível")
	C.go_to(s, D.at(1, 25))
	t.eq(L.ask(s, "quote", {"instanceId": aero["id"]}).value, {"facilityId": L.AERO, "instanceId": aero["id"], "level": 2,
			"work": {"targetLevel": 3, "costCents": 52500000, "buildDays": 25, "completesAt": D.at(2, 19), "monthlyMaintenanceCents": 1800000},
			"workReason": null, "saleCents": 23625000, "saleReason": null}, "nível 2: melhorar ou vender")
	t.eq(L.ask(s, "quote", {"instanceId": L.of(s, "facility:garage")["id"]}).value["saleReason"], "below_category_minimum", "no mínimo da categoria")


## Toda recusa e todo lançamento novo têm texto nos dois idiomas.
func test_texts(t) -> void:
	for table: Dictionary in LocalizationSetup.tables().values():
		for key: String in ["economy.ledger.facility_sale", "economy.ledger.facility_cancel_refund", "facilities.reason.facility_owned", "facilities.reason.max_level", "facilities.reason.work_in_progress",
				"facilities.reason.activity_in_progress", "facilities.reason.below_category_minimum", "people.reason.capacity_occupied"]:
			t.is_true(not (table["MODULES"].get(key, "") as String).is_empty(), key)


## Vários no mesmo instante: chaves em ordem de texto (contrato do calendário).
func test_next_due_order(t) -> void:
	var s := L.career()
	E.emit(s, [["income_requested", E.charge("sponsor_income", 1000000000, "x")]])
	for type: String in L.RESEARCH:
		t.ok(L.build(s, type), type)
	var keys: Array = L.ask(s, "next_due").value["items"].map(func(i: Dictionary) -> String: return i["key"])
	var sorted := keys.duplicate()
	sorted.sort()
	t.eq([keys, keys.size()], [sorted, 7], "ordem de texto")
	var works: Array = ["facility_work:99", "facility_work:100"].map(func(id: String) -> Dictionary: return {"id": id, "completesAt": D.at(1, 16)})
	t.eq(Section.next_due({"maintenanceFrom": null, "works": works})["items"].map(func(i: Dictionary) -> String: return i["key"]),
			["facility_work:100", "facility_work:99"], "texto, não número")
	C.go_to(s, D.at(1, 16))
	t.eq(F.state(s)["facilities"].slice(4).map(func(f: Dictionary) -> String: return f["facilityId"]), L.RESEARCH, "construídas na ordem dos pedidos")


func test_production_registry(t) -> void:
	var s := M.created(M.production())
	t.eq(M.production().ids(), ["commercial", "economy", "facilities", "people", "market", "academy", "rivals", "calendar"], "ordem canônica")
	t.ok(L.build(s, L.TRAINING), "obra na composição de produção")
	for _turn in 9:
		if D.now(s) != D.at(1, 16):
			D.turn(s)
	t.eq([D.now(s), L.of(s, L.TRAINING).get("level")], [D.at(1, 16), 1], "concluída")
