extends RefCounted
## DEV-021C T10 — a mesma regra para o jogador e para uma equipe sintética, e a
## folha por classe das rivais trocada antes da cobrança (§4.7, D11). Alvo da M19.

const Obligations := preload("res://core/domain/economy/obligations.gd")
const PayrollAggregate := preload("res://core/domain/economy/payroll_aggregate.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const TL := preload("res://tests/fixtures/modules/termination_lab.gd")

const AT := {"season": 1, "month": 2, "day": 3, "hour": 0}
const CLASS_KEY := "team:2:salary_driver"


func _applied(economy: Dictionary, done: RefCounted) -> Dictionary:
	var cash: int = economy["cashCents"]
	for p: Dictionary in done.value["postings"]:
		cash += p["amountCents"]
	var section: Dictionary = done.value["section"]
	PlainData.seal(section)  # escrever no que a regra recebe é erro do motor (PERF-025)
	return economy.merged({"cashCents": cash, "section": section, "nextEntityId": economy["nextEntityId"] + done.value["newIds"].size(),
			"ledger": economy["ledger"] + done.value["postings"].map(func(p: Dictionary) -> Dictionary: return p.merged({"season": 1}))}, true)


func test_player_and_synthetic_team(t) -> void:
	for debt: bool in [true, false]:
		var made := TL.in_debt() if debt else TL.hired()
		var s: RefCounted = made[0]
		var state := F.state(s)
		var now := D.position(s)
		var people := {"teamId": state["team"]["id"], "categoryId": state["categoryId"], "facilities": state["facilities"], "nextEntityId": state["nextEntitySequence"],
				"section": P.people(s)}
		var economy := {"cashCents": state["finance"]["cashCents"], "ledger": state["finance"]["ledger"], "categoryId": state["categoryId"],
				"nextEntityId": state["nextEntitySequence"], "section": E.section(s)}
		var left := TeamPeople.terminate(people, P.people_slice(), now["instant"], made[1]["id"])
		for e: Dictionary in left.value["events"]:
			economy = _applied(economy, TeamEconomy.cancel(economy, "people", e["payload"]) if e["name"] == TeamPeople.CANCELLATION
					else TeamEconomy.charge(economy, E.slice(), now, "people", e["payload"]))
		t.ok(P.terminate(s, made[1]["id"]), "o jogador")
		t.eq([economy["section"], economy["cashCents"], economy["nextEntityId"], left.value["section"]],
				[E.section(s), F.state(s)["finance"]["cashCents"], F.state(s)["nextEntitySequence"], P.people(s)], "com vencida: %s" % debt)
		t.eq(TL.debts(s).size(), 1 if debt else 0, "controle")


# --- Folha por classe ---------------------------------------------------------

## Dois pilotos com a folha numa parcela só por mês, a de fevereiro vencida ou não.
func _rival(cash: int, late: bool) -> Dictionary:
	var section: Dictionary = P.people(TL.hired()[0])
	var ids: Array = section["drivers"].slice(0, 2).map(func(d: Dictionary) -> String: return d["personId"])
	var team := {"teamId": "team:2", "categoryId": "category:f3000", "facilities": [], "nextEntityId": 900, "section": section.merged({"contracts": []}, true)}
	team["section"]["contracts"] = range(2).map(func(i: int) -> Dictionary: return {"id": "staff_contract:%d" % (800 + i), "teamId": "team:2", "personId": ids[i], "functionId": "",
			"role": "titular", "monthlyCents": 1000000 * (i + 1), "startDate": {"season": 1, "month": 1, "day": 2}, "endSeason": 1})
	var economy := {"cashCents": cash, "ledger": [], "categoryId": "category:f3000", "nextEntityId": 5000, "section": Obligations.empty_section()}
	if late:
		economy["section"]["obligations"] = [TL.debt(4999, 1, 3000000, D.at(2, 1), {"key": CLASS_KEY, "kind": "salary_driver", "status": "overdue"})]
		economy["section"]["overdueSince"] = D.at(2, 1)
	economy = _applied(economy, _swap(economy, team["section"]["contracts"]))
	return {"people": team, "economy": economy}


## O compromisso da classe com os contratos dados, no lugar do atual.
func _swap(economy: Dictionary, contracts: Array) -> RefCounted:
	var rows := contracts.map(func(c: Dictionary) -> Dictionary: return {"kind": "salary_driver", "monthlyCents": c["monthlyCents"], "startAt": D.at(1, 2)})
	var classes: Array = PayrollAggregate.of(rows, AT, "team:2").value
	if classes.is_empty():
		return TeamEconomy.cancel(economy, "people", {"key": CLASS_KEY})
	return TeamEconomy.commit(economy, E.slice(), _position(), "people", classes[0]["commitment"], true)


func _position() -> Dictionary:
	return {"instant": AT, "phase": "notice"}


## Como a DEV-025 fará: os pedidos na ordem em que o `people` os emite, com o
## cancelamento da folha lido como a troca do compromisso da classe.
func _dismiss(t, rival: Dictionary, contract_id: String) -> Array:
	var left := TeamPeople.terminate(rival["people"], P.people_slice(), AT, contract_id)
	t.eq(left.value["events"].map(func(e: Dictionary) -> String: return e["name"]), [TeamPeople.CANCELLATION, TeamPeople.CHARGE], "folha antes da cobrança")
	var economy: Dictionary = rival["economy"]
	for e: Dictionary in left.value["events"]:
		var done := _swap(economy, left.value["section"]["contracts"]) if e["name"] == TeamPeople.CANCELLATION \
				else TeamEconomy.charge(economy, E.slice(), _position(), "people", e["payload"])
		if not done.is_ok:
			return [done.context["reason"], rival]
		economy = _applied(economy, done)
	return ["", {"people": rival["people"].merged({"section": left.value["section"]}, true), "economy": economy}]


func _open(economy: Dictionary, kind: String) -> Array:
	return Obligations.sorted(economy["section"]["obligations"]).filter(func(o: Dictionary) -> bool: return o["kind"] == kind)


func test_payroll_by_class_with_a_late_bill(t) -> void:
	var first := _dismiss(t, _rival(0, true), "staff_contract:801")
	t.eq(first[0], "", "sem caixa")
	var salaries := _open(first[1]["economy"], "salary_driver")
	t.eq([salaries[0]["amountCents"], salaries[0]["status"]], [3000000, "overdue"], "o vencido da classe fica inteiro")
	t.eq(salaries.slice(1).map(func(o: Dictionary) -> Array: return [o["dueAt"]["month"], o["amountCents"]]), range(3, 13).map(func(m: int) -> Array: return [m, 1000000]), "a folha sem a pessoa")
	var second := _dismiss(t, first[1], "staff_contract:800")
	t.eq([second[0], _open(second[1]["economy"], "salary_driver").size()], ["", 1], "sem ninguém, só o vencido")
	t.eq(_open(second[1]["economy"], TL.KIND).map(func(o: Dictionary) -> Array: return [o["key"], o["amountCents"], o["dueAt"], o["installment"]]),
			[["staff_contract:801", 5464286, D.at(3, 1), 0], ["staff_contract:800", 2732143, D.at(3, 1), 0]], "uma multa por contrato, com a chave dele")
	t.eq([second[1]["economy"]["cashCents"], second[1]["economy"]["ledger"]], [0, []], "nada pago")


## À vista a ordem muda o resultado: só a folha trocada libera o caixa da multa.
func test_payroll_by_class_without_debt(t) -> void:
	var rival := _rival(30000000, false)
	t.eq(Obligations.free_cash(30000000, rival["economy"]["section"]["obligations"], 1).value, 0, "todo o caixa está na folha")
	t.eq(TeamEconomy.charge(rival["economy"], E.slice(), _position(), "people", TeamPeople.charge_event(TL.KIND, 2732143, "staff_contract:800")["payload"]).context.get("reason"),
			"insufficient_free_cash", "cobrar antes seria recusado")
	var done := _dismiss(t, rival, "staff_contract:800")
	t.eq([done[0], done[1]["economy"]["cashCents"], _open(done[1]["economy"], TL.KIND)], ["", 30000000 - 2732143, []], "paga na hora")
