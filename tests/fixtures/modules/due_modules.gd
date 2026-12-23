extends RefCounted
## FIXTURE DE TESTE (DEV-013) — módulos fictícios com vencimentos, sobre o
## `calendar` real. Datas, valores e textos são sintéticos: não são regra nem
## parâmetro de jogo e nunca entram em production_modules.gd.
##
## Dono de vencimentos: seção {items: [{at, phase, key, mandatory}], done:
## [keys]}. O item sai de `items` e entra em `done` ao tratar `calendar.due`.

const Result := preload("res://core/contracts/result.gd")
const CalendarModule := preload("res://modules/calendar/calendar_module.gd")
const TurnService := preload("res://core/application/time/turn_service.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const STEP := CalendarModule.CMD_STEP


static func at(month: int, day: int, hour: int = 0, season: int = 1) -> Dictionary:
	return {"season": season, "month": month, "day": day, "hour": hour}


static func item(when: Dictionary, phase: String, key: String, mandatory: bool = false) -> Dictionary:
	return {"at": when, "phase": phase, "key": key, "mandatory": mandatory}


## Dono com `items` na seção inicial (atalho dos testes: um módulo real só
## agendaria a partir do dia seguinte). `on_due(ctx, keys, event)` roda depois
## de marcar os itens. `<id>:add` agenda pela regra; `<id>:force` a ignora.
static func owner(id: String, items: Array = [], on_due: Callable = Callable(), overrides: Dictionary = {}) -> Dictionary:
	var d := {
		"initialSection": func(_view: Dictionary) -> Result:
			return Result.success({"items": items.duplicate(true), "done": []}),
		"commands": {
			id + ":add": func(ctx: Dictionary, c) -> Result: return schedule(ctx, c.payload()),
			id + ":force": func(ctx: Dictionary, c) -> Result:
				ctx["section"]["items"].append(c.payload())
				return M.outcome(ctx["section"]),
		},
		"queries": {id + ":next_due": next_due},
		"subscribes": {CalendarModule.EVT_DUE: func(ctx: Dictionary, e: Dictionary) -> Result:
			var keys := take(ctx["section"], id, e)
			if keys.is_empty() or not on_due.is_valid():
				return M.outcome(ctx["section"])
			return on_due.call(ctx, keys, e)},
	}
	for key: String in overrides:
		if typeof(d.get(key)) == TYPE_DICTIONARY:
			(d[key] as Dictionary).merge(overrides[key], true)
		else:
			d[key] = overrides[key]
	return M.descriptor(id, d)


## Marca como processados os itens do módulo no evento e devolve suas chaves.
static func take(section: Dictionary, id: String, event: Dictionary) -> Array:
	var keys: Array = []
	for i: Dictionary in event["payload"]["items"]:
		if i["module"] == id:
			keys.append(i["key"])
	section["items"] = section["items"].filter(func(i: Dictionary) -> bool: return not keys.has(i["key"]))
	section["done"].append_array(keys)
	return keys


## Agenda pela regra comum e devolve o retorno do manipulador.
static func schedule(ctx: Dictionary, new_item: Dictionary, events: Array = []) -> Result:
	var allowed := SimInstant.check_schedule(ctx["time"].position().value, SimInstant.position(new_item["at"], new_item["phase"]))
	if not allowed.is_ok:
		return allowed
	ctx["section"]["items"].append(new_item)
	return M.outcome(ctx["section"], events)


static func next_due(view: Dictionary, _q) -> Result:
	var first: Array = []
	for i: Dictionary in view["section"]["items"]:
		var order := -1 if first.is_empty() else SimInstant.compare_positions(
				SimInstant.position(i["at"], i["phase"]), SimInstant.position(first[0]["at"], first[0]["phase"]))
		if order < 0:
			first = [i]
		elif order == 0:
			first.append(i)
	if first.is_empty():
		return Result.success(null)
	first.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["key"] < b["key"])
	return Result.success({"at": first[0]["at"], "phase": first[0]["phase"],
			"items": first.map(func(i: Dictionary) -> Dictionary: return {"key": i["key"], "mandatory": i["mandatory"]})})


## Caixa sintético em `finance`: `<x>.charge` debita e `<x>.receive` credita
## `amountCents`. `section.balance` é um saldo próprio, que começa em `balance`;
## sem saldo para uma cobrança nasce uma obrigação vencida obrigatória na fase `notice`.
## `playerCents` no evento separa a parte que vai ao razão da equipe do jogador.
static func economy(sources: Array, balance: int = 0) -> Dictionary:
	var move := func(ctx: Dictionary, e: Dictionary) -> Result:
		var amount: int = e["payload"]["amountCents"] * (-1 if (e["type"] as String).ends_with(".charge") else 1)
		ctx["section"]["balance"] += amount
		var out: Result = M.outcome(ctx["section"])
		if ctx["section"]["balance"] < 0:
			out = schedule(ctx, item(ctx["time"].now_instant().value, "notice", "overdue", true))
		var posted: int = -e["payload"]["playerCents"] if e["payload"].has("playerCents") else amount
		if out.is_ok and posted != 0:
			out.value["baseOps"] = [{"op": "post_ledger", "kind": "synthetic", "amountCents": posted,
					"referenceId": ctx["career"]["team"]["id"]}]
		return out
	var subscribes := {}
	for type: String in sources:
		subscribes[type] = move
	return owner("economy", [], Callable(), {
		"initialSection": func(_view: Dictionary) -> Result: return Result.success({"items": [], "done": [], "balance": balance}),
		"subscribes": subscribes,
		"queries": {"economy:cash": func(view: Dictionary, _q) -> Result:
			return Result.success({"cashCents": view["career"]["finance"]["cashCents"]})},
	})


## Registro com `modules`, na ordem, e o `calendar` real por último.
static func registry(modules: Array, depends_on: Variant = null) -> RefCounted:
	var ids: Array[String] = []
	for d: Dictionary in modules:
		if (depends_on == null and (d["queries"] as Dictionary).has(d["moduleId"] + ":next_due")) \
				or (depends_on != null and (depends_on as Array).has(d["moduleId"])):
			ids.append(d["moduleId"])
	return M.registry(modules + [CalendarModule.descriptor(ids)])


## Carreira com equipe criada e os módulos dados.
static func career(modules: Array) -> RefCounted:
	return M.created(registry(modules))


static func step(s: RefCounted, limit: Variant) -> Result:
	return s.execute(F.cmd(STEP, {"limit": limit}))


static func turn(s: RefCounted, hours: Variant = 72) -> Result:
	return TurnService.new(s).advance(hours)


static func position(s: RefCounted) -> Dictionary:
	return s.query(F.qry(CalendarModule.QRY_NOW)).value


static func now(s: RefCounted) -> Dictionary:
	return position(s)["instant"]


static func section(s: RefCounted, id: String) -> Dictionary:
	return s.capture_snapshot().value["payload"]["modules"][id]["data"]


## Põe a carreira em `instant` (mesma temporada), sem vencimentos no caminho.
static func move_to(s: RefCounted, instant: Dictionary) -> Result:
	return step(s, instant)


## "fase:módulo/chave,..." de cada passo, para comparar ordem e unicidade.
static func trace(steps: Array) -> Array:
	return steps.map(func(p: Dictionary) -> String:
		return "%s:%s" % [p["phase"], ",".join(p["items"].map(func(i: Dictionary) -> String: return "%s/%s" % [i["module"], i["key"]]))])
