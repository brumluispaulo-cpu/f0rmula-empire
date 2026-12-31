extends RefCounted
## Folha de uma rival, por classe salarial (DEV-025A §4.4, §4.7 e §4.8). Puro.
##
## `contracts` = [{kind, monthlyCents, startAt: instante}], só os da equipe. Cada
## classe é um compromisso do `people`, com chave `<teamId>:<classe>`, paga inteira ou
## vencida inteira (D06).

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const PayrollAggregate := preload("res://core/domain/economy/payroll_aggregate.gd")
const Recurring := preload("res://core/domain/economy/recurring.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const Upkeep := preload("res://core/domain/facilities/upkeep.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const RivalTeam := preload("res://core/domain/rivals/rival_team.gd")

const REQUESTER := "people"
const KINDS := PeopleSection.SALARY_KINDS


static func key_of(team_id: String, kind: String) -> String:
	return "%s:%s" % [team_id, kind]


## Primeira folha: a parte imediata é paga agora e o resto vira compromisso.
static func open(at: Dictionary, rules: Dictionary, contracts: Array, now: Dictionary) -> Result:
	var team_id: String = at["team"]["teamId"]
	var classes := PayrollAggregate.of(contracts, now["instant"], team_id)
	if not classes.is_ok:
		return classes
	var next := Result.success(at)
	for c: Dictionary in classes.value:
		if c["immediateCents"] > 0:
			next = RivalTeam.charge(next.value, rules, now, REQUESTER, {"kind": c["kind"], "amountCents": c["immediateCents"],
					"referenceId": team_id, "key": key_of(team_id, c["kind"])})
		if next.is_ok and c["commitment"] != null:
			next = RivalTeam.commit(next.value, rules, now, REQUESTER, c["commitment"])
		if not next.is_ok:
			return next
	return next


## Refaz a folha depois que o elenco mudou: `contracts` já alterados. As parcelas
## futuras são de todos; a de hoje, se a fase `payroll` ainda não passou, é de quem
## continua e começou antes de hoje, pois quem sai a paga na multa e quem entra, no
## ato. Vencida não muda. Não cobra a parte imediata: quem contrata cobra só a do
## contrato novo. Chamar antes de cobrar a multa de rescisão.
static func replace(at: Dictionary, rules: Dictionary, contracts: Array, now: Dictionary) -> Result:
	var team_id: String = at["team"]["teamId"]
	var classes := PayrollAggregate.of(contracts, now["instant"], team_id)
	if not classes.is_ok:
		return classes
	var plans := {}
	for c: Dictionary in classes.value:
		plans[c["kind"]] = [] if c["commitment"] == null else c["commitment"]["installments"]
	var next := Result.success(at)
	for kind: String in KINDS:
		var key := key_of(team_id, kind)
		var installments: Array = plans.get(kind, [])
		if Upkeep.due_today(next.value["team"]["economy"]["obligations"], REQUESTER, key, now["instant"]) > 0:
			var today := monthly_cents(contracts, kind, now["instant"])
			if not today.is_ok:
				return today
			if today.value > 0:
				installments = [{"amountCents": today.value, "dueAt": now["instant"].duplicate(), "phase": Recurring.PAYROLL, "stopsTurn": false}] + installments
		if not installments.is_empty():
			next = RivalTeam.commit(next.value, rules, now, REQUESTER, {"kind": kind, "key": key, "voluntary": false, "installments": installments}, true)
		else:
			next = RivalTeam.apply(next.value, TeamEconomy.cancel(RivalTeam.for_economy(next.value), REQUESTER, {"key": key}), now["instant"])
		if not next.is_ok:
			return next
	return next


## Soma mensal da classe; com `before`, só de quem começou antes desse dia.
static func monthly_cents(contracts: Array, kind: String, before: Variant = null) -> Result:
	var sum := Result.success(0)
	for c: Dictionary in contracts:
		if c["kind"] == kind and (before == null or SimDate.is_before(c["startAt"], before)):
			sum = Int64.add(sum.value, c["monthlyCents"])
			if not sum.is_ok:
				return sum
	return sum


## As obrigações de salário em aberto são as destes contratos (§4.8)? Uma parcela em
## cada dia 1 futuro da temporada; a de hoje pode já ter sido paga. A vencida é de um
## elenco que pode ter mudado e só tem a chave conferida.
static func matches(team: Dictionary, contracts: Array, today: Dictionary) -> bool:
	var found := {}
	for o: Dictionary in team["economy"]["obligations"]:
		if not KINDS.has(o["kind"]):
			continue
		if o["requester"] != REQUESTER or o["key"] != key_of(team["teamId"], o["kind"]):
			return false
		if o["status"] == Obligations.PENDING:
			var slot := _slot(o["kind"], o["dueAt"])
			if found.has(slot):
				return false
			found[slot] = o["amountCents"]
	var days := Recurring.first_days_after(today)
	for kind: String in KINDS:
		var all := monthly_cents(contracts, kind)
		var earlier := monthly_cents(contracts, kind, today)
		if not all.is_ok or not earlier.is_ok:
			return false
		if today["day"] == 1:
			var slot := _slot(kind, SimInstant.at_hour(today, 0))
			if found.has(slot) and (earlier.value == 0 or found[slot] != earlier.value):
				return false
			found.erase(slot)
		for day: Dictionary in days:
			if found.get(_slot(kind, day), 0) != all.value:
				return false
			found.erase(_slot(kind, day))
	return found.is_empty()


static func _slot(kind: String, instant: Dictionary) -> String:
	return "%s@%d:%d" % [kind, SimDate.days_from_origin(instant), instant["hour"]]
