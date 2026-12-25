extends RefCounted
## DEV-015 T06 — a temporada inteira: transmissão, parcelas de vários contratos e
## folha no mesmo instante, salvando e reabrindo no meio (A05 a A07, B2).

const Result := preload("res://core/contracts/result.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


func test_broadcast_is_the_first_income(t) -> void:
	var s := C.career(30, [E.client("staff", [D.item(D.at(1, 1), "payroll", "folha")])])
	var opening: int = F.state(s)["finance"]["ledger"].size()
	var turn := D.turn(s)
	t.eq(D.trace(turn.value["steps"]).slice(0, 2), ["income:commercial/broadcast", "payroll:staff/folha"], "antes da folha")
	t.eq(turn.value["stoppedBy"], "limit", "não para o turno")
	var first: Dictionary = F.state(s)["finance"]["ledger"][opening]
	t.eq([first["kind"], first["amountCents"], first["referenceId"], first["day"]], ["broadcast_income", 200000000, "team:1", 1], "integral, da equipe, em 1/1")


func test_whole_season(t) -> void:
	var registry := C.registry(30, [E.client("staff")])
	var s := M.created(registry)
	for slot: String in [C.MAIN, C.FRONT]:
		t.ok(C.accept(s, C.offers_of(s, slot)[0]["id"]), "assina %s" % slot)
	C.run_to(s, D.at(1, 2))
	# Caixa zerado: a folha do dia 1 só cabe com as parcelas do mesmo instante.
	t.ok(E.emit(s, [["charge_requested", E.charge("marketing", E.balance(s)["cashCents"], "ajuste")]]), "zera o caixa")
	var monthly: int = C.section(s)["contracts"].reduce(func(sum: int, c: Dictionary) -> int: return sum + c["schedule"][0]["amountCents"], 0)
	t.ok(E.emit(s, [["obligation_requested", E.commitment("folha", range(2, 13).map(
			func(m: int) -> Dictionary: return E.due(monthly, D.at(m, 1), "payroll", true)))]]), "folha igual às parcelas")
	for month in range(2, 13):
		t.ok(C.run_to(s, D.at(month, 1)), "mês %d" % month)
		t.eq([E.section(s)["overdueSince"], E.open(s, "overdue")], [null, []], "mês %d: folha paga, sem vencida" % month)
		if month == 6:
			t.ok(C.accept(s, C.offers_of(s, "sponsor_slot:helmets")[0]["id"]), "terceiro contrato em junho")
		C.run_to(s, D.at(month, 14, 9))
		var saved: Dictionary = s.capture_snapshot().value
		var again := M.restore(saved, registry)
		t.ok(again, "mês %d: reabre" % month)
		s = again.value
		t.eq(s.capture_snapshot().value, saved, "mês %d: idêntico" % month)
	C.run_to(s, D.at(12, 31, 23))
	_check_year(t, s)


func _check_year(t, s: RefCounted) -> void:
	var contracts: Array = C.section(s)["contracts"]
	t.eq(contracts.size(), 3, "três contratos")
	var received := C.entries(s, "sponsor_income")
	for contract: Dictionary in contracts:
		var own := received.filter(func(e: Array) -> bool: return e[0] == contract["id"])
		var signed: int = contract["signedAt"]["month"]
		t.eq(own.map(func(e: Array) -> int: return e[1]), range(signed, 13), "%s: um recebimento por mês, com a própria referência" % contract["id"])
		t.eq(own.reduce(func(sum: int, e: Array) -> int: return sum + e[2], 0), contract["season1ValueCents"] - contract["finalShareCents"],
				"%s: valor da temporada 1 menos a parte final" % contract["id"])
		t.eq([contract["schedule"], contract["finalShareStatus"]], [[], "dormant"], "%s: só o final em aberto" % contract["id"])
	t.eq(C.entries(s, "broadcast_income"), [["team:1", 1, 200000000]], "transmissão uma única vez")
	var paid := C.log_of(s, "installments_paid")
	t.eq(paid.size(), 11, "um aviso por vencimento")
	t.eq(paid[-1][1]["items"].map(func(i: Dictionary) -> Array: return [i["contractId"], i["installment"]]),
			[[contracts[0]["id"], 11], [contracts[1]["id"], 11], [contracts[2]["id"], 6]], "com as três parcelas de dezembro")


## Resto da divisão: valores que não dividem por doze, assinados em cada mês.
func test_remainders_settle(t) -> void:
	var s := C.career()
	C.run_to(s, D.at(8, 1))
	t.ok(C.accept(s, C.offers_of(s, C.MAIN)[0]["id"]), "assina em agosto")
	var contract: Dictionary = C.section(s)["contracts"][0]
	t.eq(contract["season1ValueCents"], 100000000, "5/12 de 2,4 milhões")
	C.run_to(s, D.at(12, 2))
	var total: int = C.entries(s, "sponsor_income").reduce(func(sum: int, e: Array) -> int: return sum + e[2], 0)
	t.eq(total + contract["finalShareCents"], 100000000, "centavo a centavo")
