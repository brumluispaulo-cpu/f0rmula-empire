extends RefCounted
## Oráculo simples: consulta todos os eventos restantes em cada iteração.
## Seu algoritmo de seleção e progressão não usa o cursor do motor.

const ORDER := ["conclusao", "vencimento", "quitacao", "recuperacao", "classificacao_anual",
	"premiacoes", "multas", "bonus", "envelhecimento", "transicoes", "contratos", "abertura",
	"anuncio", "regulamento", "folha", "rivais", "automatico", "preparacao", "treino_1",
	"treino_2", "quali", "corrida", "gate", "gate_anual"]
var scanned := 0


func run(rows: Array, end: int, quantum: int, active_category: int, activities: Array = []) -> Dictionary:
	var pending := rows.duplicate(true)
	var trace := [["calendario", 0, active_category]]
	var saves := []
	var debts := {}
	var progress := {}
	for activity in activities:
		var id: String = activity["id"]
		var duration: int = activity["duration"]
		trace.append(["inicio", 0, id, activity["kind"], activity["resource"], duration])
		pending.append({"id": "fim/" + id, "at": duration, "kind": "conclusao", "data": {"activity": id}})
	var now := 0
	var session_end := -1
	var session := {}
	while now < end or not pending.is_empty() or not session.is_empty():
		var stop := mini(end, now + quantum) if session.is_empty() else session_end
		var found := -1
		for index in range(pending.size()):
			scanned += 1
			var row: Dictionary = pending[index]
			var blocking := _blocking(row, active_category)
			if row["at"] > stop or (not session.is_empty() and blocking and row["at"] == session_end):
				continue
			if found == -1 or _key(row) < _key(pending[found]):
				found = index
		if found < 0:
			now = stop
			if not session.is_empty():
				trace.append(["fim_sessao", now, session["id"]])
				if session["kind"] == "corrida":
					saves.append(["autosave", now, session["id"]])
				session = {}
			elif now == end:
				break
			continue
		var due: Dictionary = pending.pop_at(found)
		var key: String = due["data"].get("obligation", "")
		match due["kind"]:
			"vencimento":
				debts[key] = {"due": due["at"], "paid": false, "expired": false}
			"quitacao":
				if debts[key]["expired"]:
					debts.erase(key)
				else:
					debts[key]["paid"] = true
			"recuperacao":
				if debts[key]["paid"]:
					debts.erase(key)
				else:
					trace.append(["supervisao", due["at"], key])
					debts[key]["expired"] = true
			"conclusao":
				progress[due["data"]["activity"]] = due["at"]
		trace.append(["evento", due["at"], due])
		# O oráculo só é usado sobre agendas com sessões compatíveis.
		if _blocking(due, active_category):
			if not session.is_empty():
				return {}
			now = due["at"]
			trace.append(["confirmacao", now, due["id"]])
			var duration: int = due["data"].get("duration", 0)
			if duration > 0:
				session = due
				session_end = now + duration
		# Automáticos não alteram o orçamento do intervalo neste oráculo.
	for activity in activities:
		if not progress.has(activity["id"]):
			progress[activity["id"]] = now
	return {"now": now, "history": trace, "signals": saves, "obligations": debts, "progress": progress}


static func _blocking(row: Dictionary, category: int) -> bool:
	return row["kind"] in ["gate", "gate_anual"] or ("category" in row["data"] and row["data"]["category"] == category)


static func _key(row: Dictionary) -> String:
	return "%019d/%03d/%s" % [row["at"], ORDER.find(row["kind"]), row["id"]]
