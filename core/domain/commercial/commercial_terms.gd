extends RefCounted
## Valores e datas do patrocínio (DEV-015 §4.4 e §4.5). Puro. Dinheiro em
## centavos int64; toda proporção usa Money.apply_ratio com a mesma política.

const Result := preload("res://core/contracts/result.gd")
const Money := preload("res://core/domain/values/money.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")

const BP_BASE := 10000
const ROUNDING := Money.ROUND_HALF_AWAY_FROM_ZERO
const PRINCIPAL := "principal"


## M em pontos-base: base + acréscimo por décimo de reputação.
static func multiplier_bp(slice: Dictionary, reputation_tenths: int) -> int:
	return slice["multiplier"]["baseBp"] + slice["multiplier"]["perTenthBp"] * reputation_tenths


## Valor anual da oferta: referência do espaço na categoria × M.
static func annual_value(slice: Dictionary, category_id: String, slot_kind: String, reputation_tenths: int) -> Result:
	var reference: Dictionary = slice["references"][category_id]
	return Money.apply_ratio(reference["principalCents" if slot_kind == PRINCIPAL else "secondaryCents"],
			multiplier_bp(slice, reputation_tenths), BP_BASE, ROUNDING)


## Meses de `month` até dezembro, contando o próprio.
static func months_left(month: int) -> int:
	return SimDate.MONTHS + 1 - month


static func season_value(annual_cents: int, month: int) -> Result:
	return Money.apply_ratio(annual_cents, months_left(month), SimDate.MONTHS, ROUNDING)


## Divide o valor da temporada 1 do contrato assinado em `signed_at`:
## {signingCents: assinatura + parcela do mês, schedule: parcelas seguintes,
## finalCents}. As parcelas são numeradas a partir de 0, a do mês da assinatura;
## o resto da divisão vai para a última e o resto das proporções, para o final.
static func payment_plan(reference: Dictionary, season_cents: int, signed_at: Dictionary) -> Result:
	var signature := Money.apply_ratio(season_cents, reference["signatureBp"], BP_BASE, ROUNDING)
	if not signature.is_ok:
		return signature
	var per_race := Money.apply_ratio(season_cents, reference["perRaceBp"], BP_BASE, ROUNDING)
	if not per_race.is_ok:
		return per_race
	var count := months_left(signed_at["month"])
	var each: int = per_race.value / count
	var last: int = per_race.value - each * (count - 1)
	var schedule: Array = []
	for i in range(1, count):
		schedule.append({"installment": i, "amountCents": last if i == count - 1 else each, "dueAt": due_at(signed_at, i)})
	return Result.success({"signingCents": signature.value + (last if count == 1 else each), "schedule": schedule,
			"finalCents": season_cents - signature.value - per_race.value})


## Vencimento da parcela: dia 1, 0h, tantos meses depois do da assinatura.
static func due_at(signed_at: Dictionary, installment: int) -> Dictionary:
	return first_of_month(signed_at["season"], signed_at["month"] + installment)


static func first_of_month(season: int, month: int) -> Dictionary:
	return {"season": season, "month": month, "day": 1, "hour": 0}


## Última hora do mês: 23h ainda vale (§4.4).
static func month_end(instant: Dictionary) -> Dictionary:
	return {"season": instant["season"], "month": instant["month"], "day": SimDate.DAYS_IN_MONTH[instant["month"] - 1],
			"hour": SimInstant.LAST_HOUR}


## 1º do mês seguinte, ou null depois de dezembro (a virada é da Q02).
static func next_month(instant: Dictionary) -> Variant:
	return null if instant["month"] == SimDate.MONTHS else first_of_month(instant["season"], instant["month"] + 1)


## 0h do dia seguinte, ou null se passar da temporada.
static func next_day(date: Dictionary) -> Variant:
	var next := SimInstant.add_hours(SimInstant.at_hour(date, 0), SimInstant.HOURS_PER_DAY)
	return next if next["season"] == date["season"] else null
