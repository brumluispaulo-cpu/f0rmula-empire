extends RefCounted
## Manutenção mensal como compromisso no `economy` (DEV-018 §4.3). Puro: devolve
## os pedidos [{name, payload}], com `key` = ID da instalação.

const Result := preload("res://core/contracts/result.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Recurring := preload("res://core/domain/economy/recurring.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const Costs := preload("res://core/domain/facilities/facility_costs.gd")

const REQUESTED := "obligation_requested"
const REPLACED := "obligation_replaced"
const CANCELLED := "obligation_cancelled"
const KIND := "facility_maintenance"


## Registro de uma instalação que ainda não tem compromisso, no nível dela.
## `include_today`: se `at` é a 0h de um dia 1, a parcela desse dia entra, porque
## a fase dela ainda não passou na abertura nem no item `maintenance` (C1, R2).
## Construção concluída começa no dia 1 seguinte (F3). [] sem parcela até 31/12.
static func register(slice: Dictionary, facility: Dictionary, at: Dictionary, include_today: bool) -> Result:
	var installments := _plan(slice, facility["facilityId"], facility["level"], at, include_today)
	if not installments.is_ok:
		return installments
	return Result.success([] if installments.value.is_empty() else [_commitment(REQUESTED, facility["id"], installments.value)])


## A instalação passa a `level` (0 = removida). A parcela de hoje ainda não
## processada, `today_cents` (0 = não há), fica com o valor registrado; as
## futuras têm o valor novo, a partir do dia 1 seguinte. Sem nenhuma, cancela:
## o `economy` recusa lista vazia (R1, B3, B5).
static func change(slice: Dictionary, facility: Dictionary, level: int, at: Dictionary, today_cents: int) -> Result:
	var installments: Array = []
	if today_cents > 0:
		installments.append({"amountCents": today_cents, "dueAt": at.duplicate(), "phase": Recurring.MAINTENANCE, "stopsTurn": false})
	if level > 0:
		var future := _plan(slice, facility["facilityId"], level, at, false)
		if not future.is_ok:
			return future
		installments.append_array(future.value)
	return Result.success([{"name": CANCELLED, "payload": {"key": facility["id"]}} if installments.is_empty()
			else _commitment(REPLACED, facility["id"], installments)])


## Na posição `now` ainda pode haver uma parcela de hoje por processar?
static func is_open_today(now: Dictionary) -> bool:
	var at: Dictionary = now["instant"]
	return at["day"] == 1 and at["hour"] == 0 and SimInstant.compare_positions(SimInstant.position(at, Recurring.MAINTENANCE), now) > 0


## Valor registrado da parcela de `key` que vence em `at`, 0 se não há.
static func due_today(obligations: Array, requester: String, key: String, at: Dictionary) -> int:
	for o: Dictionary in Obligations.of_commitment(obligations, requester, key):
		if o["status"] == Obligations.PENDING and SimInstant.equals(o["dueAt"], at):
			return o["amountCents"]
	return 0


static func _plan(slice: Dictionary, facility_id: String, level: int, at: Dictionary, include_today: bool) -> Result:
	var amount := Costs.monthly_maintenance(slice, facility_id, level)
	if not amount.is_ok:
		return amount
	var plan := Recurring.monthly_schedule({"amountCents": amount.value, "startAt": at, "kind": KIND, "includeCurrentDay": include_today})
	return plan if not plan.is_ok else Result.success(plan.value["installments"])


static func _commitment(name: String, key: String, installments: Array) -> Dictionary:
	return {"name": name, "payload": {"kind": KIND, "key": key, "voluntary": false, "installments": installments}}
