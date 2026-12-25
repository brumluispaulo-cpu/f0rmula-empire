extends RefCounted
## DEV-017 T04 — estágios pela idade da vencida mais antiga, marcos e a
## conferência do que foi guardado (§4.6, B2, Q1; A10, A11, A14).

const Result := preload("res://core/contracts/result.gd")
const Delinquency := preload("res://core/domain/economy/delinquency.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")

const START := {"season": 1, "month": 1, "day": 1, "hour": 17}


func _late(number: int, when: Dictionary, amount: int = 100) -> Dictionary:
	return {"id": "obligation:%d" % number, "key": "k%d" % number, "installment": 0, "requester": "staff", "kind": "salary_other",
			"voluntary": false, "amountCents": amount, "dueAt": when, "phase": "payroll", "stopsTurn": false, "status": "overdue"}


## 0h de `days` dias depois de `START`.
func _day(days: int, hour: int = 0) -> Dictionary:
	return SimInstant.add_hours(SimInstant.at_hour(START, hour), 24 * days)


func _rules() -> Dictionary:
	return E.slice()["credit"]


func test_stages(t) -> void:
	var owed := [_late(1, START)]
	for case: Array in [[0, "alert"], [1, "alert"], [89, "alert"], [90, "crisis"], [119, "crisis"], [120, "insolvent"], [400, "insolvent"]]:
		var days := Delinquency.days_late(START, _day(case[0], 23))
		t.eq([days, Delinquency.stage(days, _rules())], case, "dia %d, a hora não conta" % case[0])
	for kind: String in ["development", "marketing", "facility_purchase"]:
		t.eq([Delinquency.blocks(kind, owed, _day(89, 23), _rules()), Delinquency.blocks(kind, owed, _day(90), _rules()),
				Delinquency.blocks(kind, owed, _day(300), _rules())], [false, true, true], "%s: desde a 0h do dia 90" % kind)
	for kind: String in ["salary_other", "salary_driver", "salary_capped", "facility_maintenance", "loan_installment"]:
		t.is_false(Delinquency.blocks(kind, owed, _day(100), _rules()), "%s segue na crise" % kind)
	t.is_false(Delinquency.blocks("marketing", [_late(1, START).merged({"status": "pending"}, true)], _day(100), _rules()), "pendente não é atraso")


func test_oldest_is_by_due_date(t) -> void:
	var owed := [_late(9, _day(5)), _late(2, _day(3)), _late(1, _day(40)), _late(4, START).merged({"status": "pending"}, true)]
	t.eq(Delinquency.oldest_due(owed), _day(3), "menor vencimento entre as vencidas")
	t.eq(Delinquency.oldest_due([]), {}, "sem vencida")


## Os marcos: primeiro o da crise, depois o da insolvência, nunca já passados.
func test_milestones(t) -> void:
	var owed := [_late(1, START)]
	var next := func(days: int, hour: int, phase: String) -> Variant:
		return Delinquency.next_milestone(owed, SimInstant.position(_day(days, hour), phase), _rules())
	t.eq(next.call(0, 17, "payroll"), _day(90), "ao vencer")
	t.eq(next.call(90, 0, "payroll"), _day(90), "no dia 90, antes da fase do aviso, ainda falta")
	t.eq(next.call(90, 0, "notice"), _day(120), "processado o de 90, vem o de 120")
	t.eq(next.call(119, 23, "notice"), _day(120), "véspera")
	t.eq(next.call(120, 0, "notice"), null, "processado o de 120, nenhum")
	t.eq(next.call(200, 5, ""), null, "nunca no passado")
	t.eq(Delinquency.next_milestone([], SimInstant.position(START, ""), _rules()), null, "sem vencida, sem marco")


## Quitar a mais antiga recalcula a idade e o marco pela que resta, mesmo que a
## seguinte já passe de 90 dias (B2): o marco de 90 dela não volta.
func test_settling_the_oldest_recalculates(t) -> void:
	var second := _day(8)
	var now := {"instant": _day(110, 9), "phase": ""}
	var team := K.team({}, {"obligations": [_late(1, START, 100), _late(2, second, 300)], "overdueSince": START, "nextMilestoneAt": _day(120)})
	var got: Dictionary = TeamEconomy.receive(team, E.slice(), now, E.charge("sponsor_income", 150, "x")).value
	t.eq(got["section"]["obligations"].map(func(o: Dictionary) -> String: return o["id"]), ["obligation:2"], "a mais antiga saiu")
	t.eq(Delinquency.days_late(Delinquency.oldest_due(got["section"]["obligations"]), now["instant"]), 102, "idade da que resta")
	t.eq(got["section"]["nextMilestoneAt"], _day(128), "insolvência dela; a crise já passou")
	t.eq(got["section"]["overdueSince"], START, "o início do atraso não conta a idade (M11)")
	got = TeamEconomy.receive(team, E.slice(), now, E.charge("sponsor_income", 400, "x")).value
	t.eq([got["section"]["nextMilestoneAt"], got["section"]["overdueSince"]], [null, null], "tudo quitado: estágio nulo")


## Insolvência só depois da tentativa de pagamento, na fase do aviso, na Bronze.
func test_insolvency_effect(t) -> void:
	var at := _day(120)
	var ask := func(cash: int, category: String, phase: String) -> Array:
		var team := K.team({"cashCents": cash, "categoryId": category},
				{"obligations": [_late(1, START, 100)], "overdueSince": START, "nextMilestoneAt": at})
		var got: Dictionary = TeamEconomy.process_due(team, E.slice(), {"instant": at, "phase": phase}).value
		return [got["endsCareer"], got["events"].map(func(e: Dictionary) -> String: return e["name"]), got["section"]["nextMilestoneAt"]]
	t.eq(ask.call(99, K.BRONZE, "notice"), [true, ["due_processed", "insolvency_declared"], null], "não paga")
	t.eq(ask.call(100, K.BRONZE, "notice"), [false, ["due_processed", "overdue_settled", "recovered"], null], "paga no próprio instante (M13)")
	t.eq(ask.call(99, K.SILVER, "notice"), [false, ["due_processed"], null], "Silver: só na 0.3.0 (PEND-016-01)")
	t.eq(ask.call(99, "category:f1000", "notice")[0], false, "Gold também não")
	t.eq(ask.call(99, K.BRONZE, "payroll"), [false, ["due_processed"], at], "antes da fase do aviso, ainda não")


## Os quatro casos da validação (Q1).
func test_stored_state(t) -> void:
	var check := func(days: int, stored: Variant, ended: Variant = null, category: String = K.BRONZE, owed: Array = [_late(1, START)]) -> String:
		var r := Delinquency.check({"obligations": owed, "nextMilestoneAt": stored}, _day(days, 5), category, ended, _rules())
		return "" if r.is_ok else r.context["reason"]
	var bad := "milestone_invalid"
	t.eq([check.call(3, null, null, K.BRONZE, []), check.call(3, _day(90), null, K.BRONZE, [])], ["", bad], "sem vencida, só null")
	for case: Array in [[0, [90]], [89, [90]], [90, [90, 120]], [91, [120]], [119, [120]]]:
		for at in [0, 89, 90, 91, 119, 120, 121]:
			t.eq(check.call(case[0], _day(at)), "" if case[1].has(at) else bad, "dia %d, marco do dia %d" % [case[0], at])
		t.eq(check.call(case[0], null), bad, "dia %d sem marco" % case[0])
	t.eq(check.call(120, _day(120)), "", "dia 120 com o marco de hoje por processar (M24)")
	t.eq([check.call(120, null), check.call(121, null), check.call(121, _day(120))], [bad, bad, bad], "Bronze processado sem fim de carreira")
	t.eq([check.call(120, null, null, K.SILVER), check.call(300, null, null, K.SILVER), check.call(121, _day(121), null, K.SILVER)], ["", "", bad], "Silver segue insolvente")
	t.eq([check.call(120, null, _day(120)), check.call(120, _day(120), _day(120))], ["", bad], "encerrada: sem marco")
	for case: Array in [[119, _day(120), K.BRONZE], [120, null, K.SILVER]]:
		t.eq(check.call(case[0], case[1], _day(case[0]), case[2]), "career_end_unfounded", "fim sem insolvência na Bronze")
	t.eq(check.call(5, null, _day(5), K.BRONZE, []), "career_end_unfounded", "fim sem vencida")
	for value: Variant in [7, "hoje", {}, {"season": 1, "month": 4, "day": 1}, D.at(2, 30), SimInstant.at_hour(_day(90), 1)]:
		t.eq(check.call(3, value), bad, "marco %s" % [value])


func test_next_due_combines_notices(t) -> void:
	var section := Obligations.empty_section()
	section["nextMilestoneAt"] = _day(90)
	t.eq(Obligations.next_due(section), {"at": _day(90), "phase": "notice", "items": [{"key": "milestone", "mandatory": true}]}, "só o marco")
	section["noticeAt"] = _day(90)
	t.eq(Obligations.next_due(section)["items"], [{"key": "milestone", "mandatory": true}, {"key": "notice", "mandatory": true}], "os dois, em ordem de chave")
	section["noticeAt"] = _day(30)
	t.eq(Obligations.next_due(section), {"at": _day(30), "phase": "notice", "items": [{"key": "notice", "mandatory": true}]}, "o que vier antes")
	section["noticeAt"] = _day(91)
	t.eq(Obligations.next_due(section)["at"], _day(90), "o marco antes do aviso")
	section["obligations"] = [_late(1, _day(90)).merged({"status": "pending"}, true)]
	t.eq(Obligations.next_due(section)["phase"], "payroll", "obrigações do mesmo instante primeiro")
