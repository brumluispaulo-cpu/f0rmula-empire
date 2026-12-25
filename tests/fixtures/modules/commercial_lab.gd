extends RefCounted
## FIXTURE DE TESTE (DEV-015) — os módulos `commercial`, `economy` e `calendar`
## reais, com patrocinadores sintéticos (`sponsor:s001`...). Referências,
## espaços e reputação vêm do catálogo de produção. `crisis` é um módulo fictício
## que publica o evento de insolvência que a DEV-017 criará.

const Result := preload("res://core/contracts/result.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const Slice := preload("res://core/domain/commercial/commercial_slice.gd")
const Section := preload("res://core/domain/commercial/commercial_section.gd")
const DrawScope := preload("res://core/application/draw_scope.gd")
const CommercialModule := preload("res://modules/commercial/commercial_module.gd")
const EconomyModule := preload("res://modules/economy/economy_module.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const SLOTS: Array[String] = ["sponsor_slot:main", "sponsor_slot:front_wing", "sponsor_slot:rear_wing",
		"sponsor_slot:sidepods", "sponsor_slot:engine_cover", "sponsor_slot:uniforms", "sponsor_slot:helmets"]
const INSOLVENCY := "reputation_event:insolvency_not_settled"
const CRISIS := "crisis.unresolved"


static func items(catalog_id: String) -> Array:
	return F.reader().read_catalog(catalog_id).value["payload"]["items"]


static func sponsor_ids(count: int) -> Array:
	return range(1, count + 1).map(func(i: int) -> String: return "sponsor:s%03d" % i)


## `count` patrocinadores ativos; negativo = sem `catalog:sponsors`.
static func slice(count: int = 40) -> Dictionary:
	var sponsors: Variant = null if count < 0 else {"items": sponsor_ids(count).map(
			func(id: String) -> Dictionary: return {"id": id, "status": "active"})}
	return Slice.build({"items": items(S.SPONSOR_SLOTS)}, {"items": items(S.COMMERCIAL_REFERENCES)},
			{"items": items(S.REPUTATION)}, sponsors).value


## Os três módulos reais com os clientes dados entre o `economy` e o `calendar`.
static func registry(count: int = 40, clients: Array = [], sources: Dictionary = {}) -> RefCounted:
	var requests: Array[String] = EconomyModule.REQUESTS.duplicate()
	for c: Dictionary in clients:
		if c["publishes"].has(c["moduleId"] + ".income_requested"):
			requests.assign(requests + c["publishes"])
	return D.registry([CommercialModule.descriptor(slice(count), sources), EconomyModule.descriptor(E.slice(), requests)] + clients)


static func career(count: int = 40, clients: Array = [], sources: Dictionary = {}, seed_value: int = F.SEED) -> RefCounted:
	return M.created(registry(count, clients, sources), seed_value)


## `crisis:raise` publica o evento assinado por `sources = {CRISIS: <evento do catálogo>}`.
static func crisis() -> Dictionary:
	return M.descriptor("crisis", {"publishes": [CRISIS], "commands": {"crisis:raise": func(ctx: Dictionary, _c) -> Result:
		return M.outcome(ctx["section"], [M.event(CRISIS)])}})


## Avança até `instant`, processando tudo que vence no caminho e nele.
static func go_to(s: RefCounted, instant: Dictionary) -> void:
	var before := {}
	while D.position(s) != before:
		before = D.position(s)
		D.step(s, instant)


## [tipo, conteúdo] dos eventos do `commercial` num resultado de comando.
static func events(r: Result, name: String = "") -> Array:
	return r.value["events"].filter(func(e: Dictionary) -> bool:
		return (e["type"] as String).begins_with("commercial." + name)).map(func(e: Dictionary) -> Array: return [e["type"], e["payload"]])


static func section(s: RefCounted) -> Dictionary:
	return D.section(s, "commercial")


static func ask(s: RefCounted, name: String, params: Dictionary = {}) -> Result:
	return s.query(F.qry("commercial:" + name, params))


static func accept(s: RefCounted, offer_id: String) -> Result:
	return s.execute(F.cmd("commercial:accept_offer", {"offerId": offer_id}))


static func decline(s: RefCounted, offer_id: String) -> Result:
	return s.execute(F.cmd("commercial:decline_offer", {"offerId": offer_id}))


## Primeira oferta viva do espaço.
static func offer(s: RefCounted, slot_id: String) -> Dictionary:
	return section(s)["offers"].filter(func(o: Dictionary) -> bool: return o["slotId"] == slot_id)[0]


static func ledger(s: RefCounted, kind: String, reference: String = "") -> Array:
	return F.state(s)["finance"]["ledger"].filter(func(e: Dictionary) -> bool:
		return e["kind"] == kind and (reference.is_empty() or e["referenceId"] == reference))


static func total(entries: Array) -> int:
	return entries.reduce(func(sum: int, e: Dictionary) -> int: return sum + e["amountCents"], 0)


## Equipe sintética para as regras puras.
static func team(extra: Dictionary = {}) -> Dictionary:
	return {"teamId": "team:1", "categoryId": "category:f3000", "reputationTenths": 100, "nextEntityId": 7,
			"section": Section.empty()}.merged(extra, true)


static func draws(seed_value: int = F.SEED) -> RefCounted:
	return DrawScope.open(F.rng(seed_value))


## Fonte que devolve os valores dados, em ordem, e anota os limites pedidos.
class ScriptedDraws extends RefCounted:
	var bounds: Array = []
	var _values: Array = []

	func _init(values: Array) -> void:
		_values = values

	func next_int(bound: int) -> Result:
		bounds.append(bound)
		return Result.success(_values.pop_front() if not _values.is_empty() else 0)
