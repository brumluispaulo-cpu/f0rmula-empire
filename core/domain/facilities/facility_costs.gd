extends RefCounted
## Contas das instalações (DEV-018 §4.2 a §4.4): custo e prazo por nível,
## manutenção, venda e cancelamento. Puro. `slice`: facility_slice.gd.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Money := preload("res://core/domain/values/money.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")

const _BP := 10000


## Custo de construir (`level` 1) ou de melhorar para `level` (029B.03, GDD §12.1).
static func build_cost(slice: Dictionary, facility_id: String, level: int) -> Result:
	return _share(slice["types"][facility_id]["buildCents"], slice["levels"][level - 1]["buildBp"])


static func build_days(slice: Dictionary, level: int) -> int:
	return slice["levels"][level - 1]["days"]


## 0h do dia do pedido + prazo (F1). Pode cair na temporada seguinte (C4).
static func completes_at(slice: Dictionary, ordered_at: Dictionary, level: int) -> Dictionary:
	return SimInstant.add_hours(SimInstant.at_hour(ordered_at, 0), build_days(slice, level) * SimInstant.HOURS_PER_DAY)


## Manutenção mensal = base × nível em operação (029B.05).
static func monthly_maintenance(slice: Dictionary, facility_id: String, level: int) -> Result:
	return Int64.multiply(slice["types"][facility_id]["maintenanceCents"], level)


## 60% do que foi pago pelo nível vendido (F4).
static func sale_value(slice: Dictionary, paid: int) -> Result:
	return _share(paid, slice["saleBp"])


## 50% do custo da obra, qualquer que seja o avanço (F5).
static func cancel_value(slice: Dictionary, paid: int) -> Result:
	return _share(paid, slice["cancelBp"])


static func _share(amount: int, bp: int) -> Result:
	return Money.apply_ratio(amount, bp, _BP, Money.ROUND_HALF_AWAY_FROM_ZERO)
