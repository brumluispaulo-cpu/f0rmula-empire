extends RefCounted
## Obrigações em aberto de uma equipe (DEV-014 §4.1, §4.3 e §4.5): forma, ordem,
## somas e o que vence. Puro; não altera o que recebe.
##
## Seção: {obligations: [...], overdueSince: instante|null, noticeAt: instante|null,
## loans: [...] (loans.gd), nextMilestoneAt: instante|null (delinquency.gd)}.
## A lista não tem ordem própria: quem precisa dela ordena por `sorted`.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Delinquency := preload("res://core/domain/economy/delinquency.gd")

const NAMESPACE := "obligation"
const PENDING := "pending"
const OVERDUE := "overdue"
const NOTICE_PHASE := "notice"
const NOTICE_KEY := "notice"
const _SAFE_ID_LENGTH := len(NAMESPACE) + 1 + 18  # 18 dígitos sempre cabem em int64
const SECTION_KEYS: Array[String] = ["obligations", "overdueSince", "noticeAt", "loans", "nextMilestoneAt"]
const KEYS := {"id": TYPE_STRING, "key": TYPE_STRING, "installment": TYPE_INT, "requester": TYPE_STRING,
		"kind": TYPE_STRING, "voluntary": TYPE_BOOL, "amountCents": TYPE_INT, "dueAt": TYPE_DICTIONARY,
		"phase": TYPE_STRING, "stopsTurn": TYPE_BOOL, "status": TYPE_STRING}


static func empty_section() -> Dictionary:
	return {"obligations": [], "overdueSince": null, "noticeAt": null, "loans": [], "nextMilestoneAt": null}


# --- Somas ----------------------------------------------------------------

static func total(obligations: Array) -> Result:
	var sum := Result.success(0)
	for o: Dictionary in obligations:
		sum = Int64.add(sum.value, o["amountCents"])
		if not sum.is_ok:
			return sum
	return sum


## Caixa menos o que está em aberto com vencimento até 31/12 de `season`; as
## vencidas entram todas (DP-01, B1). Pode ser negativo.
static func free_cash(cash: int, obligations: Array, season: int) -> Result:
	var open := total(due_until_season_end(obligations, season))
	return Int64.subtract(cash, open.value) if open.is_ok else open


static func due_until_season_end(obligations: Array, season: int) -> Array:
	return obligations.filter(func(o: Dictionary) -> bool: return o["dueAt"]["season"] <= season)


static func with_status(obligations: Array, status: String) -> Array:
	return obligations.filter(func(o: Dictionary) -> bool: return o["status"] == status)


static func without(obligations: Array, removed: Array) -> Array:
	var gone := {}
	for o: Dictionary in removed:
		gone[o["id"]] = true
	return obligations.filter(func(o: Dictionary) -> bool: return not gone.has(o["id"]))


static func of_commitment(obligations: Array, requester: String, key: String) -> Array:
	return obligations.filter(func(o: Dictionary) -> bool: return o["requester"] == requester and o["key"] == key)


static func ids(obligations: Array) -> Array:
	return obligations.map(func(o: Dictionary) -> String: return o["id"])


# --- Registro ---------------------------------------------------------------

static func namespaces(count: int) -> Array:
	var out := []
	out.resize(count)
	out.fill(NAMESPACE)
	return out


## Uma obrigação pendente por parcela do pedido, já conferido, numeradas de `first`.
static func from_request(request: Dictionary, requester: String, new_ids: Array, first: int) -> Array:
	var out: Array = []
	for i in new_ids.size():
		var installment: Dictionary = request["installments"][i]
		out.append({"id": new_ids[i], "key": request["key"], "installment": first + i, "requester": requester,
				"kind": request["kind"], "voluntary": request["voluntary"], "amountCents": installment["amountCents"],
				"dueAt": installment["dueAt"].duplicate(), "phase": installment["phase"],
				"stopsTurn": installment["stopsTurn"], "status": PENDING})
	return out


# --- Ordem e vencimento -----------------------------------------------------

## Vencimento, fase e número do ID (A3), da mais antiga para a mais nova.
static func sorted(obligations: Array) -> Array:
	var out := obligations.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var order := SimInstant.compare_positions(_position(a), _position(b))
		return order < 0 or (order == 0 and number(a) < number(b)))
	return out


## Número do ID; 0 se não for `obligation:<decimal canônico>`. O caminho curto
## evita a expressão regular do alocador, que dominava a validação da seção.
static func number(obligation: Dictionary) -> int:
	var id: String = obligation["id"]
	if id.length() <= _SAFE_ID_LENGTH:
		var value := id.substr(NAMESPACE.length() + 1).to_int()
		if value > 0 and id == NAMESPACE + ":" + str(value):
			return value
	return Allocator.entity_number(id, NAMESPACE)


## Pendentes que vencem na posição, na ordem de pagamento.
static func due_at(obligations: Array, instant: Dictionary, phase: String) -> Array:
	return sorted(obligations.filter(func(o: Dictionary) -> bool:
		return o["phase"] == phase and o["status"] == PENDING and SimInstant.equals(o["dueAt"], instant)))


static func pending_at(obligations: Array, instant: Dictionary) -> Array:
	return obligations.filter(func(o: Dictionary) -> bool:
		return o["status"] == PENDING and SimInstant.equals(o["dueAt"], instant))


## Resposta de `next_due` (DEV-013 §4.3): null ou a menor posição entre as
## pendentes, o aviso de vencida e o marco do atraso; os dois últimos podem cair
## juntos (DEV-017 §4.6). Vencida nunca aparece: a posição dela já passou (B2).
static func next_due(section: Dictionary) -> Variant:
	var first := _first_pending(section["obligations"])
	var notices := _first_notices(section)
	if not notices.is_empty() and (first.is_empty()
			or SimInstant.compare_positions(SimInstant.position(notices["at"], NOTICE_PHASE), first) < 0):
		return {"at": notices["at"].duplicate(), "phase": NOTICE_PHASE, "items": notices["keys"].map(
				func(key: String) -> Dictionary: return {"key": key, "mandatory": true})}
	if first.is_empty():
		return null
	var items: Array = due_at(section["obligations"], first["instant"], first["phase"]).map(
			func(o: Dictionary) -> Dictionary: return {"key": o["id"], "mandatory": o["stopsTurn"]})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["key"] < b["key"])
	return {"at": first["instant"], "phase": first["phase"], "items": items}


## {at, keys em ordem} do marco e do aviso que vêm primeiro; {} sem nenhum.
static func _first_notices(section: Dictionary) -> Dictionary:
	var out := {}
	for pair: Array in [[Delinquency.MILESTONE_KEY, section["nextMilestoneAt"]], [NOTICE_KEY, section["noticeAt"]]]:
		if pair[1] == null:
			continue
		var order := -1 if out.is_empty() else SimInstant.compare(pair[1], out["at"])
		if order < 0:
			out = {"at": pair[1], "keys": [pair[0]]}
		elif order == 0:
			out["keys"].append(pair[0])
	return out


## Menor posição pendente; {} se não há. Só monta posições no mesmo instante.
static func _first_pending(obligations: Array) -> Dictionary:
	var first := {}
	for o: Dictionary in obligations:
		if o["status"] != PENDING:
			continue
		var order := -1 if first.is_empty() else SimInstant.compare(o["dueAt"], first["dueAt"])
		if order < 0 or (order == 0 and o["phase"] != first["phase"]
				and SimInstant.compare_positions(_position(o), _position(first)) < 0):
			first = o
	return {} if first.is_empty() else _position(first)


static func _position(obligation: Dictionary) -> Dictionary:
	return SimInstant.position(obligation["dueAt"], obligation["phase"])


# --- Validação do que foi guardado --------------------------------------------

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
