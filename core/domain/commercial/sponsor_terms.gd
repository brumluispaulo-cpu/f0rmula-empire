extends RefCounted
## Valores e datas de um patrocínio (DEV-015 §4.4 e §4.5): valor anual da
## oferta, parte da temporada 1, divisão do pagamento e cronograma. Puro.
##
## `reference` é a linha da categoria em CommercialSlice. Todo arredondamento é
## o do centavo mais próximo; os restos vão para a última parcela e para a
## parte final, de modo que a soma fecha exata.

const Result := preload("res://core/contracts/result.gd")
const Money := preload("res://core/domain/values/money.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")

const BP_BASE := 10000
const ROUNDING := Money.ROUND_HALF_AWAY_FROM_ZERO


## {annualValueCents, season1ValueCents} da oferta criada em `month`.
static func value(principal: bool, reference: Dictionary, multiplier_bp: int, month: int) -> Result:
	var annual := Money.apply_ratio(reference["principalCents" if principal else "secondaryCents"], multiplier_bp, BP_BASE, ROUNDING)
	if not annual.is_ok:
		return annual
	var season := Money.apply_ratio(annual.value, months_left(month), SimDate.MONTHS, ROUNDING)
	return season if not season.is_ok else Result.success({"annualValueCents": annual.value, "season1ValueCents": season.value})


## Meses de `month` até dezembro, contando o próprio.
static func months_left(month: int) -> int:
	return SimDate.MONTHS + 1 - month


## Última hora do mês de `created`: até ela a oferta vale.
static func expires_at(created: Dictionary) -> Dictionary:
	return {"season": created["season"], "month": created["month"], "day": SimDate.DAYS_IN_MONTH[created["month"] - 1],
			"hour": SimInstant.LAST_HOUR}


## Divisão do valor da temporada 1 no aceite em `signed`:
## {dueNowCents: assinatura + parcela do mês, schedule: parcelas seguintes,
## finalShareCents: parte dormente}. A parcela 0 é a do mês do aceite.
static func plan(season1_cents: int, reference: Dictionary, signed: Dictionary) -> Result:
	var signature := Money.apply_ratio(season1_cents, reference["signatureBp"], BP_BASE, ROUNDING)
	var per_race := Money.apply_ratio(season1_cents, reference["perRaceBp"], BP_BASE, ROUNDING)
	for r: Result in [signature, per_race]:
		if not r.is_ok:
			return r
	var count := months_left(signed["month"])
	var share: int = per_race.value / count
	var last: int = per_race.value - share * (count - 1)
	var schedule: Array = []
	for i in range(1, count):
		schedule.append({"installment": i, "amountCents": last if i == count - 1 else share, "dueAt": due_at(signed, i)})
	return Result.success({"dueNowCents": signature.value + (last if count == 1 else share), "schedule": schedule,
			"finalShareCents": season1_cents - signature.value - per_race.value})


## Vencimento da parcela `installment` de um contrato assinado em `signed`.
static func due_at(signed: Dictionary, installment: int) -> Dictionary:
	return first_of_month(signed["season"], signed["month"] + installment)


static func first_of_month(season: int, month: int) -> Dictionary:
	return {"season": season, "month": month, "day": 1, "hour": 0}
