extends RefCounted
## DEV-015 T06 — temporada inteira com três contratos e folha no mesmo instante,
## salvando e reabrindo a cada turno (B2, A05 a A07).

const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


func test_whole_season(t) -> void:
	var reg := C.registry(40, [E.client("staff")])
	var s := M.created(reg)
	# Só cabem com a receita do mesmo instante: o caixa entra antes da folha.
	var opening: int = E.balance(s)["cashCents"]
	E.emit(s, [["charge_requested", E.charge("marketing", opening, "zera")],
			["obligation_requested", E.commitment("janeiro", [E.due(200000000, D.at(1, 1))])]])
	t.eq(E.balance(s)["cashCents"], 0, "caixa zerado")
	D.turn(s, 1)
	t.eq([E.open(s), E.balance(s)["cashCents"]], [[], 0], "a transmissão pagou a folha de 1/1")
	C.accept(s, C.offer(s, C.SLOTS[0])["id"])
	C.accept(s, C.offer(s, C.SLOTS[1])["id"])
	E.emit(s, [["charge_requested", E.charge("marketing", E.balance(s)["cashCents"], "zera de novo")],
			["obligation_requested", E.commitment("folha", range(2, 13).map(func(m: int) -> Dictionary: return E.due(9600000, D.at(m, 1))))]])
	var paid_events := {}
	var turns := 0
	while D.now(s) != D.at(12, 31, 23) and turns < 200:
		turns += 1
		if D.now(s)["month"] == 5 and C.section(s)["contracts"].size() == 2:
			C.accept(s, C.offer(s, C.SLOTS[6])["id"])
		var done := D.turn(s)
		if not done.is_ok or done.value["stoppedBy"] == "mandatory":
			t.is_true(false, "turno %d parou: %s" % [turns, done.context if not done.is_ok else done.value])
			return
		var saved: Dictionary = s.capture_snapshot().value
		var restored := M.restore(saved, reg)
		if not restored.is_ok:
			t.is_true(false, "turno %d não reabre: %s" % [turns, restored.context])
			return
		s = restored.value
	t.eq(D.now(s), D.at(12, 31, 23), "temporada inteira")
	var contracts: Array = C.section(s)["contracts"]
	t.eq(contracts.map(func(c: Dictionary) -> int: return c["season1ValueCents"]), [240000000, 48000000, 32000000], "12/12, 12/12 e 8/12")
	for c: Dictionary in contracts:
		var entries := C.ledger(s, "sponsor_income", c["id"])
		t.eq([C.total(entries), c["schedule"], entries.size()], [c["season1ValueCents"] - c["finalShareCents"], [], 13 - c["signedAt"]["month"]],
				"%s: recebeu tudo menos a parte final" % c["id"])
		t.is_true(entries.slice(1).all(func(e: Dictionary) -> bool: return e["day"] == 1), "parcelas no dia 1")
	var broadcast := C.ledger(s, "broadcast_income")
	t.eq([broadcast.size(), broadcast[0]["month"], broadcast[0]["day"], broadcast[0]["amountCents"], broadcast[0]["referenceId"]],
			[1, 1, 1, 200000000, F.state(s)["team"]["id"]], "transmissão integral, uma vez")
	t.eq([E.open(s), E.section(s)["overdueSince"]], [[], null], "nenhuma folha vencida")
	t.eq(E.ledger_sum(s), E.balance(s)["cashCents"], "razão fecha com o caixa")


## Um pedido por contrato no mesmo instante e um evento com todos (B2, O-02).
func test_installments_of_several_contracts(t) -> void:
	var s := C.career()
	for i in 3:
		C.accept(s, C.offer(s, C.SLOTS[i])["id"])
	D.turn(s, 1)
	var ids: Array = C.section(s)["contracts"].map(func(c: Dictionary) -> String: return c["id"])
	C.go_to(s, D.at(1, 31, 23))
	var before: int = F.state(s)["finance"]["ledger"].size()
	var r := D.step(s, D.at(2, 1))
	t.eq(C.events(r, "installments_paid"), [["commercial.installments_paid", {"at": D.at(2, 1), "items": [
			{"contractId": ids[0], "installment": 1, "amountCents": 8000000}, {"contractId": ids[1], "installment": 1, "amountCents": 1600000},
			{"contractId": ids[2], "installment": 1, "amountCents": 1600000}]}]], "um evento com as três")
	var entries: Array = F.state(s)["finance"]["ledger"].slice(before)
	t.eq(entries.map(func(e: Dictionary) -> Array: return [e["kind"], e["referenceId"], e["amountCents"]]),
			[["sponsor_income", ids[0], 8000000], ["sponsor_income", ids[1], 1600000], ["sponsor_income", ids[2], 1600000]], "um lançamento por contrato")
