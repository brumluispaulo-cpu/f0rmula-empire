extends RefCounted
## Razão resumido de uma rival (DEV-025A §4.2, D07): uma soma por mês e tipo na
## temporada corrente, uma por temporada e tipo nas encerradas. Puro.
##
## {season: [{season, month, kind, amountCents}], closed: [{season, kind, amountCents}]}
## Linhas em ordem de tempo e, no mesmo mês ou temporada, na ordem em que o tipo
## apareceu. O caixa da equipe é a soma de todas.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")

const KEYS: Array[String] = ["season", "closed"]
const MONTH_KEYS := {"season": TYPE_INT, "month": TYPE_INT, "kind": TYPE_STRING, "amountCents": TYPE_INT}
const YEAR_KEYS := {"season": TYPE_INT, "kind": TYPE_STRING, "amountCents": TYPE_INT}


static func empty() -> Dictionary:
	return {"season": [], "closed": []}


## O razão com os lançamentos `postings` [{kind, amountCents, ...}] somados na data.
static func post(ledger: Dictionary, date: Dictionary, postings: Array) -> Result:
	if postings.is_empty():
		return Result.success(ledger)
	var lines: Array = ledger["season"].duplicate()
	for p: Dictionary in postings:
		var added := _add(lines, {"season": date["season"], "month": date["month"], "kind": p["kind"], "amountCents": p["amountCents"]})
		if not added.is_ok:
			return added
	return Result.success(ledger.merged({"season": lines}, true))


## Fecha a temporada corrente: as linhas mensais viram uma por tipo. A soma não muda.
## Quem a chama é a virada de ano (Q02), que ainda não existe.
static func close_season(ledger: Dictionary) -> Result:
	var closed: Array = ledger["closed"].duplicate()
	for line: Dictionary in ledger["season"]:
		var added := _add(closed, {"season": line["season"], "kind": line["kind"], "amountCents": line["amountCents"]})
		if not added.is_ok:
			return added
	return Result.success({"season": [], "closed": closed})


## Soma `line` à que tem os mesmos outros campos, ou a põe no fim.
static func _add(lines: Array, line: Dictionary) -> Result:
	for i in range(lines.size() - 1, -1, -1):
		if lines[i]["kind"] == line["kind"] and lines[i]["season"] == line["season"] and lines[i].get("month") == line.get("month"):
			var sum := Int64.add(lines[i]["amountCents"], line["amountCents"])
			if sum.is_ok:
				lines[i] = lines[i].merged({"amountCents": sum.value}, true)
			return sum
	lines.append(line)
	return Result.success(line["amountCents"])


## Todas as linhas, as encerradas antes: o teto de gastos lê só temporada, tipo e valor.
static func entries(ledger: Dictionary) -> Array:
	return ledger["closed"] + ledger["season"]


static func total(ledger: Dictionary) -> Result:
	return _sum(entries(ledger))


## {temporada: soma das linhas do tipo}.
static func by_season(ledger: Dictionary, kind: String) -> Result:
	var out := {}
	for line: Dictionary in entries(ledger):
		if line["kind"] == kind:
			var sum := Int64.add(out.get(line["season"], 0), line["amountCents"])
			if not sum.is_ok:
				return sum
			out[line["season"]] = sum.value
	return Result.success(out)


static func of_kind(ledger: Dictionary, kind: String) -> Array:
	return entries(ledger).filter(func(line: Dictionary) -> bool: return line["kind"] == kind)


static func _sum(lines: Array) -> Result:
	var sum := Result.success(0)
	for line: Dictionary in lines:
		sum = Int64.add(sum.value, line["amountCents"])
		if not sum.is_ok:
			return sum
	return sum


## Forma, ordem no tempo, uma linha por tipo e sinal do tipo. Motivo, ou "".
static func problem(ledger: Variant, today: Dictionary) -> String:
	if typeof(ledger) != TYPE_DICTIONARY or ledger.size() != KEYS.size() or not ledger.has_all(KEYS) \
			or typeof(ledger["season"]) != TYPE_ARRAY or typeof(ledger["closed"]) != TYPE_ARRAY:
		return "rival_ledger_shape"
	for part: Array in [[ledger["season"], MONTH_KEYS], [ledger["closed"], YEAR_KEYS]]:
		var last := -1
		var seen := {}
		for line: Variant in part[0]:
			if not _has_types(line, part[1]):
				return "rival_ledger_shape"
			var when: int = line["season"] * SimDate.MONTHS + line.get("month", 0)
			if when < last or seen.has([when, line["kind"]]) or not _is_in_time(line, today):
				return "rival_ledger_order"
			last = when
			seen[[when, line["kind"]]] = true
	return "" if LedgerKinds.first_unexpected(entries(ledger)) == -1 else "rival_ledger_kind_invalid"


## A linha mensal é da temporada corrente, até este mês; a anual, de uma anterior.
static func _is_in_time(line: Dictionary, today: Dictionary) -> bool:
	if line["season"] < 1:
		return false
	if line.has("month"):
		return line["season"] == today["season"] and line["month"] >= 1 and line["month"] <= today["month"]
	return line["season"] < today["season"]


static func _has_types(value: Variant, keys: Dictionary) -> bool:
	if typeof(value) != TYPE_DICTIONARY or value.size() != keys.size():
		return false
	for k: String in keys:
		if not value.has(k) or typeof(value[k]) != keys[k]:
			return false
	return true
