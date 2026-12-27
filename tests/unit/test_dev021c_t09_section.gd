extends RefCounted
## DEV-021C T09 — cada linha das tabelas da §4.6, uma adulteração por vez, e os
## casos legítimos. Alvo da M16. Os saves inteiros estão no T08.

const Obligations := preload("res://core/domain/economy/obligations.gd")
const Debt := preload("res://core/domain/people/termination_debt.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const TL := preload("res://tests/fixtures/modules/termination_lab.gd")

const TODAY := {"season": 1, "month": 3, "day": 10}
const NEXT := 50


func _section(obligations: Array) -> Dictionary:
	var late := obligations.filter(func(o: Dictionary) -> bool: return o["status"] == "overdue")
	return Obligations.empty_section().merged({"obligations": obligations, "overdueSince": null if late.is_empty() else D.at(1, 1)}, true)


func _why(obligations: Array, today: Dictionary = TODAY) -> String:
	return Obligations.check_section(_section(obligations), today, NEXT).context.get("reason", "")


func _salary(number: int, contract: int, due: Dictionary, status: String = "pending") -> Dictionary:
	return TL.debt(number, contract, 5, due, {"kind": "salary_driver", "installment": number, "status": status})


func test_economy_table(t) -> void:
	var next := D.at(4, 1)
	for case: Array in [
			["", {}], ["", {"installment": 3}], ["", {"key": "staff_contract:49"}],
			["obligation_phase_invalid", {"phase": ""}], ["obligation_phase_invalid", {"phase": "maintenance"}],
			["obligation_deferred_invalid", {"voluntary": true}], ["obligation_deferred_invalid", {"stopsTurn": true}],
			["obligation_deferred_invalid", {"requester": "staff"}], ["obligation_deferred_invalid", {"key": "person:9"}],
			["obligation_deferred_invalid", {"key": "staff_contract:0"}], ["obligation_deferred_invalid", {"key": "staff_contract:09"}],
			["obligation_deferred_invalid", {"key": "staff_contract:50"}], ["obligation_deferred_invalid", {"key": "staff_contract"}],
			["obligation_amount_invalid", {"amountCents": 0}], ["obligation_amount_invalid", {"amountCents": -1}],
			["obligation_due_invalid", {"dueAt": D.at(4, 2)}], ["obligation_due_invalid", {"dueAt": D.at(4, 1, 1)}],
			["obligation_due_invalid", {"dueAt": D.at(3, 10)}], ["obligation_due_invalid", {"dueAt": D.at(13, 1)}],
			["obligation_status_invalid", {"dueAt": D.at(5, 1)}], ["obligation_status_invalid", {"dueAt": D.at(4, 1, 0, 2)}],
			["obligation_status_invalid", {"dueAt": D.at(3, 1)}], ["obligation_status_invalid", {"status": "paid"}],
			["obligation_status_invalid", {"status": "overdue"}], ["", {"status": "overdue", "dueAt": D.at(3, 1)}],
			["", {"status": "overdue", "dueAt": D.at(2, 1)}]]:
		t.eq(_why([TL.debt(10, 9, 100, next, case[1])]), case[0], str(case[1]))


func test_one_per_contract(t) -> void:
	var first := TL.debt(10, 9, 100, D.at(3, 1), {"status": "overdue"})
	t.eq(_why([first, TL.debt(11, 9, 100, D.at(4, 1), {"installment": 1})]), "obligation_deferred_invalid", "duas do mesmo contrato")
	t.eq(_why([first, TL.debt(11, 8, 100, D.at(4, 1))]), "", "de contratos diferentes")
	t.eq(_why([first, _salary(11, 9, D.at(3, 1), "overdue")]), "", "ao lado do salário vencido")


## Sem outra vencida ao lado, na virada do ano e no próprio dia 1, ainda por processar.
func test_legitimate_dates(t) -> void:
	var next_year := TL.debt(10, 9, 100, D.at(1, 1, 0, 2))
	t.eq([_why([next_year], {"season": 1, "month": 12, "day": 31}), _why([next_year], {"season": 1, "month": 11, "day": 30})], ["", "obligation_status_invalid"], "de dezembro")
	t.eq([_why([next_year], {"season": 2, "month": 1, "day": 1}), _why([next_year], {"season": 2, "month": 1, "day": 2})], ["", "obligation_status_invalid"], "na virada")
	var today := {"season": 1, "month": 4, "day": 1}
	for status: String in ["pending", "overdue"]:
		t.eq(_why([TL.debt(10, 9, 100, D.at(4, 1), {"status": status})], today), "", "vence hoje: %s" % status)


## A conferência só do que mudou (PERF-025) responde como a inteira quando a data
## anda: a multa pendente continua certa até o dia em que vence.
func test_same_answer_when_only_the_date_changes(t) -> void:
	var before_today := {"season": 1, "month": 11, "day": 20}
	var before := _section([TL.debt(10, 9, 100, D.at(12, 1)), _salary(11, 8, D.at(12, 1)), TL.debt(12, 7, 100, D.at(11, 1), {"status": "overdue"})])
	var refused := 0
	for removed: Array in [[], [1], [0], [2]]:
		var kept: Array = range(3).filter(func(i: int) -> bool: return not removed.has(i)).map(func(i: int) -> Dictionary: return before["obligations"][i])
		var section := _section(kept)
		for hours in range(0, 24 * 60, 24):
			var today := SimInstant.date_of(SimInstant.add_hours(D.at(11, 20), hours))
			var whole := Obligations.check_section(section, today, NEXT)
			var quick := Obligations.check_change(section, today, NEXT, before, before_today, NEXT)
			refused += 0 if whole.is_ok else 1
			if [quick.code, quick.context] != [whole.code, whole.context]:
				t.eq([quick.code, quick.context], [whole.code, whole.context], "%s em %s" % [removed, today])
				return
	t.is_true(refused > 0 and refused < 4 * 60, "passa por aceites e recusas (%d)" % refused)


func _people(entries: Array) -> Dictionary:
	return {"persons": [{"history": []}, {"history": [{"at": D.at(1, 2), "kind": "hired", "data": {"contractId": "staff_contract:9"}}] + entries}]}


func _ended(penalty: int, at: Dictionary = D.at(3, 5, 7), contract: int = 9) -> Dictionary:
	return {"at": at, "kind": "terminated", "data": {"teamId": "team:1", "contractId": "staff_contract:%d" % contract, "penaltyCents": penalty}}


func test_people_table(t) -> void:
	var debt := TL.debt(10, 9, 100, D.at(4, 1))
	var ended := _people([_ended(100)])
	for case: Array in [
			["", ended, [], "já paga"], ["", ended, [debt], "a multa da rescisão"], ["", ended, [debt.merged({"status": "overdue"}, true)], "vencida"],
			["termination_debt_unfounded", _people([]), [debt], "sem rescisão"],
			["termination_debt_unfounded", _people([_ended(100, D.at(3, 5), 8)]), [debt], "rescisão de outro contrato"],
			["termination_debt_unfounded", _people([_ended(101)]), [debt], "valor diferente"],
			["termination_debt_unfounded", _people([_ended(100, D.at(2, 28, 23))]), [debt], "vencimento de outro mês"],
			["termination_debt_unfounded", _people([_ended(100, D.at(4, 1))]), [debt], "rescisão no próprio vencimento"],
			["terminated_payroll_pending", ended, [debt, _salary(11, 9, D.at(4, 1))], "folha pendente de rescindido"],
			["", ended, [_salary(11, 9, D.at(3, 1), "overdue"), debt], "salário vencido (C4)"],
			["", _people([]), [_salary(11, 9, D.at(4, 1))], "folha de contrato vigente"],
			["", ended, [_salary(11, 9, D.at(4, 1)).merged({"requester": "staff"}, true)], "de outro módulo"]]:
		t.eq(Debt.restored_problem(case[1], case[2]), case[0], case[3])
	var twice := _people([_ended(70, D.at(2, 3)), {"at": D.at(2, 10), "kind": "hired", "data": {"contractId": "staff_contract:12"}}, _ended(100, D.at(3, 5), 12)])
	t.eq(Debt.restored_problem(twice, [TL.debt(20, 12, 100, D.at(4, 1)), TL.debt(10, 9, 70, D.at(3, 1), {"status": "overdue"})]), "", "duas rescisões da mesma pessoa")
