extends RefCounted
## Criação da equipe (DEV-006 §2–3). Pura: recebe rascunho/estado e o índice
## de catálogo; nunca lê dinheiro, metas, custos, categoria ou IDs da UI.
##
## quote(draft, index, reputation)  cotação derivada (sem efeitos), também usada pela UI.
## build_team_state(state, index)  estado final `team_created` a partir de um
##                             estado `setup_pending` (cópia de trabalho).
## Toda soma/subtração usa Int64 verificado. Não usa RNG. IDs pela ordem:
## equipe primeiro, depois instalações na ordem autorada do catálogo.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const ColorAdvice := preload("res://core/domain/career/color_advice.gd")
const InvestorAccess := preload("res://core/domain/career/investor_access.gd")

const PHASE_SETUP_PENDING := "setup_pending"
const PHASE_TEAM_CREATED := "team_created"
const INITIAL_LEVEL := 1
const REQUIRED_FIELDS: Array[String] = ["name", "countryId", "primaryColor", "secondaryColor", "symbolId",
		"liveryId", "investorId"]
const LEDGER_CAPITAL := "investor_capital"
const LEDGER_FACILITY := "facility_purchase"


## Cotação. Nunca falha por rascunho incompleto: informa `pending`, `problems`
## e `canConfirm`. Valores monetários em int64; `projectedCashCents` só com
## investidor escolhido (sem fabricar oferta). `reputation` é a reputação
## atual da carreira (UX-INV-01): investidor acima dela vira problema
## `investor_reputation_required` e bloqueia a confirmação. Nome igual ao de uma
## rival, sem diferenciar maiúsculas, é o problema `team_name_taken` (DEV-025A §4.4).
## `check_entry` falso: sem essas duas exigências, que só valem ao criar.
static func quote(draft: Dictionary, index: Dictionary, reputation: int, check_entry: bool = true) -> Dictionary:
	var pending: Array = []
	for k in REQUIRED_FIELDS:
		if draft.get(k) == null:
			pending.append(k)
	var selected: Array = draft.get("researchCenterIds", [])
	var mandatory: Array = (index["mandatoryFacilityIds"] as Array).map(func(id: String) -> Dictionary: return _line(id, index))
	var chosen: Array = selected.map(func(id: String) -> Dictionary: return _line(id, index))
	var problems: Array = []
	var totals := _totals(mandatory, chosen)
	var investor: Variant = null
	var projected: Variant = null
	var offers: Array = index["creationOptions"]["initialInvestors"]
	var locked := InvestorAccess.locked_ids(offers, reputation if check_entry else InvestorAccess.MAX_REPUTATION)
	if check_entry and draft.get("name") != null and index["rivalNames"].has(draft["name"].to_lower()):
		problems.append({"reason": "team_name_taken", "field": "draft.name"})
	if draft.get("investorId") != null:
		investor = (index["offers"][draft["investorId"]] as Dictionary).duplicate(true)
		if locked.has(draft["investorId"]):
			problems.append({"reason": "investor_reputation_required", "field": "draft.investorId",
					"requiredReputation": InvestorAccess.required_reputation(investor["profileId"])})
	if totals.is_empty():
		problems.append({"reason": "cost_overflow", "field": "draft.researchCenterIds"})
	elif investor != null:
		var cash := Int64.subtract(investor["capitalCents"], totals["total"])
		if not cash.is_ok:
			problems.append({"reason": "cost_overflow", "field": "draft.researchCenterIds"})
		else:
			projected = cash.value
			if cash.value < 0:
				problems.append({"reason": "insufficient_funds", "field": "draft.researchCenterIds"})
	return {
		"phase": PHASE_SETUP_PENDING,
		"identity": _identity(draft),
		"investor": investor,
		"mandatoryFacilities": mandatory,
		"selectedFacilities": chosen,
		"availableFacilities": _available_lines(selected, index),
		"unavailableFacilities": _unavailable_lines(index),
		"mandatoryTotalCents": totals.get("mandatory"),
		"optionalTotalCents": totals.get("optional"),
		"totalCostCents": totals.get("total"),
		"projectedCashCents": projected,
		"pending": pending,
		"problems": problems,
		"warnings": ColorAdvice.warnings(draft.get("primaryColor"), draft.get("secondaryColor")),
		"reputation": reputation,
		"investorRequirements": InvestorAccess.requirements(offers),
		"lockedInvestorIds": locked,
		"canConfirm": pending.is_empty() and problems.is_empty(),
	}


## Estado final a partir de `state` (fase setup_pending, já validado). Falhas:
## fase errada INVALID_STATE (`career_already_created`), rascunho incompleto
## INVALID_STATE (`creation_incomplete`), orçamento INVALID_STATE
## (`insufficient_funds`), investidor acima da reputação INVALID_STATE
## (`investor_reputation_required`), nome de rival INVALID_STATE
## (`team_name_taken`), estouro OVERFLOW. Nada é alterado em `state`.
## `check_entry` falso só na revalidação por reconstrução de um estado já criado
## (CareerState): a reputação e o nome são exigidos no momento da criação, e
## carreiras anteriores às duas exigências continuam abrindo.
static func build_team_state(state: Dictionary, index: Dictionary, check_entry: bool = true) -> Result:
	if state.get("phase") != PHASE_SETUP_PENDING:
		return _fail(Result.INVALID_STATE, "career_already_created", "state.phase")
	var draft: Dictionary = state["draft"]
	var q := quote(draft, index, state["reputation"], check_entry)
	if not (q["pending"] as Array).is_empty():
		return _fail(Result.INVALID_STATE, "creation_incomplete", "draft." + str(q["pending"][0]))
	if not (q["problems"] as Array).is_empty():
		var p: Dictionary = q["problems"][0]
		return _fail(Result.OVERFLOW if p["reason"] == "cost_overflow" else Result.INVALID_STATE, p["reason"], p["field"])
	var lines: Array = (q["mandatoryFacilities"] as Array) + (q["selectedFacilities"] as Array)
	lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	var namespaces: Array = ["team"]
	for i in lines.size():
		namespaces.append("facility_instance")
	var ids := Allocator.allocate_many(state["nextEntitySequence"], namespaces)
	if not ids.is_ok:
		return ids
	var date := {"season": state["season"], "month": state["month"], "day": state["day"]}
	var facilities := _facilities(lines, ids.value["ids"], date)
	var out: Dictionary = state.duplicate(true)
	out["phase"] = PHASE_TEAM_CREATED
	out["draft"] = null
	out["nextEntitySequence"] = ids.value["next"]
	out["team"] = _team(draft, ids.value["ids"][0], state["categoryId"], q["investor"], date)
	out["finance"] = _finance(q, facilities, date)
	out["facilities"] = facilities
	return Result.success(out)


## Seleção equivalente a um estado já criado (para revalidação por reconstrução).
static func selection_of(state: Dictionary, index: Dictionary) -> Dictionary:
	var team: Dictionary = state["team"]
	var research: Array = []
	for f: Dictionary in state["facilities"]:
		if (index["selectableFacilityIds"] as Array).has(f["facilityId"]):
			research.append(f["facilityId"])
	var draft := {}
	for k in ["name", "countryId", "primaryColor", "secondaryColor", "symbolId", "liveryId"]:
		draft[k] = team[k]
	draft["investorId"] = team["initialInvestor"]["investorId"]
	draft["researchCenterIds"] = research
	return draft


static func _available_lines(selected: Array, index: Dictionary) -> Array:
	return (index["selectableFacilityIds"] as Array).filter(func(id: String) -> bool: return not selected.has(id)).map(
			func(id: String) -> Dictionary: return _line(id, index))


static func _unavailable_lines(index: Dictionary) -> Array:
	return (index["unavailableFacilityIds"] as Array).map(func(id: String) -> Dictionary:
		var l := _line(id, index)
		l["reason"] = "not_in_initial_selection"
		return l)


static func _line(id: String, index: Dictionary) -> Dictionary:
	var f: Dictionary = index["facilities"][id]
	return {"facilityId": id, "order": f["order"], "namePtBr": f["namePtBr"], "nameEn": f["nameEn"],
			"level": INITIAL_LEVEL, "costCents": f["level1CostCents"]}


## {} em caso de estouro.
static func _totals(mandatory: Array, chosen: Array) -> Dictionary:
	var sums := []
	for group in [mandatory, chosen]:
		var acc := 0
		for l: Dictionary in group:
			var r := Int64.add(acc, l["costCents"])
			if not r.is_ok:
				return {}
			acc = r.value
		sums.append(acc)
	var total := Int64.add(sums[0], sums[1])
	if not total.is_ok:
		return {}
	return {"mandatory": sums[0], "optional": sums[1], "total": total.value}


static func _identity(draft: Dictionary) -> Dictionary:
	var out := {}
	for k in ["name", "countryId", "primaryColor", "secondaryColor", "symbolId", "liveryId"]:
		out[k] = draft.get(k)
	return out


static func _team(draft: Dictionary, team_id: String, category_id: String, offer: Dictionary, date: Dictionary) -> Dictionary:
	return {
		"id": team_id, "name": draft["name"], "countryId": draft["countryId"],
		"primaryColor": draft["primaryColor"], "secondaryColor": draft["secondaryColor"],
		"symbolId": draft["symbolId"], "liveryId": draft["liveryId"], "categoryId": category_id,
		"initialInvestor": {
			"investorId": offer["id"], "profileId": offer["profileId"], "capitalCents": offer["capitalCents"],
			"targetConstructorsPosition": offer["targetConstructorsPosition"],
			"acceptedSeason": date["season"], "acceptedMonth": date["month"], "acceptedDay": date["day"],
		},
	}


static func _facilities(lines: Array, ids: Array, date: Dictionary) -> Array:
	var out: Array = []
	for i in lines.size():
		var l: Dictionary = lines[i]
		out.append({"id": ids[i + 1], "facilityId": l["facilityId"], "level": INITIAL_LEVEL, "costCents": l["costCents"],
				"acquiredSeason": date["season"], "acquiredMonth": date["month"], "acquiredDay": date["day"]})
	return out


## Finanças mínimas e livro auditável: entrada única do capital do investidor
## e uma saída por instalação (valor negativo), na ordem das instalações.
static func _finance(q: Dictionary, facilities: Array, date: Dictionary) -> Dictionary:
	var ledger: Array = [_entry(1, LEDGER_CAPITAL, q["investor"]["id"], q["investor"]["capitalCents"], date)]
	for f: Dictionary in facilities:
		ledger.append(_entry(ledger.size() + 1, LEDGER_FACILITY, f["id"], -f["costCents"], date))
	return {"capitalReceivedCents": q["investor"]["capitalCents"], "infrastructureCostCents": q["totalCostCents"],
			"cashCents": q["projectedCashCents"], "ledger": ledger}


static func _entry(n: int, kind: String, reference_id: String, amount: int, date: Dictionary) -> Dictionary:
	return {"entry": n, "kind": kind, "referenceId": reference_id, "amountCents": amount,
			"season": date["season"], "month": date["month"], "day": date["day"]}


static func _fail(code: String, reason: String, field: String) -> Result:
	return Result.failure(code, {"reason": reason, "field": field})
