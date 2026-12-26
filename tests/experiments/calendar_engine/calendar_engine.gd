extends RefCounted
## Agenda ordenada com cursor. A transação copia somente o estado de trabalho
## limitado e acrescenta o journal depois do sucesso, sem copiar seu prefixo.

const Date := preload("res://tests/experiments/calendar_engine/calendar_date.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Result := preload("res://core/contracts/result.gd")
const SCHEMA := 1
const MAX_EVENTS := 300_000
const MAX_ACTIVITIES := 25_000
const MAX_OBLIGATIONS := 1024
const LIMIT_SAME_SECOND := 2048
const MAX_HISTORY := MAX_EVENTS * 4
const YEAR_STEPS := ["classificacao_anual", "premiacoes", "multas", "bonus", "envelhecimento", "transicoes", "contratos", "abertura"]
const KINDS := {
	"conclusao": 10, "vencimento": 20, "quitacao": 21, "recuperacao": 22,
	"classificacao_anual": 30, "premiacoes": 31, "multas": 32, "bonus": 33,
	"envelhecimento": 34, "transicoes": 35, "contratos": 36, "abertura": 37,
	"anuncio": 40, "regulamento": 41, "folha": 50, "rivais": 51, "automatico": 60,
	"falha_teste": 61, "ciclo_teste": 62, "preparacao": 100, "treino_1": 101,
	"treino_2": 102, "quali": 103, "corrida": 104, "gate": 110, "gate_anual": 111,
}
const SPORTS := ["preparacao", "treino_1", "treino_2", "quali", "corrida"]
const ACTIVITY_KINDS := ["obra", "fabricacao", "pesquisa", "montagem", "manutencao", "estudo", "contrato", "teste"]

var now := 0
var active_category := 1
var phase := "pre_inicio"
var _gate := {}
var _queue: Array[Dictionary] = []
var _cursor := 0
var _frontier := {}
var _frontier_count := 0
var _ids: Dictionary = {}
var _activities: Dictionary = {}
var _active_resources: Dictionary = {}
var _obligations: Dictionary = {}
var _history: Array = []
var _signals: Array = []


static func event(id: String, at: int, kind: String, data: Dictionary = {}) -> Dictionary:
	return {"id": id, "at": at, "kind": kind, "data": data}


static func precedes(a: Dictionary, b: Dictionary) -> bool:
	if a["at"] != b["at"]:
		return a["at"] < b["at"]
	if KINDS[a["kind"]] != KINDS[b["kind"]]:
		return KINDS[a["kind"]] < KINDS[b["kind"]]
	return a["id"] < b["id"]


static func _invalid(reason: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason})


static func _identifier(value: Variant) -> bool:
	return typeof(value) == TYPE_STRING and not value.is_empty() and value.length() <= 112


static func _reference_data(kind: String, data: Dictionary) -> bool:
	match kind:
		"conclusao":
			return data.size() == 1 and _identifier(data.get("activity"))
		"vencimento", "quitacao", "recuperacao":
			return data.size() == 1 and _identifier(data.get("obligation"))
		"preparacao", "treino_1", "treino_2", "quali", "corrida":
			var duration: Variant = data.get("duration")
			return data.size() == 4 and typeof(data.get("category")) == TYPE_INT and data["category"] in [1, 2, 3] \
				and typeof(duration) == TYPE_INT and duration >= 0 and duration <= Date.DAY \
				and (duration == 0 if kind == "preparacao" else duration > 0) \
				and typeof(data.get("gp")) == TYPE_INT and data["gp"] in range(1, 25) \
				and typeof(data.get("track")) == TYPE_INT and data["track"] in range(1, 49)
		_:
			return data.is_empty()


static func valid_event(row: Variant) -> bool:
	if typeof(row) != TYPE_DICTIONARY or row.size() != 4 or not _string_keys(row) or not _identifier(row.get("id")) \
			or typeof(row.get("kind")) != TYPE_STRING or not KINDS.has(row["kind"]) \
			or typeof(row.get("at")) != TYPE_INT or row["at"] < 0 or typeof(row.get("data")) != TYPE_DICTIONARY:
		return false
	return _string_keys(row["data"]) and _reference_data(row["kind"], row["data"])


func add_events(rows: Array) -> Result:
	return _add_events(rows, {})


func _add_events(input: Array, new_activities: Dictionary) -> Result:
	if input.is_empty():
		return Result.success()
	if input.size() > MAX_EVENTS - _ids.size():
		return _invalid("capacidade_eventos")
	var rows := input.duplicate()
	var pending: Array[Dictionary] = _queue.slice(_cursor)
	var recoveries := {}
	for row in pending:
		if row["kind"] == "recuperacao":
			recoveries[[row["data"]["obligation"], row["at"]]] = true
	for row in input:
		if not valid_event(row):
			return _invalid("evento_invalido")
		if row["kind"] in SPORTS and not Int64.add(row["at"], row["data"]["duration"]).is_ok:
			return Result.failure(Result.OVERFLOW)
		if row["kind"] == "recuperacao":
			recoveries[[row["data"]["obligation"], row["at"]]] = true
	for row in input:
		if row["kind"] == "vencimento":
			var deadline := Int64.add(row["at"], 90 * Date.DAY)
			if not deadline.is_ok:
				return deadline
			if not recoveries.has([row["data"]["obligation"], deadline.value]):
				rows.append(event("prazo/" + row["id"], deadline.value, "recuperacao", row["data"]))
	if rows.size() > MAX_EVENTS - _ids.size():
		return _invalid("capacidade_eventos")
	var added := {}
	for row in rows:
		if not valid_event(row) or _ids.has(row["id"]) or added.has(row["id"]):
			return _invalid("evento_invalido_ou_duplicado")
		if row["kind"] == "conclusao" and not new_activities.has(row["data"]["activity"]):
			return _invalid("atividade_inexistente")
		added[row["id"]] = true
		pending.append(row.duplicate(true))
	pending.sort_custom(precedes)
	var projected := _activities.duplicate() if not new_activities.is_empty() else _activities
	if not new_activities.is_empty():
		projected.merge(new_activities)
	var checked := _validate_pending(pending, now, _frontier, _frontier_count, _obligations,
		projected, _active_resources.size() + new_activities.size(), active_category, _locked_session_end())
	if not checked.is_ok:
		return checked
	_queue = pending
	_cursor = 0
	_ids.merge(added)
	return Result.success()


func start_calendar(category: Variant) -> Result:
	if _history.size() >= MAX_HISTORY or phase != "pre_inicio" or typeof(category) != TYPE_INT or category not in [1, 2, 3]:
		return _invalid("inicio_invalido")
	active_category = category
	_history.append(["calendario", 0, category])
	phase = "gerenciamento"
	return Result.success()


func start_activity(id: String, kind: String, resource: String, duration: Variant) -> Result:
	if _history.size() >= MAX_HISTORY or not _identifier(id) or not _identifier(resource) or kind not in ACTIVITY_KINDS \
			or typeof(duration) != TYPE_INT or duration <= 0 or _activities.has(id) \
			or _activities.size() >= MAX_ACTIVITIES or _active_resources.has(resource) \
			or (phase != "gerenciamento" and not (phase == "pre_inicio" and kind == "montagem")):
		return _invalid("atividade_invalida_ou_recurso_ocupado")
	var end := Int64.add(now, duration)
	if not end.is_ok:
		return end
	var activity := {"kind": kind, "resource": resource, "start": now, "end": end.value,
		"status": "ativa", "stopped": -1}
	var inserted := _add_events([event("fim/" + id, end.value, "conclusao", {"activity": id})], {id: activity})
	if not inserted.is_ok:
		return inserted
	_activities[id] = activity
	_active_resources[resource] = id
	_history.append(["inicio", now, id, kind, resource, end.value])
	return Result.success()


func cancel_activity(id: String) -> Result:
	if _history.size() >= MAX_HISTORY or phase != "gerenciamento" or not _activities.has(id) or _activities[id]["status"] != "ativa":
		return _invalid("cancelamento_invalido")
	var activity: Dictionary = _activities[id]
	var pending: Array[Dictionary] = _queue.slice(_cursor)
	pending = pending.filter(func(row: Dictionary) -> bool: return row["id"] != "fim/" + id)
	_queue = pending
	_cursor = 0
	activity["status"] = "cancelada"
	activity["stopped"] = now
	_active_resources.erase(activity["resource"])
	_history.append(["cancelamento", now, id])
	return Result.success()


func progress(id: String) -> int:
	if not _activities.has(id):
		return -1
	var row: Dictionary = _activities[id]
	var stop: int = now if row["stopped"] == -1 else row["stopped"]
	return clampi(stop, row["start"], row["end"]) - row["start"]


func current_gate() -> Dictionary:
	return _gate.duplicate(true)


func manual_save_allowed() -> bool:
	return phase != "sessao" and phase != "pausada"


func advance_turn() -> Result:
	return advance_interval(Date.TURN)


func advance_interval(duration: Variant) -> Result:
	if phase != "gerenciamento" or typeof(duration) != TYPE_INT or duration < 0 or duration > Date.TURN:
		return _invalid("avanco_invalido")
	var limit := Int64.add(now, duration)
	if not limit.is_ok:
		return limit
	return _step(limit.value, false)


func resolve_gate(id: String) -> Result:
	if _history.size() >= MAX_HISTORY or phase != "gate" or _gate["id"] != id:
		return _invalid("gate_invalido")
	var duration: int = _gate["data"].get("duration", 0)
	if duration > 0:
		var end := Int64.add(now, duration)
		if not end.is_ok:
			return end
		var index := _cursor
		while index < _queue.size() and _queue[index]["at"] < end.value:
			if _is_gate(_queue[index], active_category):
				return _invalid("gate_incompativel_com_sessao")
			index += 1
	_history.append(["confirmacao", now, id])
	if _gate["data"].get("duration", 0) > 0:
		phase = "sessao"
	else:
		phase = "gerenciamento"
		_gate = {}
	return Result.success()


func pause_session() -> Result:
	if _history.size() >= MAX_HISTORY or phase != "sessao":
		return _invalid("sessao_invalida")
	phase = "pausada"
	_history.append(["pausa", now, _gate["id"]])
	return Result.success()


func resume_session() -> Result:
	if _history.size() >= MAX_HISTORY or phase != "pausada":
		return _invalid("sessao_invalida")
	phase = "sessao"
	_history.append(["retomada", now, _gate["id"]])
	return Result.success()


func finish_session(duration: Variant) -> Result:
	if phase != "sessao" or typeof(duration) != TYPE_INT or duration != _gate["data"]["duration"]:
		return _invalid("duracao_ou_sessao_invalida")
	var end := Int64.add(now, duration)
	if not end.is_ok:
		return end
	return _step(end.value, true)


static func _is_gate(row: Dictionary, category: int) -> bool:
	return row["kind"] in ["gate", "gate_anual"] \
		or (row["kind"] in SPORTS and row["data"]["category"] == category)


func _locked_session_end() -> int:
	return now + int(_gate["data"]["duration"]) if phase in ["sessao", "pausada"] else -1


func _step(limit: int, sport: bool) -> Result:
	var cursor := _cursor
	var staged: Array = []
	var changed_activities := {}
	var obligations := _obligations.duplicate(true)
	var next_gate := {}
	var reached := limit
	var prev: int = _frontier.get("at", -1)
	var count := _frontier_count
	var rescheduled := {}
	while cursor < _queue.size():
		var row := _queue[cursor]
		if row["at"] > limit:
			break
		var blocked := _is_gate(row, active_category)
		if blocked and sport:
			if row["at"] == limit:
				break
			return _invalid("gate_incompativel_com_sessao")
		count = count + 1 if row["at"] == prev else 1
		prev = row["at"]
		if count > LIMIT_SAME_SECOND:
			return _invalid("ciclo_ou_limite_mesmo_instante")
		if row["kind"] == "ciclo_teste":
			# Callback sintético devolve o mesmo evento, sem sair da transação.
			if rescheduled.has(row["id"]):
				return _invalid("ciclo_de_reagendamento")
			rescheduled[row["id"]] = true
			continue
		if row["kind"] == "falha_teste":
			return Result.failure(Result.INTERNAL_ERROR, {"reason": "callback_fixture"})
		var kind: String = row["kind"]
		var data: Dictionary = row["data"]
		match kind:
			"conclusao":
				var id: String = data["activity"]
				if not _activities.has(id) or _activities[id]["status"] != "ativa":
					return _invalid("conclusao_inconsistente")
				changed_activities[id] = row["at"]
			"vencimento", "quitacao", "recuperacao":
				var transition := _apply_debt(obligations, row)
				if not transition.is_ok:
					return transition
				if transition.value:
					staged.append(["supervisao", row["at"], data["obligation"]])
		staged.append(["evento", row["at"], row])
		cursor += 1
		if blocked:
			next_gate = row
			reached = row["at"]
			break
	if _history.size() + staged.size() + int(sport) > MAX_HISTORY:
		return _invalid("capacidade_historico")
	for id in changed_activities:
		var activity: Dictionary = _activities[id]
		activity["status"] = "concluida"
		activity["stopped"] = changed_activities[id]
		_active_resources.erase(activity["resource"])
	_obligations = obligations
	if cursor > _cursor:
		_frontier = _queue[cursor - 1]
		_frontier_count = count
	_cursor = cursor
	now = reached
	_history.append_array(staged)
	if sport:
		_history.append(["fim_sessao", now, _gate["id"]])
		if _gate["kind"] == "corrida":
			_signals.append(["autosave", now, _gate["id"]])
	phase = "gerenciamento" if next_gate.is_empty() else "gate"
	_gate = next_gate
	return Result.success(now)


func snapshot() -> Dictionary:
	return {"schema": SCHEMA, "season": Date.decode(now).value[0], "now": now, "phase": phase,
		"category": active_category, "gate": _gate.duplicate(true), "queue": _queue.slice(_cursor).duplicate(true),
		"activities": _activities.duplicate(true), "obligations": _obligations.duplicate(true),
		"history": _history.duplicate(true), "signals": _signals.duplicate(true), "sequence": _history.size()}


func restore(external: Variant) -> Result:
	if typeof(external) != TYPE_DICTIONARY or external.size() != 12 or not _string_keys(external):
		return _invalid("snapshot_formato")
	var state: Dictionary = external
	for key in ["schema", "season", "now", "category", "sequence"]:
		if typeof(state.get(key)) != TYPE_INT:
			return _invalid("snapshot_tipo")
	for key in ["gate", "activities", "obligations"]:
		if typeof(state.get(key)) != TYPE_DICTIONARY:
			return _invalid("snapshot_tipo")
	for key in ["queue", "history", "signals"]:
		if typeof(state.get(key)) != TYPE_ARRAY:
			return _invalid("snapshot_tipo")
	if typeof(state.get("phase")) != TYPE_STRING or not state["phase"] in ["pre_inicio", "gerenciamento", "gate", "sessao", "pausada"] \
			or state["schema"] != SCHEMA or state["category"] not in [1, 2, 3] or state["now"] < 0 \
			or state["season"] != Date.decode(state["now"]).value[0] \
			or state["sequence"] != state["history"].size() or state["sequence"] > MAX_HISTORY \
			or state["queue"].size() > MAX_EVENTS or state["activities"].size() > MAX_ACTIVITIES \
			or state["obligations"].size() > MAX_OBLIGATIONS or state["signals"].size() > MAX_EVENTS:
		return _invalid("snapshot_limite_ou_versao")
	# A profundidade é fixa e as coleções externas já têm limites. Um ciclo
	# chega ao limite sem ser comparado ou copiado recursivamente.
	if not _plain_record(state["gate"], 2):
		return _invalid("snapshot_dados")
	for map_key in ["activities", "obligations"]:
		if not _string_keys(state[map_key]):
			return _invalid("snapshot_dados")
		for record in state[map_key].values():
			if not _plain_record(record, 1):
				return _invalid("snapshot_dados")
	for section in ["queue", "history", "signals"]:
		for record in state[section]:
			if not _plain_record(record, 3):
				return _invalid("snapshot_dados")
	var rebuilt := _validate_journal(state)
	if not rebuilt.is_ok:
		return rebuilt
	var rec: Dictionary = rebuilt.value
	if rec["ids"].size() + state["queue"].size() > MAX_EVENTS:
		return _invalid("snapshot_capacidade_eventos")
	for row in state["queue"]:
		if not valid_event(row) or rec["ids"].has(row["id"]):
			return _invalid("snapshot_evento_ou_id")
		rec["ids"][row["id"]] = true
	var checked_queue := _validate_pending(state["queue"], state["now"], rec["last"], rec["count"],
		rec["obligations"], rec["activities"], rec["resources"].size(), state["category"], rec["session_end"])
	if not checked_queue.is_ok:
		return checked_queue
	var copy := state.duplicate(true)
	now = copy["now"]
	active_category = copy["category"]
	phase = copy["phase"]
	_gate = copy["gate"]
	_history = copy["history"]
	_signals = copy["signals"]
	_activities = copy["activities"]
	_active_resources = rec["resources"]
	_obligations = copy["obligations"]
	_queue.assign(copy["queue"])
	_ids = rec["ids"]
	_frontier = rec["last"].duplicate(true)
	_frontier_count = rec["count"]
	_cursor = 0
	return Result.success()


func _validate_journal(state: Dictionary) -> Result:
	var ids := {}
	var activities := {}
	var resources := {}
	var obligations := {}
	var autosaves := []
	var role := "pre_inicio"
	var current_gate := {}
	var prior := 0
	var pending_supervision := ""
	var last_event := {}
	var count := 0
	var session_end := -1
	var session_work := false
	for entry in state["history"]:
		if typeof(entry) != TYPE_ARRAY or entry.size() < 3 or typeof(entry[0]) != TYPE_STRING \
				or typeof(entry[1]) != TYPE_INT or entry[1] < prior or entry[1] > state["now"]:
			return _invalid("snapshot_historico")
		prior = entry[1]
		if not pending_supervision.is_empty() and (entry[0] != "evento" or typeof(entry[2]) != TYPE_DICTIONARY \
				or entry[2].get("kind") != "recuperacao"):
			return _invalid("snapshot_supervisao")
		match entry[0]:
			"calendario":
				if entry.size() != 3 or role != "pre_inicio" or prior != 0 or typeof(entry[2]) != TYPE_INT or entry[2] != state["category"]:
					return _invalid("snapshot_calendario")
				role = "gerenciamento"
			"inicio":
				if entry.size() != 6 or not _identifier(entry[2]) or typeof(entry[3]) != TYPE_STRING or entry[3] not in ACTIVITY_KINDS \
						or not _identifier(entry[4]) or typeof(entry[5]) != TYPE_INT or entry[5] <= prior \
						or activities.has(entry[2]) or resources.has(entry[4]) or activities.size() >= MAX_ACTIVITIES \
						or ids.has("fim/" + entry[2]) or not _identifier("fim/" + entry[2]) \
						or (role != "gerenciamento" and not (role == "pre_inicio" and entry[3] == "montagem" and prior == 0)):
					return _invalid("snapshot_inicio")
				activities[entry[2]] = {"kind": entry[3], "resource": entry[4], "start": prior,
					"end": entry[5], "status": "ativa", "stopped": -1}
				resources[entry[4]] = entry[2]
			"cancelamento":
				if entry.size() != 3 or not _identifier(entry[2]) or not activities.has(entry[2]) \
						or role != "gerenciamento" or ids.has("fim/" + entry[2]):
					return _invalid("snapshot_cancelamento")
				var activity: Dictionary = activities[entry[2]]
				if activity["status"] != "ativa" or prior >= activity["end"]:
					return _invalid("snapshot_cancelamento")
				activity["status"] = "cancelada"
				activity["stopped"] = prior
				resources.erase(activity["resource"])
				ids["fim/" + entry[2]] = true
			"supervisao":
				if entry.size() != 3 or not _identifier(entry[2]) or not obligations.has(entry[2]) \
						or obligations[entry[2]]["paid"]:
					return _invalid("snapshot_supervisao")
				pending_supervision = entry[2]
			"evento":
				if entry.size() != 3 or not valid_event(entry[2]) or entry[2]["at"] != prior \
						or ids.has(entry[2]["id"]) or role in ["pre_inicio", "gate", "pausada"] \
						or (role == "sessao" and prior > session_end):
					return _invalid("snapshot_evento")
				session_work = session_work or role == "sessao"
				var row: Dictionary = entry[2]
				var kind: String = row["kind"]
				var data: Dictionary = row["data"]
				if (not last_event.is_empty() and not precedes(last_event, row)) or kind in ["falha_teste", "ciclo_teste"]:
					return _invalid("snapshot_ordem_eventos")
				if kind in SPORTS and not Int64.add(prior, data["duration"]).is_ok:
					return _invalid("snapshot_overflow_esportivo")
				count = count + 1 if last_event.get("at") == prior else 1
				if count > LIMIT_SAME_SECOND:
					return _invalid("snapshot_limite_mesmo_instante")
				last_event = row
				ids[row["id"]] = true
				if kind == "conclusao":
					var id: String = data["activity"]
					var activity: Dictionary = activities.get(id, {})
					if activity.get("status") != "ativa" or activity["end"] != prior or row["id"] != "fim/" + id:
						return _invalid("snapshot_conclusao")
					activity["status"] = "concluida"
					activity["stopped"] = prior
					resources.erase(activity["resource"])
				elif kind in ["vencimento", "quitacao", "recuperacao"]:
					var transition := _apply_debt(obligations, row)
					if not transition.is_ok or (kind == "recuperacao" and
							pending_supervision != (data["obligation"] if transition.value else "")):
						return _invalid("snapshot_transicao_obrigacao")
					pending_supervision = ""
				if _is_gate(row, state["category"]):
					if role != "gerenciamento":
						return _invalid("snapshot_gate")
					role = "gate"
					current_gate = row
					session_end = prior + int(data.get("duration", 0))
			"confirmacao", "pausa", "retomada", "fim_sessao":
				if entry.size() != 3 or not _identifier(entry[2]) or current_gate.get("id") != entry[2]:
					return _invalid("snapshot_comando")
				var duration: int = current_gate["data"].get("duration", 0)
				if entry[0] == "fim_sessao":
					if role != "sessao" or prior != session_end:
						return _invalid("snapshot_fim")
					if current_gate["kind"] == "corrida":
						autosaves.append(["autosave", prior, entry[2]])
					current_gate = {}
					session_work = false
					role = "gerenciamento"
				else:
					var needed: String = {"confirmacao": "gate", "pausa": "sessao", "retomada": "pausada"}[entry[0]]
					if session_work or role != needed or prior != current_gate["at"]:
						return _invalid("snapshot_comando")
					role = "pausada" if entry[0] == "pausa" else ("sessao" if duration > 0 else "gerenciamento")
					if role == "gerenciamento":
						current_gate = {}
			_:
				return _invalid("snapshot_registro")
	if session_work or not pending_supervision.is_empty() or role != state.get("phase") or not _same_plain(current_gate, state["gate"]) \
			or not _same_plain(activities, state["activities"]) or not _same_plain(obligations, state["obligations"]) \
			or not _same_plain(autosaves, state["signals"]) \
			or (role == "pre_inicio" and (state["now"] != 0 or state["category"] != 1)) \
			or (not current_gate.is_empty() and current_gate["at"] != state["now"]):
		return _invalid("snapshot_estado_divergente")
	return Result.success({"ids": ids, "resources": resources, "activities": activities,
		"obligations": obligations, "last": last_event, "count": count,
		"session_end": session_end if role in ["sessao", "pausada"] else -1})


static func _validate_pending(rows: Array, instant: int, previous: Dictionary, count: int,
		obligations: Dictionary, activities: Dictionary, active_count: int, category: int,
		session_end: int) -> Result:
	var bills := obligations.duplicate(true)
	var ends := {}
	for row in rows:
		var at: int = row["at"]
		if at < instant or (not previous.is_empty() and not precedes(previous, row)):
			return _invalid("evento_passado_ou_fora_de_ordem")
		count = count + 1 if previous.get("at") == at else 1
		if count > LIMIT_SAME_SECOND:
			return _invalid("limite_mesmo_instante")
		previous = row
		var kind: String = row["kind"]
		if at < session_end and _is_gate(row, category):
			return _invalid("gate_incompativel_com_sessao")
		if kind in SPORTS and not Int64.add(at, row["data"]["duration"]).is_ok:
			return Result.failure(Result.OVERFLOW)
		match kind:
			"vencimento", "quitacao", "recuperacao":
				var transition := _apply_debt(bills, row)
				if not transition.is_ok:
					return transition
			"conclusao":
				var id: String = row["data"]["activity"]
				var activity: Dictionary = activities.get(id, {})
				if activity.get("status") != "ativa" or activity["end"] != at or row["id"] != "fim/" + id or ends.has(id):
					return _invalid("snapshot_conclusao")
				ends[id] = true
	for debt in bills.values():
		if not debt["expired"]:
			return _invalid("obrigacao_sem_prazo")
	if ends.size() != active_count:
		return _invalid("atividade_sem_conclusao")
	return Result.success()


static func _apply_debt(bills: Dictionary, row: Dictionary) -> Result:
	var key: String = row["data"]["obligation"]
	var debt: Dictionary = bills.get(key, {})
	var at: int = row["at"]
	match row["kind"]:
		"vencimento":
			if not debt.is_empty() or bills.size() >= MAX_OBLIGATIONS:
				return _invalid("limite_ou_duplicidade_de_obrigacoes")
			bills[key] = {"due": at, "paid": false, "expired": false}
		"quitacao":
			if debt.is_empty() or debt["paid"]:
				return _invalid("quitacao_inconsistente")
			if debt["expired"]:
				bills.erase(key)
			else:
				debt["paid"] = true
		"recuperacao":
			if debt.is_empty() or debt["expired"] or at - int(debt["due"]) != 90 * Date.DAY:
				return _invalid("prazo_recuperacao")
			if debt["paid"]:
				bills.erase(key)
			else:
				debt["expired"] = true
				return Result.success(true)
	return Result.success(false)


static func _string_keys(record: Dictionary) -> bool:
	for key in record:
		if typeof(key) != TYPE_STRING or key.length() > 112:
			return false
	return true


static func _plain_record(value: Variant, depth: int) -> bool:
	match typeof(value):
		TYPE_STRING:
			return value.length() <= 112
		TYPE_BOOL, TYPE_INT:
			return true
		TYPE_ARRAY:
			if depth == 0 or value.size() > 12:
				return false
			for item in value:
				if not _plain_record(item, depth - 1):
					return false
		TYPE_DICTIONARY:
			if depth == 0 or value.size() > 12 or not _string_keys(value):
				return false
			for item in value.values():
				if not _plain_record(item, depth - 1):
					return false
		_:
			return false
	return true


# As chaves já são String, e ambos os lados têm profundidade limitada.
static func _same_plain(actual: Variant, expected: Variant) -> bool:
	if typeof(actual) != typeof(expected):
		return false
	match typeof(actual):
		TYPE_ARRAY:
			if actual.size() != expected.size():
				return false
			for index in range(actual.size()):
				if not _same_plain(actual[index], expected[index]):
					return false
		TYPE_DICTIONARY:
			if actual.size() != expected.size():
				return false
			for key in actual:
				if not expected.has(key) or not _same_plain(actual[key], expected[key]):
					return false
		_:
			return actual == expected
	return true


func journal_size() -> int:
	return _history.size()


func journal_since(index: int) -> Array:
	return _history.slice(index).duplicate(true)
