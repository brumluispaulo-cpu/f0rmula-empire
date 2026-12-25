extends RefCounted
## Crédito de UMA equipe, do jogador ou da IA (DEV-017 §4.5): limite, contratação
## e quitação antecipada. Puro; mesmo `team`, `now` e efeito de team_economy.gd.
## `slice["credit"]` é o recorte de credit_rules.gd e `base` é a receita
## garantida da temporada, sem a parte final nem o capital do investidor (E6).

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const Effect := preload("res://core/domain/economy/economy_effect.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Loans := preload("res://core/domain/economy/loans.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const Schedule := preload("res://core/domain/economy/loan_schedule.gd")

const LOAN_TAKEN := "loan_taken"
const OVER_LIMIT := "debt_limit_exceeded"
const TOO_MANY := "loan_limit_reached"
const _LIMIT_BASE_BP := 10000


## {baseCents, limitCents, debtCents, availableCents}. O disponível não fica negativo.
static func limit(team: Dictionary, slice: Dictionary, base: int) -> Result:
	var rules: Dictionary = slice["credit"]
	var share := Int64.multiply(base, rules["debtLimitBp"])
	if not share.is_ok:
		return share
	var ceiling: int = share.value / _LIMIT_BASE_BP
	var debt := Loans.debt(team["section"]["loans"], rules)
	return Result.success({"baseCents": base, "limitCents": ceiling, "debtCents": debt, "availableCents": maxi(0, ceiling - debt)})


## Condições de um empréstimo tomado em `now`, sem o contratar: {principalCents,
## termMonths, installmentCents, totalInterestCents, schedule, availableCents,
## allowed, reason}. `allowed` é falso com o máximo de empréstimos ativos
## (PEND-016-03), qualquer que seja o valor, ou acima do limite de dívida.
static func quote(team: Dictionary, slice: Dictionary, now: Dictionary, base: int, amount: int, term: int) -> Result:
	var rules: Dictionary = slice["credit"]
	if not rules["termsMonths"].has(term):
		return _refused(Result.INVALID_ARGUMENT, "term_not_available", "termMonths")
	if amount < rules["minimumPrincipalCents"]:
		return _refused(Result.INVALID_ARGUMENT, "below_minimum_principal", "amountCents")
	var plan := Schedule.build(amount, term, now["instant"], rules["monthlyInterestBp"])
	if not plan.is_ok:
		return plan
	var available := limit(team, slice, base)
	if not available.is_ok:
		return available
	var reason: Variant = null
	if Loans.active_count(team["section"]["loans"]) >= rules["maxActiveLoans"]:
		reason = TOO_MANY
	elif amount > available.value["availableCents"]:
		reason = OVER_LIMIT
	return Result.success({"principalCents": amount, "termMonths": term, "installmentCents": plan.value["installmentCents"],
			"totalInterestCents": plan.value["items"].reduce(func(sum: int, i: Dictionary) -> int: return sum + i["interestCents"], 0),
			"schedule": plan.value["items"], "availableCents": available.value["availableCents"], "allowed": reason == null,
			"reason": reason})


## Contrata: o principal entra já e quita vencidas, como toda entrada (C3). As
## parcelas até 31/12 viram obrigações obrigatórias, fora da trava de caixa (E7).
static func take(team: Dictionary, slice: Dictionary, now: Dictionary, base: int, amount: int, term: int) -> Result:
	var terms := quote(team, slice, now, base, amount, term)
	if not terms.is_ok:
		return terms
	if not terms.value["allowed"]:
		var reason: String = terms.value["reason"]
		return _refused(Result.INVALID_STATE, reason, "amountCents" if reason == OVER_LIMIT else "loans")
	var cash := Int64.add(team["cashCents"], amount)
	if not cash.is_ok:
		return cash
	var due: Array = terms.value["schedule"].filter(func(i: Dictionary) -> bool:
		return i["dueAt"]["season"] == now["instant"]["season"])
	var namespaces := [Loans.NAMESPACE] + Obligations.namespaces(due.size())
	var ids := Allocator.allocate_many(team["nextEntityId"], namespaces)
	if not ids.is_ok:
		return ids
	var id: String = ids.value["ids"][0]
	var phase: String = LedgerKinds.KINDS[Loans.INSTALLMENT]["phase"]
	var open: Array = team["section"]["obligations"] + Obligations.from_request({"kind": Loans.INSTALLMENT, "key": id,
			"voluntary": false, "installments": due.map(func(i: Dictionary) -> Dictionary:
				return {"amountCents": i["amountCents"], "dueAt": i["dueAt"], "phase": phase, "stopsTurn": false})},
			Loans.REQUESTER, ids.value["ids"].slice(1), 0)
	var fits := Obligations.total(open)
	if not fits.is_ok:
		return fits
	var effect := Effect.start(team, open)
	effect["newIds"] = namespaces
	effect["section"]["loans"] = team["section"]["loans"] + [Loans.create(id, amount, term, now["instant"])]
	Effect.post(effect, Loans.DISBURSEMENT, amount, id)
	Effect.emit(effect, LOAN_TAKEN, {"loanId": id, "principalCents": amount, "termMonths": term,
			"installmentCents": terms.value["installmentCents"]})
	Effect.settle_overdue(effect, cash.value, now, slice["credit"])
	return Result.success(effect)


## Quitação antecipada: paga o saldo, sem juros do mês nem futuros, e cancela as
## parcelas. Como na substituição, o que elas reservavam conta a favor (B3).
static func repay(team: Dictionary, slice: Dictionary, now: Dictionary, loan_id: String) -> Result:
	var loan := Loans.find(team["section"]["loans"], loan_id)
	if loan.is_empty():
		return _refused(Result.NOT_FOUND, "unknown_loan", "loanId")
	if loan["status"] == Loans.REPAID:
		return _refused(Result.INVALID_STATE, "loan_already_repaid", "loanId")
	var obligations: Array = team["section"]["obligations"]
	var mine := Obligations.of_commitment(obligations, Loans.REQUESTER, loan_id)
	var pending := Obligations.with_status(mine, Obligations.PENDING)
	if pending.size() < mine.size():
		return _refused(Result.INVALID_STATE, "overdue_installments", "loanId")
	var open := Obligations.without(obligations, pending)
	var free := Obligations.free_cash(team["cashCents"], open, now["instant"]["season"])
	if not free.is_ok:
		return free
	var balance := Loans.balance(loan, slice["credit"])
	if balance > free.value:
		return _refused(Result.INVALID_STATE, "insufficient_free_cash", "loanId")
	var effect := Effect.start(team, open)
	var entry := Effect.post(effect, Loans.PREPAYMENT, -balance, loan_id)
	effect["section"]["loans"] = Loans.mark_repaid(effect["section"]["loans"], loan_id, entry)
	return Result.success(effect)


static func _refused(code: String, reason: String, field: String) -> Result:
	return Result.failure(code, {"reason": reason, "field": field})
