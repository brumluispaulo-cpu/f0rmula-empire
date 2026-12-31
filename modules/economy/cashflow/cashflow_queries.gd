extends RefCounted
## Relatório mensal, movimentações e projeção do módulo `economy` (DEV-016 e
## DEV-027B). Só confere os parâmetros, agrupa o razão e lê as receitas contratadas
## no `commercial`; a conta fica em core/domain/economy/cashflow.gd.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const Cashflow := preload("res://core/domain/economy/cashflow.gd")

const QRY_SCHEDULED_INCOME := "commercial:scheduled_income"


## `params`: {season, month}, do primeiro mês da carreira ao atual.
static func monthly_report(view: Dictionary, team: Dictionary, slice: Dictionary, params: Dictionary) -> Result:
	var today: Dictionary = SimDate.of(view["career"]).value
	var month := _available_month(team, today, params)
	return month if not month.is_ok else Cashflow.monthly_report(team, slice, today, params["season"], params["month"])


## `params`: os de monthly_report. [{day, kind, count, amountCents}]: uma linha por
## dia e tipo, do lançamento mais novo ao mais antigo; o grupo fica no lugar do mais
## novo dele. A soma é a variação do caixa no mês (DEV-027B §4.1).
static func movements(view: Dictionary, team: Dictionary, params: Dictionary) -> Result:
	var month := _available_month(team, SimDate.of(view["career"]).value, params)
	if not month.is_ok:
		return month
	var groups := {}  # [dia, tipo] -> linha, na ordem em que aparecem
	var ledger: Array = team["ledger"]
	for i in range(ledger.size() - 1, -1, -1):
		var e: Dictionary = ledger[i]
		var order := signi((e["season"] - params["season"]) * SimDate.MONTHS + e["month"] - params["month"])
		if order < 0:
			break  # o razão está em ordem de data
		if order > 0:
			continue
		var key := [e["day"], e["kind"]]
		if not groups.has(key):
			groups[key] = {"day": e["day"], "kind": e["kind"], "count": 0, "amountCents": 0}
		groups[key]["count"] += 1
		groups[key]["amountCents"] += e["amountCents"]
	return Result.success(groups.values())


## O mês pedido vai do primeiro da carreira ao atual?
static func _available_month(team: Dictionary, today: Dictionary, params: Dictionary) -> Result:
	var first := SimDate.validate({"season": params["season"], "month": params["month"], "day": 1})
	if not first.is_ok:
		return first
	var opened: Dictionary = team["ledger"][0]
	if SimDate.is_before(today, first.value) or first.value["season"] < opened["season"] \
			or (first.value["season"] == opened["season"] and first.value["month"] < opened["month"]):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "month_not_available", "field": "params.month"})
	return first


## `params`: {until}, de hoje até 31/12 desta temporada: as obrigações da
## seguinte ainda não estão registradas e o saldo pareceria maior (C5).
static func projection(view: Dictionary, team: Dictionary, params: Dictionary) -> Result:
	var until := SimDate.validate(params["until"])
	if not until.is_ok:
		return until
	var today: Dictionary = SimDate.of(view["career"]).value
	if SimDate.is_before(until.value, today) or until.value["season"] > today["season"]:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "until_out_of_range", "field": "params.until"})
	var incomes: Result = view["ask"].call(QRY_SCHEDULED_INCOME, {"until": until.value})
	if not incomes.is_ok:
		return incomes
	return Result.success({"guaranteedOnly": true, "days": Cashflow.projection(team, incomes.value, today, until.value)})
