extends RefCounted
## DEV-021C T06 — a cotação é o resultado, em centavos, com e sem conta vencida.
## Alvos das M7, M12 e M13.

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


## Contratado antes de `month`, com o salário desse mês vencido, no dia 3.
func _late_in(month: int, seasons: int) -> Array:
	var made := TL.hired("titular", seasons)
	TL.spend_all(made[0], month - 1)
	C.go_to(made[0], D.at(month, 3, 9))
	return made


func test_the_quote_is_the_result(t) -> void:
	for case: Array in [["§1", TL.in_debt(), 2732143, D.at(3, 1)], ["§1, funcionário", TL.in_debt(""), 2732143, D.at(3, 1)],
			["5 temporadas", TL.in_debt("titular", 5), 14732143, D.at(3, 1)], ["novembro", _late_in(11, 1), 483333, D.at(12, 1)],
			["dezembro", _late_in(12, 1), 233871, D.at(1, 1, 0, 2)], ["dezembro, 3 temporadas", _late_in(12, 3), 6233871, D.at(1, 1, 0, 2)]]:
		var s: RefCounted = case[1][0]
		var contract: Dictionary = case[1][1]
		var name: String = case[0]
		var quote := TL.quote(s, contract["id"])
		var pending := P.payroll(s, contract["id"]).size() - 1
		var before := E.balance(s)
		t.eq([quote["contractId"], quote["personId"], quote["penaltyCents"], quote["cancelledPayrollCents"], quote["overdueCents"], quote["freeCashCents"], quote["blockedBy"], quote["dueAt"]],
				[contract["id"], contract["personId"], case[2], pending * TL.MONTHLY, TL.MONTHLY, before["freeCashCents"], null, case[3]], name)
		t.eq(quote.size(), 9, "%s: nove campos" % name)
		t.ok(P.terminate(s, contract["id"]), "%s: aceita" % name)
		t.eq(E.balance(s)["freeCashCents"], quote["freeCashAfterCents"], "%s: o caixa livre cotado" % name)
		t.eq(TL.debts(s).map(func(o: Dictionary) -> Array: return [o["amountCents"], o["dueAt"]]), [[quote["penaltyCents"], quote["dueAt"]]], "%s: a multa cotada" % name)
		t.eq(E.balance(s)["cashCents"], before["cashCents"], "%s: caixa igual" % name)


func test_paid_at_once(t) -> void:
	for seasons: int in [1, 5]:
		var made := TL.hired("titular", seasons)
		var s: RefCounted = made[0]
		C.go_to(s, D.at(2, 3))
		var quote := TL.quote(s, made[1]["id"])
		t.eq([quote["blockedBy"], quote["dueAt"]], [null, null], "à vista")
		t.ok(P.terminate(s, made[1]["id"]), "aceita")
		t.eq(E.balance(s)["freeCashCents"], quote["freeCashAfterCents"], "o caixa livre cotado, %d temporadas" % seasons)
	var made := TL.hired("titular", 5)
	P.leave_cash(made[0], 0)
	var quote := TL.quote(made[0], made[1]["id"])
	t.eq([quote["blockedBy"], quote["dueAt"], P.terminate(made[0], made[1]["id"]).is_ok], ["insufficient_free_cash", null, false], "sem vencida, sem caixa: recusa")


## Quem quita o último atraso volta a precisar de caixa livre (P2).
func test_back_to_paying_at_once(t) -> void:
	var made := TL.in_debt("titular", 5)
	var s: RefCounted = made[0]
	t.eq(TL.quote(s, made[1]["id"])["dueAt"], D.at(3, 1), "com atraso")
	TL.settle(s)
	var quote := TL.quote(s, made[1]["id"])
	t.eq([quote["dueAt"], quote["blockedBy"], L.deep(P.terminate(s, made[1]["id"]))], [null, "insufficient_free_cash", "insufficient_free_cash"], "quitado")


## A cotação não muda nada nem depende da hora.
func test_reads_only(t) -> void:
	var made := TL.in_debt()
	var s: RefCounted = made[0]
	var before := M.fingerprint(s)
	var first := TL.quote(s, made[1]["id"])
	t.eq(M.fingerprint(s), before, "só lê")
	C.go_to(s, D.at(2, 3, 23))
	t.eq(TL.quote(s, made[1]["id"]), first, "a mesma às 23h")
