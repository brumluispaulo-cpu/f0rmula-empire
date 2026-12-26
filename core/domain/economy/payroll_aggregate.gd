extends RefCounted
## Folha de uma equipe rival somada por classe salarial (PERF-025, DP-01): um
## compromisso por classe, com uma parcela no dia 1 de cada mês, no lugar de um
## por pessoa. O total de cada mês é o mesmo. O que muda é o atraso: passa a ser
## da classe inteira, não de uma pessoa.
##
## Puro e ainda sem uso em jogo: quem o liga é a DEV-025. A folha do jogador
## continua por contrato.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Recurring := preload("res://core/domain/economy/recurring.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")


## `contracts`: [{kind, monthlyCents, startAt}] vigentes em `now`, em qualquer
## ordem; `key`: prefixo da chave dos compromissos da equipe.
##
## Sucesso: [{kind, immediateCents, commitment}], na ordem dos tipos.
## `immediateCents` é a soma do que se cobra no ato dos contratos que começam em
## `now`, com o arredondamento de cada um. `commitment` é o pedido
## {kind, key, voluntary, installments} das parcelas posteriores a `now` até 31/12
## (economy_requests.gd), ou null se não sobra nenhuma. Ao mudar o elenco,
## calcular de novo e trocar o compromisso inteiro.
static func of(contracts: Array, now: Dictionary, key: String) -> Result:
	var by_kind := {}
	for contract: Dictionary in contracts:
		var checked := _add(by_kind, contract, now)
		if not checked.is_ok:
			return checked
	var kinds := by_kind.keys()
	kinds.sort()
	return Result.success(kinds.map(func(kind: String) -> Dictionary: return _class(kind, by_kind[kind], key)))


static func _add(by_kind: Dictionary, contract: Dictionary, now: Dictionary) -> Result:
	var kind := LedgerKinds.resolve(contract["kind"], LedgerKinds.EXPENSE)
	if not kind.is_ok:
		return kind
	if kind.value["phase"] != Recurring.PAYROLL:
		return _bad("kind_not_payroll", "kind")
	if SimInstant.is_before(now, contract["startAt"]):
		return _bad("contract_not_started", "startAt")
	# A partir de `now`, as parcelas de quem já era da equipe são as de quem entra.
	var schedule := Recurring.monthly_schedule({"amountCents": contract["monthlyCents"], "startAt": now, "kind": contract["kind"]})
	if not schedule.is_ok:
		return schedule
	var total: Dictionary = by_kind.get_or_add(contract["kind"], {"immediate": 0, "installments": []})
	if SimInstant.equals(contract["startAt"], now):
		var immediate := Int64.add(total["immediate"], schedule.value["immediateCents"])
		if not immediate.is_ok:
			return immediate
		total["immediate"] = immediate.value
	if total["installments"].is_empty():
		total["installments"] = schedule.value["installments"]
		return Result.success(null)
	for i in total["installments"].size():  # mesmos meses: todos partem de `now`
		var sum := Int64.add(total["installments"][i]["amountCents"], schedule.value["installments"][i]["amountCents"])
		if not sum.is_ok:
			return sum
		total["installments"][i]["amountCents"] = sum.value
	return Result.success(null)


static func _class(kind: String, total: Dictionary, key: String) -> Dictionary:
	return {"kind": kind, "immediateCents": total["immediate"], "commitment": null if total["installments"].is_empty() else
			{"kind": kind, "key": "%s:%s" % [key, kind], "voluntary": false, "installments": total["installments"]}}


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason, "field": field})
