extends RefCounted
## Empréstimos guardados na seção do `economy` (DEV-017 §4.5): saldo, baixa das
## parcelas e conferência com o razão e as obrigações. Puro; não altera o que
## recebe.
##
## Empréstimo: {id, principalCents, termMonths, takenAt, payments: [número do
## lançamento que pagou a parcela, ou null], status, repaidEntry: número do
## lançamento da quitação antecipada, ou null}, em ordem de ID.
##
## A obrigação de uma parcela tem `requester` = "economy", `key` = ID do
## empréstimo e `installment` = índice em `payments`. O cronograma não é
## guardado: loan_schedule.gd o refaz a partir de principal, prazo e data.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const Schedule := preload("res://core/domain/economy/loan_schedule.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")

const NAMESPACE := "loan"
const REQUESTER := "economy"
const ACTIVE := "active"
const MAX_ACTIVE_SAVED := 20
const SAVED_TERMS: Array[int] = [12, 24, 36]
const REPAID := "repaid"
const DISBURSEMENT := "loan_disbursement"
const INSTALLMENT := "loan_installment"
const PREPAYMENT := "loan_prepayment"
const KEYS := {"id": TYPE_STRING, "principalCents": TYPE_INT, "termMonths": TYPE_INT, "takenAt": TYPE_DICTIONARY,
		"payments": TYPE_ARRAY, "status": TYPE_STRING}  # e repaidEntry: int | null


static func create(id: String, principal: int, term: int, taken_at: Dictionary) -> Dictionary:
	var payments := []
	payments.resize(term)
	return {"id": id, "principalCents": principal, "termMonths": term, "takenAt": taken_at.duplicate(), "payments": payments,
			"status": ACTIVE, "repaidEntry": null}


static func find(loans: Array, id: String) -> Dictionary:
	for loan: Dictionary in loans:
		if loan["id"] == id:
			return loan
	return {}


static func schedule_of(loan: Dictionary, rules: Dictionary) -> Array:
	return Schedule.build(loan["principalCents"], loan["termMonths"], loan["takenAt"], rules["monthlyInterestBp"]).value["items"]


## Saldo devedor: o principal das parcelas ainda não pagas; 0 se quitado.
static func balance(loan: Dictionary, rules: Dictionary) -> int:
	return 0 if loan["status"] == REPAID else _unpaid_principal(loan, rules)


static func _unpaid_principal(loan: Dictionary, rules: Dictionary) -> int:
	if loan["payments"].count(null) == loan["termMonths"]:
		return loan["principalCents"]
	return schedule_of(loan, rules).reduce(func(sum: int, i: Dictionary) -> int:
		return sum + (i["principalCents"] if loan["payments"][i["installment"]] == null else 0), 0)


## Quantos ainda não foram quitados: o quitado devolve a vaga (PEND-016-03).
static func active_count(loans: Array) -> int:
	return loans.filter(func(loan: Dictionary) -> bool: return loan["status"] == ACTIVE).size()


## Dívida total: soma dos saldos (029A.24).
static func debt(loans: Array, rules: Dictionary) -> int:
	return loans.reduce(func(sum: int, loan: Dictionary) -> int: return sum + balance(loan, rules), 0)


## A lista com a parcela `installment` de `id` paga pelo lançamento `entry`.
static func mark_paid(loans: Array, id: String, installment: int, entry: int) -> Array:
	return loans.map(func(loan: Dictionary) -> Dictionary:
		if loan["id"] != id:
			return loan
		var payments: Array = loan["payments"].duplicate()
		payments[installment] = entry
		return loan.merged({"payments": payments, "status": REPAID if not payments.has(null) else ACTIVE}, true))


static func mark_repaid(loans: Array, id: String, entry: int) -> Array:
	return loans.map(func(loan: Dictionary) -> Dictionary:
		return loan.merged({"status": REPAID, "repaidEntry": entry}, true) if loan["id"] == id else loan)


# --- Validação do que foi guardado --------------------------------------------

## Limites que um save respeita (DEV-026A §4.9, 11). São do código e só crescem: se
## o catálogo baixar os dele, a carreira antiga continua abrindo.
static func check_limits(loans: Array) -> Result:
	if active_count(loans) > MAX_ACTIVE_SAVED:
		return _bad("too_many_active_loans", "economy.loans")
	for i in loans.size():
		if not SAVED_TERMS.has(loans[i]["termMonths"]):
			return _bad("loan_term_unknown", "economy.loans[%d]" % i)
	return Result.success(null)


## Empréstimos contra o razão e as obrigações, já validados, nos dois sentidos
## (C2). O saldo mês a mês só é percorrido para a última parcela e a quitação (P2).
static func check(section: Dictionary, career: Dictionary, rules: Dictionary) -> Result:
	if typeof(section["loans"]) != TYPE_ARRAY:
		return _bad("loan_shape", "economy.loans")
	var today: Dictionary = SimDate.of(career).value
	var books := _books(career["finance"]["ledger"], section["obligations"])
	var last_id := 0
	var fixed := {}  # "principal|prazo" -> parcela
	for i in (section["loans"] as Array).size():
		var loan: Variant = section["loans"][i]
		var reason := _shape_problem(loan, today, career["nextEntitySequence"], rules, fixed)
		if reason.is_empty():
			var number := Allocator.entity_number(loan["id"], NAMESPACE)
			reason = "loan_id_invalid" if number <= last_id else _books_problem(loan, today, rules, books, fixed)
			last_id = number
		if not reason.is_empty():
			return _bad(reason, "economy.loans[%d]" % i)
	for left: String in ["disbursements", "installments", "prepayments"]:
		if books[left].values().any(func(e: Dictionary) -> bool: return e["season"] == today["season"]):
			return _bad("loan_entry_orphan", "state.finance.ledger")
	return Result.success(null) if books["obligations"].is_empty() else _bad("loan_obligation_mismatch", "economy.obligations")


## `check` já aprovou `before` com o razão até `known` e a data `before_today`, e
## daria o mesmo agora (PERF-025)? Sim, se os empréstimos são os mesmos objetos,
## nenhuma parcela saiu ou entrou nas obrigações, nenhum lançamento novo é de
## crédito e a temporada é a mesma: dentro dela, passar o tempo não muda nada.
static func is_unaffected(section: Dictionary, before: Dictionary, ledger: Array, known: int, today: Dictionary,
		before_today: Dictionary) -> bool:
	if not is_same(section["loans"], before["loans"]) or today["season"] != before_today["season"] \
			or SimDate.is_before(today, before_today):
		return false
	var removed: Variant = Obligations.removed_since(section["obligations"], before["obligations"])
	if removed == null or removed.any(_is_of_loan):
		return false
	for i in range(known, ledger.size()):
		if LedgerKinds.INTERNAL.has(ledger[i]["kind"]):
			return false
	return true


static func _is_of_loan(obligation: Dictionary) -> bool:
	return obligation["kind"] == INSTALLMENT or obligation["requester"] == REQUESTER


## O que o razão e as obrigações dizem dos empréstimos. Cada item sai quando um
## empréstimo o explica; o que sobrar nesta temporada não tem dono. Os quitados
## só deixam a seção na virada (Q02).
static func _books(ledger: Array, obligations: Array) -> Dictionary:
	var out := {"disbursements": {}, "installments": {}, "prepayments": {}, "obligations": {}}
	for e: Dictionary in ledger:
		match e["kind"]:
			DISBURSEMENT:
				var repeated: bool = out["disbursements"].has(e["referenceId"])  # o segundo fica sem dono
				out["disbursements"][_slot(e["referenceId"], e["entry"]) if repeated else e["referenceId"]] = e
			INSTALLMENT:
				out["installments"][e["entry"]] = e
			PREPAYMENT:
				out["prepayments"][e["entry"]] = e
	for o: Dictionary in obligations:
		if _is_of_loan(o):
			out["obligations"][_slot(o["key"], o["installment"])] = o
	return out


static func _slot(id: String, installment: int) -> String:
	return "%s|%d" % [id, installment]


static func _shape_problem(loan: Variant, today: Dictionary, next_entity: int, rules: Dictionary, fixed: Dictionary) -> String:
	if typeof(loan) != TYPE_DICTIONARY or loan.size() != KEYS.size() + 1 or not loan.has("repaidEntry") \
			or not typeof(loan["repaidEntry"]) in [TYPE_INT, TYPE_NIL]:
		return "loan_shape"
	for key: String in KEYS:
		if not loan.has(key) or typeof(loan[key]) != KEYS[key]:
			return "loan_shape"
	if loan["payments"].size() != loan["termMonths"] or loan["payments"].any(func(p: Variant) -> bool:
			return not typeof(p) in [TYPE_INT, TYPE_NIL]):
		return "loan_shape"
	var number := Allocator.entity_number(loan["id"], NAMESPACE)
	if number < 1 or number >= next_entity:
		return "loan_id_invalid"
	if not SimInstant.validate(loan["takenAt"]).is_ok or SimDate.is_before(today, loan["takenAt"]):
		return "loan_date_invalid"
	var terms := _terms(loan)
	if not fixed.has(terms):
		var value := Schedule.installment_cents(loan["principalCents"], loan["termMonths"], rules["monthlyInterestBp"])
		if not value.is_ok or not Schedule.build(loan["principalCents"], loan["termMonths"], loan["takenAt"], rules["monthlyInterestBp"]).is_ok:
			return "loan_terms_invalid"
		fixed[terms] = value.value
	return ""


static func _terms(loan: Dictionary) -> String:
	return "%d|%d" % [loan["principalCents"], loan["termMonths"]]


static func _books_problem(loan: Dictionary, today: Dictionary, rules: Dictionary, books: Dictionary, fixed: Dictionary) -> String:
	if not _take_disbursement(loan, books["disbursements"]):
		return "loan_disbursement_mismatch"
	var term: int = loan["termMonths"]
	var open: bool = loan["repaidEntry"] == null
	for i in term:
		var paid: Variant = loan["payments"][i]
		var due := Schedule.due_at(loan["takenAt"], i)
		if paid == null and (not open or due["season"] > today["season"]):
			continue
		var amount: int = fixed[_terms(loan)] if i < term - 1 else schedule_of(loan, rules)[i]["amountCents"]
		if paid == null:
			var o: Dictionary = books["obligations"].get(_slot(loan["id"], i), {})
			if o.is_empty() or o["requester"] != REQUESTER or o["kind"] != INSTALLMENT or o["voluntary"] or o["stopsTurn"] \
					or o["amountCents"] != amount or not SimInstant.equals(o["dueAt"], due):
				return "loan_obligation_mismatch"
			books["obligations"].erase(_slot(loan["id"], i))
			continue
		var entry: Dictionary = books["installments"].get(paid, {})
		if entry.is_empty() or entry["amountCents"] != -amount or SimDate.is_before(entry, due):
			return "loan_payment_mismatch"
		books["installments"].erase(paid)  # um lançamento paga uma parcela só
	if not open:
		var entry: Dictionary = books["prepayments"].get(loan["repaidEntry"], {})
		if entry.is_empty() or entry["referenceId"] != loan["id"] or entry["amountCents"] != -_unpaid_principal(loan, rules):
			return "loan_repayment_mismatch"
		books["prepayments"].erase(loan["repaidEntry"])
	var settled: bool = not open or not loan["payments"].has(null)
	return "" if loan["status"] == (REPAID if settled else ACTIVE) else "loan_status_invalid"


static func _take_disbursement(loan: Dictionary, disbursements: Dictionary) -> bool:
	var entry: Dictionary = disbursements.get(loan["id"], {})
	disbursements.erase(loan["id"])
	return not entry.is_empty() and entry["amountCents"] == loan["principalCents"] and SimDate.equals(entry, loan["takenAt"])


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})
