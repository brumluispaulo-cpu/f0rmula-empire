extends RefCounted
## FIXTURE DE TESTE (DEV-011) — módulos fictícios com dados sintéticos. Não são
## regra nem parâmetro de jogo e nunca entram em production_modules.gd.
##
## `descriptor(id, overrides)` monta um descritor mínimo válido. Os cinco
## responsáveis fictícios usam os ids que a DEV-011 §5.2.1 reserva para as
## entregas futuras, para exercitar os baseOps e as evidências da carga.

const Result := preload("res://core/contracts/result.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const ModuleRegistry := preload("res://core/application/module_registry.gd")
const ProductionModules := preload("res://ui/composition/production_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const SEASON := "season_fx"


static func descriptor(id: String, overrides: Dictionary = {}) -> Dictionary:
	var d := {
		"moduleId": id, "sectionVersion": 1, "sectionMigrations": {}, "validateSection": accept_section,
		"initialSection": empty_section, "commands": {}, "queries": {}, "publishes": [], "subscribes": {},
		"dependsOn": [],
	}
	d.merge(overrides, true)
	return d


static func accept_section(_data: Dictionary, _view: Dictionary) -> Result:
	return Result.success(null)


static func empty_section(_view: Dictionary) -> Result:
	return Result.success({})


static func outcome(section: Dictionary, events: Array = [], base_ops: Array = []) -> Result:
	var out := {"section": section, "events": events}
	if not base_ops.is_empty():
		out["baseOps"] = base_ops
	return Result.success(out)


static func event(type: String, payload: Dictionary = {}) -> Dictionary:
	return {"type": type, "payload": payload}


## Registro com a categoria sob responsabilidade do módulo de temporada
## fictício (R2): na produção, CareerState.BASE_OWNERS a deixa sem dono.
static func owners() -> Dictionary:
	var out: Dictionary = CareerState.BASE_OWNERS.duplicate()
	out[CareerState.CATEGORY] = SEASON
	return out


static func registry(descriptors: Array, base_owners: Dictionary = CareerState.BASE_OWNERS) -> RefCounted:
	return ModuleRegistry.build(descriptors, base_owners).value


## O registro que o aplicativo usa: é o que os slots de produção restauram.
static func production() -> RefCounted:
	return registry(ProductionModules.descriptors(F.reader()).value)


static func session(reg: RefCounted, seed_value: int = F.SEED) -> RefCounted:
	return CareerSession.create(F.reader(), F.rng(seed_value), F.CAREER_ID, reg).value


## Sessão com equipe criada (investidor 1, sem centros opcionais).
static func created(reg: RefCounted, seed_value: int = F.SEED) -> RefCounted:
	var s := session(reg, seed_value)
	F.set_draft(s, F.ready_patch(F.options(s), 1))
	F.confirm(s)
	return s


static func restore(snapshot: Variant, reg: RefCounted = null) -> Result:
	return CareerSession.restore(snapshot, F.reader(), F.rng(1), reg)


# --- Responsáveis fictícios ---------------------------------------------

static func responsible() -> Array:
	return [economy(), calendar(), commercial(), facilities(), season()]


static func full_registry() -> RefCounted:
	return registry(responsible(), owners())


static func calendar() -> Dictionary:
	return descriptor("calendar", {
		"publishes": ["calendar.day_advanced"],
		"commands": {"calendar:advance": func(ctx: Dictionary, c) -> Result:
			return outcome(ctx["section"], [event("calendar.day_advanced")],
					[{"op": "advance_date", "date": c.payload()["date"]}])},
		"queries": {
			"calendar:today": func(view: Dictionary, _q) -> Result:
				var s: Dictionary = view["career"]
				return Result.success({"season": s["season"], "month": s["month"], "day": s["day"]}),
			# DEV-013 R3: todo `calendar` registrado informa a posição atual.
			"calendar:now": func(view: Dictionary, _q) -> Result:
				return Result.success(SimInstant.position(SimInstant.at_hour(view["career"], 0), SimInstant.NO_PHASE)),
		},
	})


static func commercial() -> Dictionary:
	return descriptor("commercial", {"commands": {"commercial:set_reputation": func(ctx: Dictionary, c) -> Result:
		return outcome(ctx["section"], [], [{"op": "set_reputation", "reputation": c.payload()["reputation"]}])}})


static func season() -> Dictionary:
	return descriptor(SEASON, {"commands": {SEASON + ":move": func(ctx: Dictionary, c) -> Result:
		return outcome(ctx["section"], [], [{"op": "set_category", "categoryId": c.payload()["categoryId"]}])}})


## Lança pelo comando próprio e debita obras pedidas pelo `facilities`.
## Seção {"frozen": true} recusa qualquer débito.
static func economy() -> Dictionary:
	return descriptor("economy", {
		"commands": {
			"economy:post": func(ctx: Dictionary, c) -> Result:
				var p: Dictionary = c.payload()
				return outcome(ctx["section"], [], [{"op": "post_ledger", "kind": p.get("kind", "synthetic"),
						"referenceId": p["referenceId"], "amountCents": p["amountCents"]}]),
			"economy:freeze": func(_ctx: Dictionary, _c) -> Result: return outcome({"frozen": true}),
		},
		"queries": {"economy:balance": func(view: Dictionary, _q) -> Result:
			return Result.success({"cashCents": view["career"]["finance"]["cashCents"]})},
		"subscribes": {"facilities.work_ordered": func(ctx: Dictionary, e: Dictionary) -> Result:
			if ctx["section"].get("frozen", false):
				return Result.failure(Result.INVALID_STATE, {"reason": "debit_refused"})
			return outcome(ctx["section"], [], [{"op": "post_ledger", "kind": "synthetic_work",
					"referenceId": e["payload"]["id"], "amountCents": -e["payload"]["costCents"]}])},
	})


static func facilities(overrides: Dictionary = {}) -> Dictionary:
	var d := descriptor("facilities", {
		"allocatesIds": true,
		"publishes": ["facilities.work_ordered"],
		"commands": {"facilities:build": _build, "facilities:upgrade": _upgrade,
			"facilities:sell": func(ctx: Dictionary, c) -> Result:
				return outcome(ctx["section"], [], [{"op": "remove_facility", "id": c.payload()["id"]}]),
			"facilities:reserve": func(ctx: Dictionary, _c) -> Result:
				return outcome(ctx["section"], [], [{"op": "allocate_id", "namespace": "facility_instance"}])},
	})
	d.merge(overrides, true)
	return d


## `costCents` vai no evento, que o `economy` cobra; na base a instalação entra com
## custo zero, como em produção (DEV-026A §4.9). `baseCostCents` força outro valor.
static func _build(ctx: Dictionary, c) -> Result:
	var p: Dictionary = c.payload()
	var id: String = Allocator.allocate(ctx["career"]["nextEntitySequence"], "facility_instance").value["id"]
	return outcome(ctx["section"], [event("facilities.work_ordered", {"id": id, "costCents": p["costCents"]})],
			[{"op": "allocate_id", "namespace": "facility_instance"},
			{"op": "add_facility", "id": id, "facilityId": p["facilityId"], "costCents": p.get("baseCostCents", 0)}])


static func _upgrade(ctx: Dictionary, c) -> Result:
	var p: Dictionary = c.payload()
	return outcome(ctx["section"], [event("facilities.work_ordered", {"id": p["id"], "costCents": p["costCents"]})],
			[{"op": "set_facility_level", "id": p["id"], "level": p["level"], "costCents": p["costCents"]}])


## Estado evoluído em todos os campos, só por comandos: 2 dias, reputação,
## categoria, um lançamento, uma obra paga e um nível.
static func evolve(s: RefCounted) -> Array:
	var today := F.state(s)
	var out: Array = []
	for step in [
		["calendar:advance", {"date": {"season": today["season"], "month": today["month"], "day": today["day"] + 1}}],
		["commercial:set_reputation", {"reputation": 350}],
		[SEASON + ":move", {"categoryId": other_category(today["categoryId"])}],
		["economy:post", {"referenceId": today["team"]["id"], "amountCents": -1}],
		["facilities:build", {"facilityId": "facility:research_power", "costCents": 700}],
		["facilities:upgrade", {"id": today["facilities"][0]["id"], "level": 2, "costCents": 300}],
		["calendar:advance", {"date": {"season": today["season"], "month": today["month"] + 1, "day": 1}}],
	]:
		out.append(s.execute(F.cmd(step[0], step[1])))
	return out


static func other_category(current: String) -> String:
	for id: String in ["category:f2000", "category:f3000"]:
		if id != current:
			return id
	return ""


## Tudo que um comando recusado não pode alterar.
static func fingerprint(s: RefCounted) -> Dictionary:
	return {"snapshot": s.capture_snapshot().value, "sequence": s.last_sequence()}
