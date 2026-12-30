extends RefCounted
## Módulo `facilities` (DEV-018): dono das instalações da equipe do jogador, das
## obras em andamento e do custo pago por nível. Aplica as regras puras de
## core/domain/facilities/, as mesmas que servirão à IA. Dinheiro só por pedido
## ao `economy`, que pode recusar e desfazer o comando inteiro.
##
## Seção: ver core/domain/facilities/facilities_section.gd.
## Comandos: order_build {facilityId}, order_upgrade {instanceId},
##   sell_level {instanceId} e cancel_work {workId}.
## Publica facilities.<nome>, além dos pedidos ao `economy` (CONTRATOS §14.1):
##   work_completed    {workId, instanceId, level}
##   capacity_reduced  {instanceId, facilityId, level}, 0 = removida. Quem ocupa
##                     vagas assina e recusa a venda com `capacity_occupied` (B2)
## Contrato: CONTRATOS-TECNICOS §17.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const Section := preload("res://core/domain/facilities/facilities_section.gd")
const TeamFacilities := preload("res://core/domain/facilities/team_facilities.gd")
const Upkeep := preload("res://core/domain/facilities/upkeep.gd")
const Queries := preload("res://modules/facilities/facilities_queries.gd")

const ID := "facilities"
const SECTION_VERSION := 1
const PREFIX := ID + "."
const EVT_TEAM_CREATED := "career.team_created"
const EVT_DUE := "calendar.due"
const CMD_BUILD := "facilities:order_build"
const CMD_UPGRADE := "facilities:order_upgrade"
const CMD_SELL := "facilities:sell_level"
const CMD_CANCEL := "facilities:cancel_work"
const QRY_LIST := "facilities:list"
const QRY_QUOTE := "facilities:quote"
const QRY_WORKS := "facilities:works"
const QRY_CAPACITY := "facilities:capacity"
const QRY_OVERVIEW := "facilities:overview"
const QRY_NEXT_DUE := "facilities:next_due"
const QRY_OBLIGATIONS := "economy:obligations"
const DEPENDS_ON: Array[String] = ["economy"]


## `slice` é o recorte do catálogo (FacilitySlice.build).
static func descriptor(slice: Dictionary) -> Dictionary:
	return {
		"moduleId": ID,
		"sectionVersion": SECTION_VERSION,
		"sectionMigrations": {},
		"validateSection": _validate_section.bind(slice),
		"validateRestored": _validate_restored,
		"initialSection": _initial_section,
		"commands": {CMD_BUILD: _order_build.bind(slice), CMD_UPGRADE: _order_upgrade.bind(slice), CMD_SELL: _sell_level.bind(slice),
				CMD_CANCEL: _cancel_work.bind(slice)},
		"queries": {QRY_LIST: _list.bind(slice), QRY_QUOTE: _quote.bind(slice), QRY_WORKS: _works.bind(slice),
				QRY_CAPACITY: _capacity.bind(slice), QRY_NEXT_DUE: _next_due, QRY_OVERVIEW: _overview.bind(slice)},
		"publishes": TeamFacilities.EVENTS.map(func(name: String) -> String: return PREFIX + name),
		"subscribes": {EVT_TEAM_CREATED: _on_team_created.bind(slice), EVT_DUE: _on_due.bind(slice)},
		"dependsOn": DEPENDS_ON.duplicate(),
		"allocatesIds": true,
	}


# --- Seção ------------------------------------------------------------------

static func _initial_section(view: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	return Result.success(Section.empty() if career["team"] == null
			else Section.for_existing(career["facilities"], SimDate.of(career).value))


static func _validate_section(data: Dictionary, view: Dictionary, slice: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	if career["team"] == null:
		return Result.success(null) if data == Section.empty() \
				else Result.failure(Result.INVALID_STATE, {"reason": "facilities_before_team", "field": "facilities"})
	return Section.check(data, career, slice)


## Conta global dos níveis (DEV-026A §4.9, 07b) e as obrigações de manutenção, uma
## a uma. Manutenção já registrada que seria registrada de novo, o que o `economy`
## recusa e trava o turno (PEND-SEC020-02): com o registro inicial ainda por
## fazer, ou para uma instalação que ainda não existe. A vendida pode dever vencidas
## e, pendente, só a parcela de hoje: à 0h do dia 1 ela sai antes da fase da
## manutenção (Upkeep.change, R1).
static func _validate_restored(view: Dictionary) -> Result:
	var career: Dictionary = view["career"]
	if career["team"] == null:
		return Result.success(null)
	var asked: Result = view["ask"].call(QRY_OBLIGATIONS, {})
	if not asked.is_ok:
		return asked
	var ledger: Array = career["finance"]["ledger"]
	if not Section.levels_reconciled(view["section"], career["facilities"], ledger):
		return Result.failure(Result.INVALID_STATE, {"reason": "facility_levels_not_reconciled", "field": "state.facilities"})
	var pending: bool = view["section"]["maintenanceFrom"] != null
	var owned: Array = career["facilities"].map(func(f: Dictionary) -> String: return f["id"])
	var sold := Section.sold_instances(ledger)
	for o: Dictionary in asked.value:
		if o["requester"] == ID and (pending or Allocator.entity_number(o["key"], Section.INSTANCE) >= career["nextEntitySequence"]):
			return Result.failure(Result.INVALID_STATE, {"reason": "maintenance_already_registered", "field": "economy.obligations"})
		if o["requester"] == ID and not owned.has(o["key"]) and not (sold.has(o["key"])
				and (o["status"] == Obligations.OVERDUE or SimDate.equals(o["dueAt"], career))):
			return Result.failure(Result.INVALID_STATE, {"reason": "maintenance_of_unknown_instance", "field": "economy.obligations"})
	return Result.success(null)


# --- Eventos e comandos -----------------------------------------------------

static func _on_team_created(ctx: Dictionary, _event: Dictionary, slice: Dictionary) -> Result:
	return _outcome(TeamFacilities.open(_team(ctx), slice, _now(ctx)))


static func _on_due(ctx: Dictionary, event: Dictionary, slice: Dictionary) -> Result:
	var due: Dictionary = event["payload"]
	if not (due["items"] as Array).any(func(item: Dictionary) -> bool: return item["module"] == ID):
		return Result.success({"section": ctx["section"], "events": []})
	var now := {"instant": due["at"], "phase": due["phase"]}
	return _outcome(TeamFacilities.start_maintenance(_team(ctx), slice, now) if due["phase"] == Section.REGISTRATION_PHASE
			else TeamFacilities.complete_works(_team(ctx), slice, now))


static func _order_build(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	var id := _argument(ctx, command.payload(), "facilityId")
	return id if not id.is_ok else _outcome(TeamFacilities.order_build(_team(ctx), slice, _now(ctx), id.value))


static func _order_upgrade(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	var id := _argument(ctx, command.payload(), "instanceId")
	return id if not id.is_ok else _outcome(TeamFacilities.order_upgrade(_team(ctx), slice, _now(ctx), id.value))


static func _cancel_work(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	var id := _argument(ctx, command.payload(), "workId")
	return id if not id.is_ok else _outcome(TeamFacilities.cancel_work(_team(ctx), slice, id.value))


static func _sell_level(ctx: Dictionary, command: RefCounted, slice: Dictionary) -> Result:
	var id := _argument(ctx, command.payload(), "instanceId")
	if not id.is_ok:
		return id
	var today := _due_today(ctx, id.value)
	return today if not today.is_ok else _outcome(TeamFacilities.sell_level(_team(ctx), slice, _now(ctx), id.value, today.value))


## Parcela de manutenção de hoje da instalação, ainda por processar: vale o que
## está registrado, que pode já não ser o do nível atual (duas vendas no dia).
static func _due_today(ctx: Dictionary, instance_id: String) -> Result:
	var now := _now(ctx)
	if not Upkeep.is_open_today(now):
		return Result.success(0)
	var open: Result = ctx["ask"].call(QRY_OBLIGATIONS, {})
	return open if not open.is_ok else Result.success(Upkeep.due_today(open.value, ID, instance_id, now["instant"]))


static func _argument(ctx: Dictionary, payload: Dictionary, field: String) -> Result:
	if ctx["career"]["team"] == null:
		return Queries.not_created()
	if payload.keys() != [field] or typeof(payload[field]) != TYPE_STRING:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_payload", "field": "payload." + field})
	return Result.success(payload[field])


static func _now(ctx: Dictionary) -> Dictionary:
	return ctx["time"].position().value


## `view` ou `ctx`, com a equipe já criada.
static func _team(view: Dictionary) -> Dictionary:
	var career: Dictionary = view["career"]
	return {"facilities": career["facilities"], "categoryId": career["categoryId"], "nextEntityId": career["nextEntitySequence"],
			"section": view["section"]}


## Efeito das regras puras no formato do núcleo. Os IDs são alocados antes dos
## pedidos que os usam.
static func _outcome(done: Result) -> Result:
	if not done.is_ok:
		return done
	var ops: Array = done.value["newIds"].map(func(id_namespace: String) -> Dictionary:
		return {"op": "allocate_id", "namespace": id_namespace})
	return Result.success({"section": done.value["section"], "baseOps": ops + done.value["ops"],
			"events": done.value["events"].map(func(e: Dictionary) -> Dictionary:
				return {"type": PREFIX + e["name"], "payload": e["payload"]})})


# --- Consultas (§4.7) -------------------------------------------------------

static func _list(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := Queries.ready(view, query)
	return ready if not ready.is_ok else Queries.list(_team(view), slice)


static func _works(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := Queries.ready(view, query)
	return ready if not ready.is_ok else Queries.works(_team(view), slice)


static func _capacity(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := Queries.ready(view, query)
	return ready if not ready.is_ok else Queries.capacity(_team(view), slice)


static func _overview(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var ready := Queries.ready(view, query)
	return ready if not ready.is_ok else Queries.overview(view, _team(view), slice)


static func _quote(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	if view["career"]["team"] == null:
		return Queries.not_created()
	return Queries.quote(view, _team(view), slice, query.params())


static func _next_due(view: Dictionary, _query: RefCounted) -> Result:
	return Result.success(Section.next_due(view["section"]))
