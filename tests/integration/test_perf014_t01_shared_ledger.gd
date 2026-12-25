extends RefCounted
## PERF-014 T01 — lançamentos do razão compartilhados, somente leitura: mesmos
## bytes da cópia congelada do núcleo da DEV-011 com vários lançamentos por
## transação, nada do que sai da sessão altera o confirmado, e a meta de 1.000 ms
## no turno de 72 h com 5.000 lançamentos no razão.
##
## O trabalho é sempre o mesmo, mas a máquina às vezes fica mais lenta por alguns
## segundos. Como isso só soma tempo, vale a menor de até SAMPLES medições do turno:
## reprova se nenhuma couber na meta (PEND-DEV013-02-RELATORIO).

const Result := preload("res://core/contracts/result.gd")
const Current := preload("res://core/application/career/career_session.gd")
const Reference := preload("res://tests/fixtures/core_dev011/career_session.gd")
const CareerHandlers := preload("res://core/application/career/career_handlers.gd")
const CareerSnapshot := preload("res://core/domain/career/career_snapshot.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const LEDGER := 5000
const STEPS := 9
const ITEMS := 500
const DUE_ITEMS := 420
const TARGET_MS := 1000.0
const SAMPLES := 5


## `economy` lança na própria criação, em lote e em cascata; `audit` lê o razão
## no meio da transação, guarda o último lançamento e estraga a lista recebida.
func _registry(kept: Array = []) -> RefCounted:
	var post := func(ctx: Dictionary, amounts: Array, reference: String = "") -> Result:
		return M.outcome(ctx["section"], [M.event("economy.posted", {"n": amounts.size()})], amounts.map(func(a: int) -> Dictionary:
			return {"op": "post_ledger", "kind": "synthetic", "amountCents": a,
					"referenceId": ctx["career"]["team"]["id"] if reference == "" or a != amounts[-1] else reference}))
	var economy := M.descriptor("economy", {
		"publishes": ["economy.posted"],
		"commands": {"economy:many": func(ctx: Dictionary, c) -> Result:
			return post.call(ctx, c.payload()["amounts"], c.payload().get("lastReference", ""))},
		"subscribes": {
			"career.team_created": func(ctx: Dictionary, _e) -> Result: return post.call(ctx, [7, -3]),
			"audit.correction": func(ctx: Dictionary, e: Dictionary) -> Result: return post.call(ctx, [e["payload"]["amountCents"]])},
	})
	var audit := M.descriptor("audit", {
		"publishes": ["audit.correction"],
		"initialSection": func(_v: Dictionary) -> Result: return Result.success({"seen": 0, "last": null}),
		"validateSection": func(data: Dictionary, view: Dictionary) -> Result:
			kept.append(view["career"])
			var finance: Variant = view["career"]["finance"]
			return Result.success(null) if finance == null or data["seen"] == finance["ledger"].size() \
					else Result.failure(Result.INVALID_STATE, {"reason": "audit_out_of_date"}),
		"queries": {"audit:last": func(view: Dictionary, _q) -> Result:
			kept.append(view["career"])
			return Result.success(view["career"]["finance"]["ledger"][-1])},
		"subscribes": {"economy.posted": func(ctx: Dictionary, _e) -> Result:
			kept.append(ctx["career"])
			var ledger: Array = ctx["career"]["finance"]["ledger"]
			var last: Dictionary = ledger[-1]
			if last["amountCents"] == 13:
				return Result.failure(Result.INVALID_STATE, {"reason": "refused_after_posting"})
			ctx["section"] = {"seen": ledger.size() - (1 if last["amountCents"] == 17 else 0), "last": last}
			ledger.clear()
			return M.outcome(ctx["section"], [M.event("audit.correction", {"amountCents": 1})] if last["amountCents"] == 99 else [])},
	})
	return M.registry([economy, audit, M.calendar(), M.descriptor("idle")])


func test_same_bytes_as_the_reference_core(t) -> void:
	var pair: Array = [Current, Reference].map(func(core: GDScript) -> RefCounted:
		return core.create(F.reader(), F.rng(), F.CAREER_ID, _registry()).value)
	var many := func(amounts: Array, reference: String = "") -> RefCounted:
		return F.cmd("economy:many", {"amounts": amounts, "lastReference": reference})
	var codes: Array = []
	for c: RefCounted in [F.cmd(CareerHandlers.CMD_SET_DRAFT, F.ready_patch(F.options(pair[0]), 1)),
			F.cmd(CareerHandlers.CMD_CONFIRM_CREATION), many.call([5]), many.call([5, -5, 1, 0]), many.call([2, 99]),
			many.call([4, 3], "team:99"), many.call([1, 13]), many.call([9223372036854775807]), many.call([1, 17]),
			F.cmd("calendar:advance", {"date": {"season": 1, "month": 2, "day": 3}}), many.call([8, 99]), many.call([6])]:
		var seen: Array = pair.map(func(s: RefCounted) -> PackedByteArray:
			var r: Result = s.execute(c)
			var last: Variant = s.query(F.qry("audit:last")).value if F.state(s)["finance"] != null else null
			return var_to_bytes([r.code, r.context, r.value, last, s.last_sequence(), F.state(s), s.capture_snapshot().value]))
		t.is_true(seen[0] == seen[1], "mesmos bytes: comando %d" % codes.size())
		codes.append(bytes_to_var(seen[0])[0])
	t.eq(codes, ["OK", "OK", "OK", "OK", "OK", Result.NOT_FOUND, Result.INVALID_STATE, Result.OVERFLOW, Result.INVALID_STATE, "OK", "OK", "OK"],
			"aceitos, recusados no meio, depois de lançar e na validação")


func test_received_ledger_never_reaches_the_confirmed_state(t) -> void:
	var kept: Array = []
	var s := M.created(_registry(kept))
	var r: Result = s.execute(F.cmd("economy:many", {"amounts": [5, 6]}))
	t.ok(r, "lote")
	t.ok_value(s.query(F.qry("audit:last")), F.state(s)["finance"]["ledger"][-1], "consulta")
	kept.append(r.value["state"])
	var confirmed: Array = s._app._state["career"]["finance"]["ledger"]
	var before := M.fingerprint(s)
	var shared := 0
	for career: Dictionary in kept:
		if career["finance"] == null:
			continue
		var ledger: Array = career["finance"]["ledger"]
		shared += ledger.filter(func(e: Dictionary) -> bool: return e.is_read_only()).size()
		for entry: Dictionary in ledger:
			if not entry.is_read_only():
				t.is_false(confirmed.any(func(known: Dictionary) -> bool: return is_same(known, entry)), "lançamento livre é cópia")
				entry["amountCents"] = 1000
		career["finance"]["cashCents"] = 0
		career["team"]["name"] = "Outra"
		(career["facilities"] as Array)[0]["level"] = 5
		ledger.append({})
		ledger.clear()
	t.is_true(shared > 0, "lançamentos compartilhados: %d" % shared)
	t.eq(M.fingerprint(s), before, "o resto é cópia livre; nada chega ao confirmado")
	for free: Dictionary in [F.state(s), s.capture_snapshot().value["payload"]["state"]]:
		t.is_false(free["finance"]["ledger"][-1].is_read_only(), "consulta e snapshot continuam livres")


## Lista ainda aberta (estado novo, carga): tudo é copiado e nada é travado.
func test_open_ledger_is_copied(t) -> void:
	var career := F.state(M.created(M.production()))
	var view := CareerSnapshot.career_view(career)
	t.is_true(var_to_bytes(view) == var_to_bytes(career), "mesmos bytes, na mesma ordem")
	t.is_false(is_same(view["finance"]["ledger"][0], career["finance"]["ledger"][0]), "lançamento copiado")
	t.is_false(career["finance"]["ledger"][0].is_read_only(), "original não travado")
	var draft := F.state(M.session(M.production()))
	t.eq(CareerSnapshot.career_view(draft), draft, "rascunho, sem finanças")


func test_turn_with_a_large_ledger(t) -> void:
	var best := INF
	for n in SAMPLES:
		best = minf(best, _measure(t, n + 1))
		if best <= TARGET_MS:
			break  # as seguintes não mudariam o resultado
	t.is_true(best <= TARGET_MS, "menor de até %d medições: turno %.0f ms (meta %.0f)" % [SAMPLES, best, TARGET_MS])


## O mesmo turno numa carreira nova, preparada fora do tempo medido.
func _measure(t, sample: int) -> float:
	var s := _loaded_career()
	t.eq(F.state(s)["finance"]["ledger"].size() >= LEDGER, true, "razão com %d lançamentos ou mais" % LEDGER)
	var begin := Time.get_ticks_usec()
	var r := D.turn(s)
	var spent := (Time.get_ticks_usec() - begin) / 1000.0
	t.eq([r.is_ok, r.value["steps"].size()], [true, STEPS], "turno de %d passos" % STEPS)
	print("[perf014] razão %d, %d itens na seção, %d passos, medição %d: turno %.0f ms" % [LEDGER, ITEMS, STEPS, sample, spent])
	return spent


## 5.000 lançamentos e 500 itens guardados, 420 deles vencendo em 9 passos.
static func _loaded_career() -> RefCounted:
	var items: Array = []
	for n in ITEMS:
		items.append(D.item(D.at(1, 2, n % STEPS) if n < DUE_ITEMS else D.at(6, 1), "payroll", "item%03d" % n))
	var charge := func(n: int) -> Array:
		var out: Array = []
		for i in n:
			out.append(M.event("staff.charge", {"amountCents": 1}))
		return out
	var staff := D.owner("staff", items,
			func(ctx: Dictionary, keys: Array, _e) -> Result: return M.outcome(ctx["section"], charge.call(keys.size())),
			{"publishes": ["staff.charge"], "commands": {"staff:fill": func(ctx: Dictionary, c) -> Result:
				return M.outcome(ctx["section"], charge.call(c.payload()["n"]))}})
	var s := D.career([D.economy(["staff.charge"], 100000), staff])
	for i in LEDGER / 1000:
		s.execute(F.cmd("staff:fill", {"n": 1000}))
	return s
