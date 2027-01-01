extends RefCounted
## Mensalidade da academia (DEV-023+024 §4.3): o que se cobra, o que já foi pago e
## a compensação. Pura. O pago não fica gravado (B4): sai da data de entrada e das
## obrigações que o `economy` ainda mostra em aberto.

const Result := preload("res://core/contracts/result.gd")
const Money := preload("res://core/domain/values/money.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const PayrollSchedule := preload("res://core/domain/people/payroll_schedule.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const AcademySection := preload("res://core/domain/academy/academy_section.gd")

const REQUESTER := "academy"
const PENDING := "pending"
const OVERDUE := "overdue"
const BP := 10000


## {immediateCents: a entrada, installments, untilSeasonEndCents} de quem começa em `at`.
static func schedule(slice: Dictionary, at: Dictionary) -> Result:
	return PayrollSchedule.of(LedgerKinds.ACADEMY_FEE, slice["feeCents"], at)


## Parte do mês de `date` que a entrada paga, em pontos-base, para baixo (M1).
static func entry_bp(date: Dictionary) -> int:
	var length: int = SimDate.DAYS_IN_MONTH[date["month"] - 1]
	return (length - date["day"] + 1) * BP / length


## {financiamento: {mês: true}} das mensalidades em aberto, segundo `economy:obligations`.
static func open_months(obligations: Array) -> Dictionary:
	var out := {}
	for o: Dictionary in obligations:
		if o["requester"] == REQUESTER:
			if not out.has(o["key"]):
				out[o["key"]] = {}
			out[o["key"]][o["dueAt"]["month"]] = true
	return out


## {overdueCents, pendingCents} de um financiamento: as mensalidades vencidas e as que
## ainda vão vencer até 31/12, segundo `economy:obligations` (DEV-028C §4.8).
static func open_cents(funding_id: String, obligations: Array) -> Result:
	var sums := {PENDING: 0, OVERDUE: 0}
	for o: Dictionary in obligations:
		if o["requester"] != REQUESTER or o["key"] != funding_id:
			continue
		var sum := Money.add(sums[o["status"]], o["amountCents"])
		if not sum.is_ok:
			return sum
		sums[o["status"]] = sum.value
	return Result.success({"overdueCents": sums[OVERDUE], "pendingCents": sums[PENDING]})


## O mês de `date` está pago? No de entrada, sempre: a entrada é no ato.
static func is_month_paid(funding: Dictionary, date: Dictionary, open: Dictionary) -> bool:
	return not open.get(funding["id"], {}).has(date["month"])


## Entrada mais as mensalidades já vencidas, menos as que seguem em aberto.
static func paid_cents(funding: Dictionary, today: Dictionary, open: Dictionary, slice: Dictionary) -> Result:
	var terms := schedule(slice, SimInstant.at_hour(funding["since"], 0))
	if not terms.is_ok:
		return terms
	var months := range(funding["since"]["month"] + 1, today["month"] + 1).filter(func(month: int) -> bool:
		return not open.get(funding["id"], {}).has(month))
	return Money.add(terms.value["immediateCents"], months.size() * int(slice["feeCents"]))


## O que o rival deve à financiadora se contratar o jovem: 150% do efetivamente
## pago (GP-05). Sem equipes rivais, só regra pura até a DEV-025.
static func compensation(paid: int, slice: Dictionary) -> Result:
	return Money.apply_ratio(paid, slice["compensationBp"], BP, Money.ROUND_HALF_AWAY_FROM_ZERO)


## As pendentes de cada financiamento são exatamente as dos dias 1 depois de hoje
## (D1)? A de hoje pode já ter sido paga. Também recusa a que não tem dono, que
## cobraria sem haver jovem, e a de um financiamento que ainda não existe, que
## impediria o registro dele. Motivo, ou "".
static func restored_problem(section: Dictionary, obligations: Array, today: Dictionary, next_entity: int) -> String:
	var expected := range(today["month"] + 1, SimDate.MONTHS + 1)
	var pending := {}
	for f: Dictionary in section["fundings"]:
		pending[f["id"]] = []
	for o: Dictionary in obligations:
		if o["requester"] != REQUESTER:
			continue
		var number: int = Allocator.entity_number(o["key"], AcademySection.FUNDING)
		if number < 1 or number >= next_entity or o["kind"] != LedgerKinds.ACADEMY_FEE or o["dueAt"]["day"] != 1:
			return "academy_fees_mismatch"
		if o["status"] != PENDING:
			continue
		if not pending.has(o["key"]):
			return "academy_fees_mismatch"
		if SimDate.is_before(today, o["dueAt"]):
			pending[o["key"]].append(o["dueAt"]["month"])
	for months: Array in pending.values():
		months.sort()
		if months != expected:
			return "academy_fees_mismatch"
	return ""
