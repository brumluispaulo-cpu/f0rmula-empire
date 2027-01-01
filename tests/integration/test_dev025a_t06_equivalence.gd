extends RefCounted
## DEV-025A T06 — a mesma equipe jogada pelos módulos do jogador e pelas regras das
## rivais, sem conta vencida: os mesmos totais por mês e tipo e o mesmo caixa. T08 —
## insolvência de rival não encerra a carreira. Alvos das M4, M8, M11 e M28.

const Result := preload("res://core/contracts/result.gd")
const Delinquency := preload("res://core/domain/economy/delinquency.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const Payroll := preload("res://core/domain/rivals/rival_payroll.gd")
const RivalLedger := preload("res://core/domain/rivals/rival_ledger.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")


## 20/1: sete patrocínios, dois centros, seis funcionários e três pilotos.
func _player() -> RefCounted:
	var s := P.career([L.AERO, "facility:research_power"])
	C.go_to(s, D.at(1, 1, 1))
	for slot: Dictionary in R.slice()["rules"]["commercial"]["slots"]:
		C.accept(s, C.offer(s, slot["id"])["id"])
	P.hire(s, P.ENGINEER, 2)
	P.hire(s, P.MECHANIC, 2)
	P.hire(s, P.ADMINISTRATIVE)
	P.hire(s, P.RACE_ENGINEER)
	P.hire_driver(s, P.TITULAR, 2)
	P.hire_driver(s, P.RESERVE)
	C.go_to(s, D.at(1, 20))
	return s


## A equipe do jogador, como está, na forma de uma rival.
func _as_rival(s: RefCounted) -> Dictionary:
	var state := F.state(s)
	var team: Dictionary = R.team()
	var obligations: Array = D.section(s, "economy")["obligations"]
	team.merge({"cashCents": state["finance"]["cashCents"], "ledger": R.condensed(state["finance"]["ledger"]),
			"commercial": C.section(s).merged({"nextOffersAt": null}, true),
			"economy": Obligations.empty_section().merged({"obligations": obligations.filter(func(o: Dictionary) -> bool: return not o["kind"] in R.KINDS)}, true)}, true)
	return Payroll.replace(R.cursor(team, state["nextEntitySequence"]), R.slice()["rules"], R.wages(P.people(s)["contracts"]), R.now(D.at(1, 20))).value


func test_player_and_rival_month_by_month(t) -> void:
	var s := _player()
	var rival := _as_rival(s)
	t.eq([P.people(s)["contracts"].size(), C.section(s)["contracts"].size(), rival["team"]["commercial"]["nextBroadcastAt"]], [9, 7, null], "cenário")
	for month in range(2, 13):
		var until := D.at(month, SimDate.DAYS_IN_MONTH[month - 1], 23)
		C.go_to(s, until)
		rival = R.run(rival, until)
		var finance: Dictionary = F.state(s)["finance"]
		t.eq(R.totals(rival["team"]["ledger"]), R.totals(R.condensed(finance["ledger"])), "mês %d: os mesmos totais por tipo" % month)
		t.eq([rival["team"]["cashCents"], Delinquency.oldest_due(rival["team"]["economy"]["obligations"])], [finance["cashCents"], {}], "mês %d: o mesmo caixa, sem atraso" % month)
	t.eq([R.owed(rival["team"], "facility_maintenance"), D.section(s, "economy")["obligations"]], [[], []], "nada em aberto em 31/12, dos dois lados")


## Vencida em 1/1 na Bronze: aos 120 dias a rival continua, a do jogador acabaria.
func test_rival_insolvency_does_not_end_the_career(t) -> void:
	var e := R.created()
	var broke := R.rival(e)
	# Sem caixa e sem patrocínio a receber: só o capital que as despesas de 1/1 levaram.
	var spent: int = broke["cashCents"]
	broke["cashCents"] = 0
	broke["ledger"]["season"].append({"season": 1, "month": 1, "kind": "marketing", "amountCents": -spent})
	var received := 0
	for c: Dictionary in broke["commercial"]["contracts"]:
		for i: Dictionary in c["schedule"]:
			received += i["amountCents"]
			c["finalShareCents"] += i["amountCents"]
		c["schedule"] = []
	t.is_true(received > 0, "havia parcelas a receber")
	var opened := M.restore(e, R.registry())
	t.ok(opened, "abre")
	var s: RefCounted = opened.value
	for when: Array in [[D.at(2, 1, 1), 31, "attention"], [D.at(4, 1, 1), 90, "crisis"], [D.at(5, 1, 1), 120, "crisis"], [D.at(6, 4, 3), 154, "crisis"]]:
		C.go_to(s, when[0])
		var team: Dictionary = R.section(s)["teams"][0]
		var oldest := Delinquency.oldest_due(team["economy"]["obligations"])
		# Só a multa de quem outra equipe levou pode entrar (DEV-025B), e ela não paga o que está vencido.
		var owing: int = Obligations.with_status(team["economy"]["obligations"], Obligations.OVERDUE).reduce(
				func(sum: int, o: Dictionary) -> int: return sum + o["amountCents"], 0)
		var sold: bool = team["ledger"]["season"].any(func(l: Dictionary) -> bool: return l["kind"] == "transfer_income")
		t.eq([Delinquency.days_late(oldest, when[0]), team["cashCents"] == 0 or (sold and team["cashCents"] < owing), F.state(s)["endedAt"]],
				[when[1], true, null], "%d dias de atraso: a carreira segue" % when[1])
		t.eq(R.ask(s, "team", {"teamId": R.TEAM}).value["financialStatus"], when[2], "situação")
		t.ok(M.restore(s.capture_snapshot().value, R.registry()), "salva e reabre")
	t.is_true(R.owed(R.section(s)["teams"][0], "salary_capped", Obligations.OVERDUE).size() == 5, "todas as parcelas ficam vencidas em bloco")
	t.is_true(R.section(s)["teams"].slice(1).all(func(x: Dictionary) -> bool: return Delinquency.oldest_due(x["economy"]["obligations"]).is_empty()), "as outras estão em dia")


## O fim da carreira do jogador não é da rival (M28).
func test_ended_player_career_still_opens(t) -> void:
	var s := R.career()
	C.go_to(s, D.at(1, 1, 1))
	var state := F.state(s)
	var e: Dictionary = s.capture_snapshot().value
	var cash: int = state["finance"]["cashCents"]
	T.post(e, "marketing", state["team"]["id"], -cash)
	s = M.restore(e, R.registry()).value
	C.go_to(s, D.at(12, 31))
	t.is_true(F.state(s)["endedAt"] != null, "o jogador quebra")
	t.ok(M.restore(s.capture_snapshot().value, R.registry()), "e o save abre, com as rivais em dia")
	t.eq(P.ask(s, "rivals:next_due").value, null, "sem vencimentos: o tempo não anda mais")
