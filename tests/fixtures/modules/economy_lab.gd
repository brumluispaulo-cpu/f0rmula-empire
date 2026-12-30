extends RefCounted
## FIXTURE DE TESTE (DEV-014) — o módulo `economy` real com módulos fictícios que
## pedem cobranças, receitas e compromissos. Valores, chaves e datas são
## sintéticos; só tipos, classes e tetos vêm das tabelas de produção.
##
## Cliente: seção {items, done, emitted: comandos emitidos, log: eventos do
## `economy` recebidos, [nome, payload]}. `<id>:emit {events: [[sufixo,
## payload]]}` publica os pedidos na ordem.

const Result := preload("res://core/contracts/result.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")
const CostCap := preload("res://core/domain/economy/cost_cap.gd")
const CreditRules := preload("res://core/domain/economy/credit_rules.gd")
const LedgerReferences := preload("res://core/domain/economy/ledger_references.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const EconomyModule := preload("res://modules/economy/economy_module.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const SUFFIXES: Array[String] = ["charge_requested", "income_requested", "obligation_requested", "obligation_replaced",
		"obligation_cancelled"]


static func slice() -> Dictionary:
	var reader: RefCounted = F.reader()
	var out: Dictionary = CostCap.slice_from(reader.read_catalog(CatalogSchema.CATEGORIES).value["payload"],
			reader.read_catalog(CatalogSchema.COST_CAP_SCOPE).value["payload"]).value.merged({
			"credit": CreditRules.slice_from(reader.read_catalog(CatalogSchema.CREDIT).value["payload"]).value})
	out.make_read_only()
	return out


static func client(id: String, items: Array = [], on_due: Callable = Callable()) -> Dictionary:
	var subscribes := {}
	for name: String in TeamEconomy.EVENTS:
		subscribes["economy." + name] = func(ctx: Dictionary, e: Dictionary) -> Result:
			ctx["section"]["log"] += [[name, e["payload"]]]
			return M.outcome(ctx["section"])
	return D.owner(id, items, on_due, {
		"initialSection": func(_view: Dictionary) -> Result:
			return Result.success({"items": items.duplicate(true), "done": [], "emitted": 0, "log": []}),
		"publishes": SUFFIXES.map(func(suffix: String) -> String: return "%s.%s" % [id, suffix]),
		"commands": {id + ":emit": func(ctx: Dictionary, c) -> Result:
			ctx["section"]["emitted"] += 1
			return M.outcome(ctx["section"], events(id, c.payload()["events"]))},
		"subscribes": subscribes,
	})


static func events(id: String, requests: Array) -> Array:
	return requests.map(func(r: Array) -> Dictionary: return M.event("%s.%s" % [id, r[0]], r[1]))


## O `commercial` de que o `economy` depende (DEV-015), o `economy`, depois os
## clientes e o `calendar` real. Sem cliente `commercial`, entra um sem contratos.
static func registry(clients: Array) -> RefCounted:
	var requests: Array[String] = []
	for c: Dictionary in clients:
		requests.assign(requests + c["publishes"])
	var commercial := clients.filter(func(c: Dictionary) -> bool: return c["moduleId"] == "commercial")
	var others := clients.filter(func(c: Dictionary) -> bool: return c["moduleId"] != "commercial")
	if commercial.is_empty():
		commercial = [M.descriptor("commercial", {"queries": {
				"commercial:scheduled_income": func(_view: Dictionary, _q) -> Result: return Result.success([]),
				"commercial:guaranteed_revenue": func(_view: Dictionary, _q) -> Result:
					return Result.success({"season": 1, "amountCents": 0})}})]
	return D.registry(commercial + [EconomyModule.descriptor(slice(), requests)] + others)


## Equipe criada, com os módulos dados e `cash` em caixa: o resto da abertura sai
## em marketing, fora do teto. `cash` negativo mantém o caixa da abertura.
static func career(clients: Array = [client("staff")], cash: int = -1) -> RefCounted:
	var s := M.created(registry(clients))
	if cash >= 0:
		emit(s, [["charge_requested", charge("marketing", balance(s)["cashCents"] - cash, "ajuste")]], clients[0]["moduleId"])
	return s


static func emit(s: RefCounted, requests: Array, id: String = "staff") -> Result:
	return s.execute(F.cmd(id + ":emit", {"events": requests}))


## Referência aceita pelo tipo (DEV-026A §4.9, 08): o número 1 já foi alocado, a
## entidade não existe mais. Tipo sem regra cita a equipe.
static func reference_of(kind: String) -> String:
	if kind == "investor_capital":
		return "investor:alveriq"
	return "%s:1" % LedgerReferences.ACCEPTED.get(kind, ["team"])[0]


static func charge(kind: String, amount: int, key: String, extra: Dictionary = {}) -> Dictionary:
	return {"kind": kind, "amountCents": amount, "referenceId": reference_of(kind), "key": key}.merged(extra)


static func due(amount: int, when: Dictionary, phase: String = "payroll", stops: bool = false) -> Dictionary:
	return {"amountCents": amount, "dueAt": when, "phase": phase, "stopsTurn": stops}


## Folha obrigatória fora do teto, salvo o que `extra` trocar.
static func commitment(key: String, installments: Array, extra: Dictionary = {}) -> Dictionary:
	return {"kind": "salary_other", "key": key, "voluntary": false, "installments": installments}.merged(extra, true)


static func balance(s: RefCounted) -> Dictionary:
	return s.query(F.qry("economy:balance")).value


static func cap(s: RefCounted) -> Dictionary:
	return s.query(F.qry("economy:cap")).value


static func section(s: RefCounted) -> Dictionary:
	return D.section(s, "economy")


## "chave#parcela" das que estão em aberto, na ordem de pagamento.
static func open(s: RefCounted, status: String = "") -> Array:
	return s.query(F.qry("economy:obligations")).value.filter(func(o: Dictionary) -> bool:
		return status.is_empty() or o["status"] == status).map(func(o: Dictionary) -> String:
			return "%s#%d" % [o["key"], o["installment"]])


## Nomes dos eventos do `economy` que o cliente recebeu desde o começo.
static func log_of(s: RefCounted, id: String = "staff") -> Array:
	return D.section(s, id)["log"]


static func ledger_sum(s: RefCounted) -> int:
	return F.state(s)["finance"]["ledger"].reduce(func(sum: int, e: Dictionary) -> int: return sum + e["amountCents"], 0)
