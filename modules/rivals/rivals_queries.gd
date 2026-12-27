extends RefCounted
## Consultas do módulo `rivals` (DEV-025A §4.9). Só leem.
##
## Nunca saem: caixa, razão, salários, contratos, faixa interna, potencial, valores
## internos de piloto e o estado do sorteio. A situação financeira só existe para a
## categoria do jogador (D20).

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const Delinquency := preload("res://core/domain/economy/delinquency.gd")

const QRY_ROSTERS := "people:team_rosters"
const HEALTHY := "healthy"
const ATTENTION := "attention"
const CRISIS := "crisis"
const PUBLIC: Array[String] = ["countryId", "primaryColor", "secondaryColor", "symbolId", "liveryId"]


## {categoryId} -> as rivais da categoria, em ordem de catálogo; [] antes do nascimento.
static func teams(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	if params.keys() != ["categoryId"]:
		return _invalid("unexpected_params", "params")
	if not slice["weights"].has(params["categoryId"]):
		return _invalid("unknown_category", "params.categoryId")
	return Result.success(view["section"]["teams"].filter(func(t: Dictionary) -> bool: return t["categoryId"] == params["categoryId"]).map(
			func(t: Dictionary) -> Dictionary: return _row(t, slice)))


## {teamId} -> a linha da equipe com histórico, pilotos e `financialStatus`, null fora
## da categoria do jogador.
static func team(view: Dictionary, query: RefCounted, slice: Dictionary) -> Result:
	var params: Dictionary = query.params()
	if params.keys() != ["teamId"]:
		return _invalid("unexpected_params", "params")
	var id: Variant = params["teamId"]
	if not slice["byId"].has(id):
		return _invalid("unknown_rival_team", "params.teamId")
	var found: Array = view["section"]["teams"].filter(func(t: Dictionary) -> bool: return t["teamId"] == id)
	if found.is_empty():
		return Result.failure(Result.INVALID_STATE, {"reason": "rivals_not_born", "field": "params.teamId"})
	var rosters: Result = view["ask"].call(QRY_ROSTERS, {"teamIds": [id]})
	if not rosters.is_ok:
		return rosters
	var career: Dictionary = view["career"]
	var status := Result.success(null)
	if found[0]["categoryId"] == career["categoryId"]:
		status = financial_status(found[0], SimDate.of(career).value, slice["rules"]["economy"]["credit"])
		if not status.is_ok:
			return status
	return Result.success(_row(found[0], slice).merged({"foundedYear": slice["byId"][id]["foundedYear"],
			"historyPtBr": slice["byId"][id]["historyPtBr"], "historyEn": slice["byId"][id]["historyEn"],
			"drivers": rosters.value.get(id, {}).get("drivers", []).map(_driver), "financialStatus": status.value}))


## Do piloto, só o valor estimado de cada atributo: nem o potencial estimado sai.
static func _driver(row: Dictionary) -> Dictionary:
	return row.merged({"attributes": row["attributes"].map(func(a: Dictionary) -> Dictionary:
		return {"attributeId": a["attributeId"], "value": a["value"]})}, true)


static func _row(team_state: Dictionary, slice: Dictionary) -> Dictionary:
	var entry: Dictionary = slice["byId"][team_state["teamId"]]
	var out := {"teamId": entry["id"], "name": entry["name"], "categoryId": team_state["categoryId"],
			"managementProfileId": team_state["managementProfileId"], "reputationTenths": team_state["reputationTenths"]}
	for key in PUBLIC:
		out[key] = entry[key]
	return out


## E-06: crise com dívida vencida há 90 dias ou mais; atenção com qualquer dívida
## vencida ou caixa menor que as obrigações até 31/12; saudável no resto.
static func financial_status(team_state: Dictionary, today: Dictionary, credit: Dictionary) -> Result:
	var obligations: Array = team_state["economy"]["obligations"]
	var oldest := Delinquency.oldest_due(obligations)
	if not oldest.is_empty():
		return Result.success(CRISIS if Delinquency.days_late(oldest, today) >= credit["crisisDays"] else ATTENTION)
	var free := Obligations.free_cash(team_state["cashCents"], obligations, today["season"])
	return free if not free.is_ok else Result.success(ATTENTION if free.value < 0 else HEALTHY)


static func _invalid(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason, "field": field})
