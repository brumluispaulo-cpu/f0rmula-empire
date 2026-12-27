extends RefCounted
## DEV-021C T05 — o vencimento da multa e a fila das vencidas (E8), sem caso
## especial para ela.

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


## Rescindido em 3/2, com o atraso anterior quitado e `cents` em caixa.
func _waiting(cents: int, seasons: int = 1) -> Array:
	var made := TL.in_debt("titular", seasons)
	P.terminate(made[0], made[1]["id"])
	var debt: Dictionary = TL.debts(made[0])[0]
	TL.settle(made[0], cents)
	return [made[0], debt]


func _stage(s: RefCounted) -> Array:
	var got: Dictionary = P.ask(s, "economy:delinquency").value
	return [got["stage"], got["days"], got["nextMilestoneAt"]]


## P1: a que cabe é paga no dia 1, antes de uma maior, vencida há mais tempo.
func test_paid_before_a_larger_late_bill(t) -> void:
	var made := TL.hired()
	var s: RefCounted = made[0]
	E.emit(s, [["obligation_requested", E.commitment("enorme", [E.due(E.balance(s)["cashCents"] * 3, D.at(1, 10))])]])
	C.go_to(s, D.at(2, 3))
	t.ok(P.terminate(s, made[1]["id"]), "rescinde")
	var debt: Dictionary = TL.debts(s)[0]
	C.go_to(s, D.at(3, 1))
	t.eq(L.entries(s, TL.KIND), [[-2732143, debt["id"]]], "paga, com o ID da obrigação")
	t.eq([TL.debts(s), E.open(s, "overdue")], [[], ["enorme#0"]], "a maior segue vencida")


func test_paid_when_it_fits_exactly(t) -> void:
	for case: Array in [[2732143, true], [2732142, false]]:
		var made := _waiting(case[0])
		var s: RefCounted = made[0]
		t.eq([E.open(s, "overdue"), TL.debts(s), E.section(s)["overdueSince"]], [[], [made[1]], null], "a multa continua, sem outra vencida ao lado")
		C.go_to(s, D.at(2, 28, 22))
		var turn := D.turn(s)
		t.eq([L.entries(s, TL.KIND).size(), TL.debts(s).map(func(o: Dictionary) -> String: return o["status"])], [1, []] if case[1] else [0, ["overdue"]], str(case))
		# A manutenção do mesmo dia também não cabe, e o turno para nos dois casos.
		t.eq([turn.value["stoppedBy"], turn.value["to"], turn.value["steps"].back()["phase"]], ["mandatory", D.at(3, 1), "notice"], "avisa e para na 0h do dia 1")
		var phases: Array = turn.value["steps"].map(func(p: Dictionary) -> String: return p["phase"])
		t.is_true(phases.find("payroll") >= 0 and phases.find("payroll") < phases.find("maintenance"), "fase da folha, antes da manutenção")


## Sozinha, a multa também para o turno.
func test_alone_it_stops_the_turn(t) -> void:
	var made := _waiting(0, 5)
	var s: RefCounted = made[0]
	var penalty: int = made[1]["amountCents"]
	var upkeep := 0
	for o: Dictionary in s.query(F.qry("economy:obligations")).value:
		upkeep += o["amountCents"] if o["dueAt"]["month"] == 3 and o["kind"] != TL.KIND else 0
	t.is_true(upkeep < penalty, "controle: a manutenção é menor que a multa")
	TL.income(s, upkeep)
	C.go_to(s, D.at(2, 28, 22))
	t.eq(D.turn(s).value["stoppedBy"], "mandatory", "para")
	t.eq(E.open(s, "overdue"), [made[1]["key"] + "#1"], "só a multa venceu")
	t.eq(_stage(s), ["alert", 0, D.at(5, 30)], "o prazo conta do vencimento dela")
	TL.income(s, penalty - 1)
	t.eq(TL.debts(s).size(), 1, "um centavo a menos não quita")
	TL.income(s, 1)
	t.eq([L.entries(s, TL.KIND), TL.debts(s), E.section(s)["overdueSince"]], [[[-penalty, made[1]["id"]]], [], null], "quitada com a receita")


## Marcos dos 90 e dos 120 dias, a partir de 1/3; aos 120, a Bronze encerra.
func test_counts_for_the_milestones(t) -> void:
	var made := _waiting(0)
	var s: RefCounted = made[0]
	C.go_to(s, D.at(5, 29, 23))
	t.eq([_stage(s), TL.debts(s)[0]["status"]], [["alert", 89, D.at(5, 30)], "overdue"], "véspera")
	C.go_to(s, D.at(5, 30))
	t.eq(_stage(s), ["crisis", 90, D.at(6, 29)], "crise")
	C.go_to(s, D.at(6, 28, 23))
	t.eq(F.state(s)["endedAt"], null, "119 dias")
	C.go_to(s, D.at(6, 29))
	t.eq(F.state(s)["endedAt"], D.at(6, 29), "120 dias")


## A fila quita da mais antiga para a mais nova, com a multa no lugar dela.
func test_settled_in_order(t) -> void:
	var made := TL.in_debt()
	var s: RefCounted = made[0]
	P.terminate(s, made[1]["id"])
	C.go_to(s, D.at(4, 2))
	var late: Array = s.query(F.qry("economy:obligations")).value.filter(func(o: Dictionary) -> bool: return o["status"] == "overdue")
	var place := late.map(func(o: Dictionary) -> String: return o["kind"]).find(TL.KIND)
	t.is_true(place > 0 and place < late.size() - 1, "há vencidas antes e depois da multa")
	var until := 0
	for o: Dictionary in late.slice(0, place + 1):
		until += o["amountCents"]
	TL.income(s, until)
	t.eq(E.open(s, "overdue").size(), late.size() - place - 1, "quita até a multa, e só")
	t.eq(L.entries(s, TL.KIND).size(), 1, "a multa entre elas")
