extends RefCounted
## DEV-013 T03, T05, T06, T07, T08, T11 e T14 — passo do calendário: limite,
## itens na mesma posição, cascata entre fases, agendamento, abertura e
## defeitos de módulo.

const Result := preload("res://core/contracts/result.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")


func _types(r: Result) -> Array:
	return r.value["events"].map(func(e: Dictionary) -> String: return e["type"])


# --- T03 ------------------------------------------------------------------

func test_t03_step_to_limit(t) -> void:
	var s := D.career([D.owner("alpha", [D.item(D.at(1, 3, 5), "notice", "a")])])
	var r := D.step(s, D.at(1, 2, 7))
	t.ok(r, "passo sem item até o limite")
	t.eq(_types(r), ["calendar.stepped"], "só o resultado do passo")
	t.eq(r.value["events"][0]["payload"], {"reached": D.at(1, 2, 7), "phase": null, "items": [], "mandatoryHit": false}, "payload")
	t.eq(D.position(s), {"instant": D.at(1, 2, 7), "phase": ""}, "posição no limite")
	t.eq(F.state(s)["day"], 2, "data no estado-base")
	r = D.step(s, D.at(1, 4))
	t.eq(_types(r), ["calendar.due", "calendar.stepped"], "item antes do limite")
	t.eq(r.value["events"][0]["payload"], {"at": D.at(1, 3, 5), "phase": "notice",
			"items": [{"module": "alpha", "key": "a", "mandatory": false}]}, "vencimento")
	t.eq(D.position(s), {"instant": D.at(1, 3, 5), "phase": "notice"}, "para no item, com a fase gravada pelo nome")
	t.eq(D.section(s, "calendar"), {"hour": 5, "phase": "notice"}, "hora e fase na seção")
	var before: Dictionary = s.capture_snapshot().value["payload"]["modules"]
	t.ok(D.step(s, D.at(1, 3, 5)), "limite igual a agora, sem pendência")
	t.eq(s.capture_snapshot().value["payload"]["modules"], before, "não muda a posição nem reabre a fase")


func test_t03_limits_refused(t) -> void:
	var s := D.career([])
	t.ok(D.move_to(s, D.at(1, 5, 5)), "avança")
	var before := M.fingerprint(s)
	for c in [[D.at(1, 5, 4), "limit_in_past"], [D.at(1, 4), "limit_in_past"], [D.at(1, 1, 0, 2), "season_turn_not_available"]]:
		var r := D.step(s, c[0])
		t.fails(r, Result.INVALID_STATE, "limite %s" % [c[0]])
		t.eq(r.context.get("reason"), c[1], "motivo")
	for bad: Variant in [null, {}, {"season": 1, "month": 1, "day": 6}, D.at(2, 29), D.at(1, 6, 24)]:
		t.fails(D.step(s, bad), Result.INVALID_ARGUMENT, "limite malformado: %s" % [bad])
	t.fails(s.execute(F.cmd(D.STEP, {})), Result.INVALID_ARGUMENT, "sem limite")
	t.fails(s.execute(F.cmd(D.STEP, {"limit": D.at(1, 6), "hours": 1})), Result.INVALID_ARGUMENT, "chave extra")
	t.eq(M.fingerprint(s), before, "nada mudou")


# --- T05 ------------------------------------------------------------------

func test_t05_same_position(t) -> void:
	var when := D.at(1, 2)
	var s := D.career([
		D.owner("alpha", [D.item(when, "notice", "b", true), D.item(when, "notice", "a")]),
		D.owner("beta", [D.item(when, "notice", "a")]),
		D.owner("gamma", [D.item(when, "payroll", "a"), D.item(D.at(1, 2, 1), "income", "z")])])
	var r := D.turn(s)
	t.eq(D.trace(r.value["steps"]), ["payroll:gamma/a", "notice:alpha/a,alpha/b,beta/a"], "todos, uma vez, em ordem canônica e de chave")
	t.eq(r.value["steps"][1]["items"][1], {"module": "alpha", "key": "b", "mandatory": true}, "aviso e obrigatório na mesma posição")
	t.eq([r.value["stoppedBy"], r.value["to"]], ["mandatory", when], "o obrigatório não se perde atrás do aviso")
	t.eq([D.section(s, "alpha")["done"], D.section(s, "beta")["done"], D.section(s, "gamma")["done"]], [["a", "b"], ["a"], ["a"]],
			"chave igual em módulos diferentes não se confunde")


func test_t05_all_phases_in_order(t) -> void:
	var when := D.at(1, 2)
	var modules: Array = []
	for id in ["alpha", "beta", "gamma"]:
		var items := SimInstant.PHASES.map(func(p: String) -> Dictionary: return D.item(when, p, p))
		items.reverse()
		modules.append(D.owner(id, items))
	var s := D.career(modules)
	var expected := SimInstant.PHASES.map(func(p: String) -> String: return "%s:alpha/%s,beta/%s,gamma/%s" % [p, p, p, p])
	t.eq(D.trace(D.turn(s, 24).value["steps"]), expected, "sete fases, três módulos, um passo por fase")
	for id in ["alpha", "beta", "gamma"]:
		t.eq(D.section(s, id)["done"], Array(SimInstant.PHASES), "%s processou cada item uma vez" % id)


## Receita e folha de mesmo valor no mesmo instante, com saldo 0.
func test_t05_income_before_payroll(t) -> void:
	for c in [["income", [], "limit"], ["maintenance", ["overdue"], "mandatory"]]:
		var pay := func(ctx: Dictionary, _keys: Array, _e) -> Result:
			return M.outcome(ctx["section"], [M.event("people.charge", {"amountCents": 100})])
		var receive := func(ctx: Dictionary, _keys: Array, _e) -> Result:
			return M.outcome(ctx["section"], [M.event("commercial.receive", {"amountCents": 100})])
		var s := D.career([D.economy(["people.charge", "commercial.receive"]),
			D.owner("commercial", [D.item(D.at(1, 2), c[0], "tv")], receive, {"publishes": ["commercial.receive"]}),
			D.owner("people", [D.item(D.at(1, 2), "payroll", "salaries")], pay, {"publishes": ["people.charge"]})])
		var r := D.turn(s, 48)
		t.eq([D.section(s, "economy")["done"], D.section(s, "economy")["balance"], r.value["stoppedBy"]], [c[1], 0, c[2]],
				"receita em %s" % c[0])


# --- T06 ------------------------------------------------------------------

func test_t06_cascade_ends_before_next_phase(t) -> void:
	var pay := func(ctx: Dictionary, _keys: Array, _e) -> Result:
		return M.outcome(ctx["section"], [M.event("people.charge", {"amountCents": 100})])
	var decide := func(ctx: Dictionary, _keys: Array, _e) -> Result:
		ctx["section"]["cashSeen"] = ctx["ask"].call("economy:cash", {}).value["cashCents"]
		return M.outcome(ctx["section"])
	var s := D.career([D.economy(["people.charge"]),
		D.owner("people", [D.item(D.at(1, 2), "payroll", "salaries")], pay, {"publishes": ["people.charge"]}),
		D.owner("rivals", [D.item(D.at(1, 2), "monthly_decision", "plan")], decide, {"dependsOn": ["economy"]})])
	var opening: int = F.state(s)["finance"]["cashCents"]
	t.ok(D.turn(s, 24), "turno")
	t.eq(F.state(s)["finance"]["cashCents"], opening - 100, "folha debitada")
	t.eq(D.section(s, "rivals")["cashSeen"], opening - 100, "a decisão mensal já vê o débito da folha")
	t.eq(F.state(s)["finance"]["ledger"][-1]["day"], 2, "lançamento na data do vencimento")


# --- T07 e T14 --------------------------------------------------------------

func test_t07_mandatory_created_while_processing(t) -> void:
	var extend := func(ctx: Dictionary, keys: Array, _e) -> Result:
		if keys != ["salaries"]:
			return M.outcome(ctx["section"])
		return D.schedule(ctx, D.item(ctx["time"].now_instant().value, "notice", "overdue", true))
	var s := D.career([D.owner("people", [D.item(D.at(1, 2, 3), "payroll", "salaries")], extend)])
	var r := D.turn(s)
	t.eq(D.trace(r.value["steps"]), ["payroll:people/salaries", "notice:people/overdue"], "fase posterior do mesmo instante")
	t.eq([r.value["stoppedBy"], r.value["to"]], ["mandatory", D.at(1, 2, 3)], "e o turno para nele")


## N3: quem segue a regra é recusado na origem; `due_in_past` só pega quem a ignora.
func test_t07_past_phase_while_processing(t) -> void:
	var late := func(ctx: Dictionary, keys: Array, _e) -> Result:
		if keys != ["salaries"]:
			return M.outcome(ctx["section"])
		return D.schedule(ctx, D.item(ctx["time"].now_instant().value, "income", "late"))
	var s := D.career([D.owner("people", [D.item(D.at(1, 2), "payroll", "salaries")], late)])
	var before := M.fingerprint(s)
	var r := D.turn(s)
	t.fails(r, Result.INTERNAL_ERROR, "agendamento no passado durante o processamento")
	t.eq([r.context["reason"], r.context["cause"]["context"]["reason"]], ["due_processing_refused", "schedule_in_past"], "motivo e causa")
	t.eq(M.fingerprint(s), before, "transação desfeita")

	var careless := func(ctx: Dictionary, keys: Array, _e) -> Result:
		if keys == ["salaries"]:
			ctx["section"]["items"].append(D.item(ctx["time"].now_instant().value, "income", "late"))
		return M.outcome(ctx["section"])
	s = D.career([D.owner("people", [D.item(D.at(1, 2), "payroll", "salaries")], careless)])
	r = D.turn(s)
	t.fails(r, Result.INTERNAL_ERROR, "módulo que ignora a regra")
	t.eq([r.context["reason"], r.context["module"], r.context["turn"]["to"]], ["due_in_past", "people", D.at(1, 2)], "defesa no passo seguinte")


func test_t14_command_after_stop(t) -> void:
	for mandatory in [true, false]:
		var s := D.career([D.owner("people", [D.item(D.at(1, 2), "notice", "offer", mandatory)])])
		var r := D.turn(s, 24)
		t.eq([r.value["stoppedBy"], D.position(s)["phase"]], ["mandatory" if mandatory else "limit", "notice"], "parada com fase processada")
		var before := M.fingerprint(s)
		for phase in ["payroll", "notice"]:
			var refused: Result = s.execute(F.cmd("people:add", D.item(D.at(1, 2), phase, "reply")))
			t.fails(refused, Result.INVALID_STATE, "agora, fase %s" % phase)
			t.eq(refused.context.get("reason"), "schedule_in_past", "motivo")
		t.eq(M.fingerprint(s), before, "recusado antes de confirmar")
		t.ok(s.execute(F.cmd("people:add", D.item(D.at(1, 2, 1), "income", "reply"))), "na hora seguinte pode")
		r = D.turn(s)
		t.eq([r.value["to"], D.section(s, "people")["done"]], [D.at(1, 5), ["offer", "reply"]], "o turno seguinte avança")


## Assinante e cascata enxergam a posição já atualizada pelo passo.
func test_t14_position_in_subscriber_and_cascade(t) -> void:
	var tell := func(ctx: Dictionary, _keys: Array, _e) -> Result:
		ctx["section"]["seen"] = ctx["time"].position().value
		return M.outcome(ctx["section"], [M.event("people.told")])
	var listen := func(ctx: Dictionary, _e) -> Result:
		ctx["section"]["seen"] = ctx["time"].position().value
		var refused := D.schedule(ctx, D.item(ctx["time"].now_instant().value, "installment", "late"))
		ctx["section"]["refused"] = refused.context.get("reason", "")
		return D.schedule(ctx, D.item(ctx["time"].now_instant().value, "construction", "next"))
	var s := D.career([D.owner("beta", [], Callable(), {"subscribes": {"people.told": listen}}),
		D.owner("people", [D.item(D.at(1, 2, 4), "installment", "x")], tell, {"publishes": ["people.told"]})])
	t.ok(D.step(s, D.at(1, 3)), "um passo")
	var expected := {"instant": D.at(1, 2, 4), "phase": "installment"}
	t.eq(D.position(s), expected, "calendar:now")
	t.eq(D.section(s, "people")["seen"], expected, "position() do assinante")
	t.eq([D.section(s, "beta")["seen"], D.section(s, "beta")["refused"]], [expected, "schedule_in_past"], "position() na cascata")
	t.eq(D.trace(D.turn(s, 1).value["steps"]), ["construction:beta/next"], "item da cascata entregue na fase posterior")


# --- T08 ------------------------------------------------------------------

func test_t08_opening_instant(t) -> void:
	var open := func(ctx: Dictionary, _e) -> Result: return D.schedule(ctx, D.item(ctx["time"].now_instant().value, "income", "opening"))
	var s := D.career([D.owner("commercial", [], Callable(), {"subscribes": {"career.team_created": open}})])
	var r := D.turn(s, 1)
	t.eq(D.trace(r.value["steps"]), ["income:commercial/opening"], "item criado na abertura é entregue")
	t.eq(r.value["steps"][0]["reached"], D.at(1, 1), "em 1/1 0h")


## Save sem as seções: `initialSection` só conhece a data e agenda do dia seguinte em diante.
func test_t08_previous_save(t) -> void:
	var old: Dictionary = M.created(null).capture_snapshot().value
	var next_day := func(view: Dictionary) -> Result:
		var tomorrow := SimInstant.add_hours(SimInstant.at_hour(view["career"], 0), SimInstant.HOURS_PER_DAY)
		return Result.success({"items": [D.item(tomorrow, "payroll", "first")], "done": []})
	var restored := M.restore(old, D.registry([D.owner("people", [], Callable(), {"initialSection": next_day})]))
	t.ok(restored, "save anterior abre")
	var s: RefCounted = restored.value
	t.eq(D.position(s), {"instant": D.at(1, 1), "phase": ""}, "0h da data, antes da primeira fase")
	var r := D.turn(s)
	t.eq([r.value["steps"].size(), r.value["steps"][0]["reached"]], [1, D.at(1, 2)], "vence no dia seguinte")


# --- T11 e T15 --------------------------------------------------------------

func test_t11_broken_next_due(t) -> void:
	var good := {"at": D.at(1, 2), "phase": "notice", "items": [{"key": "a", "mandatory": false}]}
	var cases := {
		"race_weekend": ["phase_blocked", {"phase": "race_weekend"}], "session": ["phase_blocked", {"phase": "session"}],
		"transport": ["phase_blocked", {"phase": "transport"}], "fase desconhecida": ["next_due_invalid", {"phase": "outra"}],
		"fase vazia": ["next_due_invalid", {"phase": ""}], "instante inválido": ["next_due_invalid", {"at": D.at(2, 30)}],
		"sem itens": ["next_due_invalid", {"items": []}], "item sem chave": ["next_due_invalid", {"items": [{"mandatory": true}]}],
		"chave vazia": ["next_due_invalid", {"items": [{"key": "", "mandatory": true}]}],
		"chave repetida": ["next_due_invalid", {"items": [{"key": "a", "mandatory": true}, {"key": "a", "mandatory": false}]}],
		"fora de ordem": ["next_due_invalid", {"items": [{"key": "b", "mandatory": true}, {"key": "a", "mandatory": false}]}],
		"campo extra": ["next_due_invalid", {"extra": 1}], "agora": ["due_in_past", {"at": D.at(1, 1, 5)}],
		"passado": ["due_in_past", {"at": D.at(1, 1, 4)}],
	}
	for name: String in cases:
		var answer := good.duplicate(true)
		answer.merge(cases[name][1], true)
		var s := D.career([D.owner("alpha", [D.item(D.at(1, 1, 5), "notice", "a")], Callable(), {"queries": {"alpha:next_due":
				func(view: Dictionary, q) -> Result: return D.next_due(view, q) if view["section"]["done"].is_empty() else Result.success(answer)}})])
		t.ok(D.step(s, D.at(1, 1, 5)), "posição 1/1 5h, fase notice")
		var before := M.fingerprint(s)
		var r := D.step(s, D.at(1, 3))
		t.fails(r, Result.INTERNAL_ERROR, name)
		t.eq([r.context.get("reason"), r.context.get("module")], [cases[name][0], "alpha"], "motivo: %s" % name)
		t.eq(M.fingerprint(s), before, "estado intacto: %s" % name)


func test_t11_next_due_missing_or_failing(t) -> void:
	for query: Callable in [Callable(), func(_v, _q) -> Result: return Result.failure(Result.INVALID_STATE, {"reason": "broken"}),
			func(_v, _q) -> Variant: return null]:
		var d := M.descriptor("alpha", {} if query.is_null() else {"queries": {"alpha:next_due": query}})
		var s := M.created(D.registry([d], ["alpha"]))
		var r := D.step(s, D.at(1, 2))
		t.fails(r, Result.INTERNAL_ERROR, "consulta ausente ou com falha")
		t.eq(r.context.get("reason"), "next_due_failed", "motivo")


func test_t15_calendar_without_now(t) -> void:
	var mute := M.calendar()
	(mute["queries"] as Dictionary).erase("calendar:now")
	var cases := {"calendar_now_missing": mute}
	var wrong := {
		"data diferente": SimInstant.position(D.at(1, 9), ""), "forma": {"instant": D.at(1, 1)}, "fase": SimInstant.position(D.at(1, 1), "outra")}
	for name: String in wrong:
		cases[name] = M.descriptor("calendar", {"queries": {"calendar:now": func(_v, _q) -> Result: return Result.success(wrong[name])}})
	for name: String in cases:
		var ping := {"commands": {"alpha:ping": func(ctx: Dictionary, _c) -> Result: return M.outcome(ctx["section"])}}
		var s := M.session(M.registry([M.descriptor("alpha", ping), cases[name]]))
		var before := M.fingerprint(s)
		var r: Result = s.execute(F.cmd("alpha:ping"))
		t.fails(r, Result.INTERNAL_ERROR, "calendar defeituoso: %s" % name)
		t.eq([r.context.get("reason"), r.context.get("module")],
				["calendar_now_missing" if name == "calendar_now_missing" else "calendar_now_invalid", "calendar"], "motivo")
		t.eq(M.fingerprint(s), before, "estado intacto")
