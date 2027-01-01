extends RefCounted
## DEV-021C T08 e T09 — salvar, reabrir e repetir com a multa pendente, vencida e
## paga; adulterações do save, cada uma pelo próprio motivo (§4.6). Alvo da M16.

const Composition := preload("res://ui/composition/career_composition.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")
const EconomyModule := preload("res://modules/economy/economy_module.gd")
const PeopleModule := preload("res://modules/people/people_module.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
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


func _reopened(t, s: RefCounted, name: String) -> RefCounted:
	var lab := Lab.open(P.registry())
	t.ok(lab.store.write_snapshot("slot:1", s.capture_snapshot().value), "%s: grava" % name)
	var loaded: Result = lab.store.load_slot("slot:1")
	lab.close()
	t.ok(loaded, "%s: abre" % name)
	var opened: RefCounted = Composition.open(loaded.value["validated"], P.registry()).value
	t.eq(opened.capture_snapshot().value, s.capture_snapshot().value, "%s: idêntico" % name)
	return opened


func _ended() -> RefCounted:
	var made := TL.in_debt()
	P.terminate(made[0], made[1]["id"])
	return made[0]


func test_same_future(t) -> void:
	for case: Array in [["pendente", D.at(2, 3), 0, ["pending"]], ["véspera", D.at(2, 28, 23), 0, ["pending"]], ["vencida", D.at(3, 2), 0, ["overdue"]], ["paga", D.at(3, 2), 5000000, []]]:
		var s := _ended()
		if case[2] > 0:
			TL.settle(s, case[2])
		C.go_to(s, case[1])
		t.eq(TL.debts(s).map(func(o: Dictionary) -> String: return o["status"]), case[3], case[0])
		var again := _reopened(t, s, case[0])
		for one: RefCounted in [s, again]:
			C.go_to(one, D.at(3, 20))
			TL.settle(one, 500000000)
			t.ok(P.offer_driver(one, P.drivers(one, P.ROOKIE)[0]["personId"], "titular", TL.MONTHLY), "%s: contrata" % case[0])
			C.go_to(one, D.at(5, 2))
		t.eq(TL.debts(s), [], "%s: acaba paga" % case[0])
		t.is_true(Codec.encode(again.capture_snapshot().value).value == Codec.encode(s.capture_snapshot().value).value, "%s: mesmo futuro, byte a byte" % case[0])
	t.eq(_ended().capture_snapshot().value, _ended().capture_snapshot().value, "replay desde a criação")


## A multa de dezembro vence em 1/1 e fica guardada: o turno para antes dela.
func test_december(t) -> void:
	var made := TL.hired("titular", 3)
	var s: RefCounted = made[0]
	TL.spend_all(s, 11)
	C.go_to(s, D.at(12, 3))
	t.ok(P.terminate(s, made[1]["id"]), "rescinde")
	C.go_to(s, D.at(12, 31, 23))
	t.eq(TL.debts(s).map(func(o: Dictionary) -> Array: return [o["dueAt"], o["status"]]), [[D.at(1, 1, 0, 2), "pending"]], "pendente")
	_reopened(t, s, "31/12")


## A forma das seções é a de antes, com e sem multa adiada.
func test_versions(t) -> void:
	t.eq([EconomyModule.SECTION_VERSION, PeopleModule.SECTION_VERSION], [2, 5], "economy sem mudança; people só pelas DEV-025A e DEV-025B")
	var made := TL.hired()
	t.ok(P.terminate(made[0], made[1]["id"]), "à vista")
	_reopened(t, made[0], "sem multa adiada")


func test_tampered(t) -> void:
	var made := TL.in_debt()
	var s: RefCounted = made[0]
	var id: String = made[1]["id"]
	var march: Dictionary = E.section(s)["obligations"].filter(func(o: Dictionary) -> bool: return o["key"] == id and o["installment"] == 1)[0]
	P.terminate(s, id)
	var good: Dictionary = s.capture_snapshot().value
	t.ok(M.restore(good, P.registry()), "controle")
	var next: int = F.state(s)["nextEntitySequence"]
	var debt := func(e: Dictionary) -> Dictionary: return e["obligations"].filter(func(o: Dictionary) -> bool: return o["kind"] == TL.KIND)[0]
	var last := func(p: Dictionary) -> Dictionary: return p["persons"].filter(func(x: Dictionary) -> bool: return x["id"] == made[1]["personId"])[0]["history"][-1]
	for case: Array in [
			["obligation_phase_invalid", func(e: Dictionary, _p) -> void: debt.call(e)["phase"] = "maintenance"],
			["obligation_deferred_invalid", func(e: Dictionary, _p) -> void: debt.call(e)["voluntary"] = true],
			["obligation_deferred_invalid", func(e: Dictionary, _p) -> void: debt.call(e)["stopsTurn"] = true],
			["obligation_deferred_invalid", func(e: Dictionary, _p) -> void: debt.call(e)["requester"] = "facilities"],
			["obligation_deferred_invalid", func(e: Dictionary, _p) -> void: debt.call(e)["key"] = made[1]["personId"]],
			["obligation_deferred_invalid", func(e: Dictionary, _p) -> void: debt.call(e)["key"] = "staff_contract:%d" % next],
			["obligation_deferred_invalid", func(e: Dictionary, _p) -> void: e["obligations"].append(debt.call(e).merged({"id": march["id"], "installment": 9}, true))],
			["obligation_amount_invalid", func(e: Dictionary, _p) -> void: debt.call(e)["amountCents"] = 0],
			["obligation_due_invalid", func(e: Dictionary, _p) -> void: debt.call(e)["dueAt"]["day"] = 2],
			["obligation_status_invalid", func(e: Dictionary, _p) -> void: debt.call(e)["dueAt"]["month"] = 4],
			["obligation_status_invalid", func(e: Dictionary, _p) -> void: debt.call(e)["status"] = "overdue"],
			["termination_debt_unfounded", func(e: Dictionary, _p) -> void: debt.call(e)["amountCents"] -= 1],
			["termination_debt_unfounded", func(e: Dictionary, _p) -> void: debt.call(e)["key"] = "staff_contract:1"],
			["termination_debt_unfounded", func(_e, p: Dictionary) -> void: last.call(p)["data"]["penaltyCents"] += 1],
			["termination_debt_unfounded", func(_e, p: Dictionary) -> void: last.call(p)["at"] = D.at(1, 31)],
			["terminated_payroll_pending", func(e: Dictionary, _p) -> void: e["obligations"].append(march.merged({"installment": 7}, true))]]:
		var bad := good.duplicate(true)
		case[1].call(bad["payload"]["modules"]["economy"]["data"], bad["payload"]["modules"]["people"]["data"])
		t.eq(L.deep(M.restore(bad, P.registry())), case[0], case[0])
	# Limite conhecido: sem a multa, o save é o de quem já a pagou.
	var erased := good.duplicate(true)
	var section: Dictionary = erased["payload"]["modules"]["economy"]["data"]
	section["obligations"] = section["obligations"].filter(func(o: Dictionary) -> bool: return o["kind"] != TL.KIND)
	t.ok(M.restore(erased, P.registry()), "multa apagada não é detectada (§4.6)")


## Uma multa de hoje, às 0h, ainda não processada, abre e é cobrada depois. Outro
## módulo tem um vencimento na fase anterior, onde o calendário fica parado.
func test_due_today(t) -> void:
	var others := [D.owner("agenda", [D.item(D.at(3, 1), "income", "antes")])]
	var made := TL.in_debt("titular", 1, others)
	var s: RefCounted = made[0]
	P.terminate(s, made[1]["id"])
	TL.settle(s, 5000000)
	C.go_to(s, D.at(2, 28, 23))
	t.ok(D.step(s, D.at(3, 1)), "um passo")
	t.eq([D.position(s), TL.debts(s).map(func(o: Dictionary) -> String: return o["status"])], [{"instant": D.at(3, 1), "phase": "income"}, ["pending"]], "à 0h, antes da folha")
	var opened := M.restore(s.capture_snapshot().value, P.registry(others))
	t.ok(opened, "abre")
	C.go_to(opened.value, D.at(3, 1, 1))
	t.eq([TL.debts(opened.value), L.entries(opened.value, TL.KIND).size()], [[], 1], "e é paga")
