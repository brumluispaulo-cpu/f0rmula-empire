extends RefCounted
## FIXTURE DE TESTE (DEV-018) — os quatro módulos reais, com patrocinadores
## sintéticos e o cliente fictício `staff` do economy_lab.gd, e a equipe
## sintética das regras puras. Custos, prazos e políticas vêm do catálogo de
## produção; vencidas, gastos e datas são sintéticos.

const Result := preload("res://core/contracts/result.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const FacilitySlice := preload("res://core/domain/facilities/facility_slice.gd")
const Section := preload("res://core/domain/facilities/facilities_section.gd")
const TeamFacilities := preload("res://core/domain/facilities/team_facilities.gd")
const CommercialModule := preload("res://modules/commercial/commercial_module.gd")
const EconomyModule := preload("res://modules/economy/economy_module.gd")
const FacilitiesModule := preload("res://modules/facilities/facilities_module.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const TRAINING := "facility:training_center"
const AERO := "facility:research_aero"
const HEADQUARTERS := "facility:headquarters"
const RESEARCH: Array[String] = [AERO, "facility:research_body", "facility:research_power", "facility:research_hybrid",
		"facility:research_transmission", "facility:research_chassis", "facility:research_auxiliary"]

static var _slice: Dictionary = {}


static func payloads() -> Array:
	return [S.FACILITIES, S.FACILITY_LEVELS, S.FACILITY_POLICY, S.FACILITY_CAPACITIES, S.CATEGORIES].map(
			func(id: String) -> Dictionary: return F.reader().read_catalog(id).value["payload"])


## Lido uma vez por execução: é imutável.
static func slice() -> Dictionary:
	if _slice.is_empty():
		_slice = FacilitySlice.build.callv(payloads()).value
	return _slice


## `others` entram depois do `facilities`; `with_facilities` false = o app da
## DEV-017; `rules` troca o recorte de produção.
static func registry(others: Array = [], with_facilities: bool = true, rules: Dictionary = {}) -> RefCounted:
	var staff := E.client("staff")
	staff["subscribes"] = {}  # sem o diário da fixture, que pesaria no desempenho
	var requests: Array[String] = ["commercial.income_requested"]
	requests.assign(requests + staff["publishes"])
	if with_facilities:
		requests = EconomyModule.REQUESTS.filter(func(r: String) -> bool:
			return r.get_slice(".", 0) in ["commercial", "facilities"])  # sem o `people` (DEV-019) nem a `academy` (DEV-023)
		requests.assign(requests + staff["publishes"])
	return D.registry([CommercialModule.descriptor(C.slice(), CommercialModule.REPUTATION_SOURCES), EconomyModule.descriptor(E.slice(), requests)]
			+ ([FacilitiesModule.descriptor(slice() if rules.is_empty() else rules)] if with_facilities else []) + [staff] + others)


## Equipe criada em 1/1, 0h, antes do primeiro passo, com os centros de pesquisa dados.
static func career(research: Array = [], others: Array = [], with_facilities: bool = true, rules: Dictionary = {}) -> RefCounted:
	var s := M.session(registry(others, with_facilities, rules))
	F.set_draft(s, F.ready_patch(F.options(s), 1, research))
	F.confirm(s)
	return s


static func section(s: RefCounted) -> Dictionary:
	return D.section(s, "facilities")


static func ask(s: RefCounted, name: String, params: Dictionary = {}) -> Result:
	return s.query(F.qry("facilities:" + name, params))


static func build(s: RefCounted, facility_id: String) -> Result:
	return s.execute(F.cmd("facilities:order_build", {"facilityId": facility_id}))


static func upgrade(s: RefCounted, facility_id: String) -> Result:
	return s.execute(F.cmd("facilities:order_upgrade", {"instanceId": of(s, facility_id).get("id", "facility_instance:0")}))


static func sell(s: RefCounted, facility_id: String) -> Result:
	return s.execute(F.cmd("facilities:sell_level", {"instanceId": of(s, facility_id).get("id", "facility_instance:0")}))


static func cancel(s: RefCounted, work_id: String) -> Result:
	return s.execute(F.cmd("facilities:cancel_work", {"workId": work_id}))


## Instalação da base pelo tipo; {} se a equipe não tem.
static func of(s: RefCounted, facility_id: String) -> Dictionary:
	for f: Dictionary in F.state(s)["facilities"]:
		if f["facilityId"] == facility_id:
			return f
	return {}


## [mês, valor] das parcelas de manutenção em aberto da instalação.
static func upkeep(s: RefCounted, instance_id: String) -> Array:
	return s.query(F.qry("economy:obligations")).value.filter(func(o: Dictionary) -> bool:
		return o["requester"] == "facilities" and o["key"] == instance_id).map(func(o: Dictionary) -> Array:
			return [o["dueAt"]["month"], o["amountCents"]])


## Meses `from` a 12 com o mesmo valor.
static func months(from: int, amount: int) -> Array:
	return range(from, 13).map(func(m: int) -> Array: return [m, amount])


## [valor, referência] dos lançamentos do tipo.
static func entries(s: RefCounted, kind: String) -> Array:
	return C.ledger(s, kind).map(func(e: Dictionary) -> Array: return [e["amountCents"], e["referenceId"]])


static func why(r: Result) -> Array:
	return [r.code, r.context.get("reason")]


## Motivo original, sob os invólucros da restauração.
static func deep(r: Result) -> Variant:
	var context: Dictionary = r.context
	while typeof(context.get("cause")) == TYPE_DICTIONARY:
		context = context["cause"].get("context", context["cause"])
	return context.get("reason")


# --- Regras puras -----------------------------------------------------------

## Equipe sintética: `levels` = {tipo: nível}. Cada nível custou o do catálogo;
## as IDs são facility_instance:1, 2... na ordem dada.
static func team(levels: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var facilities: Array = []
	var costs := {}
	for type: String in levels:
		var id := "facility_instance:%d" % (facilities.size() + 1)
		facilities.append({"id": id, "facilityId": type, "level": levels[type], "costCents": 0})
		costs[id] = range(1, levels[type] + 1).map(func(n: int) -> Dictionary:
			return {"costCents": TeamFacilities.Costs.build_cost(slice(), type, n).value, "workId": "facility_work:%d" % (900 + n)})
	return {"facilities": facilities, "categoryId": "category:f3000", "nextEntityId": 100,
			"section": Section.empty().merged({"levelCosts": costs}, true)}.merged(extra, true)


static func now(when: Dictionary, phase: String = "") -> Dictionary:
	return {"instant": when, "phase": phase}


## Aplica o efeito à equipe sintética, como o núcleo faria com a base.
static func apply(team_now: Dictionary, done: Result) -> Dictionary:
	var out := team_now.duplicate(true)
	out["section"] = done.value["section"]
	out["nextEntityId"] += done.value["newIds"].size()
	for op: Dictionary in done.value["ops"]:
		match op["op"]:
			"add_facility":
				out["facilities"].append({"id": op["id"], "facilityId": op["facilityId"], "level": 1, "costCents": op["costCents"]})
			"remove_facility":
				out["facilities"] = out["facilities"].filter(func(f: Dictionary) -> bool: return f["id"] != op["id"])
			"set_facility_level":
				for f: Dictionary in out["facilities"]:
					if f["id"] == op["id"]:
						f["level"] = op["level"]
	return out


## Conteúdos dos pedidos `name` do efeito.
static func requests(done: Result, name: String) -> Array:
	return done.value["events"].filter(func(e: Dictionary) -> bool: return e["name"] == name).map(func(e: Dictionary) -> Dictionary: return e["payload"])
