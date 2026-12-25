extends RefCounted
## DEV-011 T13 — TD-01, cenário S1: com responsáveis fictícios, avançar um dia
## e variar reputação e categoria; porta de tempo, consulta e ida e volta.
## Recusas: rascunho, data inválida ou regressiva, categoria inexistente,
## reputação fora da regra e autor sem responsabilidade.

const Result := preload("res://core/contracts/result.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")


func _next_day(s: RefCounted) -> Dictionary:
	var st := F.state(s)
	return {"season": st["season"], "month": st["month"], "day": st["day"] + 1}


func test_advance_reputation_category(t) -> void:
	var clock: Array = []
	var watch := func(ctx: Dictionary, e: Dictionary) -> Result:
		clock.append([ctx["time"].now().value, e["at"]])
		return M.outcome(ctx["section"])
	var reg := M.registry(M.responsible() + [M.descriptor("watcher", {"subscribes": {"calendar.day_advanced": watch}})], M.owners())
	var s := M.created(reg)
	var opening := F.state(s)
	var next := _next_day(s)
	t.ok(s.execute(F.cmd("calendar:advance", {"date": next})), "um dia")
	t.eq(clock, [[next, next]], "porta de tempo e evento já na data nova")
	t.eq(s.query(F.qry("calendar:today")).value, next, "consulta lê a mesma data")
	t.ok(s.execute(F.cmd("commercial:set_reputation", {"reputation": 0})), "reputação 0")
	t.ok(s.execute(F.cmd("commercial:set_reputation", {"reputation": 1000})), "reputação 100,0")
	var category := M.other_category(opening["categoryId"])
	t.ok(s.execute(F.cmd(M.SEASON + ":move", {"categoryId": category})), "categoria válida")
	var now := F.state(s)
	t.eq([now["day"], now["reputation"], now["categoryId"]], [next["day"], 1000, category], "valores correntes")
	t.eq(now["team"], opening["team"], "categoria de fundação e termos não mudam")
	var snap: Dictionary = s.capture_snapshot().value
	t.eq(snap["payload"]["creation"], opening, "prova continua a abertura")
	var r := M.restore(snap, reg)
	t.ok(r, "ida e volta")
	t.eq(r.value.capture_snapshot().value, snap, "idêntico")


func test_refusals(t) -> void:
	var reg := M.full_registry()
	var draft := M.session(reg)
	var today := F.state(draft)
	var refused := {
		"data": ["calendar:advance", {"date": {"season": today["season"], "month": today["month"], "day": today["day"] + 1}}],
		"reputação": ["commercial:set_reputation", {"reputation": 200}],
		"categoria": [M.SEASON + ":move", {"categoryId": "category:f2000"}],
		"ID": ["facilities:reserve", {}],
	}
	var before := M.fingerprint(draft)
	for name: String in refused:
		t.eq(draft.execute(F.cmd(refused[name][0], refused[name][1])).context.get("reason"), "career_not_created", "rascunho: %s" % name)
	t.eq(M.fingerprint(draft), before, "rascunho intacto")
	var s := M.created(reg)
	t.ok(s.execute(F.cmd("calendar:advance", {"date": _next_day(s)})), "avança")
	before = M.fingerprint(s)
	var cases := [
		["calendar:advance", {"date": {"season": 1, "month": 2, "day": 29}}, "invalid_date"],
		["calendar:advance", {"date": {"season": 1, "month": 1}}, "invalid_date_shape"],
		["calendar:advance", {"date": {"season": today["season"], "month": today["month"], "day": today["day"]}}, "date_regressed"],
		["commercial:set_reputation", {"reputation": 1001}, "reputation_out_of_range"],
		["commercial:set_reputation", {"reputation": -1}, "reputation_out_of_range"],
		["commercial:set_reputation", {"reputation": 500.0}, "module_outcome_invalid"],
		[M.SEASON + ":move", {"categoryId": "category:f9"}, "unknown_reference"],
	]
	for c in cases:
		t.eq(s.execute(F.cmd(c[0], c[1])).context.get("reason"), c[2], "%s %s" % [c[0], c[1]])
	t.eq(M.fingerprint(s), before, "nada mudou")


## R2: com a associação de produção, nenhum módulo muda a categoria.
func test_category_has_no_owner_in_production(t) -> void:
	var s := M.created(M.registry(M.responsible()))
	var r: Result = s.execute(F.cmd(M.SEASON + ":move", {"categoryId": M.other_category(F.state(s)["categoryId"])}))
	t.eq([r.code, r.context.get("cause")], [Result.INTERNAL_ERROR, "op_not_authorized"], "sem responsável aprovado")


## Cada pedido só é aceito do responsável pelo campo.
func test_every_op_refuses_other_authors(t) -> void:
	var ops := {
		"advance_date": {"op": "advance_date", "date": {"season": 2, "month": 1, "day": 1}},
		"set_category": {"op": "set_category", "categoryId": "category:f2000"},
		"set_reputation": {"op": "set_reputation", "reputation": 110},
		"post_ledger": {"op": "post_ledger", "kind": "synthetic", "referenceId": "team:1", "amountCents": 1},
		"add_facility": {"op": "add_facility", "id": "facility_instance:6", "facilityId": "facility:research_power", "costCents": 0},
		"remove_facility": {"op": "remove_facility", "id": "facility_instance:2"},
		"set_facility_level": {"op": "set_facility_level", "id": "facility_instance:2", "level": 2, "costCents": 0},
	}
	var send := func(ctx: Dictionary, c) -> Result:
		return M.outcome(ctx["section"], [], [c.payload()["op"]])
	var s := M.created(M.registry(M.responsible() + [M.descriptor("intruder", {"commands": {"intruder:send": send}})], M.owners()))
	var before := M.fingerprint(s)
	for name: String in ops:
		var r: Result = s.execute(F.cmd("intruder:send", {"op": ops[name]}))
		t.eq([r.code, r.context.get("reason"), r.context.get("cause")], [Result.INTERNAL_ERROR, "module_outcome_invalid", "op_not_authorized"], name)
	var malformed: Array = [{"op": "replace_base", "career": {}}, {"op": 1}, {}, 7, {"op": "set_reputation"},
			{"op": "set_reputation", "reputation": 110, "author": "commercial"}, {"op": "set_reputation", "reputation": "110"}]
	for op: Variant in malformed:
		t.eq(s.execute(F.cmd("intruder:send", {"op": op})).context.get("reason"), "module_outcome_invalid", "malformado: %s" % [op])
	t.eq(M.fingerprint(s), before, "nada mudou")
