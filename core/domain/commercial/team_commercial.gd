extends RefCounted
## Regras comerciais de UMA equipe, do jogador ou da IA (DEV-015 §4.4 a §4.6).
## Puro: recebe os dados da equipe e devolve o efeito, sem aplicar nada.
##
##   team = {teamId, categoryId, reputationTenths, nextEntityId, section}
##   now  = instante; `random` = DrawScope (só `offers` sorteia)
##
## Sucesso: efeito {section, incomes: [pedido de economy_requests.INCOME],
## newIds: [namespace, ...] usados a partir de nextEntityId,
## events: [{name, payload}]}. `slice` é o recorte de commercial_slice.gd.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const Reputation := preload("res://core/domain/commercial/reputation.gd")
const Terms := preload("res://core/domain/commercial/sponsor_terms.gd")
const Section := preload("res://core/domain/commercial/commercial_section.gd")

const OFFERS_GENERATED := "offers_generated"
const SPONSOR_SIGNED := "sponsor_signed"
const INSTALLMENTS_PAID := "installments_paid"
const BROADCAST_KIND := Section.BROADCAST_KIND
const OPENING_OFFERS := 2
const MONTHLY_OFFERS := 1
const INCOME_PHASE := "income"
const OFFERS_PHASE := "notice"


# --- Agenda (§4.1) ------------------------------------------------------------

## Equipe recém-criada: ofertas da abertura, transmissão ainda hoje e a próxima
## geração no dia 1 do mês seguinte.
static func open(team: Dictionary, slice: Dictionary, now: Dictionary, random: RefCounted) -> Result:
	var section: Dictionary = team["section"].duplicate()
	section["nextBroadcastAt"] = SimInstant.at_hour(now, 0)
	return generate(team.merged({"section": section}, true), slice, now, random, OPENING_OFFERS)


## Seção de uma carreira que já existia sem o módulo: a hora não é conhecida,
## então tudo começa no dia seguinte; depois de 31/12 não há o que agendar (B1).
static func initial_section(today: Dictionary) -> Dictionary:
	var section := Section.empty()
	var tomorrow := SimInstant.add_hours(SimInstant.at_hour(today, 0), SimInstant.HOURS_PER_DAY)
	if tomorrow["season"] == today["season"]:
		section["nextBroadcastAt"] = tomorrow
		section["nextOffersAt"] = tomorrow.duplicate()
	return section


static func _next_offers_at(now: Dictionary) -> Variant:
	return null if now["month"] == SimDate.MONTHS else Terms.first_of_month(now["season"], now["month"] + 1)


## Resposta de `next_due` (DEV-013 §4.3): null ou a menor posição pendente.
static func next_due(section: Dictionary) -> Variant:
	var found := {}
	for pair: Array in _pending(section):
		var position := SimInstant.position(pair[0], pair[1])
		var order := -1 if found.is_empty() else SimInstant.compare_positions(position, found["position"])
		if order < 0:
			found = {"position": position, "keys": []}
		if order <= 0 and not found["keys"].has(pair[2]):
			found["keys"].append(pair[2])
	if found.is_empty():
		return null
	found["keys"].sort()
	return {"at": found["position"]["instant"], "phase": found["position"]["phase"],
			"items": found["keys"].map(func(key: String) -> Dictionary: return {"key": key, "mandatory": false})}


## [instante, fase, chave] de tudo que ainda vence.
static func _pending(section: Dictionary) -> Array:
	var out: Array = []
	if section["nextBroadcastAt"] != null:
		out.append([section["nextBroadcastAt"], INCOME_PHASE, "broadcast"])
	if section["nextOffersAt"] != null:
		out.append([section["nextOffersAt"], OFFERS_PHASE, "offers"])
	for c: Dictionary in section["contracts"]:
		if not c["schedule"].is_empty():
			out.append([c["schedule"][0]["dueAt"], INCOME_PHASE, "installments"])
	return out


# --- Ofertas (§4.4) -----------------------------------------------------------

## Retira as vencidas e gera `per_slot` ofertas por espaço vago, na ordem dos
## espaços. Sorteia, por oferta, o patrocinador e depois a duração.
static func generate(team: Dictionary, slice: Dictionary, now: Dictionary, random: RefCounted, per_slot: int) -> Result:
	var section: Dictionary = team["section"].duplicate()
	var offers: Array = live_offers(section["offers"], now)
	var multiplier := Reputation.multiplier_bp(team["reputationTenths"], slice["reputation"])
	var new_ids: Array = []
	var next_id: int = team["nextEntityId"]
	for slot: Dictionary in slice["slots"]:
		if _contract_in(section["contracts"], slot["id"]):
			continue
		for _i in per_slot:
			var drawn := _draw(slice["sponsorIds"], section["contracts"] + offers, random)
			if not drawn.is_ok:
				return drawn
			if drawn.value == null:
				break
			var value := Terms.value(slot["principal"], slice["references"][team["categoryId"]], multiplier, now["month"])
			if not value.is_ok:
				return value
			var id := Allocator.allocate(next_id, Section.OFFER)
			if not id.is_ok:
				return id
			next_id = id.value["next"]
			new_ids.append(id.value["id"])
			offers.append({"id": id.value["id"], "slotId": slot["id"], "sponsorId": drawn.value["sponsorId"],
					"durationSeasons": drawn.value["durationSeasons"], "annualValueCents": value.value["annualValueCents"],
					"season1ValueCents": value.value["season1ValueCents"], "createdAt": now.duplicate(),
					"expiresAt": Terms.expires_at(now)})
	section["offers"] = offers
	section["nextOffersAt"] = _next_offers_at(now)
	return _effect(section, new_ids.map(func(_id: String) -> String: return Section.OFFER),
			[{"name": OFFERS_GENERATED, "payload": {"at": now.duplicate(), "offerIds": new_ids}}])


static func live_offers(offers: Array, now: Dictionary) -> Array:
	return offers.filter(func(o: Dictionary) -> bool: return not SimInstant.is_before(o["expiresAt"], now))


## null sem candidato, e aí não há sorteio.
static func _draw(sponsor_ids: Variant, taken: Array, random: RefCounted) -> Result:
	var busy := {}
	for item: Dictionary in taken:
		busy[item["sponsorId"]] = true
	var candidates: Array = [] if sponsor_ids == null else sponsor_ids.filter(func(id: String) -> bool: return not busy.has(id))
	if candidates.is_empty():
		return Result.success(null)
	var sponsor: Result = random.next_int(candidates.size())
	if not sponsor.is_ok:
		return sponsor
	var duration: Result = random.next_int(Section.MAX_SEASONS)
	return duration if not duration.is_ok else Result.success(
			{"sponsorId": candidates[sponsor.value], "durationSeasons": duration.value + Section.MIN_SEASONS})


static func _contract_in(contracts: Array, slot_id: String) -> bool:
	return contracts.any(func(c: Dictionary) -> bool: return c["slotId"] == slot_id)


# --- Aceite e recusa (§4.5) ------------------------------------------------------

static func accept(team: Dictionary, slice: Dictionary, now: Dictionary, offer_id: String) -> Result:
	var section: Dictionary = team["section"].duplicate()
	var offer := _offer(section["offers"], offer_id)
	if offer.is_empty():
		return _unknown_offer()
	if SimInstant.is_before(offer["expiresAt"], now):
		return _refused("offer_expired")
	if _contract_in(section["contracts"], offer["slotId"]):
		return _refused("slot_occupied")
	if section["contracts"].any(func(c: Dictionary) -> bool: return c["sponsorId"] == offer["sponsorId"]):
		return _refused("sponsor_already_contracted")
	var plan := Terms.plan(offer["season1ValueCents"], slice["references"][team["categoryId"]], now)
	if not plan.is_ok:
		return plan
	var id := Allocator.allocate(team["nextEntityId"], Section.CONTRACT)
	if not id.is_ok:
		return id
	var contract := {"id": id.value["id"], "slotId": offer["slotId"], "sponsorId": offer["sponsorId"],
			"startSeason": now["season"], "durationSeasons": offer["durationSeasons"],
			"annualValueCents": offer["annualValueCents"], "season1ValueCents": offer["season1ValueCents"],
			"signedAt": now.duplicate(), "schedule": plan.value["schedule"], "finalShareCents": plan.value["finalShareCents"],
			"finalShareStatus": Section.FINAL_SHARE_DORMANT}
	section["contracts"] = section["contracts"] + [contract]
	section["offers"] = section["offers"].filter(func(o: Dictionary) -> bool:
		return o["slotId"] != offer["slotId"] and o["sponsorId"] != offer["sponsorId"])
	return _effect(section, [Section.CONTRACT], [{"name": SPONSOR_SIGNED, "payload": {"contractId": contract["id"],
			"slotId": contract["slotId"], "sponsorId": contract["sponsorId"], "season1ValueCents": contract["season1ValueCents"]}}],
			[_income(Section.INCOME_KIND, plan.value["dueNowCents"], contract["id"], "signature")])


static func decline(team: Dictionary, offer_id: String) -> Result:
	var section: Dictionary = team["section"].duplicate()
	if _offer(section["offers"], offer_id).is_empty():
		return _unknown_offer()
	section["offers"] = section["offers"].filter(func(o: Dictionary) -> bool: return o["id"] != offer_id)
	return _effect(section)


static func _offer(offers: Array, id: String) -> Dictionary:
	for o: Dictionary in offers:
		if o["id"] == id:
			return o
	return {}


static func _unknown_offer() -> Result:
	return Result.failure(Result.NOT_FOUND, {"reason": "unknown_offer", "field": "payload.offerId"})


static func _refused(reason: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": "payload.offerId"})


# --- Recebimentos (§4.5 e §4.6) ---------------------------------------------------

## O que entra em `now`, na fase `income`: a transmissão e um pedido por
## contrato com parcela neste instante (B2).
static func collect(team: Dictionary, slice: Dictionary, now: Dictionary) -> Result:
	var section: Dictionary = team["section"].duplicate()
	var incomes: Array = []
	if section["nextBroadcastAt"] != null and SimInstant.equals(section["nextBroadcastAt"], now):
		section["nextBroadcastAt"] = null
		incomes.append(_income(BROADCAST_KIND, slice["references"][team["categoryId"]]["broadcastCents"], team["teamId"], "broadcast"))
	var paid: Array = []
	var contracts: Array = []
	for c: Dictionary in section["contracts"]:
		var schedule: Array = c["schedule"]
		if not schedule.is_empty() and SimInstant.equals(schedule[0]["dueAt"], now):
			var part: Dictionary = schedule[0]
			incomes.append(_income(Section.INCOME_KIND, part["amountCents"], c["id"], "installment"))
			paid.append({"contractId": c["id"], "installment": part["installment"], "amountCents": part["amountCents"]})
			c = c.merged({"schedule": schedule.slice(1)}, true)
		contracts.append(c)
	section["contracts"] = contracts
	return _effect(section, [], [] if paid.is_empty() else [{"name": INSTALLMENTS_PAID,
			"payload": {"at": now.duplicate(), "items": paid}}], incomes)


static func _income(kind: String, amount: int, reference: String, key: String) -> Dictionary:
	return {"kind": kind, "amountCents": amount, "referenceId": reference, "key": key}


# --- Receita futura (§4.8) ----------------------------------------------------------

## [{at, kind, referenceId, amountCents}] do que já é certo até o fim do dia
## `until`, por instante. A parte final, dormente, não entra.
static func scheduled_income(team: Dictionary, slice: Dictionary, until: Dictionary) -> Array:
	var section: Dictionary = team["section"]
	var out: Array = []
	if section["nextBroadcastAt"] != null:
		out.append({"at": section["nextBroadcastAt"], "kind": BROADCAST_KIND, "referenceId": team["teamId"],
				"amountCents": slice["references"][team["categoryId"]]["broadcastCents"]})
	for c: Dictionary in section["contracts"]:
		for part: Dictionary in c["schedule"]:
			out.append({"at": part["dueAt"], "kind": Section.INCOME_KIND, "referenceId": c["id"], "amountCents": part["amountCents"]})
	out = out.filter(func(i: Dictionary) -> bool: return not SimDate.is_before(until, i["at"]))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var order := SimInstant.compare(a["at"], b["at"])
		return order < 0 or (order == 0 and _reference_number(a) < _reference_number(b)))
	return out


## A transmissão (0) antes dos contratos, e estes pelo número do ID.
static func _reference_number(item: Dictionary) -> int:
	return Allocator.entity_number(item["referenceId"], Section.CONTRACT)


## Transmissão da temporada mais o que os contratos assinados nela pagam, sem a
## parte final: base do limite de crédito (DEV-017).
static func guaranteed_revenue(team: Dictionary, slice: Dictionary, season: int) -> Result:
	var sum := Result.success(slice["references"][team["categoryId"]]["broadcastCents"])
	for c: Dictionary in team["section"]["contracts"]:
		if sum.is_ok and c["startSeason"] == season:
			sum = Int64.add(sum.value, c["season1ValueCents"] - c["finalShareCents"])
	return sum


static func _effect(section: Dictionary, new_ids: Array = [], events: Array = [], incomes: Array = []) -> Result:
	return Result.success({"section": section, "newIds": new_ids, "events": events, "incomes": incomes})
