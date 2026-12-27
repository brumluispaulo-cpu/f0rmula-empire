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
## De quem é e a que se prende a despesa adiada (DEV-021C §4.3).
const _DEFERRED_REQUESTER := "people"
const _DEFERRED_KEY := "staff_contract"
const _ID_PREFIX := NAMESPACE + ":"
const _SAFE_ID_LENGTH := len(_ID_PREFIX) + 18  # 18 dígitos sempre cabem em int64
const _MAX_SORT_NUMBER := (1 << 31) - 1
const _MAX_SORT_SEASON := (1 << 12) - 1
const SECTION_KEYS: Array[String] = ["obligations", "overdueSince", "noticeAt", "loans", "nextMilestoneAt"]
const KEYS: Array[String] = ["id", "key", "installment", "requester", "kind", "voluntary", "amountCents", "dueAt", "phase",
		"stopsTurn", "status"]


static func empty_section() -> Dictionary:
	return {"obligations": [], "overdueSince": null, "noticeAt": null, "loans": [], "nextMilestoneAt": null}


# --- Somas ----------------------------------------------------------------

static func total(obligations: Array) -> Result:
	var sum := 0
	for o: Dictionary in obligations:
		var amount: int = o["amountCents"]
		if amount < 0 or sum > Int64.MAX - amount:  # o caso raro fica com a soma conferida
			var checked := Int64.add(sum, amount)
			if not checked.is_ok:
				return checked
		sum += amount
	return Result.success(sum)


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


# --- Despesa adiada por conta vencida (DEV-021C) ------------------------------

## Quando vence a despesa `kind` cobrada em `today`, se ela é adiada, ou null, se é
## à vista. Só adia a que tem `deferredPhase`, com ao menos uma conta vencida, de
## qualquer valor e idade. Cobrança e cotação usam esta mesma resposta.
static func deferred_until(kind: String, obligations: Array, today: Dictionary) -> Variant:
	if not LedgerKinds.KINDS[kind].has("deferredPhase") or Delinquency.oldest_due(obligations).is_empty():
		return null
	return next_first_day(today)


## 0h do dia 1 do mês seguinte ao de `date`; em dezembro, a da temporada seguinte.
static func next_first_day(date: Dictionary) -> Dictionary:
	if date["month"] == SimDate.MONTHS:
		return {"season": date["season"] + 1, "month": 1, "day": 1, "hour": 0}
	return {"season": date["season"], "month": date["month"] + 1, "day": 1, "hour": 0}


# --- Ordem e vencimento -----------------------------------------------------

## Vencimento, fase e número do ID (A3), da mais antiga para a mais nova.
static func sorted(obligations: Array) -> Array:
	var fast := _sorted_by_key(obligations)
	if fast.size() == obligations.size():
		return fast
	var out := obligations.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var order := SimInstant.compare_positions(_position(a), _position(b))
		return order < 0 or (order == 0 and number(a) < number(b)))
	return out


## A mesma ordem com uma chave inteira por obrigação, sem chamar um comparador
## (PERF-025): temporada (12 bits), mês, dia, hora, fase e número (31 bits). []
## se algum valor não couber ou um número se repetir: aí vale o comparador.
static func _sorted_by_key(obligations: Array) -> Array:
	var by_key := {}
	var keys := PackedInt64Array()
	keys.resize(obligations.size())
	for i in obligations.size():
		var o: Dictionary = obligations[i]
		var due: Dictionary = o["dueAt"]
		var id := number(o)
		if id < 1 or id > _MAX_SORT_NUMBER or due["season"] > _MAX_SORT_SEASON:
			return []
		var key: int = ((((due["season"] << 4 | due["month"]) << 5 | due["day"]) << 5 | due["hour"]) << 4 \
				| SimInstant.PHASES.find(o["phase"]) + 1) << 31 | id
		by_key[key] = o
		keys[i] = key
	if by_key.size() != obligations.size():
		return []
	keys.sort()
	var out: Array = []
	out.resize(keys.size())
	for i in keys.size():
		out[i] = by_key[keys[i]]
	return out


## Número do ID; 0 se não for `obligation:<decimal canônico>`. O caminho curto
## evita a expressão regular do alocador, que dominava a validação da seção.
static func number(obligation: Dictionary) -> int:
	var id: String = obligation["id"]
	if id.length() <= _SAFE_ID_LENGTH:
		var value := id.substr(len(_ID_PREFIX)).to_int()
		if value > 0 and id == _ID_PREFIX + str(value):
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
	# O que se repete é conferido uma vez (PERF-019): chaves, datas e tipos.
	var memo := {"keys": {}, "dates": {}, "kinds": _due_kinds(), "deferred": {}}
	var seen_ids := {}
	var seen_slots := {}  # requester -> key -> installment
	for i in (data["obligations"] as Array).size():
		var o: Variant = data["obligations"][i]
		var reason := _problem(o, today, next_entity, memo)
		if reason.is_empty() and _is_repeated(o, seen_ids, seen_slots):
			reason = "obligation_duplicated"
		if not reason.is_empty():
			return _bad(reason, "economy.obligations[%d]" % i)
	if not total(data["obligations"]).is_ok:
		return _bad("obligations_overflow", "economy.obligations")
	return _check_marks(data, today)


## `check_section` para uma seção que veio de `before`, já aprovada com a data
## `before_today` e o contador `before_next` (PERF-025). Se da lista só saíram
## itens, os que ficaram são os mesmos objetos: só a data de hoje pode torná-los
## inválidos. Qualquer outra mudança cai na conferência inteira. O resultado é
## sempre o de `check_section`.
static func check_change(data: Dictionary, today: Dictionary, next_entity: int, before: Dictionary, before_today: Dictionary,
		before_next: int) -> Result:
	if data.size() != SECTION_KEYS.size() or not data.has_all(SECTION_KEYS) or typeof(data["obligations"]) != TYPE_ARRAY \
			or next_entity < before_next or SimDate.is_before(today, before_today) \
			or removed_since(data["obligations"], before["obligations"]) == null:
		return check_section(data, today, next_entity)
	if not SimDate.equals(today, before_today):
		for o: Dictionary in data["obligations"]:
			if o["status"] == PENDING and SimDate.is_before(o["dueAt"], today):
				return check_section(data, today, next_entity)  # é quem dá o erro
	return _check_marks(data, today)


## O que saiu de `before`, se `obligations` é `before` sem alguns itens: os mesmos
## objetos, na mesma ordem. null se entrou, mudou ou trocou de lugar algum.
static func removed_since(obligations: Array, before: Array) -> Variant:
	var out: Array = []
	if is_same(obligations, before):
		return out
	if obligations.size() > before.size():
		return null
	var at := 0
	for o: Variant in obligations:
		while at < before.size() and not is_same(before[at], o):
			out.append(before[at])
			at += 1
		if at == before.size():
			return null
		at += 1
	out.append_array(before.slice(at))
	return out


## Tipos de despesa da tabela do razão, os que `LedgerKinds.resolve` aceita, com a
## fase que têm como obrigação.
static func _due_kinds() -> Dictionary:
	var out := {}
	for kind: String in LedgerKinds.KINDS:
		if LedgerKinds.resolve(kind, LedgerKinds.EXPENSE).is_ok:
			var row: Dictionary = LedgerKinds.KINDS[kind]
			out[kind] = row.merged({"phase": row["deferredPhase"]}, true) if row.has("deferredPhase") else row
	return out


## ID já visto, ou a mesma parcela do mesmo compromisso. Anota `o` nos dois.
static func _is_repeated(o: Dictionary, ids_seen: Dictionary, slots_seen: Dictionary) -> bool:
	var by_key: Dictionary = slots_seen.get_or_add(o["requester"], {})
	var installments: Dictionary = by_key.get_or_add(o["key"], {})
	if ids_seen.has(o["id"]) or installments.has(o["installment"]):
		return true
	ids_seen[o["id"]] = true
	installments[o["installment"]] = true
	return false


static func _problem(o: Variant, today: Dictionary, next_entity: int, memo: Dictionary) -> String:
	if typeof(o) != TYPE_DICTIONARY or not _has_shape(o):
		return "obligation_shape"
	var id_number := number(o)
	if id_number < 1 or id_number >= next_entity:
		return "obligation_id_invalid"
	var keys: Dictionary = memo["keys"]
	if not _is_key(o["key"], keys) or not _is_key(o["requester"], keys) or o["installment"] < 0:
		return "obligation_identity_invalid"
	var kind: Variant = memo["kinds"].get(o["kind"])
	if kind == null:
		return "obligation_kind_invalid"
	if o["phase"] != kind["phase"] or o["phase"].is_empty():
		return "obligation_phase_invalid"
	var deferred: bool = kind.has("deferredPhase")
	if deferred:
		if not _is_deferred(o, next_entity, memo["deferred"]):
			return "obligation_deferred_invalid"
	elif not o["voluntary"] and not kind["canBeMandatory"]:
		return "obligation_cannot_be_mandatory"
	if o["amountCents"] <= 0:
		return "obligation_amount_invalid"
	var order: Variant = _order_of(o["dueAt"], today, memo["dates"])
	if order == null or (deferred and (o["dueAt"]["day"] != 1 or o["dueAt"]["hour"] != 0)):
		return "obligation_due_invalid"
	# Pendente no passado travaria o calendário (`due_in_past`); vencida no futuro não existe.
	if not (o["status"] == PENDING and order >= 0) and not (o["status"] == OVERDUE and order <= 0):
		return "obligation_status_invalid"
	if deferred and order > 0 and not SimInstant.equals(o["dueAt"], next_first_day(today)):
		return "obligation_status_invalid"  # adiada, vence sempre no próximo dia 1
	return ""


## Obrigatória, do `people`, de um contrato já numerado e uma só por contrato, que
## fica anotado em `seen` (DEV-021C §4.6).
static func _is_deferred(o: Dictionary, next_entity: int, seen: Dictionary) -> bool:
	var contract := Allocator.entity_number(o["key"], _DEFERRED_KEY)
	if o["voluntary"] or o["stopsTurn"] or o["requester"] != _DEFERRED_REQUESTER or contract < 1 or contract >= next_entity \
			or seen.has(contract):
		return false
	seen[contract] = true
	return true


## Escrito campo a campo: um laço sobre uma tabela de tipos custa o dobro, e era o
## maior custo da conferência (PERF-019).
static func _has_shape(o: Dictionary) -> bool:
	return o.size() == KEYS.size() and o.has_all(KEYS) and o["id"] is String and o["key"] is String \
			and o["installment"] is int and o["requester"] is String and o["kind"] is String and o["voluntary"] is bool \
			and o["amountCents"] is int and o["dueAt"] is Dictionary and o["phase"] is String and o["stopsTurn"] is bool \
			and o["status"] is String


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
## `known` só guarda instante válido, de inteiros: na 4.7.2 `1` e `1.0` são chaves
## diferentes, e a data com decimal nunca encontra a outra (PERF-019 T02).
static func _order_of(due: Dictionary, today: Dictionary, known: Dictionary) -> Variant:
	var order: Variant = known.get(due)
	if order == null and SimInstant.validate(due).is_ok:
		order = SimDate.compare(due, today)
		known[due] = order
	return order


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})
