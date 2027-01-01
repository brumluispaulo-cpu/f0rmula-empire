extends RefCounted
## Nascimento das rivais (DEV-025A §4.4). Puro. Cada passo usa a regra do jogador; o
## que é daqui é só a ordem, a repartição das vagas e o sorteio das faixas e dos
## prazos, com números do catálogo.
##
## `draws`: gerador próprio, com `next_int`. Ordem dos sorteios de cada equipe: os do
## patrocínio (team_commercial.gd); para cada funcionário, faixa, pessoa e prazo;
## para cada piloto, faixa, pessoa com atributos e prazo.

const Result := preload("res://core/contracts/result.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const TeamCommercial := preload("res://core/domain/commercial/team_commercial.gd")
const CommercialSection := preload("res://core/domain/commercial/commercial_section.gd")
const Reputation := preload("res://core/domain/commercial/reputation.gd")
const FacilitiesSection := preload("res://core/domain/facilities/facilities_section.gd")
const TeamFacilities := preload("res://core/domain/facilities/team_facilities.gd")
const FacilityCapacity := preload("res://core/domain/facilities/facility_capacity.gd")
const FacilityCosts := preload("res://core/domain/facilities/facility_costs.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const StaffVacancies := preload("res://core/domain/people/staff_vacancies.gd")
const MarketGeneration := preload("res://core/domain/market/market_generation.gd")
const DriverGeneration := preload("res://core/domain/market/driver_generation.gd")
const RivalLedger := preload("res://core/domain/rivals/rival_ledger.gd")
const RivalTeam := preload("res://core/domain/rivals/rival_team.gd")
const RivalPayroll := preload("res://core/domain/rivals/rival_payroll.gd")

const CAPITAL := "investor_capital"
const MAINTENANCE_REQUESTER := "facilities"
const BP := 10000


## Sucesso: {teams: na ordem do catálogo, people, drivers: contratados de
## TeamPeople.receive_rivals, newIds: namespaces na ordem de uso a partir de
## `next_entity`}. `now` = posição do nascimento, à 0h.
static func generate(slice: Dictionary, now: Dictionary, next_entity: int, draws: RefCounted) -> Result:
	var out := {"teams": [], "people": [], "drivers": [], "newIds": []}
	for row: Dictionary in slice["teams"]:
		var born := _team(row, slice, now, next_entity + out["newIds"].size(), draws)
		if not born.is_ok:
			return born
		out["teams"].append(born.value["at"]["team"])
		for part: Array in [["people", born.value["people"]], ["drivers", born.value["drivers"]], ["newIds", born.value["at"]["newIds"]]]:
			(out[part[0]] as Array).append_array(part[1])
	return Result.success(out)


static func _team(row: Dictionary, slice: Dictionary, now: Dictionary, next_entity: int, draws: RefCounted) -> Result:
	var rules: Dictionary = slice["rules"]
	var next := _fund(RivalTeam.cursor(_blank(row, slice), next_entity), rules, now)
	if next.is_ok:
		next = _build(next.value, slice, now)
	if next.is_ok:
		next = _sell_sponsorship(next.value, rules, now, draws)
	if not next.is_ok:
		return next
	var staff := _staff(next.value["team"], slice, now["instant"], draws)
	if not staff.is_ok:
		return staff
	var drivers := _drivers(next.value["team"], slice, now["instant"], draws)
	if not drivers.is_ok:
		return drivers
	next = RivalPayroll.open(next.value, rules, (staff.value + drivers.value).map(func(p: Dictionary) -> Dictionary:
		return {"kind": PeopleSlice.kind_of(rules["people"], p), "monthlyCents": p["monthlyCents"], "startAt": now["instant"]}), now)
	return next if not next.is_ok else Result.success({"at": next.value, "people": staff.value, "drivers": drivers.value})


static func _blank(row: Dictionary, slice: Dictionary) -> Dictionary:
	var profile: String = row["investorProfileId"]
	return {"teamId": row["id"], "categoryId": row["categoryId"], "managementProfileId": row["managementProfileId"],
			"reputationTenths": row["initialReputation"] * Reputation.TENTHS_PER_POINT,
			"investor": {"investorId": row["investorId"], "profileId": profile, "capitalCents": slice["capital"][profile][row["categoryId"]]},
			"cashCents": 0, "ledger": RivalLedger.empty(), "facilities": [], "facilityState": FacilitiesSection.empty(),
			"commercial": CommercialSection.empty(), "economy": Obligations.empty_section()}.merged(later_fields(slice, row["managementProfileId"]))


## Os campos da DEV-025B que o segundo PR preenche, vazios: a academia, só nas
## formadoras, o jovem a manter, a recuperação, a dívida reestruturada e o custo do que
## foi vendido ou cancelado, por temporada.
static func later_fields(slice: Dictionary, profile: String) -> Dictionary:
	var trains: bool = slice["world"].get(profile, {"facilityIds": []})["facilityIds"].has(FacilityCapacity.TRAINING_CENTER)
	return {"academy": {"fundings": [], "lastEvolutionAt": null, "nextEvolutionAt": null, "filter": {"minimums": []}, "watchlist": []} if trains else null,
			"keepsYouth": null, "recovery": null, "restructuring": null, "removedCostCents": []}


static func _fund(at: Dictionary, rules: Dictionary, now: Dictionary) -> Result:
	var team: Dictionary = at["team"]
	return RivalTeam.receive(at, rules, now, {"kind": CAPITAL, "amountCents": team["investor"]["capitalCents"],
			"referenceId": team["investor"]["investorId"], "key": team["teamId"]})


## As instalações do perfil no nível mínimo da categoria, pagas nível a nível, e a
## manutenção delas.
static func _build(at: Dictionary, slice: Dictionary, now: Dictionary) -> Result:
	var rules: Dictionary = slice["rules"]
	var team: Dictionary = at["team"]
	var level: int = rules["facilities"]["minimumLevel"][team["categoryId"]]
	var facilities: Array = []
	var level_costs := {}
	var next := at
	for facility_id: String in slice["world"][team["managementProfileId"]]["facilityIds"]:
		var id := Allocator.allocate(next["nextEntityId"], FacilitiesSection.INSTANCE)
		if not id.is_ok:
			return id
		var costs: Array = []
		for n in range(1, level + 1):
			var cost := FacilityCosts.build_cost(rules["facilities"], facility_id, n)
			if not cost.is_ok:
				return cost
			costs.append(cost.value)
		var paid: int = costs.reduce(func(sum: int, cents: int) -> int: return sum + cents, 0)
		facilities.append({"id": id.value["id"], "facilityId": facility_id, "level": level, "costCents": paid, "acquiredAt": now["instant"].duplicate()})
		level_costs[id.value["id"]] = costs
		var charged := RivalTeam.charge(RivalTeam.with(next, {}, [FacilitiesSection.INSTANCE]), rules, now, MAINTENANCE_REQUESTER,
				{"kind": FacilitiesSection.PURCHASE, "amountCents": paid, "referenceId": id.value["id"], "key": id.value["id"]})
		if not charged.is_ok:
			return charged
		next = charged.value
	next = RivalTeam.with(next, {"facilities": facilities})
	var opened := TeamFacilities.open(RivalTeam.for_facilities(next), rules["facilities"], now, level_costs)
	if not opened.is_ok:
		return opened
	next = RivalTeam.with(next, {"facilityState": opened.value["section"]})
	for request: Dictionary in opened.value["events"]:  # só pedidos de manutenção (Upkeep.REQUESTED)
		var committed := RivalTeam.commit(next, rules, now, MAINTENANCE_REQUESTER, request["payload"])
		if not committed.is_ok:
			return committed
		next = committed.value
	return Result.success(next)


## A primeira oferta de cada espaço é assinada (E-01), e a transmissão entra já: o
## calendário recusaria um vencimento marcado para o próprio nascimento (§4.5). Sem
## agenda de ofertas até a DEV-025B (§4.6).
static func _sell_sponsorship(at: Dictionary, rules: Dictionary, now: Dictionary, draws: RefCounted) -> Result:
	var next := RivalTeam.take_commercial(at, TeamCommercial.open(RivalTeam.for_commercial(at), rules["commercial"], now["instant"], draws), rules, now)
	if not next.is_ok:
		return next
	for slot: Dictionary in rules["commercial"]["slots"]:
		var offers: Array = next.value["team"]["commercial"]["offers"].filter(func(o: Dictionary) -> bool: return o["slotId"] == slot["id"])
		if offers.is_empty():
			return Result.failure(Result.INVALID_STATE, {"reason": "rival_slot_without_offer", "field": slot["id"]})
		next = RivalTeam.take_commercial(next.value, TeamCommercial.accept(RivalTeam.for_commercial(next.value), rules["commercial"],
				now["instant"], offers[0]["id"]), rules, now)
		if not next.is_ok:
			return next
	next = RivalTeam.take_commercial(next.value, TeamCommercial.collect(RivalTeam.for_commercial(next.value), rules["commercial"], now["instant"]), rules, now)
	if not next.is_ok:
		return next
	return Result.success(RivalTeam.with(next.value, {"commercial": next.value["team"]["commercial"].merged({"offers": [], "nextOffersAt": null}, true)}))


# --- Pessoas ------------------------------------------------------------------

## [{teamId, functionId, role: "", band, name, ..., monthlyCents, endSeason}], por
## instalação e função.
static func _staff(team: Dictionary, slice: Dictionary, at: Dictionary, draws: RefCounted) -> Result:
	var people: Dictionary = slice["rules"]["people"]
	var market: Dictionary = slice["rules"]["market"]
	var out: Array = []
	for f: Dictionary in team["facilities"]:
		var hired := hired_in(f, slice["world"][team["managementProfileId"]]["occupancyBp"], people)
		for function_id: String in hired:
			for i: int in hired[function_id]:
				var band := draw_weighted(slice["weights"][team["categoryId"]]["staff"], draws)
				if not band.is_ok:
					return band
				var who := MarketGeneration.person(market["countries"], market["minAge"], market["maxAge"], at, draws)
				if not who.is_ok:
					return who
				var signed := _signed(team, who.value, PeopleSlice.reference_cents(people, function_id, band.value + 1), "", at, people, draws)
				if not signed.is_ok:
					return signed
				out.append(signed.value.merged({"functionId": function_id, "band": band.value + 1}))
	return Result.success(out)


## {functionId: quantos} numa instalação: as vagas dela × ocupação, para cima, em
## partes iguais entre as funções que as dividem; a sobra é da primeira.
static func hired_in(facility: Dictionary, occupancy_bp: int, people: Dictionary) -> Dictionary:
	var offered := FacilityCapacity.of(people["capacity"], facility["facilityId"], facility["level"])
	var seats: int = offered["staff"] + offered["engineers"]
	var total := (seats * occupancy_bp + BP - 1) / BP
	if total == 0:
		return {}
	var group: Dictionary = people["groups"].filter(func(g: Dictionary) -> bool:
		return g["groupId"] == StaffVacancies.group_of(facility["facilityId"]))[0]
	var each: int = total / group["functionIds"].size()
	var out := {}
	for function_id: String in group["functionIds"]:
		out[function_id] = each
	out[group["functionIds"][0]] += total - each * group["functionIds"].size()
	return out


## Os titulares e os reservas da categoria. O reserva é de uma faixa abaixo da que
## sorteou, com a de iniciante como piso.
static func _drivers(team: Dictionary, slice: Dictionary, at: Dictionary, draws: RefCounted) -> Result:
	var people: Dictionary = slice["rules"]["people"]
	var out: Array = []
	for role: String in Roster.ROLES:
		for i: int in people["drivers"]["slots"][team["categoryId"]][role]:
			var drawn := draw_weighted(slice["weights"][team["categoryId"]]["titular"], draws)
			if not drawn.is_ok:
				return drawn
			var band: Dictionary = slice["driverBands"][drawn.value if role == Roster.TITULAR else maxi(drawn.value - slice["reserveBandsBelow"], 0)]
			var who := DriverGeneration.of_band(slice["rules"]["market"], band, 1, at, draws)
			if not who.is_ok:
				return who
			var signed := _signed(team, who.value[0], people["drivers"]["asking"][band["bandId"]][role], role, at, people, draws)
			if not signed.is_ok:
				return signed
			out.append(signed.value)
	return Result.success(out)


## A pessoa com o contrato: de uma a cinco temporadas, por igual (E-02).
static func _signed(team: Dictionary, person: Dictionary, cents: int, role: String, at: Dictionary, people: Dictionary, draws: RefCounted) -> Result:
	var seasons: Result = draws.next_int(people["maxSeasons"] - people["minSeasons"] + 1)
	if not seasons.is_ok:
		return seasons
	return Result.success(person.merged({"teamId": team["teamId"], "role": role, "monthlyCents": cents,
			"endSeason": at["season"] + people["minSeasons"] + int(seasons.value) - 1}))


## Índice sorteado por pesos em pontos-base, que somam 10.000.
static func draw_weighted(weights: Array, draws: RefCounted) -> Result:
	var drawn: Result = draws.next_int(BP)
	if not drawn.is_ok:
		return drawn
	var left: int = drawn.value
	for i in weights.size():
		if left < weights[i]:
			return Result.success(i)
		left -= weights[i]
	return Result.failure(Result.INVALID_STATE, {"reason": "weights_total", "field": "weights"})
