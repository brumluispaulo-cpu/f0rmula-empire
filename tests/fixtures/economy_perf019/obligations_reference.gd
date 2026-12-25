extends RefCounted
## FIXTURE DE TESTE (PERF-019) — cópia congelada da conferência das obrigações da
## `main` em f20d720, antes da otimização. Só a referência de
## test_perf019_t02_obligations_check.gd; não acompanha mudanças do domínio.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")

const NAMESPACE := "obligation"
const PENDING := "pending"
const OVERDUE := "overdue"
const _SAFE_ID_LENGTH := len(NAMESPACE) + 1 + 18  # 18 dígitos sempre cabem em int64
const SECTION_KEYS: Array[String] = ["obligations", "overdueSince", "noticeAt", "loans", "nextMilestoneAt"]
const KEYS := {"id": TYPE_STRING, "key": TYPE_STRING, "installment": TYPE_INT, "requester": TYPE_STRING,
		"kind": TYPE_STRING, "voluntary": TYPE_BOOL, "amountCents": TYPE_INT, "dueAt": TYPE_DICTIONARY,
		"phase": TYPE_STRING, "stopsTurn": TYPE_BOOL, "status": TYPE_STRING}


static func total(obligations: Array) -> Result:
	var sum := Result.success(0)
	for o: Dictionary in obligations:
		sum = Int64.add(sum.value, o["amountCents"])
		if not sum.is_ok:
			return sum
	return sum


static func with_status(obligations: Array, status: String) -> Array:
	return obligations.filter(func(o: Dictionary) -> bool: return o["status"] == status)


## Número do ID; 0 se não for `obligation:<decimal canônico>`. O caminho curto
## evita a expressão regular do alocador, que dominava a validação da seção.
static func number(obligation: Dictionary) -> int:
	var id: String = obligation["id"]
	if id.length() <= _SAFE_ID_LENGTH:
		var value := id.substr(NAMESPACE.length() + 1).to_int()
		if value > 0 and id == NAMESPACE + ":" + str(value):
			return value
	return Allocator.entity_number(id, NAMESPACE)


## Obrigações e avisos; empréstimos e marco têm conferência própria. `today` é a data da carreira e `next_entity` o contador de
## IDs: o save não informa a hora aqui (W2).
static func check_section(data: Dictionary, today: Dictionary, next_entity: int) -> Result:
	if data.size() != SECTION_KEYS.size() or not data.has_all(SECTION_KEYS) or typeof(data["obligations"]) != TYPE_ARRAY:
		return _bad("economy_section_shape", "economy")
	var seen := {}
	var memo := {"keys": {}, "dates": {}}  # chaves e datas se repetem muito: cada uma é conferida uma vez
	for i in (data["obligations"] as Array).size():
		var o: Variant = data["obligations"][i]
		var reason := _problem(o, today, next_entity, memo)
		if reason.is_empty():
			for unique: String in [o["id"], "%s|%s|%d" % [o["requester"], o["key"], o["installment"]]]:  # "|" não existe em StableId
				if seen.has(unique):
					reason = "obligation_duplicated"
				seen[unique] = true
		if not reason.is_empty():
			return _bad(reason, "economy.obligations[%d]" % i)
	if not total(data["obligations"]).is_ok:
		return _bad("obligations_overflow", "economy.obligations")
	return _check_marks(data, today)


static func _problem(o: Variant, today: Dictionary, next_entity: int, memo: Dictionary) -> String:
	if typeof(o) != TYPE_DICTIONARY or o.size() != KEYS.size():
		return "obligation_shape"
	for key: String in KEYS:
		if not o.has(key) or typeof(o[key]) != KEYS[key]:
			return "obligation_shape"
	var id_number := number(o)
	if id_number < 1 or id_number >= next_entity:
		return "obligation_id_invalid"
	if not _is_key(o["key"], memo["keys"]) or not _is_key(o["requester"], memo["keys"]) or o["installment"] < 0:
		return "obligation_identity_invalid"
	var kind := LedgerKinds.resolve(o["kind"], LedgerKinds.EXPENSE)
	if not kind.is_ok:
		return "obligation_kind_invalid"
	if o["phase"] != kind.value["phase"] or o["phase"].is_empty():
		return "obligation_phase_invalid"
	if not o["voluntary"] and not kind.value["canBeMandatory"]:
		return "obligation_cannot_be_mandatory"
	if o["amountCents"] <= 0:
		return "obligation_amount_invalid"
	var order: Variant = _order_of(o["dueAt"], today, memo["dates"])
	if order == null:
		return "obligation_due_invalid"
	# Pendente no passado travaria o calendário (`due_in_past`); vencida no futuro não existe.
	if not (o["status"] == PENDING and order >= 0) and not (o["status"] == OVERDUE and order <= 0):
		return "obligation_status_invalid"
	return ""


static func _check_marks(data: Dictionary, today: Dictionary) -> Result:
	var since: Variant = data["overdueSince"]
	var overdue := with_status(data["obligations"], OVERDUE)
	if overdue.is_empty() != (since == null):
		return _bad("overdue_since_incoherent", "economy.overdueSince")
	if since != null and (not SimInstant.validate(since).is_ok
			or overdue.any(func(o: Dictionary) -> bool: return SimInstant.is_before(o["dueAt"], since))):
		return _bad("overdue_since_incoherent", "economy.overdueSince")
	var notice: Variant = data["noticeAt"]
	if notice != null and (not SimInstant.validate(notice).is_ok or SimDate.is_before(notice, today)):
		return _bad("notice_at_invalid", "economy.noticeAt")
	return Result.success(null)


static func _is_key(v: String, known: Dictionary) -> bool:
	if not known.has(v):
		known[v] = StableId.is_valid(v)
	return known[v]


## Ordem da data do instante em relação a hoje; null se o instante é inválido.
## Só instante de inteiros vira chave: `1` e `1.0` são a mesma chave.
static func _order_of(due: Dictionary, today: Dictionary, known: Dictionary) -> Variant:
	for value: Variant in due.values():
		if typeof(value) != TYPE_INT:
			return null
	if not known.has(due):
		known[due] = SimDate.compare(due, today) if SimInstant.validate(due).is_ok else null
	return known[due]


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})
