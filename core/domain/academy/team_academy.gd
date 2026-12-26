extends RefCounted
## Regras da academia de uma equipe (DEV-023+024 §4.3 e §4.4): financiar, trocar
## prioritários, encerrar, treinar no dia 1 e acompanhar jovens. Puras: as mesmas
## valem para o jogador e para a IA. Dinheiro só por pedido ao `economy`.
##
## `team` = {facilities, nextEntityId, section}; `youth` é a linha do jovem segundo
## `people:youths`, {} se a pessoa não é jovem. Sucesso: {section, newIds, events:
## [{name, payload}]}.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Section := preload("res://core/domain/academy/academy_section.gd")
const Fees := preload("res://core/domain/academy/academy_fees.gd")

const CHARGE := "charge_requested"
const OBLIGATION := "obligation_requested"
const CANCELLATION := "obligation_cancelled"
## Interno: a CareerSession não o entrega, porque é pedido entre módulos.
const TRAINING := "training_requested"
const EVENTS: Array[String] = [CHARGE, OBLIGATION, CANCELLATION, TRAINING]

const NOT_YOUTH := "not_youth"
const OUT_OF_AGE := "out_of_age"
const ALREADY_FUNDED := "already_funded"
const NO_VACANCY := "no_vacancy"
const NO_CASH := "cash_unavailable"
const NOT_FUNDED := "not_funded"
const ALREADY_WATCHED := "already_watched"
const NOT_WATCHED := "not_watched"
const WATCHLIST_FULL := "watchlist_full"
const CAPACITY_OCCUPIED := "capacity_occupied"


# --- Financiamento ----------------------------------------------------------

## Motivo que impede financiar o jovem, fora o caixa; "" se nada impede.
static func funding_problem(team: Dictionary, slice: Dictionary, youth: Dictionary) -> String:
	if youth.is_empty():
		return NOT_YOUTH
	if youth["age"] < slice["minAge"] or youth["age"] > slice["maxAge"]:
		return OUT_OF_AGE
	if not Section.funding_of(team["section"], youth["personId"]).is_empty():
		return ALREADY_FUNDED
	return "" if team["section"]["fundings"].size() < Section.vacancies(team["facilities"], slice) else NO_VACANCY


## `terms` é o de academy_fees.gd para `at`; `cash_problem`, o motivo do `economy`
## contra o total até 31/12, e não só a entrada (B4); "" se cabe.
static func fund(team: Dictionary, slice: Dictionary, at: Dictionary, youth: Dictionary, priorities: Array, terms: Dictionary,
		cash_problem: String) -> Result:
	var section: Dictionary = team["section"]
	var reason := funding_problem(team, slice, youth)
	if not reason.is_empty():
		return _refuse(reason, "payload.personId")
	reason = Section.priorities_problem(priorities, slice)
	if not reason.is_empty():
		return _refuse(reason, "payload.priorities")
	if not cash_problem.is_empty():
		return Result.failure(Result.INVALID_STATE, {"reason": NO_CASH, "field": "payload.personId", "cause": cash_problem})
	var id := Allocator.allocate(team["nextEntityId"], Section.FUNDING)
	if not id.is_ok:
		return id
	var today := SimInstant.date_of(at)
	# Se a evolução de hoje ainda vai ocorrer, ela mesma cobre o mês pago (R3).
	var funding := {"id": id.value["id"], "personId": youth["personId"], "since": today, "priorities": priorities.duplicate(),
			"pendingEntryBp": 0 if section[Section.NEXT] == today else Fees.entry_bp(today)}
	var key := {"kind": LedgerKinds.ACADEMY_FEE, "key": funding["id"]}
	var events := [{"name": CHARGE, "payload": key.merged({"amountCents": terms["immediateCents"], "referenceId": funding["id"]})}]
	if not terms["installments"].is_empty():
		events.append({"name": OBLIGATION, "payload": key.merged({"voluntary": false, "installments": terms["installments"]})})
	return _effect(section.merged({"fundings": section["fundings"] + [funding]}, true), events, [Section.FUNDING])


## A troca preserva o progresso, os ganhos e o consumo do limite (Rodada 54).
static func set_priorities(section: Dictionary, slice: Dictionary, person_id: String, priorities: Array) -> Result:
	var funding := Section.funding_of(section, person_id)
	if funding.is_empty():
		return _refuse(NOT_FUNDED, "payload.personId")
	var reason := Section.priorities_problem(priorities, slice)
	if not reason.is_empty():
		return _refuse(reason, "payload.priorities")
	return _effect(_replacing(section, funding, funding.merged({"priorities": priorities.duplicate()}, true)))


## Sem multa nem crédito: as pendentes são canceladas e a vencida continua devida (LAC-07).
static func end_funding(section: Dictionary, person_id: String) -> Result:
	var funding := Section.funding_of(section, person_id)
	if funding.is_empty():
		return _refuse(NOT_FUNDED, "payload.personId")
	return _effect(section.merged({"fundings": section["fundings"].filter(func(f: Dictionary) -> bool: return not is_same(f, funding))}, true),
			[{"name": CANCELLATION, "payload": {"key": funding["id"]}}])


## Quem deixou de ser jovem perde o financiamento, sem compensação, e sai da lista
## de observação. Quem não estava em nenhum dos dois não muda nada.
static func leave(section: Dictionary, person_id: String) -> Result:
	var next := _not_watching(section, person_id) if section["watchlist"].has(person_id) else section
	return _effect(next) if Section.funding_of(next, person_id).is_empty() else end_funding(next, person_id)


## Os financiados cabem nas vagas de `facilities`?
static func check_capacity(section: Dictionary, facilities: Array, slice: Dictionary) -> Result:
	return Result.success(null) if section["fundings"].size() <= Section.vacancies(facilities, slice) else _refuse(CAPACITY_OCCUPIED, "academy")


# --- Evolução do dia 1 ------------------------------------------------------

## Pede o treino de cada financiado com o mês pago. A fração do mês de entrada só
## é gasta quando treina: um mês não pago a deixa para o seguinte (C13). `open` vem
## de Fees.open_months.
static func evolve(section: Dictionary, today: Dictionary, open: Dictionary) -> Result:
	var events: Array = []
	var fundings: Array = []
	for f: Dictionary in section["fundings"]:
		if Fees.is_month_paid(f, today, open):
			events.append({"name": TRAINING, "payload": {"personId": f["personId"], "priorities": f["priorities"].duplicate(),
					"monthFractionBp": Section.FULL_MONTH_BP + f["pendingEntryBp"]}})
			fundings.append(f if f["pendingEntryBp"] == 0 else f.merged({"pendingEntryBp": 0}, true))
		else:
			fundings.append(f)
	return _effect(section.merged({"fundings": fundings, Section.LAST: SimInstant.date_of(today), Section.NEXT: Section.next_first_day(today)}, true), events)


# --- Filtro e lista de observação (T-14) ------------------------------------

static func set_filter(section: Dictionary, slice: Dictionary, minimums: Array) -> Result:
	var reason := Section.minimums_problem(minimums, slice["filterMax"], slice)
	return _refuse(reason, "payload.minimums") if not reason.is_empty() \
			else _effect(section.merged({"filter": {"minimums": minimums.duplicate(true)}}, true))


## O jovem atende a todos os mínimos? Só pela estimativa do valor atual, não a do potencial (D1).
static func matches(youth: Dictionary, minimums: Array) -> bool:
	return minimums.all(func(m: Dictionary) -> bool:
		return youth["attributes"].any(func(a: Dictionary) -> bool: return a["attributeId"] == m["attributeId"] and a["value"] >= m["minEstimate"]))


static func watch(section: Dictionary, slice: Dictionary, youth: Dictionary) -> Result:
	if youth.is_empty():
		return _refuse(NOT_YOUTH, "payload.personId")
	if section["watchlist"].has(youth["personId"]):
		return _refuse(ALREADY_WATCHED, "payload.personId")
	if section["watchlist"].size() >= slice["watchlistMax"]:
		return _refuse(WATCHLIST_FULL, "payload.personId")
	return _effect(section.merged({"watchlist": section["watchlist"] + [youth["personId"]]}, true))


static func unwatch(section: Dictionary, person_id: String) -> Result:
	return _effect(_not_watching(section, person_id)) if section["watchlist"].has(person_id) else _refuse(NOT_WATCHED, "payload.personId")


static func _not_watching(section: Dictionary, person_id: String) -> Dictionary:
	return section.merged({"watchlist": section["watchlist"].filter(func(id: String) -> bool: return id != person_id)}, true)


static func _replacing(section: Dictionary, old: Dictionary, new: Dictionary) -> Dictionary:
	return section.merged({"fundings": section["fundings"].map(func(f: Dictionary) -> Dictionary: return new if is_same(f, old) else f)}, true)


static func _effect(section: Dictionary, events: Array = [], new_ids: Array = []) -> Result:
	return Result.success({"section": section, "newIds": new_ids, "events": events})


static func _refuse(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})
