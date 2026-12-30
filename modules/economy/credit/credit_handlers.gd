extends RefCounted
## Crédito e atraso no módulo `economy` (DEV-017): comandos e consultas. Só
## confere o pedido e lê a base do limite no `commercial`; a regra fica em
## core/domain/economy/. Os comandos devolvem o efeito, que o módulo aplica.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const Delinquency := preload("res://core/domain/economy/delinquency.gd")
const Loans := preload("res://core/domain/economy/loans.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const TeamCredit := preload("res://core/domain/economy/team_credit.gd")

const QRY_GUARANTEED_REVENUE := "commercial:guaranteed_revenue"
const TERMS := {"amountCents": TYPE_INT, "termMonths": TYPE_INT}
const LOAN := {"loanId": TYPE_STRING}


static func take_loan(ctx: Dictionary, team: Dictionary, slice: Dictionary, payload: Dictionary) -> Result:
	var ready := _check(payload, TERMS, "payload")
	if ready.is_ok:
		ready = _base(ctx)
	return ready if not ready.is_ok else TeamCredit.take(team, slice, ctx["time"].position().value, ready.value,
			payload["amountCents"], payload["termMonths"])


static func repay_loan(ctx: Dictionary, team: Dictionary, slice: Dictionary, payload: Dictionary) -> Result:
	var ready := _check(payload, LOAN, "payload")
	return ready if not ready.is_ok else TeamCredit.repay(team, slice, ctx["time"].position().value, payload["loanId"])


## Só a data importa na cotação: as parcelas começam no dia 1 do mês seguinte.
static func loan_quote(view: Dictionary, team: Dictionary, slice: Dictionary, params: Dictionary) -> Result:
	var ready := _check(params, TERMS, "params")
	if ready.is_ok:
		ready = _base(view)
	return ready if not ready.is_ok else TeamCredit.quote(team, slice, {"instant": SimDate.of(view["career"]).value}, ready.value,
			params["amountCents"], params["termMonths"])


## O limite de hoje e as regras do crédito, para a tela não as repetir (DEV-027B).
static func debt_limit(view: Dictionary, team: Dictionary, slice: Dictionary) -> Result:
	var base := _base(view)
	if not base.is_ok:
		return base
	var limit := TeamCredit.limit(team, slice, base.value)
	if not limit.is_ok:
		return limit
	var rules: Dictionary = slice["credit"]
	return Result.success(limit.value.merged({"debtLimitBp": rules["debtLimitBp"], "minimumPrincipalCents": rules["minimumPrincipalCents"],
			"termsMonths": rules["termsMonths"].duplicate(), "monthlyInterestBp": rules["monthlyInterestBp"],
			"activeLoans": Loans.active_count(team["section"]["loans"]), "maxActiveLoans": rules["maxActiveLoans"]}))


## Um por empréstimo, com as parcelas ainda por pagar, os juros pagos e futuros e por
## que a quitação seria recusada hoje (null = seria aceita).
static func loans(view: Dictionary, team: Dictionary, slice: Dictionary) -> Result:
	var now := {"instant": SimDate.of(view["career"]).value}
	var out: Array = []
	for loan: Dictionary in team["section"]["loans"]:
		var repaid := TeamCredit.repay(team, slice, now, loan["id"])
		if not repaid.is_ok and repaid.code != Result.INVALID_STATE:
			return repaid
		var schedule := Loans.schedule_of(loan, slice["credit"])
		var paid := schedule.filter(func(i: Dictionary) -> bool: return loan["payments"][i["installment"]] != null)
		var ahead := schedule.filter(func(i: Dictionary) -> bool: return loan["payments"][i["installment"]] == null) \
				if loan["status"] == Loans.ACTIVE else []
		out.append({"id": loan["id"], "principalCents": loan["principalCents"], "termMonths": loan["termMonths"],
				"takenAt": loan["takenAt"], "status": loan["status"], "installmentCents": schedule[0]["amountCents"],
				"balanceCents": Loans.balance(loan, slice["credit"]), "paidInstallments": paid.size(),
				"interestPaidCents": _interest(paid), "futureInterestCents": _interest(ahead), "nextInstallments": ahead,
				"repayReason": null if repaid.is_ok else repaid.context["reason"]})
	return Result.success(out)


static func _interest(items: Array) -> int:
	return items.reduce(func(sum: int, i: Dictionary) -> int: return sum + i["interestCents"], 0)


## Estágio pela data de hoje; sem vencida, `stage`, `days` e os marcos são null.
## `nextStage` e `daysToNextStage`: o que vem se nada for pago; null sem vencida ou já
## na insolvência. `nextEndsCareer`: o próximo estágio encerra a carreira (DEV-027B).
static func delinquency(career: Dictionary, team: Dictionary, slice: Dictionary) -> Result:
	var overdue := Obligations.sorted(Obligations.with_status(team["section"]["obligations"], Obligations.OVERDUE))
	var oldest := Delinquency.oldest_due(overdue)
	var days: Variant = null if oldest.is_empty() else Delinquency.days_late(oldest, career)
	var stage: Variant = null if oldest.is_empty() else Delinquency.stage(days, slice["credit"])
	return Result.success(_next_stage(stage, days, career["categoryId"], slice["credit"]).merged({"stage": stage, "days": days,
			"oldestDueAt": null if oldest.is_empty() else oldest, "nextMilestoneAt": team["section"]["nextMilestoneAt"],
			"overdueCents": Obligations.total(overdue).value, "overdue": overdue, "endedAt": career["endedAt"]}))


static func _next_stage(stage: Variant, days: Variant, category_id: String, rules: Dictionary) -> Dictionary:
	match stage:
		Delinquency.ALERT:
			return {"nextStage": Delinquency.CRISIS, "daysToNextStage": rules["crisisDays"] - days, "nextEndsCareer": false}
		Delinquency.CRISIS:
			return {"nextStage": Delinquency.INSOLVENT, "daysToNextStage": rules["insolvencyDays"] - days,
					"nextEndsCareer": category_id == Delinquency.CAREER_ENDING_CATEGORY}
	return {"nextStage": null, "daysToNextStage": null, "nextEndsCareer": false}


## Transmissão mais patrocínios assinados na temporada, sem a parte final (E6).
static func _base(view: Dictionary) -> Result:
	var asked: Result = view["ask"].call(QRY_GUARANTEED_REVENUE, {"season": view["career"]["season"]})
	return asked if not asked.is_ok else Result.success(asked.value["amountCents"])


static func _check(data: Dictionary, shape: Dictionary, field: String) -> Result:
	if data.size() != shape.size() or not data.has_all(shape.keys()):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unexpected_params", "field": field})
	for key: String in shape:
		if typeof(data[key]) != shape[key]:
			return Result.failure(Result.INVALID_ARGUMENT, {"reason": "wrong_type", "field": "%s.%s" % [field, key]})
	return Result.success(null)
