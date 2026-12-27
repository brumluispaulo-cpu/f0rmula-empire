extends RefCounted
## DEV-021C T03, T04, T07, T11 e T12 — rescindir com e sem conta vencida na
## carreira. Alvos das M1 a M5, M8 a M11, M14, M15, M17 e M18.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const TL := preload("res://tests/fixtures/modules/termination_lab.gd")


func _types(r: Result) -> Array:
	return r.value["events"].map(func(e: Dictionary) -> String: return e["type"])


func _of(s: RefCounted, contract_id: String) -> Array:
	return s.query(F.qry("economy:obligations")).value.filter(func(o: Dictionary) -> bool: return o["key"] == contract_id)


## O exemplo da §1, com funcionário e com piloto.
func test_late_bill_defers_the_penalty(t) -> void:
	for role: String in ["", "titular"]:
		var made := TL.in_debt(role)
		var s: RefCounted = made[0]
		var contract: Dictionary = made[1]
		var id: String = contract["id"]
		var before := F.state(s)
		var section := E.section(s)
		var late: Dictionary = _of(s, id)[0]
		t.eq([late["status"], late["installment"], late["amountCents"], P.payroll(s, id)], ["overdue", 0, 1000000, L.months(2, 1000000)], "fevereiro vencido, março a dezembro pendentes")
		t.eq(E.balance(s)["freeCashCents"], -41800000, "caixa livre antes")
		var done := P.terminate(s, id)
		t.ok(done, "aceita")
		t.eq(_types(done), ["people.obligation_cancelled", "people.charge_requested", "economy.obligation_registered"], "ordem")
		var number: int = before["nextEntitySequence"]
		t.eq(done.value["events"][-1]["payload"], {"key": id, "ids": ["obligation:%d" % number]}, "resposta")
		t.eq(_of(s, id), [late, {"id": "obligation:%d" % number, "key": id, "installment": 1, "requester": "people", "kind": "contract_termination", "voluntary": false,
				"amountCents": 2732143, "dueAt": D.at(3, 1), "phase": "payroll", "stopsTurn": false, "status": "pending"}], "o salário vencido e a multa, mais nada")
		var after := F.state(s)
		t.eq([after["finance"], after["nextEntitySequence"]], [before["finance"], number + 1], "razão e caixa intactos (M9)")
		t.eq([E.section(s)["overdueSince"], E.section(s)["nextMilestoneAt"]], [section["overdueSince"], section["nextMilestoneAt"]], "o atraso não recomeça")
		t.eq(E.balance(s)["freeCashCents"], -34532143, "caixa livre depois")
		t.eq(P.people(s)["contracts"], [], "sem contrato")
		var person: Dictionary = P.people(s)["persons"].filter(func(p: Dictionary) -> bool: return p["id"] == contract["personId"])[0]
		t.eq(person["history"][-1], {"at": D.at(2, 3), "kind": "terminated", "data": {"teamId": "team:1", "contractId": id, "penaltyCents": 2732143}}, "histórico")
		var free: Array = P.available(s, P.MECHANIC) if role == "" else P.drivers(s)
		t.is_true(free.any(func(p: Dictionary) -> bool: return p["personId"] == contract["personId"]), "livre")
		t.eq(P.terminate(s, id).context.get("reason"), "contract_not_found", "uma vez só")


## A01: desde a hora em que a conta vence, e com caixa de sobra para a multa.
func test_from_the_first_hour(t) -> void:
	var made := TL.hired()
	var s: RefCounted = made[0]
	TL.spend_all(s, 1)
	C.go_to(s, D.at(2, 1))
	t.eq(P.ask(s, "economy:delinquency").value["days"], 0, "venceu hoje")
	t.ok(P.terminate(s, made[1]["id"]), "aceita")
	t.eq(TL.debts(s).map(func(o: Dictionary) -> Dictionary: return o["dueAt"]), [D.at(3, 1)], "vence em 1/3")
	made = TL.hired()
	s = made[0]
	E.emit(s, [["obligation_requested", E.commitment("enorme", [E.due(E.balance(s)["cashCents"] * 2, D.at(1, 5))])]])
	C.go_to(s, D.at(1, 6))
	t.ok(P.terminate(s, made[1]["id"]), "com caixa, mas uma vencida que não cabe")
	t.eq([TL.debts(s).size(), L.entries(s, TL.KIND)], [1, []], "também é adiada")


## T04: sem vencida, tudo como antes, mesmo com o caixa livre negativo.
func test_nothing_changes_without_a_late_bill(t) -> void:
	for role: String in ["", "titular"]:
		var made := TL.hired(role)
		var s: RefCounted = made[0]
		C.go_to(s, D.at(2, 3))
		var number: int = F.state(s)["nextEntitySequence"]
		var done := P.terminate(s, made[1]["id"])
		t.eq(_types(done), ["people.obligation_cancelled", "people.charge_requested", "economy.charged"], "à vista")
		t.eq([L.entries(s, TL.KIND), _of(s, made[1]["id"]), F.state(s)["nextEntitySequence"]], [[[-2732143, made[1]["id"]]], [], number], "paga na hora, com o ID do contrato")
	var made := TL.hired()
	var s: RefCounted = made[0]
	C.go_to(s, D.at(2, 3))
	E.emit(s, [["obligation_requested", E.commitment("longe", [E.due(E.balance(s)["freeCashCents"] + 10000000 - 2732143 + 1, D.at(12, 20))])]])
	var before := M.fingerprint(s)
	t.is_true(E.balance(s)["freeCashCents"] < 0 and E.open(s, "overdue").is_empty(), "caixa livre negativo, nada vencido")
	var r := P.terminate(s, made[1]["id"])
	t.eq([L.deep(r), M.fingerprint(s) == before], ["insufficient_free_cash", true], "falta um centavo: recusa e desfaz tudo (P2)")
	TL.income(s, 1)
	t.eq(_types(P.terminate(s, made[1]["id"]))[-1], "economy.charged", "o exato")


## T07: uma obrigação para cada, pagas em ordem de ID.
func test_two_on_the_same_day(t) -> void:
	var s := P.career()
	P.offer(s, P.available(s, P.MECHANIC)[0]["personId"], TL.MONTHLY)
	P.offer_driver(s, P.drivers(s, P.ROOKIE)[0]["personId"], "titular", TL.MONTHLY)
	C.go_to(s, D.at(1, 2, 1))
	TL.spend_all(s, 1)
	C.go_to(s, D.at(2, 3))
	var ids: Array = P.people(s)["contracts"].map(func(c: Dictionary) -> String: return c["id"])
	ids.reverse()
	for id: String in ids:
		t.ok(P.terminate(s, id), id)
	var debts := TL.debts(s)
	t.eq(debts.map(func(o: Dictionary) -> Array: return [o["key"], o["amountCents"], o["dueAt"]]), ids.map(func(id: String) -> Array: return [id, 2732143, D.at(3, 1)]),
			"em ordem de ID, a da primeira rescisão antes")
	TL.settle(s, 2732143)
	C.go_to(s, D.at(3, 1))
	t.eq([L.entries(s, TL.KIND), TL.debts(s).map(func(o: Dictionary) -> Array: return [o["key"], o["status"]])],
			[[[-2732143, debts[0]["id"]]], [[ids[1], "overdue"]]], "o caixa de uma só paga a primeira")


## T11: o que não cabe em int64 e a carreira encerrada desfazem tudo.
func test_failures_change_nothing(t) -> void:
	var made := TL.in_debt("titular", 5)  # a multa passa da folha liberada
	var s: RefCounted = made[0]
	var open: int = E.balance(s)["pendingCents"] + E.balance(s)["overdueCents"]
	E.emit(s, [["obligation_requested", E.commitment("teto", [E.due(Int64.MAX - open, D.at(12, 20))])]])
	var before := M.fingerprint(s)
	var r := P.terminate(s, made[1]["id"])
	t.eq([r.is_ok, r.code, M.fingerprint(s) == before], [false, Result.OVERFLOW, true], "soma que estoura")
	t.eq(P.ask(s, "people:terminate_quote", {"contractId": made[1]["id"]}).code, Result.OVERFLOW, "e a cotação também recusa")
	made = TL.in_debt()
	s = made[0]
	C.go_to(s, D.at(6, 10))
	t.is_true(F.state(s)["endedAt"] != null, "carreira encerrada na Bronze aos 120 dias")
	before = M.fingerprint(s)
	r = P.terminate(s, made[1]["id"])
	t.eq([L.deep(r), M.fingerprint(s) == before], ["career_ended", true], "encerrada")


func _margin(s: RefCounted) -> int:
	return E.cap(s)["marginCents"]


## T12: fora do teto, pendente ou paga; e só a multa pedida pelo `people` é adiada.
func test_outside_the_cap_and_only_the_penalty(t) -> void:
	var made := TL.in_debt("")  # mecânico: salário dentro do teto
	var s: RefCounted = made[0]
	var before := _margin(s)
	t.ok(P.terminate(s, made[1]["id"]), "rescinde")
	t.eq(_margin(s) - before, 10000000, "só a folha cancelada volta à margem")
	TL.settle(s, 100000000)
	C.go_to(s, D.at(3, 2))
	t.eq([L.entries(s, TL.KIND).size(), TL.debts(s), _margin(s) - before], [1, [], 10000000], "paga, a margem é a mesma")
	s = TL.in_debt()[0]
	var frozen := M.fingerprint(s)
	for case: Array in [[false, "payroll", "kind_cannot_be_mandatory"], [true, "payroll", "phase_does_not_match_kind"], [true, "", "unknown_phase"]]:
		var request := E.commitment("staff_contract:1", [E.due(100, D.at(3, 1), case[1])], {"kind": TL.KIND, "voluntary": case[0]})
		for event: String in ["obligation_requested", "obligation_replaced"]:
			t.eq(L.deep(E.emit(s, [[event, request]])), case[2], "compromisso recusado pelo tipo: %s, %s" % [event, case])
	t.eq(L.deep(E.emit(s, [["charge_requested", E.charge("transfer_fee", 1, "staff_contract:1")]])), "insufficient_free_cash", "taxa de transferência segue à vista")
	t.eq(L.deep(E.emit(s, [["charge_requested", E.charge(TL.KIND, 1, "staff_contract:1")]])), "obligation_deferred_invalid", "multa pedida por outro módulo")
	t.eq(M.fingerprint(s), frozen, "nada mudou")
	for kind: String in ["transfer_fee", "marketing", "salary_driver"]:
		var got: Dictionary = P.ask(s, "economy:can_charge", {"kind": kind, "amountCents": 1}).value
		t.eq([got["allowed"], got["reason"], got["deferredUntil"]], [false, "insufficient_free_cash", null], kind)
