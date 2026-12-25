extends RefCounted
## FIXTURE DE TESTE (DEV-015) — o módulo `commercial` real com um catálogo
## sintético de patrocinadores (`sponsor:t01`...), que nunca entra em
## production_modules.gd. Espaços, referências e reputação são os de produção.
##
## `diary`: seção {log: [[evento, payload]]} com tudo o que o `commercial`
## publicou; `diary:reputation {eventId}` faz o papel de uma origem de reputação.

const Result := preload("res://core/contracts/result.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")
const CommercialSlice := preload("res://core/domain/commercial/commercial_slice.gd")
const Section := preload("res://core/domain/commercial/commercial_section.gd")
const CommercialModule := preload("res://modules/commercial/commercial_module.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const MAIN := "sponsor_slot:main"
const FRONT := "sponsor_slot:front_wing"
const SOURCE := "diary.reputation_event"


static func sponsors(count: int) -> Dictionary:
	return {"items": range(1, count + 1).map(func(i: int) -> Dictionary: return {"id": "sponsor:t%02d" % i, "status": "active"})}


static func payload(catalog_id: String) -> Dictionary:
	return F.reader().read_catalog(catalog_id).value["payload"]


## Recorte com `count` patrocinadores sintéticos; negativo: sem o catálogo.
static func slice(count: int = 30) -> Dictionary:
	return CommercialSlice.from_catalogs(payload(CatalogSchema.SPONSOR_SLOTS), payload(CatalogSchema.COMMERCIAL_REFERENCES),
			payload(CatalogSchema.REPUTATION), null if count < 0 else sponsors(count)).value


static func diary() -> Dictionary:
	var subscribes := {}
	for name: String in CommercialModule.EVENTS:
		subscribes[CommercialModule.PREFIX + name] = func(ctx: Dictionary, e: Dictionary) -> Result:
			ctx["section"]["log"].append([name, e["payload"]])
			return M.outcome(ctx["section"])
	return M.descriptor("diary", {
		"initialSection": func(_view: Dictionary) -> Result: return Result.success({"log": []}),
		"publishes": [SOURCE],
		"commands": {"diary:reputation": func(ctx: Dictionary, c) -> Result:
			return M.outcome(ctx["section"], [M.event(SOURCE, c.payload())])},
		"subscribes": subscribes,
	})


static func registry(count: int = 30, clients: Array = []) -> RefCounted:
	return E.registry([diary()] + clients, CommercialModule.descriptor(slice(count), [SOURCE] as Array[String]))


static func career(count: int = 30, clients: Array = [], seed_value: int = F.SEED) -> RefCounted:
	return M.created(registry(count, clients), seed_value)


static func section(s: RefCounted) -> Dictionary:
	return D.section(s, "commercial")


static func log_of(s: RefCounted, name: String = "") -> Array:
	return D.section(s, "diary")["log"].filter(func(e: Array) -> bool: return name.is_empty() or e[0] == name)


static func ask(s: RefCounted, name: String, params: Dictionary = {}) -> Result:
	return s.query(F.qry("commercial:" + name, params))


static func offers_of(s: RefCounted, slot_id: String) -> Array:
	return section(s)["offers"].filter(func(o: Dictionary) -> bool: return o["slotId"] == slot_id)


static func accept(s: RefCounted, offer_id: String) -> Result:
	return s.execute(F.cmd("commercial:accept_offer", {"offerId": offer_id}))


static func decline(s: RefCounted, offer_id: String) -> Result:
	return s.execute(F.cmd("commercial:decline_offer", {"offerId": offer_id}))


## Avança vencimento a vencimento até `limit`, com tudo o que vence nele: um
## passo que não move nem o instante nem a fase não tinha mais o que processar.
static func run_to(s: RefCounted, limit: Dictionary) -> Result:
	var before := {}
	for i in 2000:
		var r := D.step(s, limit)
		var after := D.position(s)
		if not r.is_ok or (after == before and D.now(s) == limit):
			return r
		before = after
	return Result.failure(Result.INTERNAL_ERROR, {"reason": "limit_not_reached"})


## Lançamentos do razão de um tipo: [referenceId, mês, valor].
static func entries(s: RefCounted, kind: String) -> Array:
	return F.state(s)["finance"]["ledger"].filter(func(e: Dictionary) -> bool: return e["kind"] == kind).map(
			func(e: Dictionary) -> Array: return [e["referenceId"], e["month"], e["amountCents"]])


static func reason(r: Result) -> Variant:
	return r.context.get("reason") if not r.is_ok else null


# --- Regras puras, sem carreira ---------------------------------------------------

static func team(overrides: Dictionary = {}) -> Dictionary:
	return {"teamId": "team:1", "categoryId": "category:f3000", "reputation": 100, "nextEntityId": 1,
			"section": Section.empty()}.merged(overrides, true)


static func now(month: int, day: int = 1, hour: int = 0, phase: String = "") -> Dictionary:
	return {"instant": D.at(month, day, hour), "phase": phase}


## Porta de sorteio que devolve o maior valor possível e guarda os limites pedidos.
class LastDraw extends RefCounted:
	const R := preload("res://core/contracts/result.gd")
	var bounds: Array = []

	func next_int(bound: int) -> R:
		bounds.append(bound)
		return R.success(bound - 1)
