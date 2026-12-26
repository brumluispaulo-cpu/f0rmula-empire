extends RefCounted
## Multa de rescisão (DEV-021 §4.4; Q05, GP-02, GP-03): parte do que falta pagar
## até 31/12 da última temporada, mês parcial incluído. Pura. A mesma vale para
## funcionário, piloto e transferência.

const Result := preload("res://core/contracts/result.gd")
const Money := preload("res://core/domain/values/money.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")

const EXPIRED := "contract_expired"
const BP := 10000


## `at`: data ou instante da rescisão, cujo dia conta como restante. Uma conta e
## um arredondamento só, no fim, de meio centavo para longe de zero.
static func penalty(contract: Dictionary, at: Dictionary, penalty_bp: int) -> Result:
	if contract["endSeason"] < at["season"]:
		return Result.failure(Result.INVALID_STATE, {"reason": EXPIRED, "field": "contractId"})
	var month_days: int = SimDate.DAYS_IN_MONTH[at["month"] - 1]
	var days_left: int = month_days - at["day"] + 1
	var months_left: int = (contract["endSeason"] - at["season"] + 1) * SimDate.MONTHS - at["month"]
	return Money.apply_ratio(contract["monthlyCents"], (months_left * month_days + days_left) * penalty_bp, month_days * BP,
			Money.ROUND_HALF_AWAY_FROM_ZERO)
