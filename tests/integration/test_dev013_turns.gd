extends RefCounted
## DEV-013 T04, T09, T10, T11 e T12 — turno de até 72 h, fronteiras de mês e de
## temporada, salvar e carregar, replay, falhas de passo e saves anteriores.

const Composition := preload("res://ui/composition/career_composition.gd")
const Result := preload("res://core/contracts/result.gd")
const TurnService := preload("res://core/application/time/turn_service.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Probe := preload("res://tests/fixtures/career/probe_random_source.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const Saves := preload("res://tests/fixtures/modules/legacy_saves.gd")
const RivalsSection := preload("res://core/domain/rivals/rivals_section.gd")
const MarketSection := preload("res://core/domain/market/market_section.gd")


func _summary(r: Result) -> Array:
	return [r.value["from"], r.value["to"], r.value["stoppedBy"], D.trace(r.value["steps"])] if r.is_ok else [r.code, r.context]


# --- T04 ------------------------------------------------------------------

func test_t04_empty_turns(t) -> void:
	var s := D.career([])
	t.eq(_summary(D.turn(s)), [D.at(1, 1), D.at(1, 4), "limit", []], "72 h exatas")
	t.eq(_summary(D.turn(s, 1)), [D.at(1, 4), D.at(1, 4, 1), "limit", []], "1 h")
	t.ok(D.move_to(s, D.at(2, 27, 12)), "fim de fevereiro")
	t.eq(_summary(TurnService.new(s).advance()), [D.at(2, 27, 12), D.at(3, 2, 12), "limit", []], "72 h é o padrão e atravessa 28/2")
	t.eq([F.state(s)["month"], F.state(s)["day"]], [3, 2], "data do estado-base")


func test_t04_stops_at_first_mandatory(t) -> void:
	var items := [D.item(D.at(1, 1, 9), "notice", "n1"), D.item(D.at(1, 2, 6), "installment", "m1", true),
		D.item(D.at(1, 2, 6), "notice", "n2"), D.item(D.at(1, 2, 6), "income", "n0"), D.item(D.at(1, 2, 7), "income", "n3"),
		D.item(D.at(1, 3), "payroll", "m2", true)]
	var s := D.career([D.owner("alpha", items)])
	t.eq(_summary(D.turn(s)), [D.at(1, 1), D.at(1, 2, 6), "mandatory",
			["notice:alpha/n1", "income:alpha/n0", "installment:alpha/m1", "notice:alpha/n2"]],
			"não obrigatórios atravessados; fases do instante concluídas; nada depois dele")
	t.eq(_summary(D.turn(s, 1)), [D.at(1, 2, 6), D.at(1, 2, 7), "limit", ["income:alpha/n3"]], "turno novo, item no limite processado")
	t.eq(_summary(D.turn(s, 17)), [D.at(1, 2, 7), D.at(1, 3), "mandatory", ["payroll:alpha/m2"]], "obrigatório no limite")
	t.eq(_summary(D.turn(s)), [D.at(1, 3), D.at(1, 6), "limit", []], "72 h novas depois da parada")


func test_t04_invalid_hours(t) -> void:
	var s := D.career([])
	var before := M.fingerprint(s)
	for hours: Variant in [0, -1, 73, 1000, 1.0, "72", null]:
		var r := D.turn(s, hours)
		t.fails(r, Result.INVALID_ARGUMENT, "horas %s" % [hours])
		t.eq(r.context.get("reason"), "invalid_hours", "motivo")
	t.eq(M.fingerprint(s), before, "nenhum passo")


# --- T09 ------------------------------------------------------------------

## Um item no dia 1 às 0h de cada mês e um no último dia às 23h: nenhum pulado.
func test_t09_every_month_boundary(t) -> void:
	var items: Array = []
	var expected: Array = []
	for month in range(1, 13):
		if month > 1:
			items.append(D.item(D.at(month, 1), "payroll", "first%02d" % month))
			expected.append("first%02d" % month)
		items.append(D.item(D.at(month, [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][month - 1], 23), "notice", "last%02d" % month))
		expected.append("last%02d" % month)
	items.reverse()
	var s := D.career([D.owner("alpha", items)])
	var turns := 0
	var r: Result = null
	while turns < 200 and D.now(s) != D.at(12, 31, 23):
		r = D.turn(s, 71)
		turns += 1
	t.eq(D.section(s, "alpha")["done"], expected, "todos, uma vez, em ordem")
	t.eq([r.value["stoppedBy"], turns], ["season_end", 124], "8.759 h em turnos de 71 h")


func test_t09_season_end(t) -> void:
	var s := D.career([D.owner("alpha", [D.item(D.at(12, 31, 23), "income", "a"), D.item(D.at(12, 31, 23), "payroll", "b", true),
		D.item(D.at(12, 31, 23), "notice", "c"), D.item(D.at(1, 1, 0, 2), "income", "next")])])
	t.ok(D.move_to(s, D.at(12, 30, 12)), "30/12 12h")
	var r := D.turn(s)
	t.eq(_summary(r), [D.at(12, 30, 12), D.at(12, 31, 23), "season_end", ["income:alpha/a", "payroll:alpha/b", "notice:alpha/c"]],
			"limite cortado; todas as fases antes da parada")
	t.eq(r.value["steps"].map(func(p: Dictionary) -> bool: return p["mandatoryHit"]), [false, true, false], "o obrigatório aparece nos passos")
	t.eq(_summary(D.turn(s, 1)), [D.at(12, 31, 23), D.at(12, 31, 23), "season_end", []], "turno iniciado na fronteira")
	t.eq(D.section(s, "alpha")["items"], [D.item(D.at(1, 1, 0, 2), "income", "next")], "item da temporada 2 fica à espera")
	var before := M.fingerprint(s)
	var beyond := D.step(s, D.at(1, 1, 0, 2))
	t.fails(beyond, Result.INVALID_STATE, "o comando recusa a temporada seguinte")
	t.eq([beyond.context.get("reason"), F.state(s)["season"]], ["season_turn_not_available", 1], "motivo")
	t.eq(M.fingerprint(s), before, "sem alterar o estado")


# --- T10 ------------------------------------------------------------------

func _busy_modules() -> Array:
	var items: Array = []
	for n in 60:
		items.append(D.item(D.at(1, 2 + n / 6, (n * 5) % 24), ["income", "payroll", "notice"][n % 3], "k%02d" % n, n % 7 == 0))
	return [D.owner("alpha", items), D.owner("beta", items.slice(10, 40))]


func _run(s: RefCounted, turns: int) -> Array:
	var out: Array = []
	for n in turns:
		out.append(_summary(D.turn(s, 1 + (n * 31) % 72)))
	return out


func test_t10_save_after_stop_through_slots(t) -> void:
	var reg := D.registry(_busy_modules())
	var a := M.created(reg)
	var stop := D.turn(a)
	t.eq(stop.value["stoppedBy"], "mandatory", "parada no meio dos vencimentos")
	var lab := Lab.open(reg)
	t.ok(lab.store.write_snapshot("slot:1", a.capture_snapshot().value), "salva")
	var b: RefCounted = Composition.open(lab.store.load_slot("slot:1").value["validated"], reg).value
	t.eq(D.position(b), D.position(a), "mesma posição, com a fase")
	t.eq(_run(b, 6), _run(a, 6), "mesmos turnos e passos")
	t.eq(b.capture_snapshot().value, a.capture_snapshot().value, "mesmo estado, sequência e RNG")
	lab.close()


func test_t10_replay(t) -> void:
	var a := D.career(_busy_modules())
	var b := D.career(_busy_modules())
	t.eq(_run(a, 12), _run(b, 12), "mesmos passos")
	t.eq(Codec.encode(a.capture_snapshot().value).value, Codec.encode(b.capture_snapshot().value).value, "mesmos bytes de save")


# --- T11 e T12 --------------------------------------------------------------

func test_t11_refusal_stops_at_last_confirmed(t) -> void:
	var refuse := func(ctx: Dictionary, keys: Array, _e) -> Result:
		if keys == ["bad"]:
			return Result.failure(Result.INVALID_STATE, {"reason": "no_cash", "field": "x"})
		return M.outcome(ctx["section"])
	var s := D.career([D.owner("alpha", [D.item(D.at(1, 2), "payroll", "good"), D.item(D.at(1, 3), "payroll", "bad")], refuse)])
	var r := D.turn(s)
	t.fails(r, Result.INTERNAL_ERROR, "recusa de negócio no processamento")
	t.eq([r.context["reason"], r.context["cause"]],
			["due_processing_refused", {"code": Result.INVALID_STATE, "context": {"reason": "no_cash", "field": "x"}}], "causa preservada")
	var turn: Dictionary = r.context["turn"]
	t.eq([turn["from"], turn["to"], turn["stoppedBy"], D.trace(turn["steps"])], [D.at(1, 1), D.at(1, 2), "error", ["payroll:alpha/good"]],
			"o passo anterior continua valendo")
	t.eq([D.now(s), D.section(s, "alpha")["done"], s.is_blocked()], [D.at(1, 2), ["good"], false], "último confirmado; sessão utilizável")


func test_t12_career_without_team(t) -> void:
	var s := M.session(D.registry([]))
	var before := M.fingerprint(s)
	for hours in [1, 5, 72]:
		var direct := D.step(s, D.at(1, 1 + hours / 24, hours % 24))
		t.eq([direct.code, direct.context.get("reason")], [Result.INVALID_STATE, "career_not_created"], "passo de %d h" % hours)
		var r := D.turn(s, hours)
		# N1: pré-condição sai com o erro original, não como recusa de vencimento.
		t.eq([r.code, r.context], [Result.INVALID_STATE, {"reason": "career_not_created", "field": "state.phase"}], "turno de %d h" % hours)
	t.eq(M.fingerprint(s), before, "nada mudou")


## N1: o que falha antes do primeiro passo não é vencimento recusado.
func test_t12_preconditions_keep_original_error(t) -> void:
	var source := Probe.create(F.SEED)
	var boom := M.descriptor("alpha", {"commands": {"alpha:boom": func(ctx: Dictionary, _c) -> Result:
		ctx["random"].next_int(9)
		return Result.failure(Result.INVALID_STATE, {"reason": "boom"})}})
	var blocked: RefCounted = CareerSession.create(F.reader(), source, F.CAREER_ID, D.registry([boom])).value
	F.set_draft(blocked, F.ready_patch(F.options(blocked), 1))
	F.confirm(blocked)
	source.lying_restore = true
	blocked.execute(F.cmd("alpha:boom"))
	t.is_true(blocked.is_blocked(), "sessão bloqueada")
	var refused := D.turn(blocked)
	t.eq([refused.code, refused.context.get("reason")], [Result.INVALID_STATE, "session_blocked"], "erro da sessão bloqueada")

	var inner: Array = []
	var holder: Array = []
	var nested := M.descriptor("alpha", {"commands": {"alpha:turn": func(ctx: Dictionary, _c) -> Result:
		inner.append(D.turn(holder[0]))
		return M.outcome(ctx["section"])}})
	holder.append(D.career([nested]))
	t.ok(holder[0].execute(F.cmd("alpha:turn")), "comando que tenta um turno")
	t.eq([inner[0].code, inner[0].context.get("reason")], [Result.INVALID_STATE, "reentrant_call"], "turno reentrante")
	holder.clear()

	var without := M.created(M.registry([]))
	t.eq(D.turn(without).code, Result.NOT_IMPLEMENTED, "sem calendar registrado")
	# Nenhum save abre com a sequência no fim (SEC-020-A): só a sessão viva chega lá.
	var last := M.created(D.registry([]))
	last._app._last_sequence = 9223372036854775807
	var r := D.turn(last)
	t.eq([r.code, r.context.get("reason"), r.context["turn"]["steps"]], [Result.OVERFLOW, "sequence_overflow", []], "sequência esgotada")


func test_t12_previous_saves_and_notice(t) -> void:
	for name: String in Saves.ALL:
		var lab := Lab.open()
		lab.plant(1, "a", 1, Saves.envelope(name))
		var files: Dictionary = lab._files()
		var loaded: Result = lab.store.load_slot("slot:1")
		t.ok(loaded, "%s abre em produção" % name)
		var normalized: Dictionary = Composition.open(loaded.value["validated"]).value.capture_snapshot().value
		# DEV-015: com equipe, transmissão e ofertas ficam para o dia seguinte; no rascunho, nada.
		var tomorrow: Variant = null if normalized["payload"]["creation"] == null else D.at(1, 2)
		var level_costs := {}  # DEV-018: custos da abertura e manutenção desde o dia seguinte
		for f: Dictionary in normalized["payload"]["state"]["facilities"]:
			level_costs[f["id"]] = [{"costCents": f["costCents"], "workId": null}]
		t.eq(normalized["payload"]["modules"], {"calendar": {"sectionVersion": 1, "data": {"hour": 0, "phase": ""}},
				"commercial": {"sectionVersion": 1, "data": {"offers": [], "contracts": [], "nextBroadcastAt": tomorrow, "nextOffersAt": tomorrow}},
				"economy": {"sectionVersion": 2, "data": {"obligations": [], "overdueSince": null, "noticeAt": null,
					"loans": [], "nextMilestoneAt": null}},
				"facilities": {"sectionVersion": 1, "data": {"levelCosts": level_costs, "works": [], "maintenanceFrom": tomorrow}},
				"people": {"sectionVersion": 5, "data": {"persons": [], "staff": [], "drivers": [], "youths": [], "contracts": []}},
				"market": {"sectionVersion": 4, "data": MarketSection.empty(normalized["payload"]["state"]["careerId"]).merged({"generatesAt": tomorrow, "nextReplenishAt": null if tomorrow == null else D.at(2, 1)}, true)},
				"academy": {"sectionVersion": 1, "data": {"fundings": [], "lastEvolutionAt": null, "nextEvolutionAt": {"season": 1, "month": 1 if tomorrow == null else 2,
					"day": 1}, "filter": {"minimums": []}, "watchlist": []}},
				"rivals": {"sectionVersion": 2, "data": RivalsSection.empty(normalized["payload"]["state"]["careerId"]).merged({"bornsAt": tomorrow}, true)}},
				"seções iniciais")
		t.is_true(Coordinator.was_converted(loaded.value["envelope"], normalized), "aviso de conversão")
		t.eq(lab._files(), files, "nada gravado sem salvar")
		lab.close()


## v3 da DEV-012: só falta a seção. Abre com aviso; o caminho inverso é incompatível e preservado.
func test_t12_v3_without_section_and_older_app(t) -> void:
	var old: Dictionary = M.created(null).capture_snapshot().value
	var restored: Dictionary = M.restore(old, D.registry([])).value.capture_snapshot().value
	t.is_true(Coordinator.was_converted(old, restored), "a seção nova conta como conversão")
	var expected := old.duplicate(true)
	expected["payload"]["modules"] = restored["payload"]["modules"]
	t.eq(restored, expected, "o resto do save é idêntico")

	var older_app := Lab.open(M.registry([]))
	var got: Dictionary = older_app.probe(old, restored)
	t.eq([got["state"], got["reason"], got["write"], got["files_same"]],
			["incompatible", "snapshot_unknown_module_section", "slot_incompatible", true], "app anterior recusa e preserva")
	older_app.close()


## TD-01: data evoluída exige a seção `calendar`; com ela, restaura.
func test_t12_evolved_date(t) -> void:
	var reg := D.registry([])
	var s := M.created(reg)
	t.ok(D.turn(s), "avança")
	var snap: Dictionary = s.capture_snapshot().value
	t.eq(M.restore(snap, reg).value.capture_snapshot().value, snap, "ida e volta idêntica")
	(snap["payload"]["modules"] as Dictionary).erase("calendar")
	var r := M.restore(snap, reg)
	t.eq([r.code, r.context.get("reason")], [Result.INVALID_STATE, "change_without_owner"], "sem a seção é recusada")
