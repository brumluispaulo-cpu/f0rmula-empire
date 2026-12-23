extends RefCounted
## DEV-011 T04 — evento de domínio: forma, tipo não declarado, payload não
## simples e `source`/`ordinal`/`at` impostos pela transação.

const Event := preload("res://core/contracts/domain_event.gd")
const Result := preload("res://core/contracts/result.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const AT := {"season": 1, "month": 1, "day": 1}
const DECLARED := ["alpha.done"]


func test_draft(t) -> void:
	t.ok(Event.check_draft(M.event("alpha.done", {"n": 1}), DECLARED), "rascunho válido")
	var cases := [
		[null, "event_not_dictionary"], [{}, "event_shape_invalid"], [{"type": "alpha.done"}, "event_shape_invalid"],
		[M.event("alpha.other"), "event_not_declared"], [M.event("beta.done"), "event_not_declared"],
		[M.event("alpha:done"), "event_type_invalid"], [{"type": 1, "payload": {}}, "event_type_invalid"],
		[{"type": "alpha.done", "payload": []}, "event_payload_not_plain"],
		[M.event("alpha.done", {"o": RefCounted.new()}), "event_payload_not_plain"],
		[M.event("alpha.done", {"c": func() -> void: pass}), "event_payload_not_plain"],
	]
	for extra in [{"source": "beta"}, {"ordinal": 9}, {"at": AT}]:
		var d := M.event("alpha.done")
		d.merge(extra)
		cases.append([d, "event_shape_invalid"])
	for c in cases:
		t.eq(Event.check_draft(c[0], DECLARED).context.get("reason"), c[1], "%s" % [c[1]])


func test_build(t) -> void:
	var draft := M.event("alpha.done", {"list": [1]})
	var r := Event.build(draft, "alpha", 3, AT)
	t.eq(r.value, {"type": "alpha.done", "source": "alpha", "ordinal": 3, "at": AT, "payload": {"list": [1]}}, "forma exata")
	draft["payload"]["list"].append(2)
	t.eq(r.value["payload"]["list"], [1], "payload é cópia")
	t.eq(Event.build(draft, "beta", 1, AT).context.get("reason"), "event_source_mismatch", "emissor não corresponde ao tipo")
	t.eq(Event.build(draft, "alpha", 0, AT).context.get("reason"), "event_ordinal_invalid", "ordinal começa em 1")
	t.eq(Event.build(draft, "alpha", 1, {}).context.get("reason"), "event_date_invalid", "data inválida")


func test_transaction_imposes_metadata(t) -> void:
	var emit := func(ctx: Dictionary, c) -> Result:
		return M.outcome(ctx["section"], c.payload()["events"])
	var s := M.session(M.registry([M.descriptor("alpha", {"publishes": DECLARED, "commands": {"alpha:emit": emit}})]))
	var r: Result = s.execute(F.cmd("alpha:emit", {"events": [M.event("alpha.done", {"n": 1}), M.event("alpha.done", {"n": 2})]}))
	var today := F.state(s)
	var at := {"season": today["season"], "month": today["month"], "day": today["day"]}
	t.eq(r.value["events"], [{"type": "alpha.done", "source": "alpha", "ordinal": 1, "at": at, "payload": {"n": 1}},
			{"type": "alpha.done", "source": "alpha", "ordinal": 2, "at": at, "payload": {"n": 2}}], "metadados da transação")
	for forged in [{"source": "career"}, {"ordinal": 7}, {"at": AT}]:
		var d := M.event("alpha.done")
		d.merge(forged)
		var bad: Result = s.execute(F.cmd("alpha:emit", {"events": [d]}))
		t.eq([bad.code, bad.context.get("reason"), s.last_sequence()], [Result.INTERNAL_ERROR, "module_outcome_invalid", 1],
				"módulo não define %s" % [forged.keys()[0]])
	t.eq(s.execute(F.cmd("alpha:emit", {"events": [M.event("alpha.other")]})).context.get("cause"), "event_not_declared", "não declarado")
