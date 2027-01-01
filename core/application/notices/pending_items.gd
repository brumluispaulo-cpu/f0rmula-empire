extends RefCounted
## Pendências do jogador (DEV-030A §4.5), calculadas na hora por consultas: nada é
## guardado nem marcado como lido, e a linha some quando o assunto se resolve.
##
##   read(session) -> Result(dados), o que os assuntos precisam saber
##   list(dados) -> [{id, level, kind, args, target: {area, tab, itemId}}]
##
## Uma linha por assunto, em ordem de nível, data (`args.date`) e `id`. Cada assunto é
## uma função em `_subjects`; o novo acrescenta a sua linha ali e, se precisar, a
## consulta em QUERIES. `kind` escolhe o texto da tela; `args` são só dados.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const SeasonNotice := preload("res://core/application/time/season_notice.gd")
const TurnSummary := preload("res://core/application/time/turn_summary.gd")

const CRITICAL := "critical"
const IMPORTANT := "important"
const INFO := "info"
const LEVELS: Array[String] = [CRITICAL, IMPORTANT, INFO]

## Limites de apresentação: dizem quando avisar, não são regra de jogo. Todos
## incluem o próprio valor.
const OFFER_EXPIRES_DAYS := 3
const ANSWER_VISIBLE_DAYS := 7
const CONTRACT_IMPORTANT_DAYS := 30
const CONTRACT_NOTICE_DAYS := 90
const CAP_NEAR_PERCENT := 10

const COMPANY := "company"
const PEOPLE := "people"
const MARKET := "market"
## Destino reservado do Mercado: a lista de propostas.
const OFFERS_ITEM := "offers"
## Destinos reservados da Academia: a lista de jovens e a dos financiados.
const YOUTHS_ITEM := "youths"
const FUNDED_ITEM := "funded"

const QUERIES := {"now": "calendar:now", "delinquency": "economy:delinquency", "cap": "economy:cap", "sponsorOffers": "commercial:offers",
		"sponsors": "commercial:contracts", "staff": "people:staff", "drivers": "people:drivers", "market": "market:offers",
		"works": "facilities:works", "youths": "academy:list", "academy": "academy:capacity"}


static func read(session: RefCounted) -> Result:
	var data := {}
	for key: String in QUERIES:
		var asked := TurnSummary.ask(session, QUERIES[key])
		if not asked.is_ok:
			return asked
		data[key] = asked.value
	data["now"] = data["now"]["instant"]
	var projection := TurnSummary.ask(session, "economy:projection", {"until": {"season": data["now"]["season"], "month": 12, "day": 31}})
	if not projection.is_ok:
		return projection
	data["projection"] = projection.value["days"]
	var trains := _asks_if_trains(session, data)
	if not trains.is_ok:
		return trains
	data["trainsThisSeason"] = trains.value
	var ids: Array = (data["market"]["pending"] + data["market"]["answers"]).map(func(o: Dictionary) -> String: return o["personId"])
	var who := TurnSummary.ask(session, "people:identify", {"personIds": ids})
	if not who.is_ok:
		return who
	data["names"] = {}
	for person: Dictionary in who.value:
		data["names"][person["personId"]] = person["name"]
	return Result.success(data)


## Ainda há treino nesta temporada? É o mesmo para todos: pergunta por um jovem não
## financiado só, e só se há vaga. Sem vaga ou sem jovem, false.
static func _asks_if_trains(session: RefCounted, data: Dictionary) -> Result:
	var candidates: Array = data["youths"].filter(func(y: Dictionary) -> bool: return y["funding"] == null)
	if data["academy"]["free"] == 0 or candidates.is_empty():
		return Result.success(false)
	var quote := TurnSummary.ask(session, "academy:quote", {"personId": candidates[0]["personId"]})
	return quote if not quote.is_ok else Result.success(quote.value["evolvesThisSeason"])


static func list(data: Dictionary) -> Array:
	var out: Array = []
	for subject: Callable in _subjects():
		var item: Dictionary = subject.call(data)
		if not item.is_empty():
			out.append(item)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _order(a) < _order(b))
	return out


static func _subjects() -> Array[Callable]:
	return [_debt, _cap, _cash, _sponsor_offers, _staff_contracts, _driver_contracts, _sponsor_contracts, _sent, _answered, _works, _untrained, _youth_place, _can_sign]


static func _order(item: Dictionary) -> Array:
	return [LEVELS.find(item["level"]), SimDate.days_from_origin(item["args"]["date"]), item["id"]]


## Dias até 31/12 da temporada em que o contrato acaba, e o nível do aviso: "" acima
## de 90, "info" de 90 a 31, "important" daí em diante. A conta é uma só: as telas de
## contrato usam esta função.
static func contract_notice(today: Dictionary, end_season: int) -> Dictionary:
	var days := _days(today, {"season": end_season, "month": 12, "day": 31})
	var level := ""
	if days <= CONTRACT_IMPORTANT_DAYS:
		level = IMPORTANT
	elif days <= CONTRACT_NOTICE_DAYS:
		level = INFO
	return {"days": days, "level": level}


# --- Assuntos: {} se não há o que mostrar --------------------------------------

## Conta vencida, crise, insolvência ou carreira encerrada: uma linha, a mais grave.
static func _debt(data: Dictionary) -> Dictionary:
	var late: Dictionary = data["delinquency"]
	if late["stage"] == null:
		return {}
	var kind: String = "career_ended" if late["endedAt"] != null else {"alert": "overdue"}.get(late["stage"], late["stage"])
	var next: Variant = late["nextMilestoneAt"]
	return _item("debt", CRITICAL, kind, {"date": SimInstant.date_of(late["oldestDueAt"]), "count": late["overdue"].size(),
			"amountCents": late["overdueCents"], "days": late["days"], "daysLeft": null if next == null else _days(data["now"], next)},
			COMPANY, "finances")


## A margem já desconta o comprometido: pode ficar negativa sem o gasto ter passado
## do teto, e por isso os dois vão separados.
static func _cap(data: Dictionary) -> Dictionary:
	var cap: Dictionary = data["cap"]
	var margin: int = cap["marginCents"]
	if margin * 100 > cap["capCents"] * CAP_NEAR_PERCENT:
		return {}
	return _item("cap", CRITICAL if margin < 0 else IMPORTANT, "cap_over" if margin < 0 else "cap_near", {"date": SimInstant.date_of(data["now"]),
			"marginCents": margin, "spentCents": cap["spentCents"], "reservedCents": cap["reservedCents"], "capCents": cap["capCents"]},
			COMPANY, "finances")


## O primeiro dia abaixo de zero, só com a receita garantida.
static func _cash(data: Dictionary) -> Dictionary:
	for day: Dictionary in data["projection"]:
		if day["balanceCents"] < 0:
			return _item("cash", IMPORTANT, "cash_negative", {"date": day["date"], "amountCents": day["balanceCents"]}, COMPANY, "finances")
	return {}


static func _sponsor_offers(data: Dictionary) -> Dictionary:
	var offers: Array = []
	for slot: Dictionary in data["sponsorOffers"]["slots"]:
		offers.append_array(slot["offers"])
	if offers.is_empty():
		return {}
	var first := _earliest(offers, "expiresAt")
	return _item("sponsor_offers", IMPORTANT if _days(data["now"], first) <= OFFER_EXPIRES_DAYS else INFO, "sponsor_offers",
			{"date": first, "count": offers.size()}, COMPANY, "contracts", _only(offers, "slotId"))


static func _staff_contracts(data: Dictionary) -> Dictionary:
	var staff: Array = []
	for department: Dictionary in data["staff"]:
		staff.append_array(department["staff"])
	return _contracts(data, "staff_contracts", staff, "personId", PEOPLE, "staff")


static func _driver_contracts(data: Dictionary) -> Dictionary:
	return _contracts(data, "driver_contracts", data["drivers"], "personId", PEOPLE, "drivers")


static func _sponsor_contracts(data: Dictionary) -> Dictionary:
	var rows: Array = data["sponsors"].map(func(c: Dictionary) -> Dictionary:
		return {"contractId": c["id"], "sponsorId": c["sponsorId"], "endSeason": c["startSeason"] + c["durationSeasons"] - 1})
	return _contracts(data, "sponsor_contracts", rows, "contractId", COMPANY, "contracts")


## Os contratos que terminam numa mesma temporada têm o mesmo prazo; dos avisados, o
## mais próximo dá a data e o nível.
static func _contracts(data: Dictionary, kind: String, rows: Array, id_key: String, area: String, tab: String) -> Dictionary:
	var ending := rows.filter(func(r: Dictionary) -> bool: return contract_notice(data["now"], r["endSeason"])["level"] != "")
	if ending.is_empty():
		return {}
	var season: int = ending.map(func(r: Dictionary) -> int: return r["endSeason"]).min()
	var notice := contract_notice(data["now"], season)
	var args := {"date": {"season": season, "month": 12, "day": 31}, "count": ending.size(), "days": notice["days"]}
	if ending.size() == 1:
		args.merge({"name": ending[0].get("name"), "sponsorId": ending[0].get("sponsorId")})
	return _item(kind, notice["level"], kind, args, area, tab, _only(ending, id_key))


static func _sent(data: Dictionary) -> Dictionary:
	return _offers(data, "offers_sent", data["market"]["pending"], "respondsAt")


static func _answered(data: Dictionary) -> Dictionary:
	return _offers(data, "offers_answered", data["market"]["answers"].filter(func(a: Dictionary) -> bool:
		return _days(a["answeredAt"], data["now"]) <= ANSWER_VISIBLE_DAYS), "answeredAt")


static func _offers(data: Dictionary, kind: String, offers: Array, date_key: String) -> Dictionary:
	if offers.is_empty():
		return {}
	var args := {"date": _earliest(offers, date_key), "count": offers.size()}
	if offers.size() == 1:
		args.merge({"name": data["names"].get(offers[0]["personId"]), "accepted": offers[0].get("accepted")})
	return _item(kind, INFO, kind, args, MARKET, "hiring", OFFERS_ITEM)


## Obras em andamento. `lateDate`: o término mais próximo entre os que passam de
## 31/12, onde esta versão para; null se nenhum passa.
static func _works(data: Dictionary) -> Dictionary:
	var works: Array = data["works"]
	if works.is_empty():
		return {}
	var late := works.filter(func(w: Dictionary) -> bool: return SeasonNotice.passes_end(w["completesAt"], data["now"]))
	var args := {"date": _earliest(works, "completesAt"), "count": works.size(), "lateDate": null if late.is_empty() else _earliest(late, "completesAt")}
	if works.size() == 1:
		args.merge({"facilityId": works[0]["facilityId"], "level": works[0]["targetLevel"]})
	return _item("works", INFO, "works", args, COMPANY, "facilities", _only(works, "facilityId"))


## Financiado com a mensalidade do mês vencida. Diz a consequência; valor e dias são da
## linha da conta vencida.
static func _untrained(data: Dictionary) -> Dictionary:
	return _youths(data, "youth_untrained", IMPORTANT, func(y: Dictionary) -> bool: return not y["funding"]["monthPaid"],
			{"season": data["now"]["season"], "month": data["now"]["month"], "day": 1})


static func _youth_place(data: Dictionary) -> Dictionary:
	if not data["trainsThisSeason"]:
		return {}
	return _item("youth_place", INFO, "youth_place", {"date": SimInstant.date_of(data["now"]), "count": data["academy"]["free"]}, PEOPLE, "academy", YOUTHS_ITEM)


## Só quem já pode ser profissional tem faixa.
static func _can_sign(data: Dictionary) -> Dictionary:
	var waiting: Array = data["market"]["pending"].map(func(o: Dictionary) -> String: return o["personId"])
	return _youths(data, "youth_can_sign", INFO, func(y: Dictionary) -> bool: return y["band"] != null and not waiting.has(y["personId"]),
			SimInstant.date_of(data["now"]))


## Os financiados que atendem à condição: um leva a ele; vários, à lista.
static func _youths(data: Dictionary, kind: String, level: String, condition: Callable, date: Dictionary) -> Dictionary:
	var rows: Array = data["youths"].filter(func(y: Dictionary) -> bool: return y["funding"] != null and condition.call(y))
	if rows.is_empty():
		return {}
	var args := {"date": date, "count": rows.size()}
	if rows.size() == 1:
		args["name"] = rows[0]["name"]
	return _item(kind, level, kind, args, PEOPLE, "academy", rows[0]["personId"] if rows.size() == 1 else FUNDED_ITEM)


# --- Peças ---------------------------------------------------------------------

static func _item(id: String, level: String, kind: String, args: Dictionary, area: String, tab: String, item_id: String = "") -> Dictionary:
	return {"id": id, "level": level, "kind": kind, "args": args, "target": {"area": area, "tab": tab, "itemId": item_id}}


## O destino comum a todos, ou "" se são vários.
static func _only(rows: Array, key: String) -> String:
	return rows[0][key] if rows.all(func(r: Dictionary) -> bool: return r[key] == rows[0][key]) else ""


static func _earliest(rows: Array, key: String) -> Dictionary:
	var first: Dictionary = rows[0][key]
	for row: Dictionary in rows:
		if SimInstant.is_before(row[key], first):
			first = row[key]
	return SimInstant.date_of(first)


static func _days(from: Dictionary, to: Dictionary) -> int:
	return SimDate.days_from_origin(to) - SimDate.days_from_origin(from)
