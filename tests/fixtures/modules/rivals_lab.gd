extends RefCounted
## FIXTURE DE TESTE (DEV-025A) — composição de produção com as 41 rivais, o mesmo
## aplicativo sem elas e equipes rivais sintéticas para as regras puras. O recorte e a
## carreira de 1/1 são montados uma vez por execução; cada caso usa cópia.

const Result := preload("res://core/contracts/result.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Stream := preload("res://core/domain/market/market_stream.gd")
const RivalSlice := preload("res://core/domain/rivals/rival_slice.gd")
const Generation := preload("res://core/domain/rivals/rival_generation.gd")
const RivalLedger := preload("res://core/domain/rivals/rival_ledger.gd")
const RivalTeam := preload("res://core/domain/rivals/rival_team.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const CommercialSlice := preload("res://core/domain/commercial/commercial_slice.gd")
const CalendarModule := preload("res://modules/calendar/calendar_module.gd")
const RivalsModule := preload("res://modules/rivals/rivals_module.gd")
const Production := preload("res://ui/composition/production_modules.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")

const BRONZE := "category:f3000"
const SILVER := "category:f2000"
const GOLD := "category:f1000"
const KINDS := ["salary_capped", "salary_driver", "salary_other"]
const TEAM := "rival_team:arrecife"

static var _slice: Dictionary = {}
static var _production: RefCounted = null
static var _created: Dictionary = {}
static var _world: Dictionary = {}


## O recorte que a produção monta; com `edit`, outro, com o payload de cada catálogo
## alterado por ela.
static func slice() -> Dictionary:
	if _slice.is_empty():
		_slice = slice_with()
	return _slice


static func slice_with(edit: Callable = Callable()) -> Dictionary:
	var payloads := {}
	for id: String in [S.RIVAL_TEAMS, S.RIVAL_WORLD_RULES, S.INVESTORS, S.INVESTOR_PROFILES, S.FACILITIES, S.SPONSOR_SLOTS, S.COMMERCIAL_REFERENCES,
			S.REPUTATION, S.SPONSORS, S.RIVAL_DECISION_RULES]:
		payloads[id] = P.payload(id)
	var rules := {"economy": E.slice(), "facilities": L.slice(), "people": P.people_slice(), "market": P.market_slice()}
	if edit.is_valid():
		rules = rules.duplicate(true)
		edit.call(payloads, rules)
	rules["commercial"] = CommercialSlice.build(payloads[S.SPONSOR_SLOTS], payloads[S.COMMERCIAL_REFERENCES], payloads[S.REPUTATION], payloads[S.SPONSORS]).value
	return RivalSlice.build(payloads[S.RIVAL_TEAMS], payloads[S.RIVAL_WORLD_RULES], payloads[S.INVESTORS], payloads[S.INVESTOR_PROFILES],
			payloads[S.FACILITIES], payloads[S.RIVAL_DECISION_RULES], rules).value


# --- Carreiras -----------------------------------------------------------------

static func registry() -> RefCounted:
	if _production == null:
		_production = M.production()
	return _production


## O aplicativo de antes das rivais, com o resto da produção de hoje.
static func without_rivals() -> RefCounted:
	var ids: Array[String] = []
	ids.assign(CalendarModule.DEPENDS_ON.filter(func(id: String) -> bool: return id != "rivals"))
	return M.registry(Production.descriptors(F.reader()).value.filter(func(d: Dictionary) -> bool:
		return not d["moduleId"] in ["rivals", "calendar"]).map(func(d: Dictionary) -> Dictionary:
			return P.alone(d)) + [CalendarModule.descriptor(ids)])


## A produção com outro recorte das rivais.
static func registry_with(rival_slice: Dictionary, random: Callable = Production.random_source) -> RefCounted:
	return M.registry(Production.descriptors(F.reader()).value.map(func(d: Dictionary) -> Dictionary:
		return d if d["moduleId"] != "rivals" else RivalsModule.descriptor(rival_slice, random)))


## Snapshot de uma carreira de produção em 1/1, 0h, com a equipe criada.
static func created() -> Dictionary:
	if _created.is_empty():
		_created = M.created(registry()).capture_snapshot().value
	return _created.duplicate(true)


static func career() -> RefCounted:
	return M.restore(created(), registry()).value


static func section(s: RefCounted) -> Dictionary:
	return D.section(s, "rivals")


static func ask(s: RefCounted, name: String, params: Dictionary = {}) -> Result:
	return s.query(F.qry("rivals:" + name, params))


## {teamId: [contratos]} da seção `people`.
static func contracts(people: Dictionary) -> Dictionary:
	var out := {}
	for c: Dictionary in people["contracts"]:
		out.get_or_add(c["teamId"], []).append(c)
	return out


# --- Regras puras ---------------------------------------------------------------

static func now(when: Dictionary, phase: String = "") -> Dictionary:
	return SimInstant.position(when, phase)


static func draws(purpose: String = "rivals") -> RefCounted:
	return Production.random_source(Stream.initial("career:lab", purpose)).value


## As 41 geradas pelas regras puras em 1/1.
static func world() -> Dictionary:
	if _world.is_empty():
		_world = Generation.generate(slice(), now(D.at(1, 1)), 2, draws()).value
	return _world.duplicate(true)


## Rival sem nada, com `cents` em caixa.
static func team(cents: int = 0, extra: Dictionary = {}) -> Dictionary:
	var out: Dictionary = Generation._blank(slice()["byId"][TEAM], slice())
	out["ledger"]["season"] = [] if cents == 0 else [{"season": 1, "month": 1, "kind": "investor_capital", "amountCents": cents}]
	return out.merged({"cashCents": cents}, true).merged(extra, true)


static func cursor(state: Dictionary, next_entity: int = 1000) -> Dictionary:
	return RivalTeam.cursor(state, next_entity)


## [{kind, monthlyCents, startAt}] a partir de contratos da seção `people`.
static func wages(list: Array) -> Array:
	return list.map(func(c: Dictionary) -> Dictionary:
		return {"kind": PeopleSlice.kind_of(P.people_slice(), c), "monthlyCents": c["monthlyCents"], "startAt": SimInstant.at_hour(c["startDate"], 0)})


## Processa tudo o que vence na equipe até `limit`, inclusive.
static func run(at: Dictionary, limit: Dictionary, rules: Dictionary = slice()["rules"]) -> Dictionary:
	var last := now(limit, SimInstant.PHASES[-1])
	while true:
		var next := RivalTeam.next_position(at["team"])
		if next.is_empty() or SimInstant.compare_positions(next, last) > 0:
			return at
		at = RivalTeam.process(at, rules, next).value
	return at


## {"temporada/mês/tipo": centavos}.
static func totals(ledger: Dictionary) -> Dictionary:
	var out := {}
	for line: Dictionary in ledger["season"]:
		out["%d/%d/%s" % [line["season"], line["month"], line["kind"]]] = line["amountCents"]
	return out


## Lançamentos do razão completo do jogador, somados do mesmo jeito.
static func condensed(ledger: Array) -> Dictionary:
	var out := RivalLedger.empty()
	for entry: Dictionary in ledger:
		out = RivalLedger.post(out, entry, [entry]).value
	return out


## [vencimento, centavos] das obrigações do tipo com o estado dado.
static func owed(state: Dictionary, kind: String, status: String = Obligations.PENDING) -> Array:
	return state["economy"]["obligations"].filter(func(o: Dictionary) -> bool: return o["kind"] == kind and o["status"] == status).map(
			func(o: Dictionary) -> Array: return [o["dueAt"]["month"], o["amountCents"]])


# --- Saves adulterados ------------------------------------------------------------

## A equipe rival `index` de um snapshot.
static func rival(e: Dictionary, index: int = 0) -> Dictionary:
	return T.section(e, "rivals")["teams"][index]


## [código, motivo] ao abrir pelo registro de produção; ["ok", null] se abriu.
static func answer(e: Dictionary) -> Array:
	var r := M.restore(e, registry())
	return ["ok", null] if r.is_ok else [r.code, r.context.get("reason")]


## O mesmo save como o app de antes das rivais o gravaria: sem a seção, e com os
## contratos sem equipe na versão 3 de `people`.
static func before_rivals(e: Dictionary) -> Dictionary:
	var out := P.as_dev025a(e)
	out["payload"]["modules"].erase("rivals")
	var people: Dictionary = out["payload"]["modules"]["people"]
	people["sectionVersion"] = 3
	for c: Dictionary in people["data"]["contracts"]:
		c.erase("teamId")
	return out
