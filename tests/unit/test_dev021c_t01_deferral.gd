extends RefCounted
## DEV-021C T01 e T02 — quando a multa é adiada e para que dia. Alvos das M1, M2,
## M6 e M7.

const Obligations := preload("res://core/domain/economy/obligations.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const TL := preload("res://tests/fixtures/modules/termination_lab.gd")


func _owed(cents: int, due: Dictionary, status: String, extra: Dictionary = {}) -> Dictionary:
	return {"id": "obligation:7", "key": "k", "installment": 0, "requester": "facilities", "kind": "facility_maintenance", "voluntary": false,
			"amountCents": cents, "dueAt": due, "phase": "maintenance", "stopsTurn": false, "status": status}.merged(extra, true)


func _team(cash: int, obligations: Array) -> Dictionary:
	return {"cashCents": cash, "ledger": [], "categoryId": "category:f3000", "nextEntityId": 50,
			"section": Obligations.empty_section().merged({"obligations": obligations}, true)}


## A cotação e a cobrança dão a mesma resposta em cada caso.
func test_what_defers(t) -> void:
	var now := D.at(5, 10, 9)
	var late := func(days: int) -> Dictionary: return SimInstant.add_hours(D.at(5, 10), -24 * days)
	var request := E.charge(TL.KIND, 100, "staff_contract:9")
	for case: Array in [
			["sem obrigação", [], 0, false], ["só pendente", [_owed(5, D.at(6, 1), "pending")], 0, false],
			["caixa livre negativo, sem vencida", [_owed(500, D.at(6, 1), "pending")], 10, false],
			["pendente de hoje", [_owed(500, D.at(5, 10), "pending")], 10, false],
			["vencida de 1 centavo", [_owed(1, late.call(3), "overdue")], 0, true],
			["vencida hoje", [_owed(1, late.call(0), "overdue")], 0, true],
			["1 dia", [_owed(9, late.call(1), "overdue")], 0, true], ["89 dias", [_owed(9, late.call(89), "overdue")], 0, true],
			["90 dias", [_owed(9, late.call(90), "overdue")], 0, true], ["119 dias", [_owed(9, late.call(119), "overdue")], 0, true],
			["do próprio contrato", [_owed(9, D.at(5, 1), "overdue", {"requester": "people", "key": "staff_contract:9", "kind": "salary_driver", "phase": "payroll"})], 0, true],
			["voluntária", [_owed(9, D.at(5, 1), "overdue", {"kind": "facility_purchase", "phase": "construction", "voluntary": true})], 0, true],
			["vencida e caixa livre de sobra", [_owed(9, D.at(5, 1), "overdue")], 100000, true]]:
		var team := _team(case[2], case[1])
		var due: Variant = D.at(6, 1) if case[3] else null
		t.eq(Obligations.deferred_until(TL.KIND, case[1], now), due, case[0])
		var preview: Dictionary = TeamEconomy.preview(team, E.slice(), SimInstant.date_of(now), {"kind": TL.KIND, "amountCents": 100}).value
		t.eq([preview["deferredUntil"], preview["allowed"], preview["reason"]], [due, case[3], null if case[3] else "insufficient_free_cash"], "%s: prévia" % case[0])
		var done := TeamEconomy.charge(team, E.slice(), {"instant": now, "phase": ""}, "people", request)
		t.eq(done.is_ok, case[3], "%s: cobrança" % case[0])
		if done.is_ok:
			t.eq([done.value["section"]["obligations"].back(), done.value["postings"], done.value["newIds"]], [TL.debt(50, 9, 100, D.at(6, 1), {"installment":
					1 if case[0] == "do próprio contrato" else 0}), [], ["obligation"]], "%s: obrigação, sem lançamento" % case[0])


## Só a multa: nenhum outro tipo muda com conta vencida (M17).
func test_only_the_penalty(t) -> void:
	var team := _team(1000, [_owed(5000, D.at(5, 1), "overdue")])
	for kind: String in LedgerKinds.KINDS:
		t.eq(LedgerKinds.KINDS[kind].has("deferredPhase"), kind == TL.KIND, kind)
		t.eq(Obligations.deferred_until(kind, team["section"]["obligations"], D.at(5, 10)) != null, kind == TL.KIND, "%s com vencida" % kind)
		if kind != TL.KIND and LedgerKinds.resolve_request(kind, LedgerKinds.EXPENSE).is_ok:
			var preview: Dictionary = TeamEconomy.preview(team, E.slice(), D.at(5, 10), {"kind": kind, "amountCents": 1}).value
			t.eq([preview["allowed"], preview["reason"], preview["deferredUntil"]], [false, "insufficient_free_cash", null], "%s segue à vista" % kind)


## §4.2: dia 1 do mês seguinte, sempre depois do instante.
func test_due_date(t) -> void:
	for case: Array in [[D.at(2, 3), D.at(3, 1)], [D.at(3, 1), D.at(4, 1)], [D.at(3, 1, 23), D.at(4, 1)], [D.at(1, 31, 23), D.at(2, 1)],
			[D.at(2, 28, 23), D.at(3, 1)], [D.at(11, 1), D.at(12, 1)], [D.at(11, 30, 23), D.at(12, 1)], [D.at(12, 1), D.at(1, 1, 0, 2)],
			[D.at(12, 31, 23), D.at(1, 1, 0, 2)], [D.at(12, 5, 4, 3), D.at(1, 1, 0, 4)]]:
		t.eq(Obligations.next_first_day(case[0]), case[1], str(case[0]))
	for month in range(1, 13):
		for day: int in SimDate.DAYS_IN_MONTH[month - 1]:
			var due := Obligations.next_first_day(D.at(month, day + 1, 23))
			var ahead := SimDate.days_from_origin(due) - SimDate.days_from_origin(D.at(month, day + 1))
			if not SimInstant.validate(due).is_ok or due["day"] != 1 or ahead != SimDate.DAYS_IN_MONTH[month - 1] - day:
				t.is_true(false, "%d/%d vence em %s" % [day + 1, month, due])
