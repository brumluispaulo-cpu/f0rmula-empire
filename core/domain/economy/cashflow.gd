extends RefCounted
## Relatório mensal e projeção de caixa de uma equipe (DEV-016 §4.2 e §4.3). Puro:
## tudo é calculado do razão, das obrigações e dos empréstimos, nada é guardado.
## Mesmo `team` e `slice` de team_economy.gd.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const CostCap := preload("res://core/domain/economy/cost_cap.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Loans := preload("res://core/domain/economy/loans.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const Delinquency := preload("res://core/domain/economy/delinquency.gd")

const INTEREST := "loan_interest"  # linha do relatório, não tipo do razão


## Fechamento: receitas − despesas + financiamento + patrimônio = caixa final −
## inicial. Venda de instalação e devolução de obra são patrimônio (`assets`), não receita. A
## parcela de empréstimo é dividida: principal no financiamento, juros nas
## despesas. O que só existe hoje (dívida, reserva, atraso) é null nos meses
## anteriores (C4).
static func monthly_report(team: Dictionary, slice: Dictionary, today: Dictionary, season: int, month: int) -> Result:
	var opening := 0
	var income := {}
	var expenses := {}
	var classes := {}
	var installments := {}
	var financing := {"disbursedCents": 0, "installmentPrincipalCents": 0, "prepaidCents": 0}
	var assets := {"saleCents": 0, "cancelRefundCents": 0}
	var until: Array = []  # razão até o fim do mês
	for e: Dictionary in team["ledger"]:
		var order := signi((e["season"] - season) * SimDate.MONTHS + e["month"] - month)
		if order > 0:
			break  # o razão está em ordem de data
		until.append(e)
		if order < 0:
			opening += e["amountCents"]
			continue
		match e["kind"]:
			Loans.DISBURSEMENT:
				financing["disbursedCents"] += e["amountCents"]
			Loans.PREPAYMENT:
				financing["prepaidCents"] -= e["amountCents"]
			LedgerKinds.FACILITY_SALE:
				assets["saleCents"] += e["amountCents"]
			LedgerKinds.FACILITY_CANCEL_REFUND:
				assets["cancelRefundCents"] += e["amountCents"]
			Loans.INSTALLMENT:
				installments[e["entry"]] = true
			_:
				_add_operating(e, income, expenses, classes)
	for part: Dictionary in _split(team["section"]["loans"], installments, slice["credit"]):
		financing["installmentPrincipalCents"] += part["principalCents"]
		expenses[INTEREST] = expenses.get(INTEREST, 0) + part["interestCents"]
	financing["netCents"] = financing["disbursedCents"] - financing["installmentPrincipalCents"] - financing["prepaidCents"]
	assets["netCents"] = assets["saleCents"] + assets["cancelRefundCents"]
	var cap := CostCap.summary(slice, team["categoryId"], until, [], season, season)
	if not cap.is_ok:
		return cap
	var income_total := _sum(income)
	var expense_total := _sum(expenses)
	var report := {"season": season, "month": month, "openingCashCents": opening,
			"closingCashCents": opening + income_total - expense_total + financing["netCents"] + assets["netCents"],
			"income": _lines(income, "kind"), "incomeCents": income_total, "expenses": _lines(expenses, "kind"),
			"expensesCents": expense_total, "capClasses": _lines(classes, "capClass"), "financing": financing, "assets": assets,
			"capCents": cap.value["capCents"], "capSpentCents": cap.value["spentCents"]}
	return _with_today(report, team, slice, today)


static func _add_operating(e: Dictionary, income: Dictionary, expenses: Dictionary, classes: Dictionary) -> void:
	var kind: String = e["kind"]
	if e["amountCents"] > 0:
		income[kind] = income.get(kind, 0) + e["amountCents"]
		return
	expenses[kind] = expenses.get(kind, 0) - e["amountCents"]
	var cap_class: String = LedgerKinds.KINDS[kind]["capClass"]
	classes[cap_class] = classes.get(cap_class, 0) - e["amountCents"]


## Principal e juros das parcelas pagas pelos lançamentos `entries`.
static func _split(loans: Array, entries: Dictionary, rules: Dictionary) -> Array:
	var out: Array = []
	for loan: Dictionary in loans:
		if loan["payments"].any(func(paid: Variant) -> bool: return entries.has(paid)):
			out.append_array(Loans.schedule_of(loan, rules).filter(func(i: Dictionary) -> bool:
				return entries.has(loan["payments"][i["installment"]])))
	return out


static func _with_today(report: Dictionary, team: Dictionary, slice: Dictionary, today: Dictionary) -> Result:
	var out := {"pendingCents": null, "overdueCents": null, "debtCents": null, "capReservedCents": null, "capMarginCents": null,
			"stage": null}
	if report["season"] == today["season"] and report["month"] == today["month"]:
		var obligations: Array = team["section"]["obligations"]
		var cap := CostCap.summary(slice, team["categoryId"], team["ledger"], obligations, today["season"], today["season"])
		if not cap.is_ok:
			return cap
		var oldest := Delinquency.oldest_due(obligations)
		out = {"pendingCents": Obligations.total(Obligations.with_status(obligations, Obligations.PENDING)).value,
				"overdueCents": Obligations.total(Obligations.with_status(obligations, Obligations.OVERDUE)).value,
				"debtCents": Loans.debt(team["section"]["loans"], slice["credit"]),
				"capReservedCents": cap.value["reservedCents"], "capMarginCents": cap.value["marginCents"],
				"stage": null if oldest.is_empty() else Delinquency.stage(Delinquency.days_late(oldest, today), slice["credit"])}
	return Result.success(report.merged(out))


## Linhas em ordem do nome: a ordem não depende de qual lançamento veio antes.
static func _lines(amounts: Dictionary, label: String) -> Array:
	var names := amounts.keys()
	names.sort()
	return names.map(func(name: String) -> Dictionary: return {label: name, "amountCents": amounts[name]})


static func _sum(amounts: Dictionary) -> int:
	return amounts.values().reduce(func(sum: int, amount: int) -> int: return sum + amount, 0)


## [{date, balanceCents}] de hoje até `until`, um por dia: caixa, receitas já
## contratadas ([{at, amountCents}]) e obrigações registradas. As vencidas saem
## hoje; o saldo pode ficar negativo na projeção (E3).
static func projection(team: Dictionary, incomes: Array, today: Dictionary, until: Dictionary) -> Array:
	var first := SimDate.days_from_origin(today)
	var by_day := {}
	for i: Dictionary in incomes:
		var day := maxi(first, SimDate.days_from_origin(i["at"]))
		by_day[day] = by_day.get(day, 0) + i["amountCents"]
	for o: Dictionary in team["section"]["obligations"]:
		var day := maxi(first, SimDate.days_from_origin(o["dueAt"]))
		by_day[day] = by_day.get(day, 0) - o["amountCents"]
	var balance: int = team["cashCents"]
	var out: Array = []
	for day in range(first, SimDate.days_from_origin(until) + 1):
		balance += by_day.get(day, 0)
		var date := SimDate.from_day_of_season(1 + day / SimDate.DAYS_PER_SEASON, day % SimDate.DAYS_PER_SEASON)
		out.append({"date": date, "balanceCents": balance})
	return out
