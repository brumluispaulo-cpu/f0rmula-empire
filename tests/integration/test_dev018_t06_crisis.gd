extends RefCounted
## DEV-018 T06 — crise (vencida sintética de 90 dias): obra nova recusada, venda e
## cancelamento aceitos; a manutenção segue (F7; A09, M9).

const Result := preload("res://core/contracts/result.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")

const DEBT := 10000000000000


func test_crisis(t) -> void:
	var s := L.career([L.AERO, "facility:research_body"])
	t.ok(L.upgrade(s, L.AERO), "obra pedida em 1/1")
	E.emit(s, [["obligation_requested", E.commitment("folha", [E.due(DEBT, D.at(1, 2))])]])
	C.go_to(s, D.at(3, 13))
	t.eq(L.of(s, L.AERO)["level"], 2, "a obra paga termina, mesmo com atraso")
	t.eq(L.why(L.upgrade(s, L.AERO)), [Result.INVALID_STATE, "insufficient_free_cash"], "alerta: só o caixa barra")
	C.go_to(s, D.at(4, 2))
	for r: Result in [L.build(s, L.TRAINING), L.upgrade(s, L.AERO), L.upgrade(s, "facility:garage")]:
		t.eq(L.why(r), [Result.INVALID_STATE, "financial_crisis"], "obra na crise")
	t.eq(L.ask(s, "quote", {"facilityId": L.TRAINING}).value["workReason"], "financial_crisis", "a cotação diz por quê")
	var cash: int = E.balance(s)["cashCents"]
	t.ok(L.sell(s, L.AERO), "venda do nível 2")
	t.ok(L.sell(s, "facility:research_body"), "venda da instalação")
	t.eq([E.balance(s)["cashCents"] - cash, L.of(s, L.AERO)["level"], L.of(s, "facility:research_body")], [23625000 + 18000000, 1, {}], "60% em caixa")
	var aero: String = L.of(s, L.AERO)["id"]
	t.eq(L.upkeep(s, aero), L.months(5, 600000), "manutenção pelo nível 1 desde maio")
	C.go_to(s, D.at(5, 1, 1))
	t.eq(L.upkeep(s, aero), L.months(6, 600000), "maio pago na crise")


## Na primeira temporada nenhuma obra dura mais que os 90 dias até a crise: o
## prazo aqui é sintético.
func test_cancel_in_the_crisis(t) -> void:
	var rules := L.slice().duplicate(true)
	rules["levels"][1]["days"] = 200
	var s := L.career([], [], true, rules)
	t.ok(L.upgrade(s, "facility:garage"), "obra de 200 dias")
	E.emit(s, [["obligation_requested", E.commitment("folha", [E.due(DEBT, D.at(1, 2))])]])
	C.go_to(s, D.at(4, 2))
	t.eq(L.why(L.upgrade(s, "facility:headquarters")), [Result.INVALID_STATE, "financial_crisis"], "em crise")
	var work: String = L.section(s)["works"][0]["id"]
	t.ok(L.cancel(s, work), "cancelamento aceito")
	t.eq([L.entries(s, "facility_cancel_refund"), L.section(s)["works"], L.of(s, "facility:garage")["level"]], [[[19687500, work]], [], 1], "metade, no nível em que estava")
