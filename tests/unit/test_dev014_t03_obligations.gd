extends RefCounted
## DEV-014 T03 — caixa livre, ordem e quitação das vencidas; `next_due`; validação
## da seção (A13) e a vencida que atravessa a virada (A7), nas regras puras.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")

const TODAY := {"season": 1, "month": 3, "day": 1}


func _owed(number: int, amount: int, when: Dictionary, extra: Dictionary = {}) -> Dictionary:
	return {"id": "obligation:%d" % number, "key": "k%d" % number, "installment": 0, "requester": "staff", "kind": "salary_other",
			"voluntary": false, "amountCents": amount, "dueAt": when, "phase": "payroll", "stopsTurn": false,
			"status": "pending"}.merged(extra, true)


func _late(number: int, amount: int, when: Dictionary, extra: Dictionary = {}) -> Dictionary:
	return _owed(number, amount, when, {"status": "overdue"}.merged(extra))


func _team(cash: int, obligations: Array, since: Variant = null) -> Dictionary:
	return {"cashCents": cash, "ledger": [], "categoryId": "category:f3000", "nextEntityId": 1000,
			"section": Obligations.empty_section().merged({"obligations": obligations, "overdueSince": since}, true)}


func _income(amount: int) -> Dictionary:
	return E.charge("sponsor_income", amount, "cota")


func _names(effect: Dictionary) -> Array:
	return effect["events"].map(func(e: Dictionary) -> String: return e["name"])


func test_free_cash(t) -> void:
	var owed := [_late(1, 10, D.at(1, 1)), _owed(2, 20, D.at(12, 31, 23)), _owed(3, 40, D.at(1, 1, 0, 2))]
	t.ok_value(Obligations.free_cash(100, owed, 1), 70, "vencida e a de 31/12 às 23h contam; a do ano seguinte não")
	t.ok_value(Obligations.free_cash(100, owed, 2), 30, "na temporada 2 contam todas")
	t.ok_value(Obligations.free_cash(5, owed, 1), -25, "pode ficar negativo")
	t.fails(Obligations.free_cash(0, [_owed(1, Int64.MAX, D.at(4, 1)), _owed(2, 1, D.at(4, 1))], 1), Result.OVERFLOW, "soma verificada")


func test_order(t) -> void:
	var a := [_owed(10, 1, D.at(4, 1)), _owed(9, 1, D.at(4, 1)), _owed(3, 1, D.at(4, 1), {"kind": "facility_maintenance", "phase": "maintenance"}),
			_owed(20, 1, D.at(3, 9)), _owed(1, 1, D.at(4, 1, 5))]
	t.eq(Obligations.sorted(a).map(Obligations.number), [20, 9, 10, 3, 1], "vencimento, fase e número (não texto) do ID")


func test_settlement(t) -> void:
	var since := D.at(1, 5)
	var now := {"instant": D.at(3, 1), "phase": "income"}
	var owed := [_late(5, 60, D.at(2, 5)), _late(4, 100, D.at(1, 5)), _late(6, 30, D.at(2, 9)), _owed(7, 1, D.at(9, 1))]
	var got: Dictionary = TeamEconomy.receive(_team(0, owed, since), E.slice(), now, _income(135)).value
	t.eq(got["postings"].map(func(p: Dictionary) -> Array: return [p["referenceId"], p["amountCents"]]),
			[["sponsor_contract:1", 135], ["obligation:4", -100], ["obligation:6", -30]], "da mais antiga, integral; pula a que não cabe")
	t.eq([_names(got), got["section"]["overdueSince"]], [["received", "overdue_settled"], since], "resta vencida: o início do atraso não avança")
	got = TeamEconomy.receive(_team(0, owed, since), E.slice(), now, _income(190)).value
	t.eq([_names(got), got["section"]["overdueSince"], got["section"]["obligations"].size()],
			[["received", "overdue_settled", "recovered"], null, 1], "todas quitadas")
	got = TeamEconomy.receive(_team(0, owed, since), E.slice(), now, _income(29)).value
	t.eq([_names(got), got["section"]["obligations"]], [["received"], owed], "nenhuma cabe: nada parcial")
	# As que ainda vencem neste instante são garantidas antes; as de outra hora, não.
	var same := owed + [_owed(8, 90, D.at(3, 1)), _owed(9, 500, D.at(3, 1, 1))]
	got = TeamEconomy.receive(_team(0, same, since), E.slice(), now, _income(190)).value
	t.eq(got["postings"].size() - 1, 1, "190 − 90 da folha de hoje = 100: só a mais antiga")


func test_overdue_across_seasons(t) -> void:
	var since := D.at(12, 20)
	var section := Obligations.empty_section().merged({"obligations": [_late(1, 40, since, {"kind": "salary_capped"})], "overdueSince": since}, true)
	var today := {"season": 2, "month": 1, "day": 1}
	t.ok(Obligations.check_section(section, today, 1000), "válida na temporada seguinte")
	var team := _team(0, section["obligations"], since)
	t.eq([TeamEconomy.cap_summary(team, E.slice(), 1, 2).value["reservedCents"], TeamEconomy.cap_summary(team, E.slice(), 2, 2).value["reservedCents"]],
			[0, 40], "reserva a margem da nova temporada")
	t.ok_value(Obligations.free_cash(50, section["obligations"], 2), 10, "e continua no caixa livre")
	var got: Dictionary = TeamEconomy.receive(team, E.slice(), {"instant": D.at(1, 2, 0, 2), "phase": ""}, _income(40)).value
	t.eq([_names(got), got["section"]["overdueSince"]], [["received", "overdue_settled", "recovered"], null], "quitada na virada")


func test_next_due(t) -> void:
	var section := Obligations.empty_section()
	t.eq(Obligations.next_due(section), null, "nada em aberto")
	section["obligations"] = [_late(1, 1, D.at(2, 1)), _owed(10, 1, D.at(4, 1), {"stopsTurn": true}), _owed(9, 1, D.at(4, 1)),
			_owed(2, 1, D.at(4, 1), {"kind": "facility_maintenance", "phase": "maintenance"})]
	t.eq(Obligations.next_due(section), {"at": D.at(4, 1), "phase": "payroll",
			"items": [{"key": "obligation:10", "mandatory": true}, {"key": "obligation:9", "mandatory": false}]}, "sem a vencida; itens por texto")
	section["noticeAt"] = D.at(4, 1)
	t.eq(Obligations.next_due(section)["phase"], "payroll", "o aviso vem depois das fases do mesmo instante")
	section["noticeAt"] = D.at(3, 1)
	t.eq(Obligations.next_due(section), {"at": D.at(3, 1), "phase": "notice", "items": [{"key": "notice", "mandatory": true}]}, "aviso obrigatório")


func test_section_check(t) -> void:
	var ok := {"obligations": [_late(1, 5, D.at(2, 1)), _owed(2, 5, D.at(3, 1)), _owed(3, 5, D.at(4, 1), {"key": "k2", "installment": 1})],
			"overdueSince": D.at(1, 1), "noticeAt": D.at(3, 1), "loans": [], "nextMilestoneAt": null}
	t.ok(Obligations.check_section(ok, TODAY, 4), "íntegra")
	t.ok(Obligations.check_section(Obligations.empty_section(), TODAY, 1), "vazia")
	var cases := {
		"economy_section_shape": [func(s: Dictionary) -> void: s["freeCashCents"] = 1, func(s: Dictionary) -> void: s.erase("noticeAt"),
				func(s: Dictionary) -> void: s["obligations"] = {}],
		"obligation_shape": [_put("amountCents", 5.0), _put("stopsTurn", 1), _put("extra", 1), _put("dueAt", null),
				func(s: Dictionary) -> void: s["obligations"][0].erase("key"), func(s: Dictionary) -> void: s["obligations"][0] = null],
		"obligation_id_invalid": [_put("id", "obligation:4"), _put("id", "obligation:0"), _put("id", "facility_instance:1"), _put("id", "obligation:01"),
				_put("id", "obligation:99999999999999999999"), _put("id", "obligation:9223372036854775807"), _put("id", "obligation:")],
		"obligation_identity_invalid": [_put("installment", -1), _put("key", "a|b"), _put("requester", "")],
		"obligation_kind_invalid": [_put("kind", "sponsor_income"), _put("kind", "race_prize"), _put("kind", "synthetic")],
		"obligation_phase_invalid": [_put("phase", "maintenance"), _put("phase", "notice"), _put("phase", "session")],
		"obligation_cannot_be_mandatory": [func(s: Dictionary) -> void: s["obligations"][1].merge({"kind": "marketing", "phase": "monthly_decision"}, true)],
		"obligation_amount_invalid": [_put("amountCents", 0), _put("amountCents", -5)],
		"obligation_due_invalid": [_put("dueAt", {"season": 1, "month": 3, "day": 1}), _put("dueAt", D.at(2, 29)), _put("dueAt", D.at(3, 1, 24)),
				_put("dueAt", {"season": 1.0, "month": 3, "day": 1, "hour": 0})],
		"obligation_status_invalid": [_put("status", "paid"), _put("dueAt", D.at(2, 28)), func(s: Dictionary) -> void: s["obligations"][0]["dueAt"] = D.at(3, 2)],
		"obligation_duplicated": [_put("id", "obligation:3"), _put("installment", 1)],
		"obligations_overflow": [_put("amountCents", Int64.MAX)],
		"overdue_since_incoherent": [func(s: Dictionary) -> void: s["overdueSince"] = null, func(s: Dictionary) -> void: s["overdueSince"] = D.at(2, 1, 1),
				func(s: Dictionary) -> void: s["overdueSince"] = 5, func(s: Dictionary) -> void: s["obligations"].remove_at(0)],
		"notice_at_invalid": [func(s: Dictionary) -> void: s["noticeAt"] = D.at(2, 28, 23), func(s: Dictionary) -> void: s["noticeAt"] = "hoje",
				func(s: Dictionary) -> void: s["noticeAt"] = D.at(3, 1, 24)],
	}
	for reason: String in cases:
		for i in (cases[reason] as Array).size():
			var bad: Dictionary = ok.duplicate(true)
			(cases[reason][i] as Callable).call(bad)
			var r := Obligations.check_section(bad, TODAY, 4)
			t.eq([r.code, r.context.get("reason")], [Result.INVALID_STATE, reason], "%s, caso %d" % [reason, i])


## Adultera a segunda obrigação (pendente).
func _put(field: String, value: Variant) -> Callable:
	return func(s: Dictionary) -> void: s["obligations"][1][field] = value
