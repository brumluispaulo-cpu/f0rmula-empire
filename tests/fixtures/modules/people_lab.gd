extends RefCounted
## FIXTURE DE TESTE (DEV-019+020 a DEV-023+024) — os sete módulos reais, com patrocinadores
## sintéticos e o cliente fictício `staff` do economy_lab.gd, que move caixa e
## teto. Salários, vagas, nomes e regras do mercado vêm do catálogo de produção.

const Result := preload("res://core/contracts/result.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const MarketSlice := preload("res://core/domain/market/market_slice.gd")
const Stream := preload("res://core/domain/market/market_stream.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const CommercialModule := preload("res://modules/commercial/commercial_module.gd")
const EconomyModule := preload("res://modules/economy/economy_module.gd")
const FacilitiesModule := preload("res://modules/facilities/facilities_module.gd")
const PeopleModule := preload("res://modules/people/people_module.gd")
const AcademySlice := preload("res://core/domain/academy/academy_slice.gd")
const AcademyModule := preload("res://modules/academy/academy_module.gd")
const MarketModule := preload("res://modules/market/market_module.gd")
const Production := preload("res://ui/composition/production_modules.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const ENGINEER := "staff_function:engineer"
const TECHNICIAN := "staff_function:manufacturing_technician"
const MECHANIC := "staff_function:mechanic"
const RACE_ENGINEER := "staff_function:race_engineer"
const ADMINISTRATIVE := "staff_function:administrative"
const COMMERCIAL := "staff_function:commercial"
const DRIVERS := "staff_function:driver_development"
const FUNCTIONS: Array[String] = [ENGINEER, TECHNICIAN, MECHANIC, RACE_ENGINEER, ADMINISTRATIVE, COMMERCIAL, DRIVERS]
const ROOKIE := "driver_salary_band:rookie"
const PROSPECT := "driver_salary_band:prospect"
const ELITE := "driver_salary_band:elite"
const TITULAR := "titular"
const RESERVE := "reserve"
const FACTORY := "facility:factory"
const GARAGE := "facility:garage"

static var _people: Dictionary = {}
static var _market: Dictionary = {}
static var _academy: Dictionary = {}
static var _others: Dictionary = {}


static func payload(catalog_id: String) -> Dictionary:
	return F.reader().read_catalog(catalog_id).value["payload"]


## Lidos uma vez por execução: são imutáveis.
static func people_slice() -> Dictionary:
	if _people.is_empty():
		_people = PeopleSlice.build(payload(S.STAFF_FUNCTIONS), payload(S.STAFF_SALARY_REFERENCES), payload(S.CONTRACT_RULES),
				payload(S.FACILITY_CAPACITIES), payload(S.COUNTRIES), L.slice(), {"attributes": payload(S.DRIVER_ATTRIBUTES),
				"bands": payload(S.DRIVER_SALARY_BANDS), "development": payload(S.DRIVER_DEVELOPMENT), "categories": payload(S.CATEGORIES),
				"market": payload(S.MARKET_RULES), "academy": payload(S.ACADEMY)}).value
	return _people


static func market_slice() -> Dictionary:
	if _market.is_empty():
		_market = MarketSlice.build(payload(S.MARKET_RULES), payload(S.PERSON_NAMES), payload(S.REPUTATION), payload(S.RIVAL_DECISION_RULES), people_slice(), E.slice()).value
	return _market


static func academy_slice() -> Dictionary:
	if _academy.is_empty():
		_academy = AcademySlice.build(payload(S.ACADEMY), people_slice()).value
	return _academy


## Recortes dos módulos anteriores, também lidos uma vez.
static func _slices() -> Dictionary:
	if _others.is_empty():
		_others = {"commercial": C.slice(), "economy": E.slice(), "facilities": L.slice()}
	return _others


## O descritor de `people` ou de `market` num registro sem o `rivals`, que publica os
## eventos que eles escutam (DEV-025A e DEV-025B).
static func alone(descriptor: Dictionary) -> Dictionary:
	for type: String in descriptor["subscribes"].keys():
		if type.begins_with("rivals."):
			descriptor["subscribes"].erase(type)
	return descriptor


## `with_people` false = o app da DEV-018; `academy`, outro recorte da academia.
static func registry(others: Array = [], with_people: bool = true, random: Callable = Production.random_source, academy: Dictionary = academy_slice()) -> RefCounted:
	if not with_people:
		return L.registry(others)
	var staff := E.client("staff")
	staff["subscribes"] = {}  # sem o diário da fixture, que pesaria no desempenho
	var requests := EconomyModule.REQUESTS.duplicate()
	requests.assign(requests + staff["publishes"])
	var slices := _slices()
	return D.registry([CommercialModule.descriptor(slices["commercial"], CommercialModule.REPUTATION_SOURCES), EconomyModule.descriptor(slices["economy"], requests),
			FacilitiesModule.descriptor(slices["facilities"]), alone(PeopleModule.descriptor(people_slice())), alone(MarketModule.descriptor(market_slice(), random)),
			AcademyModule.descriptor(academy), staff] + others)


## Equipe criada em 1/1, 0h, com os centros de pesquisa dados.
static func career(research: Array = [], others: Array = [], with_people: bool = true, seed_value: int = F.SEED) -> RefCounted:
	var s := M.session(registry(others, with_people), seed_value)
	F.set_draft(s, F.ready_patch(F.options(s), 1, research))
	F.confirm(s)
	return s


static func people(s: RefCounted) -> Dictionary:
	return D.section(s, "people")


static func market(s: RefCounted) -> Dictionary:
	return D.section(s, "market")


static func ask(s: RefCounted, type: String, params: Dictionary = {}) -> Result:
	return s.query(F.qry(type, params))


## Livres da função na faixa (0 = todas), segundo `market:list`.
static func available(s: RefCounted, function_id: String, band: int = 0) -> Array:
	return ask(s, "market:list", {"functionId": function_id}).value.filter(func(p: Dictionary) -> bool: return band in [0, p["band"]])


static func offer(s: RefCounted, person_id: String, monthly_cents: int, seasons: int = 1) -> Result:
	return s.execute(F.cmd("market:offer", {"personId": person_id, "monthlyCents": monthly_cents, "durationSeasons": seasons}))


## Propõe o pedido ao primeiro livre da função e faixa. Devolve a linha dele.
static func propose(s: RefCounted, function_id: String, band: int = 1, seasons: int = 1) -> Dictionary:
	var pending: Array = market(s)["offers"].map(func(o: Dictionary) -> String: return o["personId"])
	var person: Dictionary = available(s, function_id, band).filter(func(p: Dictionary) -> bool: return not pending.has(p["personId"]))[0]
	var sent := offer(s, person["personId"], person["askingMonthlyCents"], seasons)
	return person if sent.is_ok else {"refused": sent.context["reason"]}


## Contrata `count` pelo pedido, respeitando as vagas; volta 1 h depois da resposta.
static func hire(s: RefCounted, function_id: String, count: int = 1, band: int = 1) -> void:
	for i in count:
		propose(s, function_id, band)
	C.go_to(s, SimInstant.add_hours(SimInstant.at_hour(D.now(s), 0), 25))


# --- Pilotos e rescisão (DEV-021+022) ---------------------------------------

## Pilotos livres da faixa ("" = todas), segundo `market:list`.
static func drivers(s: RefCounted, band: String = "") -> Array:
	return ask(s, "market:list", {"kind": "driver"}).value.filter(func(p: Dictionary) -> bool: return band in ["", p["band"]])


static func offer_driver(s: RefCounted, person_id: String, role: String, monthly_cents: int, seasons: int = 1) -> Result:
	return s.execute(F.cmd("market:offer", {"personId": person_id, "role": role, "monthlyCents": monthly_cents, "durationSeasons": seasons}))


## Propõe o pedido do papel ao primeiro piloto livre sem proposta. Devolve a linha.
static func propose_driver(s: RefCounted, role: String, band: String = ROOKIE, seasons: int = 1) -> Dictionary:
	var person: Dictionary = drivers(s, band).filter(func(p: Dictionary) -> bool: return not p["offerPending"])[0]
	var sent := offer_driver(s, person["personId"], role, person[role + "MonthlyCents"], seasons)
	return person if sent.is_ok else {"refused": sent.context["reason"]}


static func hire_driver(s: RefCounted, role: String, count: int = 1, band: String = ROOKIE, seasons: int = 1) -> void:
	for i in count:
		propose_driver(s, role, band, seasons)
	C.go_to(s, SimInstant.add_hours(SimInstant.at_hour(D.now(s), 0), 25))


static func terminate(s: RefCounted, contract_id: String) -> Result:
	return s.execute(F.cmd("people:terminate", {"contractId": contract_id}))


## Contrato da pessoa, {} se está livre.
static func contract(s: RefCounted, person_id: String) -> Dictionary:
	return PeopleSection.find(people(s)["contracts"], "personId", person_id)


## O save como o app da DEV-025A o teria gravado: sem as transferências, a reposição e
## os campos das rivais que vieram na DEV-025B.
static func as_dev025a(snapshot: Dictionary) -> Dictionary:
	var old := snapshot.duplicate(true)
	var modules: Dictionary = old["payload"]["modules"]
	for y: Dictionary in modules["people"]["data"]["youths"]:
		y.erase("rivalFunderId")
	modules["people"]["sectionVersion"] = 4
	for key: String in ["losses", "notices", "nextReplenishAt"]:
		modules["market"]["data"].erase(key)
	for o: Dictionary in modules["market"]["data"]["offers"]:
		o.erase("fromTeamId")
		o.erase("priority")
	modules["market"]["sectionVersion"] = 3
	if modules.has("rivals"):
		modules["rivals"]["data"].erase("nextReviewAt")
		for team: Dictionary in modules["rivals"]["data"]["teams"]:
			for key: String in ["academy", "keepsYouth", "recovery", "restructuring", "removedCostCents"]:
				team.erase(key)
		modules["rivals"]["sectionVersion"] = 1
	old["payload"]["state"]["catalogVersion"] = "2.7.0"
	return old


## O save como o app da DEV-021+022 o teria gravado antes de existirem jovens.
static func as_dev022(snapshot: Dictionary) -> Dictionary:
	var old := as_dev025a(snapshot)
	var modules: Dictionary = old["payload"]["modules"]
	var section: Dictionary = modules["people"]["data"]
	var youths := {}
	for y: Dictionary in section["youths"]:
		youths[y["personId"]] = true
	section["persons"] = section["persons"].filter(func(p: Dictionary) -> bool: return not youths.has(p["id"]))
	section.erase("youths")
	for d: Dictionary in section["drivers"]:
		d.erase("progress")
		d.erase("gainsThisSeason")
	modules["market"]["data"].erase("youthsGenerated")
	for o: Dictionary in modules["market"]["data"]["offers"]:
		o.erase("bandAtSend")
	modules.erase("academy")
	for id: String in ["people", "market"]:
		modules[id]["sectionVersion"] = 2
	old["payload"]["state"]["catalogVersion"] = "2.5.0"
	return old


## O save como o app da DEV-019+020 o teria gravado antes de existirem pilotos.
static func as_dev020(snapshot: Dictionary) -> Dictionary:
	var old := as_dev022(snapshot)
	var modules: Dictionary = old["payload"]["modules"]
	var section: Dictionary = modules["people"]["data"]
	var of_driver := {}
	for d: Dictionary in section["drivers"]:
		of_driver[d["personId"]] = true
	section["persons"] = section["persons"].filter(func(p: Dictionary) -> bool: return not of_driver.has(p["id"]))
	section.erase("drivers")
	for c: Dictionary in section["contracts"]:
		c.erase("role")
	modules["market"]["data"].erase("driversGenerated")
	for o: Dictionary in modules["market"]["data"]["offers"] + modules["market"]["data"]["answers"]:
		o.erase("role")
	for id: String in ["people", "market"]:
		modules[id]["sectionVersion"] = 1
	old["payload"]["state"]["catalogVersion"] = "2.4.0"
	return old


## Os vencimentos do mercado no dia `at`, com a geração pendente: no dia 1, a reposição
## vence junto.
static func generation_items(at: Dictionary) -> Array:
	var keys := ["market_generation", "market_replenish"] if at["day"] == 1 else ["market_generation"]
	return keys.map(func(k: String) -> Dictionary: return {"key": k, "mandatory": false})


## {resultado, motivo} da última resposta à pessoa; [] se não há.
static func answer(s: RefCounted, person_id: String) -> Array:
	for a: Dictionary in ask(s, "market:offers").value["answers"]:
		if a["personId"] == person_id:
			return [a["accepted"], a["reason"]]
	return []


## Todos os contratos, de funcionários e de pilotos.
static func staff_count(s: RefCounted) -> int:
	return people(s)["contracts"].size()


## [mês, valor] da folha em aberto do contrato.
static func payroll(s: RefCounted, contract_id: String) -> Array:
	return s.query(F.qry("economy:obligations")).value.filter(func(o: Dictionary) -> bool:
		return o["requester"] == "people" and o["key"] == contract_id).map(func(o: Dictionary) -> Array: return [o["dueAt"]["month"], o["amountCents"]])


## Gasto fora do teto até sobrarem `cents` de caixa livre.
static func leave_cash(s: RefCounted, cents: int) -> void:
	_spend(s, "marketing", "freeCashCents", cents)


## Gasto dentro do teto até sobrarem `cents` de margem, com caixa de sobra.
static func leave_margin(s: RefCounted, cents: int) -> void:
	E.emit(s, [["income_requested", E.charge("sponsor_income", 100000000000, "aporte")]])
	_spend(s, "development", "freeMarginCents", cents)


static func _spend(s: RefCounted, kind: String, field: String, cents: int) -> void:
	var now: int = ask(s, "economy:can_charge", {"kind": kind, "amountCents": 1}).value[field]
	E.emit(s, [["charge_requested", E.charge(kind, now - cents, "ajuste")]])


# --- Regras puras -----------------------------------------------------------

## Contexto de offer_resolution.gd para equipes sintéticas com recursos de sobra.
static func context(at: Dictionary, people_by_id: Dictionary, teams: Dictionary) -> Dictionary:
	var out := {}
	for id: String in teams:
		out[id] = {"freeCashCents": 10000000000, "freeMarginCents": 10000000000, "reputationTenths": 100,
				"vacancies": {"facility:garage": 5, "facility:headquarters": 5, "facility:factory": 5}}.merged(teams[id], true)
	return {"at": at, "people": people_by_id, "teams": out}


static func candidate(s: RefCounted, person_id: String) -> Dictionary:
	return ask(s, "people:hiring", {"personIds": [person_id]}).value["people"][person_id]


## Proposta sintética.
static func bid(number: int, team_id: String, person_id: String, monthly_cents: int, seasons: int = 1, role: String = "") -> Dictionary:
	return {"id": "market_offer:%d" % number, "teamId": team_id, "personId": person_id, "role": role, "monthlyCents": monthly_cents,
			"durationSeasons": seasons}


static func stream(purpose: String = "teste") -> RefCounted:
	return Production.random_source(Stream.initial("career:lab", purpose)).value
