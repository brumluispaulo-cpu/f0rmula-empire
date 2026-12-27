extends RefCounted
## SEC-020-A — saves adulterados do relatório SEC-020 (PEND-SEC020-01 a 05), que
## abriam como bons e congelavam o aplicativo ou travavam a carreira: agora são
## recusados ao abrir, e os saves válidos continuam abrindo e jogando.

const Result := preload("res://core/contracts/result.gd")
const Limits := preload("res://core/domain/career/snapshot_limits.gd")
const Loans := preload("res://core/domain/economy/loans.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_saves.gd")
const World := preload("res://tools/diagnostics/save_world.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")

const TOO_MANY := [Result.INVALID_STATE, "too_many_values"]
const TOO_BIG := [Result.INVALID_STATE, "integer_out_of_range"]
const IN_PAST := [Result.INVALID_STATE, "due_in_past"]
const REPEATED := [Result.INVALID_STATE, "maintenance_already_registered"]
const UNKNOWN := [Result.INVALID_STATE, "maintenance_of_unknown_instance"]
const BROADCAST := [Result.INVALID_STATE, "broadcast_already_received"]
const OPENS := ["ok", null]


func test_untouched_saves_open_and_play(t) -> void:
	for e: Dictionary in [T.early(), T.busy()]:
		var r := T.open(e)
		t.ok(r, "abre")
		t.eq(T.play(r.value, 12), "", "e joga")


# --- PEND-SEC020-01: listas e prazo sem limite --------------------------------

func test_huge_lists_are_refused(t) -> void:
	var e := T.busy()
	var loan := Loans.create(T.new_id(e, "loan"), 1000000000, 1000000, D.at(2, 20, 5))
	T.section(e, "economy")["loans"].append(loan)
	T.post(e, "loan_disbursement", loan["id"], 1000000000)
	t.eq(T.answer(e), TOO_MANY, "empréstimo de 1.000.000 de meses")
	e = T.busy()
	for i in 10000:
		T.owe(e, {"key": "k", "installment": i})
	t.eq(T.answer(e), TOO_MANY, "10.000 obrigações")
	e = T.busy()
	var offers: Array = T.section(e, "commercial")["offers"]
	for i in 10000:
		offers.append(offers[0].merged({"id": T.new_id(e, "sponsor_offer")}, true))
	t.eq(T.answer(e), TOO_MANY, "10.000 ofertas")
	e = T.busy()
	for i in 130000:
		T.post(e, "marketing", T.state(e)["team"]["id"], -1)
	t.eq(T.answer(e), TOO_MANY, "130.000 lançamentos")


## Várias vezes o que uma carreira alcança continua abrindo.
func test_long_careers_still_open(t) -> void:
	var e := T.busy()
	for i in 1000:
		T.owe(e, {"key": "k", "installment": i, "dueAt": D.at(12, 1), "requester": "people"})
	for i in 5000:
		T.post(e, "marketing", T.state(e)["team"]["id"], -1)
	t.eq(T.answer(e), OPENS, "1.000 obrigações e 5.000 lançamentos")


func test_limits_are_exact(t) -> void:
	var payload := {"state": {"a": []}, "creation": null, "modules": {"m": {"data": {"a": []}}}, "confirmedSequence": 0}
	for case: Array in [["snapshot.payload.state", payload["state"]["a"], Limits.MAX_BASE_VALUES - 1],
			["snapshot.payload.modules.m.data", payload["modules"]["m"]["data"]["a"], Limits.MAX_SECTION_VALUES - 1]]:
		(case[1] as Array).resize(case[2])
		t.ok(Limits.check(payload), case[0] + ": no teto")
		(case[1] as Array).append(null)
		t.eq(Limits.check(payload).context, {"reason": "too_many_values", "field": case[0]}, "um valor acima")
		(case[1] as Array).clear()
	for value: int in [Limits.MAX_INT, -Limits.MAX_INT]:
		payload["modules"]["m"]["data"]["a"] = [{"x": value}]
		t.ok(Limits.check(payload), "no teto")
		payload["modules"]["m"]["data"]["a"] = [{"x": value + signi(value)}]
		t.eq(Limits.check(payload).context["reason"], "integer_out_of_range", "além do teto")


## A soma de um razão cheio, com o maior valor em cada lançamento, cabe em int64.
func test_the_ceilings_leave_no_room_to_overflow(t) -> void:
	var entry: Dictionary = T.state(T.busy())["finance"]["ledger"][0]
	t.eq(entry.size() + 1, 8, "valores por lançamento")
	t.is_true(Limits.MAX_BASE_VALUES / 8 < T.INT64_MAX / Limits.MAX_INT, "razão")
	t.is_true(Limits.MAX_SECTION_VALUES / 16 < T.INT64_MAX / Limits.MAX_INT, "obrigações")


# --- PEND-SEC020-02: manutenção registrada duas vezes ---------------------------

func test_maintenance_registered_twice_is_refused(t) -> void:
	var e := T.busy()
	T.section(e, "facilities")["maintenanceFrom"] = D.at(2, 21)
	t.eq(T.answer(e), REPEATED, "registro inicial por fazer com as parcelas já lá")
	e = T.busy()
	T.section(e, "facilities")["maintenanceFrom"] = D.at(2, 21)
	var economy := T.section(e, "economy")
	economy["obligations"] = economy["obligations"].filter(func(o: Dictionary) -> bool: return o["requester"] != "facilities")
	t.eq(T.answer(e), OPENS, "sem as parcelas o registro é legítimo")
	t.eq(T.play(T.open(e).value, 12), "", "e acontece")


## A obra que conclui em 25/2 cria a instalação com o próximo ID.
func test_maintenance_of_a_future_facility_is_refused(t) -> void:
	var e := T.busy()
	T.owe(e, {"key": "facility_instance:%d" % (T.state(e)["nextEntitySequence"] + 1), "dueAt": D.at(12, 1)})
	t.eq(T.answer(e), REPEATED, "instalação que ainda não existe")
	e = T.busy()
	T.owe(e, {"key": "facility_instance:%d" % (T.state(e)["nextEntitySequence"] - 1), "dueAt": D.at(12, 1)})
	t.eq(T.answer(e), UNKNOWN, "ID já usado que nunca foi instalação (DEV-026A §4.9)")


# --- PEND-SEC020-03 e 04: contadores e valores enormes ----------------------------

func test_counters_at_the_top_are_refused(t) -> void:
	var e := T.busy()
	e["payload"]["confirmedSequence"] = T.INT64_MAX
	t.eq(T.answer(e), TOO_BIG, "confirmedSequence")
	e = T.busy()
	T.state(e)["nextEntitySequence"] = T.INT64_MAX
	t.eq(T.answer(e), TOO_BIG, "nextEntitySequence")
	e = T.busy()
	for o: Dictionary in T.section(e, "economy")["obligations"]:
		if o["key"] == "facility_instance:6" and o["dueAt"]["month"] == 12:
			o["installment"] = T.INT64_MAX
	t.eq(T.answer(e), TOO_BIG, "installment da manutenção")


func test_huge_amounts_are_refused(t) -> void:
	var e := T.busy()
	T.post(e, "investor_capital", T.state(e)["team"]["initialInvestor"]["investorId"], T.INT64_MAX - T.state(e)["finance"]["cashCents"])
	t.eq(T.answer(e), TOO_BIG, "caixa no máximo")
	e = T.busy()
	var total: int = T.section(e, "economy")["obligations"].reduce(func(sum: int, o: Dictionary) -> int: return sum + o["amountCents"], 0)
	T.owe(e, {"key": "longe", "amountCents": T.INT64_MAX - total, "dueAt": D.at(1, 1, 0, 2)})
	t.eq(T.answer(e), TOO_BIG, "total das obrigações no máximo")
	e = T.busy()
	var contract: Dictionary = T.section(e, "commercial")["contracts"][0]
	var extra: int = 9000000000000000000 - contract["season1ValueCents"]
	contract["season1ValueCents"] += extra
	contract["schedule"][-1]["amountCents"] += extra
	t.eq(T.answer(e), TOO_BIG, "contrato de 9e18")


## O teto é só da entrada do save: no próprio teto, os comandos, o turno que cria
## IDs e a conclusão das obras ainda andam.
func test_a_save_at_the_ceiling_does_not_lock(t) -> void:
	var e := T.busy()
	e["payload"]["confirmedSequence"] = Limits.MAX_INT
	T.state(e)["nextEntitySequence"] = Limits.MAX_INT
	T.post(e, "investor_capital", T.state(e)["team"]["initialInvestor"]["investorId"], Limits.MAX_INT - T.state(e)["finance"]["cashCents"])
	for o: Dictionary in T.section(e, "economy")["obligations"]:
		if o["key"] == "facility_instance:6" and o["dueAt"]["month"] == 12:
			o["installment"] = Limits.MAX_INT
	var opened := T.open(e)
	t.ok(opened, "abre")
	t.eq(T.play(opened.value, 12), "", "e joga até 26/3")
	t.eq(L.of(opened.value, L.AERO)["level"], 2, "com a melhoria concluída")


# --- PEND-SEC020-05: hora já passada no mesmo dia -----------------------------------

func test_a_due_already_past_is_refused(t) -> void:
	for clock: Dictionary in [{"hour": 23, "phase": ""}, {"hour": 0, "phase": "income"}, {"hour": 0, "phase": "notice"}]:
		var early := T.early()
		T.section(early, "calendar").merge(clock, true)
		t.eq(T.answer(early), IN_PAST, "transmissão de 1/1 com o relógio em %s" % clock)
	for case: Array in [["commercial", "nextBroadcastAt", D.at(2, 20), BROADCAST],
			["economy", "noticeAt", D.at(2, 20, 1), IN_PAST]]:
		var e := T.busy()
		T.section(e, case[0])[case[1]] = case[2]
		t.eq(T.answer(e), case[3], case[1])
	var e := T.busy()
	T.section(e, "facilities")["maintenanceFrom"] = D.at(2, 20)
	var economy := T.section(e, "economy")
	economy["obligations"] = economy["obligations"].filter(func(o: Dictionary) -> bool: return o["requester"] != "facilities")
	t.eq(T.answer(e), IN_PAST, "maintenanceFrom de hoje, 0h")
	e = T.busy()
	T.state(e)["day"] = 25
	T.section(e, "calendar")["hour"] = 9
	t.eq(T.answer(e), IN_PAST, "obra que concluiu às 0h")


## O mesmo dia, em hora ainda por vir, continua aceito.
func test_a_due_later_today_opens(t) -> void:
	var e := T.busy()
	T.section(e, "economy")["noticeAt"] = D.at(2, 20, 6)
	t.eq(T.answer(e), OPENS, "aviso uma hora depois")
	e = T.busy()
	T.state(e)["day"] = 25
	T.section(e, "calendar")["hour"] = 0
	t.eq(T.answer(e), OPENS, "obra das 0h, antes da fase dela")
	t.eq(T.play(T.open(e).value, 3), "", "e o turno anda")


## 1/7, 0h, com uma vencida de 3/3 (120 dias) que o caixa não cobre.
func _insolvent(ended: bool) -> Dictionary:
	var e := T.busy()
	T.state(e).merge({"month": 7, "day": 1}, true)
	T.section(e, "commercial").merge({"contracts": [], "nextOffersAt": null}, true)
	var works: Array = T.section(e, "facilities")["works"].map(func(w: Dictionary) -> String: return w["id"])
	T.section(e, "facilities")["works"] = []
	var finance: Dictionary = T.state(e)["finance"]
	finance["ledger"] = finance["ledger"].filter(func(entry: Dictionary) -> bool: 
			return not entry["kind"].begins_with("loan_") and not works.has(entry["referenceId"]))
	finance["cashCents"] = 0
	for i in finance["ledger"].size():
		finance["ledger"][i]["entry"] = i + 1
		finance["cashCents"] += finance["ledger"][i]["amountCents"]
	T.post(e, "marketing", T.state(e)["team"]["id"], -finance["cashCents"])
	var economy := T.section(e, "economy")
	var debt: Dictionary = economy["obligations"][0].merged({"dueAt": D.at(3, 3), "status": "overdue"}, true)
	economy.merge({"loans": [], "obligations": [debt], "overdueSince": D.at(3, 3), "nextMilestoneAt": null if ended else D.at(7, 1)}, true)
	T.section(e, "calendar").merge({"hour": 0, "phase": "notice"}, true)
	T.section(e, "academy").merge({"lastEvolutionAt": {"season": 1, "month": 7, "day": 1}, "nextEvolutionAt": {"season": 1, "month": 8, "day": 1}}, true)
	if ended:  # o que venceria no instante do fim fica por processar
		T.state(e)["endedAt"] = D.at(7, 1)
		T.owe(e, {"key": "facility_instance:3", "dueAt": D.at(7, 1), "status": "pending"})
	World.before_rivals(T.state(e), e["payload"]["modules"])  # a data mudou à mão: as parcelas das rivais ficariam em março (DEV-025A)
	return e


func test_insolvency_milestone_and_ended_career(t) -> void:
	t.eq(T.answer(_insolvent(false)), IN_PAST, "marco de hoje com o aviso já processado")
	var ended := T.open(_insolvent(true))
	t.ok(ended, "carreira encerrada continua abrindo para consulta")
	t.eq(D.turn(ended.value).context["reason"], "career_ended", "sem turno")


# --- Quem leva a culpa ----------------------------------------------------------

## Seção gerada por este build: a recusa não prova que o save esteja errado, e a
## cópia é preservada (DEV-011 A4).
func test_generated_section_is_not_the_saves_fault(t) -> void:
	var late := {"season": 1, "month": 1, "day": 1, "hour": 0}
	var people := D.owner("people", [], Callable(), {"initialSection": func(_v: Dictionary) -> Result:
		return Result.success({"items": [D.item(late, "payroll", "x")], "log": []})})
	var before := M.created(D.registry([], []))
	D.move_to(before, D.at(1, 2))
	var r := M.restore(before.capture_snapshot().value, D.registry([people]))
	t.eq([r.code, r.context["reason"], r.context.get("cause")], [Result.INTERNAL_ERROR, "section_conversion_invalid", "due_in_past"], "seção nova")
