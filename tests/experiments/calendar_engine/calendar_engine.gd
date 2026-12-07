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
const LIMIT_SAME_SECOND:= 2048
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
	if typeof(row) != TYPE_DICTIONARY or row.size() != 4 or not _identifier(row.get("id")) \
			or typeof(row.get("kind")) != TYPE_STRING or not KINDS.has(row["kind"]) \
			or typeof(row.get("at")) != TYPE_INT or row["at"] < 0 or typeof(row.get("data")) != TYPE_DICTIONARY:
		return false
	return _reference_data(row["kind"], row["data"])


func add_events(rows: Array) -> Result:
	return _add_events(rows, {})


func _add_events(input: Array, new_activities: Dictionary) -> Result:
	var rows := input.duplicate()
	var recoveries := {}
	for row in _queue.slice(_cursor):
		if row["kind"] == "recuperacao":
			recoveries[row["data"]["obligation"]] = true
	for row in input:
		if not valid_event(row):
			return _invalid("evento_invalido")
		if row["kind"] == "recuperacao":
			var debt: String = row["data"]["obligation"]
			if recoveries.has(debt) or _obligations.get(debt, {}).get("expired", false):
				return _invalid("recuperacao_duplicada")
			recoveries[debt] = true
	for row in input:
		if row["kind"] in SPORTS and not Int64.add(row["at"], row["data"]["duration"]).is_ok:
			return Result.failure(Result.OVERFLOW)
		if row["kind"] == "vencimento" and not recoveries.has(row["data"]["obligation"]):
			var deadline := Int64.add(row["at"], 90 * Date.DAY)
			if not deadline.is_ok:
				return deadline
			rows.append(event("prazo/" + row["id"], deadline.value, "recuperacao", row["data"]))
	if _ids.size() + rows.size() > MAX_EVENTS:
		return _invalid("capacidade_eventos")
	var added := {}
	var bills := {}
	for row in _queue.slice(_cursor):
		if row["kind"] == "vencimento":
			bills[row["data"]["obligation"]] = row["at"]
	for row in rows:
		if not valid_event(row) or row["at"] < now or _ids.has(row["id"]) or added.has(row["id"]) \
				or (not _frontier.is_empty() and not precedes(_frontier, row)):
			return _invalid("evento_invalido_passado_ou_duplicado")
		if row["kind"] == "vencimento":
			var debt: String = row["data"]["obligation"]
			if bills.has(debt) or _obligations.has(debt):
				return _invalid("obrigacao_duplicada")
			bills[debt] = row["at"]
		added[row["id"]] = true
	for row in rows:
		var data: Dictionary = row["data"]
		if row["kind"] == "conclusao":
			var id: String = data["activity"]
			if not new_activities.has(id) or row["id"] != "fim/" + id or row["at"] != new_activities[id]["end"]:
				return _invalid("atividade_inexistente")
		elif row["kind"] in ["quitacao", "recuperacao"]:
			var debt: String = data["obligation"]
			var due: int = bills.get(debt, _obligations.get(debt, {}).get("due", -1))
			if due < 0 or row["at"] < due:
				return _invalid("obrigacao_inexistente")
			var deadline := Int64.add(due, 90 * Date.DAY)
			if row["kind"] == "recuperacao" and (not deadline.is_ok or row["at"] != deadline.value):
				return _invalid("prazo_recuperacao")
	if not rows.is_empty():
		var pending: Array[Dictionary] = _queue.slice(_cursor)
		for row in rows:
			pending.append(row.duplicate(true))
		pending.sort_custom(precedes)
		_queue = pending
		_cursor = 0
		_ids.merge(added)
	return Result.success()


func start_calendar(category: Variant) -> Result:
	if phase != "pre_inicio" or typeof(category) != TYPE_INT or category not in [1, 2, 3]:
		return _invalid("inicio_invalido")
	active_category = category
	_history.append(["calendario", 0, category])
	phase = "gerenciamento"
	return Result.success()


func start_activity(id: String, kind: String, resource: String, duration: Variant) -> Result:
	if not _identifier(id) or not _identifier(resource) or kind not in ACTIVITY_KINDS \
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
	if phase != "gerenciamento" or not _activities.has(id) or _activities[id]["status"] != "ativa":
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
	if phase != "gate" or _gate["id"] != id:
		return _invalid("gate_invalido")
	var duration: int = _gate["data"].get("duration", 0)
	if duration > 0:
		var end := Int64.add(now, duration)
		if not end.is_ok:
			return end
		var index := _cursor
		while index < _queue.size() and _queue[index]["at"] < end.value:
			if _is_gate(_queue[index]):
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
	if phase != "sessao":
		return _invalid("sessao_invalida")
	phase = "pausada"
	_history.append(["pausa", now, _gate["id"]])
	return Result.success()


func resume_session() -> Result:
	if phase != "pausada":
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


func _is_gate(row: Dictionary) -> bool:
	return row["kind"] in ["gate", "gate_anual"] \
		or (row["kind"] in SPORTS and row["data"]["category"] == active_category)


func _step(limit: int, sport: bool) -> Result:
	var cursor := _cursor
	var staged: Array = []
	var changed_activities := {}
	var obligations := _obligations.duplicate(true)
	var next_gate := {}
	var reached := limit
	var prev := -1
	var count := 0
	var rescheduled := {}
	while cursor < _queue.size():
		var row := _queue[cursor]
		if row["at"] > limit:
			break
		var blocked := _is_gate(row)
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
			"vencimento":
				if obligations.size() >= MAX_OBLIGATIONS or obligations.has(data["obligation"]):
					return _invalid("limite_ou_duplicidade_de_obrigacoes")
				obligations[data["obligation"]] = {"due": row["at"], "paid": false, "expired": false}
			"quitacao":
				if not obligations.has(data["obligation"]) or obligations[data["obligation"]]["paid"]:
					return _invalid("quitacao_inconsistente")
				if obligations[data["obligation"]]["expired"]:
					obligations.erase(data["obligation"])
				else:
					obligations[data["obligation"]]["paid"] = true
			"recuperacao":
				if not obligations.has(data["obligation"]):
					return _invalid("recuperacao_inconsistente")
				var debt: Dictionary = obligations[data["obligation"]]
				if debt["expired"]:
					return _invalid("recuperacao_duplicada")
				debt["expired"] = true
				if not debt["paid"]:
					staged.append(["supervisao", row["at"], data["obligation"]])
				else:
					obligations.erase(data["obligation"])
		staged.append(["evento", row["at"], row])
		cursor += 1
		if blocked:
			next_gate = row
			reached = row["at"]
			break
	for id in changed_activities:
		var activity: Dictionary = _activities[id]
		activity["status"] = "concluida"
		activity["stopped"] = changed_activities[id]
		_active_resources.erase(activity["resource"])
	_obligations = obligations
	if cursor > _cursor:
		_frontier = _queue[cursor - 1]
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
	if typeof(external) != TYPE_DICTIONARY or external.size() != 12:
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
	if state["schema"] != SCHEMA or state["category"] not in [1, 2, 3] or state["now"] < 0 \
			or state["season"] != Date.decode(state["now"]).value[0] \
			or state["sequence"] != state["history"].size() or state["sequence"] > MAX_EVENTS * 4 \
			or state["queue"].size() > MAX_EVENTS or state["activities"].size() > MAX_ACTIVITIES \
			or state["obligations"].size() > MAX_OBLIGATIONS:
		return _invalid("snapshot_limite_ou_versao")
	var rebuilt := _validate_journal(state)
	if not rebuilt.is_ok:
		return rebuilt
	var rec: Dictionary = rebuilt.value
	var checked_queue := _validate_pending(state["queue"], state["now"], rec)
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
				if entry.size() != 6 or not _identifier(entry[2]) or entry[3] not in ACTIVITY_KINDS \
						or not _identifier(entry[4]) or typeof(entry[5]) != TYPE_INT or entry[5] <= prior \
						or activities.has(entry[2]) or resources.has(entry[4]) \
						or (role != "gerenciamento" and not (role == "pre_inicio" and entry[3] == "montagem" and prior == 0)):
					return _invalid("snapshot_inicio")
				activities[entry[2]] = {"kind": entry[3], "resource": entry[4], "start": prior,
					"end": entry[5], "status": "ativa", "stopped": -1}
				resources[entry[4]] = entry[2]
			"cancelamento":
				if entry.size() != 3 or not activities.has(entry[2]) or role != "gerenciamento":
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
						or ids.has(entry[2]["id"]) or role in ["pre_inicio", "gate", "pausada"]:
					return _invalid("snapshot_evento")
				var row: Dictionary = entry[2]
				var kind: String = row["kind"]
				var data: Dictionary = row["data"]
				if (not last_event.is_empty() and not precedes(last_event, row)) or kind in ["falha_teste", "ciclo_teste"]:
					return _invalid("snapshot_ordem_eventos")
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
				elif kind == "vencimento":
					if obligations.has(data["obligation"]) or obligations.size() >= MAX_OBLIGATIONS:
						return _invalid("snapshot_obrigacao")
					obligations[data["obligation"]] = {"due": prior, "paid": false, "expired": false}
				elif kind == "quitacao":
					if not obligations.has(data["obligation"]) or obligations[data["obligation"]]["paid"]:
						return _invalid("snapshot_quitacao")
					if obligations[data["obligation"]]["expired"]:
						obligations.erase(data["obligation"])
					else:
						obligations[data["obligation"]]["paid"] = true
				elif kind == "recuperacao":
					var debt: Dictionary = obligations.get(data["obligation"], {})
					if not _valid_deadline(debt, prior) or debt["expired"] or (not debt["paid"] and pending_supervision != data["obligation"]) \
							or (debt["paid"] and not pending_supervision.is_empty()):
						return _invalid("snapshot_recuperacao")
					pending_supervision = ""
					if debt["paid"]:
						obligations.erase(data["obligation"])
					else:
						debt["expired"] = true
				if kind in ["gate", "gate_anual"] or (kind in SPORTS and data["category"] == state["category"]):
					if role != "gerenciamento":
						return _invalid("snapshot_gate")
					role = "gate"
					current_gate = row
			"confirmacao", "pausa", "retomada", "fim_sessao":
				if entry.size() != 3 or not _identifier(entry[2]) or current_gate.get("id") != entry[2]:
					return _invalid("snapshot_comando")
				var duration: int = current_gate["data"].get("duration", 0)
				if entry[0] == "fim_sessao":
					if role != "sessao" or prior - current_gate["at"] != duration:
						return _invalid("snapshot_fim")
					if current_gate["kind"] == "corrida":
						autosaves.append(["autosave", prior, entry[2]])
					current_gate = {}
					role = "gerenciamento"
				else:
					var needed: String = {"confirmacao": "gate", "pausa": "sessao", "retomada": "pausada"}[entry[0]]
					if role != needed or prior != current_gate["at"]:
						return _invalid("snapshot_comando")
					role = "pausada" if entry[0] == "pausa" else ("sessao" if duration > 0 else "gerenciamento")
					if role == "gerenciamento":
						current_gate = {}
			_:
				return _invalid("snapshot_registro")
	if not pending_supervision.is_empty() or role != state.get("phase") or current_gate != state["gate"] \
			or activities != state["activities"] or obligations != state["obligations"] or autosaves != state["signals"] \
			or (role == "pre_inicio" and state["now"] != 0) \
			or (not current_gate.is_empty() and current_gate["at"] != state["now"]):
		return _invalid("snapshot_estado_divergente")
	return Result.success({"ids": ids, "resources": resources, "activities": activities, "obligations": obligations, "last": last_event})


func _validate_pending(rows: Array, instant: int, rec: Dictionary) -> Result:
	var ids: Dictionary = rec["ids"]
	var previous: Dictionary = rec["last"]
	var bills: Dictionary = rec["obligations"].duplicate(true)
	var ends := {}
	var deadline_required := {}
	for key in bills:
		if not bills[key]["expired"]:
			deadline_required[key] = true
	for row in rows:
		if not valid_event(row) or ids.has(row["id"]) or row["at"] < instant \
				or (not previous.is_empty() and not precedes(previous, row)):
			return _invalid("snapshot_fila")
		previous = row
		ids[row["id"]] = true
		var key: String = row["data"].get("obligation", "")
		match row["kind"]:
			"vencimento":
				if bills.has(key):
					return _invalid("snapshot_obrigacao")
				bills[key] = {"due": row["at"], "paid": false, "expired": false}
				deadline_required[key] = true
			"quitacao":
				if not bills.has(key) or bills[key]["paid"]:
					return _invalid("snapshot_quitacao")
				if bills[key]["expired"]:
					bills.erase(key)
				else:
					bills[key]["paid"] = true
			"recuperacao":
				var debt: Dictionary = bills.get(key, {})
				if not _valid_deadline(debt, row["at"]) or debt["expired"] or not deadline_required.erase(key):
					return _invalid("snapshot_recuperacao")
				if debt["paid"]:
					bills.erase(key)
				else:
					debt["expired"] = true
			"conclusao":
				var id: String = row["data"]["activity"]
				var activity: Dictionary = rec["activities"].get(id, {})
				if activity.get("status") != "ativa" or activity["end"] != row["at"] or row["id"] != "fim/" + id:
					return _invalid("snapshot_conclusao")
				ends[id] = true
	if not deadline_required.is_empty() or ids.size() > MAX_EVENTS or ends.size() != rec["resources"].size():
		return _invalid("snapshot_limite_ou_atividade_sem_fim")
	return Result.success()


static func _valid_deadline(debt: Dictionary, at: int) -> bool:
	return debt.has("due") and at >= debt["due"] and at - int(debt["due"]) == 90 * Date.DAY


func journal_size() -> int:
	return _history.size()


func journal_since(index: int) -> Array:
	return _history.slice(index).duplicate(true)
