extends RefCounted
## Regras comerciais de UMA equipe, do jogador ou da IA (DEV-015 §4.4 a §4.6).
## Puro: recebe os dados da equipe e devolve o efeito, sem aplicar nada.
##
##   team = {teamId, categoryId, reputation (décimos), nextEntityId, section}
##   now  = posição {instant, phase} (SimInstant)
##   random = porta com next_int(bound) -> Result (DrawScope)
##
## Sucesso: efeito {section, newIds: namespaces dos IDs usados a partir de
## nextEntityId, events: [{name, payload}]}.

const Result := preload("res://core/contracts/result.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const Section := preload("res://core/domain/commercial/commercial_section.gd")
const Terms := preload("res://core/domain/commercial/commercial_terms.gd")

const OFFERS_GENERATED := "offers_generated"
const INCOME_REQUESTED := "income_requested"
const SPONSOR_SIGNED := "sponsor_signed"
const INSTALLMENTS_PAID := "installments_paid"

## Ofertas por espaço vago (D2).
const OPENING_OFFERS := 2
const MONTHLY_OFFERS := 1


# --- Agenda e ofertas (§4.1 e §4.4) -------------------------------------------

## Criação da equipe: ofertas na hora, transmissão hoje e nova geração no mês seguinte.
static func open(team: Dictionary, slice: Dictionary, now: Dictionary, random: RefCounted) -> Result:
	var broadcast := SimInstant.at_hour(now["instant"], 0)
	var allowed := SimInstant.check_schedule(now, SimInstant.position(broadcast, Section.INCOME_PHASE))
	if not allowed.is_ok:
		return allowed
	var effect := _generate(team, slice, now["instant"], OPENING_OFFERS, random)
	if effect.is_ok:
		effect.value["section"]["nextBroadcastAt"] = broadcast
	return effect


## Seção de uma equipe que já existia: tudo começa às 0h do dia seguinte (B1).
static func section_for_existing_team(today: Dictionary) -> Dictionary:
	return Section.empty().merged({"nextBroadcastAt": Terms.next_day(today), "nextOffersAt": Terms.next_day(today)}, true)


## Tira as vencidas e oferece `per_slot` patrocinadores a cada espaço vago. A
## ordem dos sorteios é contrato: espaços na ordem do catálogo e, em cada
## oferta, patrocinador e depois duração. Sem candidato não há sorteio.
static func _generate(team: Dictionary, slice: Dictionary, at: Dictionary, per_slot: int, random: RefCounted) -> Result:
	var offers: Array = (team["section"]["offers"] as Array).filter(func(o: Dictionary) -> bool: return not is_expired(o, at))
	var contracts: Array = team["section"]["contracts"]
	var candidates: Array = [] if slice["sponsorIds"] == null else (slice["sponsorIds"] as Array).duplicate()
	for taken: Dictionary in contracts + offers:
		candidates.erase(taken["sponsorId"])
	var drafts: Array = []
	for slot: Dictionary in slice["slots"]:
		if not _with(contracts, "slotId", slot["id"]).is_empty():
			continue
		for i in per_slot:
			if candidates.is_empty():
				break
			var draft := _draw_offer(team, slice, slot, at, candidates, random)
			if not draft.is_ok:
				return draft
			candidates.erase(draft.value["sponsorId"])
			drafts.append(draft.value)
	var namespaces := drafts.map(func(_d: Dictionary) -> String: return Section.OFFER_NAMESPACE)
	var ids := Allocator.allocate_many(team["nextEntityId"], namespaces)
	if not ids.is_ok:
		return ids
	for i in drafts.size():
		offers.append({"id": ids.value["ids"][i]}.merged(drafts[i]))
	var effect := _effect(team["section"], {"offers": offers, "nextOffersAt": Terms.next_month(at)})
	effect["newIds"] = namespaces
	_emit(effect, OFFERS_GENERATED, {"at": at.duplicate(), "offerIds": ids.value["ids"]})
	return Result.success(effect)


static func _draw_offer(team: Dictionary, slice: Dictionary, slot: Dictionary, at: Dictionary, candidates: Array,
		random: RefCounted) -> Result:
	var sponsor: Result = random.next_int(candidates.size())
	if not sponsor.is_ok:
		return sponsor
	var duration: Result = random.next_int(Section.MAX_SEASONS)
	if not duration.is_ok:
		return duration
	var annual := Terms.annual_value(slice, team["categoryId"], slot["kind"], team["reputation"])
	if not annual.is_ok:
		return annual
	var season := Terms.season_value(annual.value, at["month"])
	if not season.is_ok:
		return season
	return Result.success({"slotId": slot["id"], "sponsorId": candidates[sponsor.value],
			"durationSeasons": duration.value + Section.MIN_SEASONS, "annualValueCents": annual.value,
			"season1ValueCents": season.value, "createdAt": at.duplicate(), "expiresAt": Terms.month_end(at)})


static func is_expired(offer: Dictionary, at: Dictionary) -> bool:
	return SimInstant.is_before(offer["expiresAt"], at)


# --- Aceite e recusa (§4.5) ---------------------------------------------------

static func decline(team: Dictionary, offer_id: String) -> Result:
	var offers: Array = team["section"]["offers"]
	if _with(offers, "id", offer_id).is_empty():
		return _refused("offer_not_found")
	return Result.success(_effect(team["section"], {"offers": _without(offers, "id", offer_id)}))


## Assina, pede a assinatura junto com a parcela do mês e tira as outras ofertas
## do espaço e as da mesma marca.
static func accept(team: Dictionary, slice: Dictionary, now: Dictionary, offer_id: String) -> Result:
	var at: Dictionary = now["instant"]
	var found := _with(team["section"]["offers"], "id", offer_id)
	if found.is_empty():
		return _refused("offer_not_found")
	var offer: Dictionary = found[0]
	var contracts: Array = team["section"]["contracts"]
	if is_expired(offer, at):
		return _refused("offer_expired")
	if not _with(contracts, "slotId", offer["slotId"]).is_empty():
		return _refused("slot_occupied")
	if not _with(contracts, "sponsorId", offer["sponsorId"]).is_empty():
		return _refused("sponsor_already_contracted")
	var plan := Terms.payment_plan(slice["references"][team["categoryId"]], offer["season1ValueCents"], at)
	if not plan.is_ok:
		return plan
	var allocated := Allocator.allocate(team["nextEntityId"], Section.CONTRACT_NAMESPACE)
	if not allocated.is_ok:
		return allocated
	var id: String = allocated.value["id"]
	var contract := {"id": id, "slotId": offer["slotId"], "sponsorId": offer["sponsorId"], "startSeason": at["season"],
			"durationSeasons": offer["durationSeasons"], "annualValueCents": offer["annualValueCents"],
			"season1ValueCents": offer["season1ValueCents"], "signedAt": at.duplicate(), "schedule": plan.value["schedule"],
			"finalShareCents": plan.value["finalCents"], "finalShareStatus": Section.FINAL_DORMANT}
	var offers := _without(_without(team["section"]["offers"], "slotId", offer["slotId"]), "sponsorId", offer["sponsorId"])
	var effect := _effect(team["section"], {"offers": offers, "contracts": contracts + [contract]})
	effect["newIds"] = [Section.CONTRACT_NAMESPACE]
	_request_income(effect, Section.SPONSOR_INCOME, plan.value["signingCents"], id, "%s:0" % id)
	_emit(effect, SPONSOR_SIGNED, {"contractId": id, "slotId": offer["slotId"], "sponsorId": offer["sponsorId"],
			"season1ValueCents": offer["season1ValueCents"]})
	return Result.success(effect)


# --- Vencimentos (§4.4 a §4.6) --------------------------------------------------

## Processa o que vence em `now` (instante e fase).
static func process_due(team: Dictionary, slice: Dictionary, now: Dictionary, random: RefCounted) -> Result:
	var section: Dictionary = team["section"]
	var at: Dictionary = now["instant"]
	if now["phase"] == Section.NOTICE_PHASE:
		if _is_at(section["nextOffersAt"], at):
			return _generate(team, slice, at, MONTHLY_OFFERS, random)
		return Result.success(_effect(section))
	var effect := _effect(section)
	if now["phase"] == Section.INCOME_PHASE:
		if _is_at(section["nextBroadcastAt"], at):
			_request_income(effect, Section.BROADCAST_INCOME, slice["references"][team["categoryId"]]["broadcastCents"],
					team["teamId"], "broadcast:%d" % at["season"])
			effect["section"]["nextBroadcastAt"] = null
		_pay_installments(effect, at)
	return Result.success(effect)


## Um pedido por contrato, com a referência dele: o razão identifica o que cada
## patrocinador pagou (B2).
static func _pay_installments(effect: Dictionary, at: Dictionary) -> void:
	var paid: Array = []
	var contracts: Array = []
	for contract: Dictionary in effect["section"]["contracts"]:
		var schedule: Array = contract["schedule"]
		if schedule.is_empty() or not SimInstant.equals(schedule[0]["dueAt"], at):
			contracts.append(contract)
			continue
		var due: Dictionary = schedule[0]
		_request_income(effect, Section.SPONSOR_INCOME, due["amountCents"], contract["id"],
				"%s:%d" % [contract["id"], due["installment"]])
		paid.append({"contractId": contract["id"], "installment": due["installment"], "amountCents": due["amountCents"]})
		contracts.append(contract.merged({"schedule": schedule.slice(1)}, true))
	if paid.is_empty():
		return
	effect["section"]["contracts"] = contracts
	_emit(effect, INSTALLMENTS_PAID, {"at": at.duplicate(), "items": paid})


# --- Receita prevista (§4.8) -----------------------------------------------------

## [{at, kind, amountCents, referenceId}] do que está agendado até `until`
## (data), por instante; no mesmo instante, a transmissão e depois os contratos.
static func scheduled_income(team: Dictionary, slice: Dictionary, until: Dictionary) -> Array:
	var limit := SimInstant.at_hour(until, SimInstant.LAST_HOUR)
	var out: Array = []
	if team["section"]["nextBroadcastAt"] != null:
		out.append({"at": team["section"]["nextBroadcastAt"].duplicate(), "kind": Section.BROADCAST_INCOME,
				"amountCents": slice["references"][team["categoryId"]]["broadcastCents"], "referenceId": team["teamId"]})
	for contract: Dictionary in team["section"]["contracts"]:
		for p: Dictionary in contract["schedule"]:
			out.append({"at": p["dueAt"].duplicate(), "kind": Section.SPONSOR_INCOME, "amountCents": p["amountCents"],
					"referenceId": contract["id"]})
	out = out.filter(func(i: Dictionary) -> bool: return not SimInstant.is_before(limit, i["at"]))
	var position := {}  # sort_custom não é estável: a posição original desempata
	for i in out.size():
		position[out[i]] = i
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var order := SimInstant.compare(a["at"], b["at"])
		return order < 0 or (order == 0 and position[a] < position[b]))
	return out


# --- Efeito ---------------------------------------------------------------------

static func _effect(section: Dictionary, changes: Dictionary = {}) -> Dictionary:
	return {"section": section.merged(changes, true), "newIds": [], "events": []}


static func _request_income(effect: Dictionary, kind: String, amount: int, reference: String, key: String) -> void:
	_emit(effect, INCOME_REQUESTED, {"kind": kind, "amountCents": amount, "referenceId": reference, "key": key})


static func _emit(effect: Dictionary, name: String, payload: Dictionary) -> void:
	(effect["events"] as Array).append({"name": name, "payload": payload})


static func _is_at(scheduled: Variant, at: Dictionary) -> bool:
	return scheduled != null and SimInstant.equals(scheduled, at)


static func _with(items: Array, field: String, value: String) -> Array:
	return items.filter(func(i: Dictionary) -> bool: return i[field] == value)


static func _without(items: Array, field: String, value: String) -> Array:
	return items.filter(func(i: Dictionary) -> bool: return i[field] != value)


static func _refused(reason: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": "payload.offerId"})
