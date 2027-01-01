extends RefCounted
## O que mudou num avanço (DEV-030A §4.4): uma fotografia antes, outra depois, só com
## consultas. Como nenhum comando do jogador entra no meio, tudo que mudou veio do
## tempo. Entrega dados; os textos são da tela.
##
##   capture(session) -> Result(fotografia)
##   between(before, after, session, steps) -> Result({
##     cash: {beforeCents, afterCents, changeCents, incomeCents, expenseCents,
##            income: [{kind, amountCents}], expense: [idem]}, na ordem em que surgiram;
##            `expense` traz valores negativos, como no razão
##     overdue: [{id, kind, amountCents, dueAt}], vencidas depois e não antes
##     answers: [{personId, name: {..}|null, functionId, role, accepted, reason}]
##     offers: quantas ofertas de patrocínio novas
##     works: [{facilityId, level}] concluídas
##     mandatory: o que parou o turno, sem repetir: "overdue" | "crisis" | "insolvency"
##            | "work" | "person_lost" | "payment"})

const Result := preload("res://core/contracts/result.gd")
const Query := preload("res://core/contracts/query.gd")

const MODULE_ECONOMY := "economy"
const MODULE_FACILITIES := "facilities"
const MODULE_MARKET := "market"
const STOP_OVERDUE := "overdue"
const STOP_CRISIS := "crisis"
const STOP_INSOLVENCY := "insolvency"
const STOP_WORK := "work"
const STOP_PERSON_LOST := "person_lost"
const STOP_PAYMENT := "payment"
const _STAGE_STOPS := {"crisis": STOP_CRISIS, "insolvent": STOP_INSOLVENCY}
const _QUERIES := {"state": "career:get_state", "delinquency": "economy:delinquency", "offers": "commercial:offers",
		"market": "market:offers", "works": "facilities:works"}


static func capture(session: RefCounted) -> Result:
	var got := {}
	for key: String in _QUERIES:
		var asked := ask(session, _QUERIES[key])
		if not asked.is_ok:
			return asked
		got[key] = asked.value
	var finance: Dictionary = got["state"]["finance"]
	return Result.success({"cashCents": finance["cashCents"], "ledger": finance["ledger"], "stage": got["delinquency"]["stage"],
			"overdue": got["delinquency"]["overdue"], "offerIds": offer_ids(got["offers"]), "answers": got["market"]["answers"],
			"works": got["works"]})


static func ask(session: RefCounted, type: String, params: Dictionary = {}) -> Result:
	return session.query(Query.create(type, params).value)


static func offer_ids(offers: Dictionary) -> Array:
	var out: Array = []
	for slot: Dictionary in offers["slots"]:
		out.append_array(slot["offers"].map(func(o: Dictionary) -> String: return o["id"]))
	return out


## Códigos das propostas já respondidas.
static func answered_ids(answers: Array) -> Array:
	return answers.map(func(a: Dictionary) -> String: return a["offerId"])


static func between(before: Dictionary, after: Dictionary, session: RefCounted, steps: Array) -> Result:
	var old_answers := answered_ids(before["answers"])
	var answers: Array = after["answers"].filter(func(a: Dictionary) -> bool: return not old_answers.has(a["offerId"]))
	var who := {}
	if not answers.is_empty():
		var found := ask(session, "people:identify", {"personIds": answers.map(func(a: Dictionary) -> String: return a["personId"])})
		if not found.is_ok:
			return found
		for person: Dictionary in found.value:
			who[person["personId"]] = person
	var old_overdue: Array = before["overdue"].map(func(o: Dictionary) -> String: return o["id"])
	return Result.success({
		"cash": _cash(before, after),
		"overdue": after["overdue"].filter(func(o: Dictionary) -> bool: return not old_overdue.has(o["id"])).map(func(o: Dictionary) -> Dictionary:
			return {"id": o["id"], "kind": o["kind"], "amountCents": o["amountCents"], "dueAt": o["dueAt"]}),
		"answers": answers.map(func(a: Dictionary) -> Dictionary:
			var person: Dictionary = who.get(a["personId"], {})
			return {"personId": a["personId"], "name": person.get("name"), "functionId": person.get("functionId", ""), "role": a["role"],
					"accepted": a["accepted"], "reason": a["reason"]}),
		"offers": after["offerIds"].filter(func(id: String) -> bool: return not before["offerIds"].has(id)).size(),
		"works": _works(before["works"], steps),
		"mandatory": _mandatory(steps, after["stage"]),
	})


## O razão só cresce: o que é novo vem depois do que já havia.
static func _cash(before: Dictionary, after: Dictionary) -> Dictionary:
	var by_kind := {}
	for i in range(before["ledger"].size(), after["ledger"].size()):
		var line: Dictionary = after["ledger"][i]
		by_kind[line["kind"]] = by_kind.get(line["kind"], 0) + line["amountCents"]
	var out := {"beforeCents": before["cashCents"], "afterCents": after["cashCents"], "changeCents": after["cashCents"] - before["cashCents"],
			"incomeCents": 0, "expenseCents": 0, "income": [], "expense": []}
	for kind: String in by_kind:
		var side := "income" if by_kind[kind] >= 0 else "expense"
		out[side].append({"kind": kind, "amountCents": by_kind[kind]})
		out[side + "Cents"] += by_kind[kind]
	return out


static func _works(before: Array, steps: Array) -> Array:
	var by_id := {}
	for work: Dictionary in before:
		by_id[work["id"]] = work
	return _items(steps).filter(func(i: Dictionary) -> bool: return i["module"] == MODULE_FACILITIES and by_id.has(i["key"])).map(
			func(i: Dictionary) -> Dictionary: return {"facilityId": by_id[i["key"]]["facilityId"], "level": by_id[i["key"]]["targetLevel"]})


static func _mandatory(steps: Array, stage: Variant) -> Array:
	var out: Array = []
	for item: Dictionary in _items(steps):
		if not item["mandatory"]:
			continue
		var what := STOP_PAYMENT
		if item["module"] == MODULE_FACILITIES:
			what = STOP_WORK
		elif item["module"] == MODULE_MARKET:
			what = STOP_PERSON_LOST  # o único aviso do mercado que para o turno
		elif item["module"] == MODULE_ECONOMY and item["key"] == "notice":
			what = STOP_OVERDUE
		elif item["module"] == MODULE_ECONOMY and item["key"] == "milestone":
			what = _STAGE_STOPS.get(stage, STOP_OVERDUE)
		if not out.has(what):
			out.append(what)
	return out


static func _items(steps: Array) -> Array:
	var out: Array = []
	for step: Dictionary in steps:
		out.append_array(step["items"])
	return out
