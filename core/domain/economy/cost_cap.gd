extends RefCounted
## Teto de gastos de uma equipe numa temporada (DEV-014 §4.3). Puro.
##
## `slice` é o recorte imutável do catálogo:
##   {capByCategory: {categoryId: centavos}, insideCap: {classId: bool}}
## Gasto e reserva são sempre calculados do razão e das obrigações, nunca
## guardados: ao pagar, a obrigação sai da reserva e o lançamento entra no gasto.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")

const _CLASS_PREFIX := "cost_cap_class:"
## Única política implementada (029A.25 e 029A.29): a margem não passa de ano,
## o caixa passa, e o gasto conta no ano em que é feito.
const SUPPORTED_POLICY := {"unusedMarginCarriesOver": false, "cashCarriesOver": true,
		"nextSeasonDevelopmentCountsInSpendingYear": true}


## Recorte a partir dos payloads lógicos de `catalog:categories` e
## `catalog:cost_cap_scope`, já validados pelo leitor.
static func slice_from(categories: Dictionary, scope: Dictionary) -> Result:
	var caps := {}
	for category: Dictionary in categories["items"]:
		caps[category["id"]] = category["annualCostCapCents"]
	var inside := {}
	for item: Dictionary in scope["items"]:
		if (item["id"] as String).begins_with(_CLASS_PREFIX):
			inside[item["id"]] = item["insideCap"]
			continue
		for key: String in SUPPORTED_POLICY:
			if item[key] != SUPPORTED_POLICY[key]:
				return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "cost_cap_policy_unsupported", "field": key})
	for kind: String in LedgerKinds.KINDS:
		var cap_class: String = LedgerKinds.KINDS[kind]["capClass"]
		if not cap_class.is_empty() and not inside.has(cap_class):
			return Result.failure(Result.INVALID_STATE, {"reason": "cost_cap_class_missing", "field": cap_class})
	caps.make_read_only()
	inside.make_read_only()
	var slice := {"capByCategory": caps, "insideCap": inside}
	slice.make_read_only()
	return Result.success(slice)


static func is_inside(slice: Dictionary, kind: String) -> bool:
	return slice["insideCap"].get(LedgerKinds.KINDS[kind]["capClass"], false)


## {season, capCents, spentCents, reservedCents, marginCents} da temporada
## `season`, vista da temporada `current`. A margem pode ser negativa: é o
## excesso que um compromisso obrigatório deixou.
static func summary(slice: Dictionary, category_id: String, ledger: Array, obligations: Array, season: int,
		current: int) -> Result:
	var spent := 0
	for entry: Dictionary in ledger:
		if entry["season"] == season and is_inside(slice, entry["kind"]):
			var sum := Int64.subtract(spent, entry["amountCents"])  # saída é negativa no razão
			if not sum.is_ok:
				return sum
			spent = sum.value
	var reserved := 0
	for o: Dictionary in obligations:
		if is_inside(slice, o["kind"]) and _counts_in(o, current) == season:
			var sum := Int64.add(reserved, o["amountCents"])
			if not sum.is_ok:
				return sum
			reserved = sum.value
	var cap: int = slice["capByCategory"][category_id]
	var margin := Int64.subtract(cap, spent)
	if margin.is_ok:
		margin = Int64.subtract(margin.value, reserved)
	if not margin.is_ok:
		return margin
	return Result.success({"season": season, "capCents": cap, "spentCents": spent, "reservedCents": reserved,
			"marginCents": margin.value})


## Temporada cuja margem a obrigação reserva: a do vencimento; vencida conta na
## corrente até ser paga (A7).
static func _counts_in(obligation: Dictionary, current: int) -> int:
	return current if obligation["status"] == "overdue" else obligation["dueAt"]["season"]
