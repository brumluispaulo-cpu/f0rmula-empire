extends RefCounted
## FIXTURE DE TESTE (DEV-025B) — rivais do nascimento, com contratos, e mercados
## sintéticos para a revisão mensal pura.

const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const FacilityCosts := preload("res://core/domain/facilities/facility_costs.gd")
const Hiring := preload("res://core/domain/rivals/rival_hiring.gd")
const Review := preload("res://core/domain/rivals/rival_review.gd")
const StaffVacancies := preload("res://core/domain/people/staff_vacancies.gd")
const Production := preload("res://ui/composition/production_modules.gd")
const MarketModule := preload("res://modules/market/market_module.gd")
const RivalsModule := preload("res://modules/rivals/rivals_module.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")

static var _contracts: Dictionary = {}


## A rival `index` do nascimento; de 0 a 5, um perfil cada, todas na Bronze.
static func team(index: int = 0) -> Dictionary:
	return R.rival(R.created(), index)


## Os contratos dela, como `people:team_rosters` os responde.
static func contracts(of_team: Dictionary) -> Array:
	if _contracts.is_empty():
		for c: Dictionary in R.created()["payload"]["modules"]["people"]["data"]["contracts"]:
			_contracts.get_or_add(c["teamId"], []).append(c.merged({"kind": PeopleSlice.kind_of(P.people_slice(), c)}))
	return _contracts[of_team["teamId"]].duplicate(true)


static func maintenance(f: Dictionary) -> int:
	return FacilityCosts.monthly_maintenance(R.slice()["rules"]["facilities"], f["facilityId"], f["level"]).value


## Linha de `people:free`, ou de `people:contracted` com `extra` {teamId, feeCents}.
static func staff(number: int, function_id: String, band: int, asking: int, extra: Dictionary = {}) -> Dictionary:
	return {"personId": "person:%d" % number, "functionId": function_id, "band": band, "referenceMonthlyCents": asking}.merged(extra)


static func driver(number: int, band: String, titular: int, value: int, potential: int, extra: Dictionary = {}) -> Dictionary:
	return {"personId": "person:%d" % number, "band": "driver_salary_band:" + band, "titularMonthlyCents": titular, "reserveMonthlyCents": titular * 2 / 5,
			"attributes": range(10).map(func(i: int) -> Dictionary: return {"attributeId": "a%d" % i, "value": value, "potential": potential})}.merged(extra)


static func market(free_staff: Array, free_drivers: Array = [], contracted: Array = [], starts_at: Dictionary = D.at(3, 2)) -> Dictionary:
	return Hiring.snapshot(free_staff, free_drivers, contracted, starts_at)


## Sorteio com o fator 1,0 em toda opção: o valor médio do intervalo.
static func even(count: int = 200) -> RefCounted:
	var values: Array = []
	values.resize(count)
	values.fill(1000)
	return C.ScriptedDraws.new(values)


## A revisão de uma equipe só, em 1/3.
static func decide(state: Dictionary, people: Array, snapshot: Dictionary, draws: RefCounted = even(), slice: Dictionary = R.slice()) -> Dictionary:
	return Review.decide([state], slice, R.now(D.at(3, 1), "monthly_decision"), 90000, {state["teamId"]: {"contracts": people}}, snapshot, draws).value


## A equipe com dinheiro de sobra, pelo razão.
static func rich(state: Dictionary, cents: int = 100000000000) -> Dictionary:
	var out := state.duplicate(true)
	out["cashCents"] += cents
	for line: Dictionary in out["ledger"]["season"]:
		if line["kind"] == "investor_capital":
			line["amountCents"] += cents
	return out


## `state` no perfil dado.
static func as_profile(state: Dictionary, profile: String) -> Dictionary:
	return state.merged({"managementProfileId": "management_profile:" + profile}, true)


static func without(people: Array, test: Callable, count: int = 1) -> Array:
	var out: Array = []
	for c: Dictionary in people:
		if count > 0 and test.call(c):
			count -= 1
		else:
			out.append(c)
	return out


## O recorte do mercado com a ordem das 41, como na produção.
static func market_slice() -> Dictionary:
	var order := {}
	for id: String in R.slice()["byId"]:
		order[id] = order.size()
	return P.market_slice().merged({"teamOrder": order}, true)


# --- Carreira de produção ------------------------------------------------------------

## `s` reaberta com propostas de rivais a responder amanhã. `rows` = [[teamId, personId,
## papel, centavos por mês]].
static func with_offers(s: RefCounted, rows: Array, registry: RefCounted = R.registry()) -> RefCounted:
	var e: Dictionary = s.capture_snapshot().value
	var contracts := {}
	for c: Dictionary in P.people(s)["contracts"]:
		contracts[c["personId"]] = c["teamId"]
	for row: Array in rows:
		T.section(e, "market")["offers"].append({"id": T.new_id(e, "market_offer"), "teamId": row[0], "personId": row[1], "role": row[2], "bandAtSend": null,
				"fromTeamId": contracts.get(row[1]), "priority": null, "monthlyCents": row[3], "durationSeasons": 1, "sentAt": D.now(s),
				"respondsAt": SimInstant.add_hours(SimInstant.at_hour(D.now(s), 0), 24)})
	return M.restore(e, registry).value


## Uma rival com vaga para a função, fora de `except`.
static func with_seat(s: RefCounted, function_id: String, except: Array = []) -> String:
	var group: String = P.people_slice()["functions"][function_id]["groupId"]
	var by_team := R.contracts(P.people(s))
	for one: Dictionary in R.section(s)["teams"]:
		for g: Dictionary in StaffVacancies.summary(P.people_slice(), one["facilities"], Hiring.employed(by_team[one["teamId"]])):
			if g["groupId"] == group and g["free"] > 0 and not except.has(one["teamId"]):
				return one["teamId"]
	return ""


static func rival_of(s: RefCounted, team_id: String) -> Dictionary:
	return R.section(s)["teams"].filter(func(x: Dictionary) -> bool: return x["teamId"] == team_id)[0]


static func tomorrow(s: RefCounted, hour: int = 1) -> Dictionary:
	return SimInstant.add_hours(SimInstant.at_hour(D.now(s), 0), 24 + hour)


## A produção em que cada evento entregue a um módulo fica em `log`: [módulo, tipo,
## conteúdo].
static func spying(log: Array) -> RefCounted:
	return M.registry(Production.descriptors(F.reader()).value.map(func(d: Dictionary) -> Dictionary:
		for type: String in d["subscribes"]:
			var handler: Callable = d["subscribes"][type]
			d["subscribes"][type] = func(ctx: Dictionary, event: Dictionary) -> Variant:
				log.append([d["moduleId"], type, event["payload"]])
				return handler.call(ctx, event)
		return d))


## A produção com a revisão desligada, nenhuma proposta e peso zero em toda obra, e, sem
## `replenishes`, também a reposição: mercado sem ninguém a repor.
static func quiet(replenishes: bool = false) -> RefCounted:
	var market := market_slice()
	if not replenishes:
		market = market.merged({"replenish": {"staffPerFunction": 0, "drivers": 0}}, true)
	var rivals := R.slice().duplicate()
	var decisions: Dictionary = (rivals["decisions"] as Dictionary).duplicate(true)
	decisions.merge({"staffOffersPerMonth": 0, "driverOffersPerMonth": 0}, true)
	for p: Dictionary in decisions["profiles"].values():
		for id: String in p["workWeights"]:
			p["workWeights"][id] = 0
	rivals["decisions"] = decisions
	return M.registry(Production.descriptors(F.reader()).value.map(func(d: Dictionary) -> Dictionary:
		match d["moduleId"]:
			"rivals":
				return RivalsModule.descriptor(rivals, Production.random_source)
			"market":
				return MarketModule.descriptor(market, Production.random_source)
		return d))
