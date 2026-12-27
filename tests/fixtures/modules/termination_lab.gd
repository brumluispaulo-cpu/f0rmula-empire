extends RefCounted
## FIXTURE DE TESTE (DEV-021C) — carreiras com um contratado e conta vencida, sobre
## os módulos reais do people_lab.gd.

const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const MONTHLY := 1000000
const KIND := "contract_termination"


## Um mecânico (`role` "") ou piloto por US$ 10.000 por mês, contratado em 2/1.
## [sessão, contrato]. `others`: módulos a mais.
static func hired(role: String = "titular", seasons: int = 1, others: Array = []) -> Array:
	var s := P.career([], others)
	if role == "":
		P.offer(s, P.available(s, P.MECHANIC)[0]["personId"], MONTHLY, seasons)
	else:
		P.offer_driver(s, P.drivers(s, P.ROOKIE)[0]["personId"], role, MONTHLY, seasons)
	C.go_to(s, D.at(1, 2, 1))
	return [s, P.people(s)["contracts"][0]]


## Todo o caixa sai no dia 20 de `month`; a partir do dia 1 seguinte, nada é pago.
static func spend_all(s: RefCounted, month: int) -> void:
	C.go_to(s, D.at(month, 15))
	E.emit(s, [["obligation_requested", E.commitment("tudo", [E.due(E.balance(s)["cashCents"], D.at(month, 20))])]])
	C.go_to(s, D.at(month, 20, 1))


## `hired` em 3/2, com o salário de fevereiro vencido.
static func in_debt(role: String = "titular", seasons: int = 1, others: Array = []) -> Array:
	var made := hired(role, seasons, others)
	spend_all(made[0], 1)
	C.go_to(made[0], D.at(2, 3))
	return made


static func quote(s: RefCounted, contract_id: String) -> Dictionary:
	return P.ask(s, "people:terminate_quote", {"contractId": contract_id}).value


## Multas em aberto, na ordem de pagamento.
static func debts(s: RefCounted) -> Array:
	return s.query(F.qry("economy:obligations")).value.filter(func(o: Dictionary) -> bool: return o["kind"] == KIND)


static func income(s: RefCounted, cents: int) -> void:
	E.emit(s, [["income_requested", E.charge("sponsor_income", cents, "receita")]])


## Paga o que está vencido e deixa `cents` de sobra em caixa.
static func settle(s: RefCounted, cents: int = 0) -> void:
	income(s, E.balance(s)["overdueCents"] - E.balance(s)["cashCents"] + cents)


## Obrigação de multa como a §4.3 a descreve, com o que `extra` trocar.
static func debt(number: int, contract: int, cents: int, due: Dictionary, extra: Dictionary = {}) -> Dictionary:
	return {"id": "obligation:%d" % number, "key": "staff_contract:%d" % contract, "installment": 0, "requester": "people", "kind": KIND,
			"voluntary": false, "amountCents": cents, "dueAt": due, "phase": "payroll", "stopsTurn": false, "status": "pending"}.merged(extra, true)
