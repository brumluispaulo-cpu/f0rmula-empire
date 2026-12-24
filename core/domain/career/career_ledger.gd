extends RefCounted
## Livro-caixa (`finance.ledger`): forma dos lançamentos, referências, ordem e
## conciliação do saldo, do início ou só a partir do que já foi conferido
## (PERF-011). Puro.

const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Shape := preload("res://core/domain/career/career_state_shape.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")

static var _kind_pattern: RegEx = RegEx.create_from_string("\\A[a-z][a-z0-9_]*\\z")


## Razão: prefixo da abertura intacto, `entry` sequencial, datas em ordem e
## nunca futuras, referências válidas e saldo igual à soma (Int64).
static func check_current(s: Dictionary, creation: Dictionary, index: Dictionary) -> Result:
	var finance: Dictionary = s["finance"]
	if typeof(finance["ledger"]) != TYPE_ARRAY or typeof(finance["cashCents"]) != TYPE_INT:
		return Shape.bad("wrong_type", "state.finance")
	var ledger: Array = finance["ledger"]
	var opening: Array = creation["finance"]["ledger"]
	if ledger.size() < opening.size() or not ExactCompare.equals(ledger.slice(0, opening.size()), opening):
		return Shape.bad("ledger_opening_changed", "state.finance.ledger")
	return _check_from(0, SimDate.of(creation).value, 0, s, opening.size(), index)


## O razão de `previous` seguido só de lançamentos novos.
static func check_growth(s: Dictionary, previous: Dictionary, index: Dictionary) -> Result:
	var ledger: Variant = s["finance"]["ledger"]
	var known: Array = previous["finance"]["ledger"]
	if typeof(ledger) != TYPE_ARRAY or known.is_empty() or ledger.size() < known.size() \
			or s["nextEntitySequence"] < previous["nextEntitySequence"]:
		return Shape.bad("ledger_not_grown", "state.finance.ledger")
	if not is_same(ledger, known):
		for i in known.size():
			if not is_same(ledger[i], known[i]):
				return Shape.bad("ledger_not_grown", "state.finance.ledger")
	var last: Dictionary = SimDate.of(known[-1]).value
	if SimDate.is_before(SimDate.of(s).value, last):
		return Shape.bad("ledger_date_out_of_order", "state.finance.ledger")
	return _check_from(known.size(), last, previous["finance"]["cashCents"], s, 0, index)


## Lançamentos a partir de `first`; `last` e `cash` são a data e o saldo antes
## dele. Os da abertura (antes de `opening_size`) têm referência já provada.
static func _check_from(first: int, last: Dictionary, cash: int, s: Dictionary, opening_size: int,
		index: Dictionary) -> Result:
	var finance: Dictionary = s["finance"]
	if typeof(finance["cashCents"]) != TYPE_INT:
		return Shape.bad("wrong_type", "state.finance")
	var ledger: Array = finance["ledger"]
	var now: Dictionary = SimDate.of(s).value
	for i in range(first, ledger.size()):
		var path := "state.finance.ledger[%d]" % i
		var entry := _check_entry(ledger[i], i + 1, path)
		if not entry.is_ok:
			return entry
		var date: Dictionary = SimDate.of(ledger[i]).value
		if SimDate.is_before(date, last) or SimDate.is_before(now, date):
			return Shape.bad("ledger_date_out_of_order", path)
		last = date
		if i >= opening_size and not is_reference(ledger[i]["referenceId"], s, index):
			return Shape.bad("unknown_reference", path + ".referenceId")
		var sum := Int64.add(cash, ledger[i]["amountCents"])
		if not sum.is_ok:
			return Shape.bad("ledger_overflow", path)
		cash = sum.value
	if cash != finance["cashCents"]:
		return Shape.bad("cash_not_reconciled", "state.finance.cashCents")
	return Result.success(null)


static func _check_entry(entry: Variant, expected: int, path: String) -> Result:
	if typeof(entry) != TYPE_DICTIONARY:
		return Shape.bad("wrong_type", path)
	var shape := Shape.exact_keys(entry, Shape.LEDGER_KEYS, path)
	if not shape.is_ok:
		return shape
	if typeof(entry["entry"]) != TYPE_INT or entry["entry"] != expected:
		return Shape.bad("ledger_entry_not_sequential", path + ".entry")
	if not is_kind(entry["kind"]):
		return Shape.bad("invalid_ledger_kind", path + ".kind")
	if typeof(entry["amountCents"]) != TYPE_INT:
		return Shape.bad("wrong_type", path + ".amountCents")
	if not SimDate.of(entry).is_ok:
		return Shape.bad("invalid_date", path)
	return Result.success(null)


static func is_kind(v: Variant) -> bool:
	return typeof(v) == TYPE_STRING and (v as String).length() <= StableId.MAX_LENGTH and _kind_pattern.search(v) != null


## Referência de lançamento novo: investidor do catálogo, a própria equipe ou uma
## entidade de LEDGER_NAMESPACES com ID já alocado (pode não existir mais).
static func is_reference(v: Variant, s: Dictionary, index: Dictionary) -> bool:
	if typeof(v) != TYPE_STRING:
		return false
	if (index["investorIds"] as Array).has(v) or v == s["team"]["id"]:
		return true
	return Allocator.LEDGER_NAMESPACES.any(func(id_namespace: String) -> bool:
		var number := Allocator.entity_number(v, id_namespace)
		return number > 0 and number < s["nextEntitySequence"])
