extends RefCounted
## DEV-011 T14 — TD-02, cenário S2: débito reconciliado, lançamento, nível e
## alocação com responsáveis fictícios; recusa de débito desfaz tudo;
## permissão e contador de IDs (R1, B3).

const Result := preload("res://core/contracts/result.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const BUILD := {"facilityId": "facility:research_power", "costCents": 700}
const PRICED := {"facilityId": "facility:research_power", "costCents": 700, "baseCostCents": 700}


func test_debit_and_ledger(t) -> void:
	var s := M.created(M.full_registry())
	var opening := F.state(s)
	t.ok(s.execute(F.cmd("economy:post", {"referenceId": opening["team"]["id"], "amountCents": -1})), "débito de um centavo")
	var fin: Dictionary = F.state(s)["finance"]
	t.eq(fin["cashCents"], opening["finance"]["cashCents"] - 1, "saldo calculado pela sessão")
	t.eq(fin["ledger"].back(), {"entry": opening["finance"]["ledger"].size() + 1, "kind": "synthetic",
			"referenceId": opening["team"]["id"], "amountCents": -1, "season": opening["season"], "month": opening["month"],
			"day": opening["day"]}, "ordem e data impostas pela sessão")
	t.eq(fin["ledger"].slice(0, -1), opening["finance"]["ledger"], "prefixo da abertura intacto")
	var before := M.fingerprint(s)
	var cases := [
		[{"referenceId": "team:99", "amountCents": 1}, Result.NOT_FOUND, "unknown_reference"],
		[{"referenceId": "facility_instance:999", "amountCents": 1}, Result.NOT_FOUND, "unknown_reference"],
		[{"referenceId": "facility_instance:02", "amountCents": 1}, Result.NOT_FOUND, "unknown_reference"],
		[{"referenceId": opening["team"]["id"], "amountCents": 1, "kind": "Tipo livre"}, Result.INVALID_ARGUMENT, "invalid_ledger_kind"],
		[{"referenceId": opening["team"]["id"], "amountCents": 9223372036854775807}, Result.OVERFLOW, "cash_overflow"],
		[{"referenceId": opening["team"]["id"], "amountCents": 1.0}, Result.INTERNAL_ERROR, "module_outcome_invalid"],
	]
	for c in cases:
		var r: Result = s.execute(F.cmd("economy:post", c[0]))
		t.eq([r.code, r.context.get("reason")], [c[1], c[2]], "%s" % [c[0]])
	t.eq(M.fingerprint(s), before, "nada mudou")


func test_work_paid_in_the_same_transaction(t) -> void:
	var reg := M.full_registry()
	var s := M.created(reg)
	var opening := F.state(s)
	var built: Result = s.execute(F.cmd("facilities:build", BUILD))
	t.ok(built, "obra com débito aceito")
	var st := F.state(s)
	var facility: Dictionary = st["facilities"].back()
	t.eq([facility["id"], facility["facilityId"], facility["level"], facility["costCents"]],
			["facility_instance:%d" % opening["nextEntitySequence"], BUILD["facilityId"], 1, 0], "instalação nova, com custo zero na base")
	t.eq([st["nextEntitySequence"], st["finance"]["cashCents"]], [opening["nextEntitySequence"] + 1, opening["finance"]["cashCents"] - 700],
			"um ID e um débito")
	t.eq(st["finance"]["ledger"].back()["referenceId"], facility["id"], "lançamento aponta para a obra")
	t.ok(s.execute(F.cmd("facilities:upgrade", {"id": facility["id"], "level": 10, "costCents": 5})), "nível máximo do catálogo")
	t.ok(M.restore(s.capture_snapshot().value, reg), "restaura")
	t.ok(s.execute(F.cmd("economy:freeze")), "economia passa a recusar débitos")
	var before := M.fingerprint(s)
	for c in [["facilities:build", {"facilityId": "facility:research_hybrid", "costCents": 1}],
			["facilities:upgrade", {"id": facility["id"], "level": 2, "costCents": 1}]]:
		t.eq(s.execute(F.cmd(c[0], c[1])).context.get("reason"), "debit_refused", "débito recusado: %s" % c[0])
		t.eq(M.fingerprint(s), before, "obra, ID, sequência, RNG e razão desfeitos: %s" % c[0])


func test_work_without_responsible_is_not_confirmed(t) -> void:
	var s := M.created(M.registry([M.facilities()]))
	var before := M.fingerprint(s)
	var r: Result = s.execute(F.cmd("facilities:build", PRICED))
	t.eq([r.code, r.context.get("reason")], [Result.INVALID_STATE, "cost_without_debit"], "sem economy registrado")
	t.eq(M.fingerprint(s), before, "nada confirmado")
	var short := func(ctx: Dictionary, e: Dictionary) -> Result:
		return M.outcome(ctx["section"], [], [{"op": "post_ledger", "kind": "synthetic", "referenceId": e["payload"]["id"], "amountCents": -699}])
	s = M.created(M.registry([M.descriptor("economy", {"subscribes": {"facilities.work_ordered": short}}), M.facilities()]))
	t.eq(s.execute(F.cmd("facilities:build", PRICED)).context.get("reason"), "cost_without_debit", "débito de valor diferente")


func test_facility_rules(t) -> void:
	var s := M.created(M.full_registry())
	t.ok(s.execute(F.cmd("facilities:build", BUILD)), "obra")
	var st := F.state(s)
	var first: String = st["facilities"][0]["id"]
	var before := M.fingerprint(s)
	var cases := [
		["facilities:build", BUILD, "duplicate_facility"],
		["facilities:build", {"facilityId": "facility:none", "costCents": 1}, "unknown_reference"],
		["facilities:build", {"facilityId": "facility:research_hybrid", "costCents": 1, "baseCostCents": -1}, "invalid_cost"],
		["facilities:upgrade", {"id": first, "level": 0, "costCents": 1}, "facility_level_out_of_range"],
		["facilities:upgrade", {"id": first, "level": 11, "costCents": 1}, "facility_level_out_of_range"],
		["facilities:upgrade", {"id": "facility_instance:999", "level": 2, "costCents": 1}, "unknown_reference"],
		["facilities:sell", {"id": first}, "mandatory_facility"],
		["facilities:sell", {"id": "facility_instance:999"}, "unknown_reference"],
	]
	for c in cases:
		t.eq(s.execute(F.cmd(c[0], c[1])).context.get("reason"), c[2], "%s %s" % [c[0], c[1]])
	t.eq(M.fingerprint(s), before, "nada mudou")


func test_id_allocation_permission(t) -> void:
	var s := M.created(M.registry([M.economy(), M.facilities({"allocatesIds": false})]))
	var before := M.fingerprint(s)
	for c in [F.cmd("facilities:reserve"), F.cmd("facilities:build", BUILD)]:
		var r: Result = s.execute(c)
		t.eq([r.code, r.context.get("reason")], [Result.INVALID_STATE, "id_allocation_not_allowed"], "sem permissão: %s" % c.type)
	t.eq(M.fingerprint(s), before, "contador inalterado")
	var forged := func(ctx: Dictionary, c) -> Result:
		return M.outcome(ctx["section"], [], [{"op": "add_facility", "id": c.payload()["id"], "facilityId": "facility:research_power", "costCents": 0}])
	s = M.created(M.registry([M.facilities({"commands": {"facilities:forge": forged}})]))
	for id in ["facility_instance:2", "facility_instance:6", "facility_instance:999", "team:1", "x"]:
		t.eq(s.execute(F.cmd("facilities:forge", {"id": id})).context.get("reason"), "entity_id_not_allocated", "ID sem alocação: %s" % id)


## B3: ID alocado e removido deixa o contador acima do maior ID + 1.
func test_counter_after_authorized_removal(t) -> void:
	var reg := M.full_registry()
	var s := M.created(reg)
	var opening := F.state(s)
	t.ok(s.execute(F.cmd("facilities:build", BUILD)), "constrói")
	t.ok(s.execute(F.cmd("facilities:sell", {"id": F.state(s)["facilities"].back()["id"]})), "vende opcional")
	t.ok(s.execute(F.cmd("facilities:reserve")), "aloca sem usar")
	var snap: Dictionary = s.capture_snapshot().value
	t.eq([snap["payload"]["state"]["facilities"], snap["payload"]["state"]["nextEntitySequence"]],
			[opening["facilities"], opening["nextEntitySequence"] + 2], "contador acima, sem ID correspondente")
	var r := M.restore(snap, reg)
	t.ok(r, "aceito na carga")
	t.ok(r.value.execute(F.cmd("facilities:build", BUILD)), "e segue alocando")
	t.eq(F.state(r.value)["facilities"].back()["id"], "facility_instance:%d" % (opening["nextEntitySequence"] + 2), "sem reutilizar ID")
	var only_counter: Dictionary = M.created(M.registry([M.economy()])).capture_snapshot().value
	only_counter["payload"]["state"]["nextEntitySequence"] += 1
	t.eq(M.restore(only_counter, M.registry([M.economy()])).context.get("field"), "state.nextEntitySequence",
			"contador avançado sem módulo com permissão: recusado")
	t.eq(M.restore(only_counter, M.registry([M.economy()])).code, Result.INVALID_STATE, "como estado inválido")
