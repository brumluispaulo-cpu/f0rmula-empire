extends RefCounted
## DEV-018 T02 — manutenção: valor por nível, parcela de hoje, mudança de nível e
## remoção, inclusive em dezembro, e venda em 1º/1 antes do primeiro turno (§4.3;
## A06, M4, M13, M14, M15).

const Result := preload("res://core/contracts/result.gd")
const Recurring := preload("res://core/domain/economy/recurring.gd")
const Upkeep := preload("res://core/domain/facilities/upkeep.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")

const FACILITY := {"id": "facility_instance:7", "facilityId": "facility:training_center", "level": 2}
const BASE := 400000  # centro de treinamento, por nível e por mês


## [nome, [[mês, dia, valor]...]] do único pedido; [] se nenhum.
func _brief(r: Result) -> Array:
	if r.value.is_empty():
		return []
	var e: Dictionary = r.value[0]
	return [e["name"], e["payload"].get("installments", []).map(func(i: Dictionary) -> Array: return [i["dueAt"]["month"], i["dueAt"]["day"], i["amountCents"]])]


func _months(from: int, amount: int) -> Array:
	return range(from, 13).map(func(m: int) -> Array: return [m, 1, amount])


func test_include_current_day(t) -> void:
	var plan := func(when: Dictionary, include: Variant, kind: String = "facility_maintenance") -> Result:
		return Recurring.monthly_schedule({"amountCents": 5, "startAt": when, "kind": kind, "includeCurrentDay": include})
	for case: Array in [[D.at(1, 1), true, 12, 1], [D.at(1, 1), false, 11, 2], [D.at(1, 1, 1), true, 11, 2], [D.at(1, 2), true, 11, 2], [D.at(12, 1), true, 1, 12]]:
		var got: Array = plan.call(case[0], case[1]).value["installments"]
		t.eq([got.size(), got[0]["dueAt"]], [case[2], D.at(case[3], 1)], "%s, %s" % [case[0], case[1]])
	t.eq(plan.call(D.at(12, 1), false).value["installments"], [], "sem a de hoje, dezembro fica vazio")
	for bad: Array in [[1, "facility_maintenance"], [null, "facility_maintenance"], [true, "salary_other"]]:
		t.eq(L.why(plan.call(D.at(1, 1), bad[0], bad[1])), [Result.INVALID_ARGUMENT, "include_current_day_invalid"], str(bad))


func test_register(t) -> void:
	var slice := L.slice()
	t.eq(_brief(Upkeep.register(slice, FACILITY, D.at(1, 1), true)), ["obligation_requested", _months(1, 2 * BASE)], "abertura: doze meses pelo nível")
	t.eq(_brief(Upkeep.register(slice, FACILITY, D.at(1, 1), false)), ["obligation_requested", _months(2, 2 * BASE)], "construção concluída em 1/1: desde fevereiro")
	t.eq(_brief(Upkeep.register(slice, FACILITY, D.at(12, 1), false)), [], "construção em dezembro: nenhum pedido")
	var payload: Dictionary = Upkeep.register(slice, FACILITY, D.at(1, 1), true).value[0]["payload"]
	t.eq([payload["key"], payload["kind"], payload["voluntary"], payload["installments"][0]],
			[FACILITY["id"], "facility_maintenance", false, {"amountCents": 2 * BASE, "dueAt": D.at(1, 1), "phase": "maintenance", "stopsTurn": false}], "compromisso")


func test_change_of_level(t) -> void:
	var slice := L.slice()
	t.eq(_brief(Upkeep.change(slice, FACILITY, 3, D.at(5, 10), 0)), ["obligation_replaced", _months(6, 3 * BASE)], "novo nível a partir do dia 1 seguinte")
	t.eq(_brief(Upkeep.change(slice, FACILITY, 3, D.at(5, 1), 0)), ["obligation_replaced", _months(6, 3 * BASE)], "conclusão no dia 1: o mês da conclusão não muda (M4)")
	t.eq(_brief(Upkeep.change(slice, FACILITY, 1, D.at(5, 1), 777)), ["obligation_replaced", [[5, 1, 777]] + _months(6, BASE)], "a de hoje fica pelo valor registrado (R1)")
	t.eq(_brief(Upkeep.change(slice, FACILITY, 0, D.at(5, 1), 777)), ["obligation_replaced", [[5, 1, 777]]], "removida no dia 1: só a de hoje (M15)")
	t.eq(_brief(Upkeep.change(slice, FACILITY, 0, D.at(5, 2), 0)), ["obligation_cancelled", []], "removida: cancela (M13)")
	t.eq(_brief(Upkeep.change(slice, FACILITY, 3, D.at(12, 5), 0)), ["obligation_cancelled", []], "dezembro: nada a substituir (B3)")
	t.eq(_brief(Upkeep.change(slice, FACILITY, 1, D.at(12, 1), 777)), ["obligation_replaced", [[12, 1, 777]]], "1/12: a de hoje")


func test_is_open_today(t) -> void:
	for case: Array in [[D.at(3, 1), "", true], [D.at(3, 1), "income", true], [D.at(3, 1), "maintenance", false], [D.at(3, 1), "construction", false],
			[D.at(3, 1, 1), "", false], [D.at(3, 2), "", false]]:
		t.eq(Upkeep.is_open_today(L.now(case[0], case[1])), case[2], "%s, fase '%s'" % [case[0], case[1]])


## Venda em 1º/1 antes do primeiro passo: janeiro é devido e pago (B5, R1).
func test_sale_and_removal_before_the_first_turn(t) -> void:
	var s := L.career([L.AERO])
	var aero: String = L.of(s, L.AERO)["id"]
	t.eq(L.upkeep(s, aero), L.months(1, 600000), "abertura: janeiro a dezembro")
	t.ok(L.sell(s, L.AERO), "vende o centro")
	t.eq([L.of(s, L.AERO), L.upkeep(s, aero)], [{}, [[1, 600000]]], "saiu; janeiro continua devido")
	C.go_to(s, D.at(2, 2))
	t.eq(L.entries(s, "facility_maintenance").filter(func(e: Array) -> bool: return e[0] == -600000).size(), 1, "janeiro pago uma vez, fevereiro não")
	t.eq(L.upkeep(s, aero), [], "nada em aberto")


## Duas vendas no mesmo dia 1: a parcela do dia não cai para o nível intermediário.
func test_two_sales_on_the_first(t) -> void:
	var s := L.career([L.AERO], [D.owner("clock", [D.item(D.at(2, 1), "income", "parada")])])  # faz existir a posição (1/2, 0h, income)
	var aero: String = L.of(s, L.AERO)["id"]
	L.upgrade(s, L.AERO)
	C.go_to(s, D.at(1, 31, 23))
	t.eq([L.of(s, L.AERO)["level"], L.upkeep(s, aero)], [2, L.months(2, 1200000)], "nível 2 desde 21/1")
	t.ok(D.step(s, D.at(2, 1)), "primeira fase de 1/2")
	t.eq(D.position(s), L.now(D.at(2, 1), "income"), "antes da manutenção")
	t.ok(L.sell(s, L.AERO), "nível 2")
	t.eq(L.upkeep(s, aero), [[2, 1200000]] + L.months(3, 600000), "fevereiro pelo nível 2")
	t.ok(L.sell(s, L.AERO), "nível 1")
	t.eq(L.upkeep(s, aero), [[2, 1200000]], "fevereiro ainda pelo nível 2")
	C.go_to(s, D.at(3, 2))
	var paid: Array = L.entries(s, "facility_maintenance").map(func(e: Array) -> int: return e[0])
	t.eq([paid.count(-600000), paid.count(-1200000)], [1, 3 + 1], "janeiro no nível 1 e fevereiro no 2, uma vez cada; a fábrica paga 1.200.000 em três meses")


func test_december(t) -> void:
	var s := L.career([L.AERO])
	var aero: String = L.of(s, L.AERO)["id"]
	C.go_to(s, D.at(11, 25))
	t.ok(L.upgrade(s, L.AERO), "20 dias: 15/12")
	C.go_to(s, D.at(12, 14, 23))
	t.eq([L.of(s, L.AERO)["level"], L.upkeep(s, aero)], [1, []], "dezembro já pago")
	C.go_to(s, D.at(12, 15))
	t.eq([L.of(s, L.AERO)["level"], L.upkeep(s, aero)], [2, []], "melhoria concluída em dezembro sem parcela (B3)")
	for level in [1, 0]:
		t.ok(L.sell(s, L.AERO), "venda até o nível %d em dezembro" % level)
	t.eq([L.of(s, L.AERO), L.upkeep(s, aero)], [{}, []], "removida em dezembro")
