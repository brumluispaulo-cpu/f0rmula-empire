extends RefCounted
## Seção `rivals` do save (DEV-025A §4.2, §4.5 e §4.8, DEV-025B §4.13): forma e coerência. Puro.
##
## {teams: [equipe] na ordem do catálogo, [] antes do nascimento; rng; bornAt,
##  bornsAt: instante|null; nextReviewAt: a próxima revisão mensal, instante|null}
##   equipe  {teamId: ID do catálogo, categoryId, managementProfileId, reputationTenths,
##           investor: {investorId, profileId, capitalCents}, cashCents, ledger:
##           rival_ledger.gd, facilities: [{id, facilityId, level, costCents: de todos os
##           níveis, acquiredAt}], facilityState: facilities_section.gd, commercial:
##           commercial_section.gd, economy: obligations.gd, academy, keepsYouth, recovery,
##           restructuring, removedCostCents: Generation.later_fields, vazios nesta versão}
## As pessoas e os contratos delas ficam em `people`. Nome, país e identidade visual
## não são gravados: vêm do catálogo.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const MonthStart := preload("res://core/domain/time/month_start.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const Delinquency := preload("res://core/domain/economy/delinquency.gd")
const CommercialSection := preload("res://core/domain/commercial/commercial_section.gd")
const Reputation := preload("res://core/domain/commercial/reputation.gd")
const FacilitiesSection := preload("res://core/domain/facilities/facilities_section.gd")
const Upkeep := preload("res://core/domain/facilities/upkeep.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const StaffVacancies := preload("res://core/domain/people/staff_vacancies.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const Stream := preload("res://core/domain/market/market_stream.gd")
const Generation := preload("res://core/domain/rivals/rival_generation.gd")
const RivalLedger := preload("res://core/domain/rivals/rival_ledger.gd")
const RivalPayroll := preload("res://core/domain/rivals/rival_payroll.gd")
const RivalWorks := preload("res://core/domain/rivals/rival_works.gd")
const RivalTeam := preload("res://core/domain/rivals/rival_team.gd")

const PURPOSE := "rivals"
const CAPITAL := "investor_capital"
const BIRTH_PHASE := "income"
const REVIEW_PHASE := "monthly_decision"
const KEYS: Array[String] = ["teams", "rng", "bornAt", "bornsAt", "nextReviewAt"]
const TEAM_KEYS := {"teamId": TYPE_STRING, "categoryId": TYPE_STRING, "managementProfileId": TYPE_STRING, "reputationTenths": TYPE_INT,
		"investor": TYPE_DICTIONARY, "cashCents": TYPE_INT, "ledger": TYPE_DICTIONARY, "facilities": TYPE_ARRAY,
		"facilityState": TYPE_DICTIONARY, "commercial": TYPE_DICTIONARY, "economy": TYPE_DICTIONARY}
## Conferidos contra Generation.later_fields: podem ser null.
const LATER_KEYS: Array[String] = ["academy", "keepsYouth", "recovery", "restructuring", "removedCostCents"]
const INVESTOR_KEYS := {"investorId": TYPE_STRING, "profileId": TYPE_STRING, "capitalCents": TYPE_INT}
const FACILITY_KEYS := {"id": TYPE_STRING, "facilityId": TYPE_STRING, "level": TYPE_INT, "costCents": TYPE_INT, "acquiredAt": TYPE_DICTIONARY}


static func empty(career_id: String) -> Dictionary:
	return {"teams": [], "rng": Stream.initial(career_id, PURPOSE), "bornAt": null, "bornsAt": null, "nextReviewAt": null}


## Seção da DEV-025A: ganha os campos novos vazios e decide pela primeira vez no dia 1
## seguinte. Dado malformado segue adiante e é recusado na validação.
static func migrate_v1(data: Dictionary, career: Dictionary, slice: Dictionary) -> Dictionary:
	var next := data.merged({"nextReviewAt": null})
	if typeof(data.get("teams")) != TYPE_ARRAY:
		return next
	next["teams"] = data["teams"].map(func(t: Variant) -> Variant:
		return t.merged(Generation.later_fields(slice, str(t.get("managementProfileId")))) if typeof(t) == TYPE_DICTIONARY else t)
	if data.get("bornAt") != null:
		next["nextReviewAt"] = MonthStart.after(career)
	return next


## Carreira salva antes das rivais: nascem na 0h do dia seguinte. Em 31/12 ou com a
## carreira encerrada, não há dia seguinte (D15).
static func for_existing(career: Dictionary) -> Dictionary:
	var tomorrow := SimInstant.add_hours(SimInstant.at_hour(career, 0), SimInstant.HOURS_PER_DAY)
	var born: bool = career["endedAt"] == null and tomorrow["season"] == career["season"]
	return empty(career["careerId"]).merged({"bornsAt": tomorrow if born else null}, true)


## Menor posição pendente: o nascimento, a revisão do mês ou o primeiro vencimento entre
## todas; {} sem nenhum.
static func next_position(data: Dictionary) -> Dictionary:
	if data["bornsAt"] != null:
		return SimInstant.position(data["bornsAt"], BIRTH_PHASE)
	var first := {} if data["nextReviewAt"] == null else SimInstant.position(data["nextReviewAt"], REVIEW_PHASE)
	for team: Dictionary in data["teams"]:
		var position := RivalTeam.next_position(team)
		if not position.is_empty() and (first.is_empty() or SimInstant.compare_positions(position, first) < 0):
			first = position
	return first


# --- Conferência ----------------------------------------------------------------

## `career` é o estado-base, com a equipe criada. `approved` = {section, career} já
## aceitos por esta conferência, ou null: equipe que é o mesmo objeto só é conferida
## contra a data (PERF-025).
static func check(data: Dictionary, career: Dictionary, slice: Dictionary, approved: Variant = null) -> Result:
	if data.size() != KEYS.size() or not data.has_all(KEYS) or typeof(data["teams"]) != TYPE_ARRAY:
		return _bad("rivals_section_shape")
	if not Stream.check(data["rng"]).is_ok:
		return _bad("rivals_rng_invalid")
	var today: Dictionary = SimDate.of(career).value
	var teams: Array = data["teams"]
	var birth := _birth_problem(data, today, career["endedAt"])
	if not birth.is_empty():
		return _bad(birth)
	if teams.is_empty():
		return Result.success(null) if data["nextReviewAt"] == null else _bad("rivals_review_invalid")
	if not MonthStart.is_next(data["nextReviewAt"], today):
		return _bad("rivals_review_invalid")
	if teams.size() != slice["teams"].size():
		return _bad("rival_teams_mismatch")
	for i in teams.size():
		if typeof(teams[i]) != TYPE_DICTIONARY or not teams[i].has_all(LATER_KEYS) or not _has_types(_without_later(teams[i]), TEAM_KEYS):
			return _bad("rival_team_shape")
		if teams[i]["teamId"] != slice["teams"][i]["id"]:
			return _bad("rival_teams_mismatch")
	var before: Array = [] if approved == null or typeof(approved["section"].get("teams")) != TYPE_ARRAY \
			or approved["career"]["season"] != today["season"] or not is_same(approved["section"]["bornAt"], data["bornAt"]) \
			else approved["section"]["teams"]
	var changed: bool = before.is_empty() or approved["career"]["facilities"] != career["facilities"]
	for i in teams.size():
		if i < before.size() and is_same(teams[i], before[i]):
			var due := RivalTeam.next_position(teams[i])
			if due.is_empty() or not SimDate.is_before(due["instant"], today):
				continue
		var problem := _team_problem(teams[i], data["bornAt"], today, career["nextEntitySequence"], slice)
		if not problem.is_empty():
			return _bad(problem, "rivals.teams[%d]" % i)
		changed = true
	if changed and not _ids_are_unique(teams, career["facilities"]):
		return _bad("rival_id_repeated")
	return Result.success(null)


static func _without_later(team: Dictionary) -> Dictionary:
	var out := team.duplicate()
	for key in LATER_KEYS:
		out.erase(key)
	return out


static func _birth_problem(data: Dictionary, today: Dictionary, ended_at: Variant) -> String:
	var born: Variant = data["bornAt"]
	var next: Variant = data["bornsAt"]
	if (born == null) != data["teams"].is_empty() or (born != null and next != null):
		return "rivals_birth_invalid"
	if born != null:
		return "" if SimInstant.validate(born).is_ok and born["hour"] == 0 and not SimDate.is_before(today, born) else "rivals_birth_invalid"
	var tomorrow := SimInstant.add_hours(SimInstant.at_hour(today, 0), SimInstant.HOURS_PER_DAY)
	if next == null:  # só quem não tem dia seguinte fica sem as rivais
		return "" if ended_at != null or tomorrow["season"] != today["season"] else "rivals_birth_missing"
	var valid: bool = SimInstant.validate(next).is_ok and next["hour"] == 0 and next["season"] == today["season"] \
			and (SimDate.equals(next, today) or SimDate.equals(next, tomorrow))
	return "" if valid else "rivals_birth_invalid"


static func _team_problem(team: Dictionary, born_at: Dictionary, today: Dictionary, next_entity: int, slice: Dictionary) -> String:
	var problem := _identity_problem(team, slice)
	if problem.is_empty():
		problem = RivalLedger.problem(team["ledger"], today)
	if problem.is_empty():
		problem = _money_problem(team, born_at, slice)
	if problem.is_empty():
		problem = _facilities_problem(team["facilities"], today, next_entity, slice)
	if not problem.is_empty():
		return problem
	var income := RivalLedger.by_season(team["ledger"], CommercialSection.INCOME_KIND)
	var spent := RivalLedger.by_season(team["ledger"], FacilitiesSection.PURCHASE)
	if not income.is_ok or not spent.is_ok:
		return "rival_ledger_overflow"
	var purchased: int = spent.value.values().reduce(func(sum: int, cents: int) -> int: return sum - cents, 0)
	for checked: Result in [FacilitiesSection.check_summarized(team["facilityState"], team["facilities"], purchased, today, next_entity, slice["rules"]["facilities"]),
			CommercialSection.check_summarized(team["commercial"], today, next_entity, income.value,
					slice["rules"]["commercial"]["slots"].map(func(s: Dictionary) -> String: return s["id"])),
			Obligations.check_section(team["economy"], today, next_entity)]:
		if not checked.is_ok:
			return checked.context["reason"]
	problem = _works_problem(team, slice)
	if problem.is_empty():
		problem = _requesters_problem(team)
	return problem if not problem.is_empty() else _unsupported_problem(team, today, slice)


static func _identity_problem(team: Dictionary, slice: Dictionary) -> String:
	var investor: Dictionary = team["investor"]
	if not _has_types(investor, INVESTOR_KEYS) or not slice["weights"].has(team["categoryId"]) or not slice["world"].has(team["managementProfileId"]) \
			or not slice["investorIds"].has(investor["investorId"]) or not slice["capital"].has(investor["profileId"]):
		return "rival_team_reference_invalid"
	return "" if team["reputationTenths"] >= 0 and team["reputationTenths"] <= Reputation.MAX_TENTHS else "rival_reputation_invalid"


## O caixa é a soma do razão, o capital entrou uma vez só e a transmissão da
## temporada do nascimento, inteira. É o único preço de catálogo conferido aqui.
static func _money_problem(team: Dictionary, born_at: Dictionary, slice: Dictionary) -> String:
	var total := RivalLedger.total(team["ledger"])
	if not total.is_ok or team["cashCents"] < 0 or total.value != team["cashCents"]:
		return "rival_cash_not_reconciled"
	var capital := RivalLedger.of_kind(team["ledger"], CAPITAL)
	if capital.size() != 1 or capital[0]["amountCents"] != team["investor"]["capitalCents"] or capital[0]["season"] != born_at["season"]:
		return "rival_capital_not_reconciled"
	var broadcast := RivalLedger.by_season(team["ledger"], CommercialSection.BROADCAST_KIND)
	if not broadcast.is_ok or broadcast.value.get(born_at["season"]) != slice["rules"]["commercial"]["references"][team["categoryId"]]["broadcastCents"]:
		return "rival_broadcast_not_reconciled"
	return ""


static func _facilities_problem(facilities: Array, today: Dictionary, next_entity: int, slice: Dictionary) -> String:
	var last := 0
	var types := {}
	for f: Variant in facilities:
		if not _has_types(f, FACILITY_KEYS):
			return "rival_facility_shape"
		var number := Allocator.entity_number(f["id"], FacilitiesSection.INSTANCE)
		if number <= last or number >= next_entity:
			return "rival_facility_id_invalid"
		last = number
		var type: Dictionary = slice["rules"]["facilities"]["types"].get(f["facilityId"], {})
		if type.is_empty() or types.has(f["facilityId"]) or f["level"] < 1 or f["level"] > type["maxLevel"]:
			return "rival_facility_invalid"
		types[f["facilityId"]] = true
		if not SimInstant.validate(f["acquiredAt"]).is_ok or SimDate.is_before(today, f["acquiredAt"]):
			return "rival_facility_invalid"
	return ""


## Os limites da revisão (DEV-025B §4.1): uma obra por vez, até dois níveis acima do
## mínimo da categoria e quatro centros de pesquisa.
static func _works_problem(team: Dictionary, slice: Dictionary) -> String:
	var works: Array = team["facilityState"]["works"]
	if works.size() > slice["decisions"]["maxWorks"]:
		return "rival_works_above_limit"
	var centres := {}
	for item: Dictionary in team["facilities"] + works:
		if item.get("targetLevel", item.get("level")) > RivalWorks.highest_level(slice, team["categoryId"], item["facilityId"]):
			return "rival_works_above_limit"
		if StaffVacancies.group_of(item["facilityId"]) == StaffVacancies.RESEARCH:
			centres[item["facilityId"]] = true
	return "" if centres.size() <= slice["decisions"]["maxResearchCenters"] else "rival_works_above_limit"


## As obrigações de uma rival só têm dois pedintes (§4.6): a folha, por classe, e a
## manutenção de uma instalação dela.
static func _requesters_problem(team: Dictionary) -> String:
	var owned := {}
	for f: Dictionary in team["facilities"]:
		owned[f["id"]] = true
	for o: Dictionary in team["economy"]["obligations"]:
		var expected: bool = o["requester"] == Generation.MAINTENANCE_REQUESTER and owned.has(o["key"]) if o["kind"] == Upkeep.KIND \
				else RivalPayroll.KINDS.has(o["kind"]) and o["requester"] == RivalPayroll.REQUESTER \
				and o["key"] == RivalPayroll.key_of(team["teamId"], o["kind"])
		if not expected:
			return "rival_obligation_unknown"
	return ""


## O que esta versão não processa, e o marco do atraso. A rival nunca encerra a
## carreira: o fim dela, se houve, é do jogador e não entra na conta.
static func _unsupported_problem(team: Dictionary, today: Dictionary, slice: Dictionary) -> String:
	var later := Generation.later_fields(slice, team["managementProfileId"])
	for key in LATER_KEYS:
		if typeof(team[key]) != typeof(later[key]) or team[key] != later[key]:
			return "rival_field_not_supported"
	if typeof(team["economy"]["loans"]) != TYPE_ARRAY or not team["economy"]["loans"].is_empty():
		return "rival_loans_not_supported"
	if not team["commercial"]["offers"].is_empty() or team["commercial"]["nextOffersAt"] != null:
		return "rival_offers_not_supported"
	if team["commercial"]["nextBroadcastAt"] != null:
		return "rival_broadcast_not_reconciled"
	var late := Delinquency.check(team["economy"], today, team["categoryId"], null, slice["rules"]["economy"]["credit"], false)
	return "" if late.is_ok else late.context["reason"]


static func _ids_are_unique(teams: Array, player_facilities: Array) -> bool:
	var seen := {}
	for f: Dictionary in player_facilities:
		seen[f["id"]] = true
	for team: Dictionary in teams:
		for items: Array in [team["facilities"], team["facilityState"]["works"], team["commercial"]["contracts"], team["economy"]["obligations"]]:
			for item: Dictionary in items:
				if seen.has(item["id"]):
					return false
				seen[item["id"]] = true
	return true


## As rivais contra as pessoas delas, ao abrir e ao salvar: vagas, folha e as multas de
## transferência pagas e recebidas em cada temporada (DEV-025B §4.13). `rosters` é a resposta de
## `people:team_rosters`. Motivo da recusa, ou "".
static func rosters_problem(data: Dictionary, rosters: Dictionary, today: Dictionary, slice: Dictionary) -> String:
	if data["teams"].is_empty():
		return "" if rosters.is_empty() else "rival_people_before_birth"
	var people: Dictionary = slice["rules"]["people"]
	for team: Dictionary in data["teams"]:
		var contracts: Array = rosters.get(team["teamId"], {}).get("contracts", [])
		if not StaffVacancies.fits(StaffVacancies.summary(people, team["facilities"], PeopleSection.employed(contracts))):
			return "rival_staff_above_capacity"
		if not RivalPayroll.matches(team, contracts.map(func(c: Dictionary) -> Dictionary:
				return {"kind": c["kind"], "monthlyCents": c["monthlyCents"], "startAt": c["startDate"]}), today):
			return "rival_payroll_not_reconciled"
		if not _transfers_match(team["ledger"], rosters.get(team["teamId"], {}).get("transfers", {})):
			return "rival_transfers_not_reconciled"
	return ""


static func _transfers_match(ledger: Dictionary, by_season: Dictionary) -> bool:
	for side: Array in [[LedgerKinds.TRANSFER_INCOME, "incomeCents", 1], [LedgerKinds.TRANSFER_FEE, "feeCents", -1]]:
		var posted := RivalLedger.by_season(ledger, side[0])
		if not posted.is_ok:
			return false
		for season: int in by_season:
			if posted.value.get(season, 0) != by_season[season][side[1]] * side[2]:
				return false
			posted.value.erase(season)
		if not posted.value.is_empty():
			return false
	return true


static func _has_types(value: Variant, keys: Dictionary) -> bool:
	if typeof(value) != TYPE_DICTIONARY or value.size() != keys.size():
		return false
	for k: String in keys:
		if not value.has(k) or typeof(value[k]) != keys[k]:
			return false
	return true


static func _bad(reason: String, field: String = "rivals") -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})
