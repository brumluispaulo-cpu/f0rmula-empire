extends RefCounted
## Quem entra e quem sai de uma rival (DEV-025B §4.6 e §4.7). Puro: a situação dela para
## a disputa (E3) e o dinheiro das duas pontas de uma contratação já gravada (E5).
## `contracts` são os da equipe em `people:team_rosters`, já com a mudança.

const Result := preload("res://core/contracts/result.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const PayrollSchedule := preload("res://core/domain/people/payroll_schedule.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const StaffVacancies := preload("res://core/domain/people/staff_vacancies.gd")
const Hiring := preload("res://core/domain/rivals/rival_hiring.gd")
const RivalPayroll := preload("res://core/domain/rivals/rival_payroll.gd")
const RivalTeam := preload("res://core/domain/rivals/rival_team.gd")


## Caixa livre, margem do teto, reputação e vagas, como offer_resolution.gd lê.
static func standing(team: Dictionary, rules: Dictionary, contracts: Array, today: Dictionary) -> Result:
	var season: int = today["season"]
	var free := Obligations.free_cash(team["cashCents"], team["economy"]["obligations"], season)
	var cap := TeamEconomy.cap_summary(RivalTeam.for_economy(RivalTeam.cursor(team, 0)), rules["economy"], season, season)
	for r: Result in [free, cap]:
		if not r.is_ok:
			return r
	var vacancies := {}
	for g: Dictionary in StaffVacancies.summary(rules["people"], team["facilities"], Hiring.employed(contracts)):
		vacancies[g["groupId"]] = g["free"]
	for row: Dictionary in Roster.summary(rules["people"], team["categoryId"], contracts):
		vacancies[Roster.group_id(row["role"])] = row["free"]
	return Result.success({"freeCashCents": free.value, "freeMarginCents": cap.value["marginCents"], "reputationTenths": team["reputationTenths"],
			"vacancies": vacancies})


## Folha no formato de rival_payroll.gd.
static func payroll_of(contracts: Array) -> Array:
	return contracts.map(func(c: Dictionary) -> Dictionary:
		return {"kind": c["kind"], "monthlyCents": c["monthlyCents"], "startAt": SimInstant.at_hour(c["startDate"], 0)})


## A equipe de origem: a folha sem quem saiu e só depois a multa recebida (M16).
static func leave(at: Dictionary, rules: Dictionary, now: Dictionary, move: Dictionary, contracts: Array) -> Result:
	var next := RivalPayroll.replace(at, rules, payroll_of(contracts), now)
	if not next.is_ok or move["feeCents"] == 0:
		return next
	return RivalTeam.receive(next.value, rules, now, _posting(LedgerKinds.TRANSFER_INCOME, move["feeCents"], move["contractId"]))


## A equipe de destino: a multa, a parte imediata do contrato novo e a folha com ele. As
## vagas já foram conferidas na resposta; aqui uma recusa é defeito visível.
static func join(at: Dictionary, rules: Dictionary, now: Dictionary, move: Dictionary, contracts: Array) -> Result:
	var team: Dictionary = at["team"]
	if not StaffVacancies.fits(StaffVacancies.summary(rules["people"], team["facilities"], Hiring.employed(contracts))):
		return Result.failure(Result.INVALID_STATE, {"reason": "capacity_exceeded", "field": "rivals"})
	var schedule := PayrollSchedule.of(move["kind"], move["monthlyCents"], now["instant"])
	if not schedule.is_ok:
		return schedule
	var next := Result.success(at)
	for part: Array in [[LedgerKinds.TRANSFER_FEE, move["feeCents"]], [move["kind"], schedule.value["immediateCents"]]]:
		if part[1] > 0:
			next = RivalTeam.charge(next.value, rules, now, RivalPayroll.REQUESTER, _posting(part[0], part[1], move["newContractId"]))
			if not next.is_ok:
				return next
	return RivalPayroll.replace(next.value, rules, payroll_of(contracts), now)


static func _posting(kind: String, cents: int, contract_id: String) -> Dictionary:
	return {"kind": kind, "amountCents": cents, "referenceId": contract_id, "key": contract_id}
