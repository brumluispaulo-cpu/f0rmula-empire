extends RefCounted
## Visão geral da equipe constituída (DEV-007 §5; resolve R-DEV006-01).
## Pura: monta, a partir do estado `team_created` e do índice do catálogo, o
## DTO somente leitura do painel Início, com nomes PT-BR/EN resolvidos no
## catálogo (país, categoria, investidor e perfil, símbolo, pintura,
## instalações). Não depende das consultas de criação (recusadas após criar),
## não altera estado, sequência nem RNG, e não inventa campos futuros
## (campeonato, eventos, notificações): eles simplesmente não existem no DTO.
##
## DTO (todas as chaves sempre presentes; dinheiro em centavos int, USD):
##   catalogVersion, date {season, month, day}, reputation (décimos),
##   reputationBand {id, namePtBr, nameEn},
##   category {id, namePtBr, nameEn},
##   team {id, name, primaryColor, secondaryColor,
##         country {id, namePtBr, nameEn},
##         symbol {id, namePtBr, nameEn, geometryKey},
##         livery {id, namePtBr, nameEn, patternKey}},
##   investor {id, namePtBr, nameEn, profileId, profileNamePtBr, profileNameEn,
##             capitalCents, targetConstructorsPosition,
##             acceptedSeason, acceptedMonth, acceptedDay},
##   finance {currency: "USD", capitalReceivedCents, infrastructureCostCents,
##            cashCents, ledger [{entry, kind, amountCents, referenceId,
##            referenceNamePtBr, referenceNameEn, season, month, day}]},
##   facilities [{id, facilityId, namePtBr, nameEn, level, maxLevel,
##                mandatoryCore, costCents}] (ordem do estado)
## Falhas: INVALID_STATE `career_not_created` (outra fase) ou
## `unknown_reference` (referência sem entrada no catálogo ou, no livro-caixa,
## que o estado também não aceita: CareerState.is_ledger_reference).
##
## `referenceNamePtBr` e `referenceNameEn` vêm "" quando o lançamento cita algo
## sem nome no catálogo: a equipe (transmissão), um contrato de patrocínio, uma
## obrigação ou uma instalação que não existe mais. Quem mostra usa `kind`.

const Result := preload("res://core/contracts/result.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const Reputation := preload("res://core/domain/commercial/reputation.gd")

const CURRENCY := "USD"


static func build(state: Dictionary, index: Dictionary) -> Result:
	if state.get("phase") != CareerState.PHASE_TEAM_CREATED:
		return Result.failure(Result.INVALID_STATE, {"reason": "career_not_created", "field": "state.phase"})
	var options: Dictionary = index["creationOptions"]
	var team: Dictionary = state["team"]
	var refs := {
		"country": _find(options["countries"], team["countryId"]),
		"symbol": _find(options["symbols"], team["symbolId"]),
		"livery": _find(options["liveries"], team["liveryId"]),
		"investor": (index["offers"] as Dictionary).get(team["initialInvestor"]["investorId"], {}),
	}
	var category: Dictionary = options["entryCategory"]
	if category["id"] != state["categoryId"]:
		return _unknown("state.categoryId")
	for k: String in refs:
		if (refs[k] as Dictionary).is_empty():
			return _unknown("state.team.%s" % k)
	var facilities := _facilities(state["facilities"], index["facilities"])
	if facilities.is_empty() and not (state["facilities"] as Array).is_empty():
		return _unknown("state.facilities")
	var ledger := _ledger(state, refs["investor"], facilities, index)
	if ledger.is_empty():
		return _unknown("state.finance.ledger")
	return Result.success({
		"catalogVersion": state["catalogVersion"],
		"date": {"season": state["season"], "month": state["month"], "day": state["day"]},
		"reputation": state["reputation"],
		"reputationBand": Reputation.band(state["reputation"], index["reputationBands"]),
		"category": _named(category),
		"team": _team(team, refs),
		"investor": _investor(team["initialInvestor"], refs["investor"]),
		"finance": {"currency": CURRENCY, "capitalReceivedCents": state["finance"]["capitalReceivedCents"],
				"infrastructureCostCents": state["finance"]["infrastructureCostCents"],
				"cashCents": state["finance"]["cashCents"], "ledger": ledger},
		"facilities": facilities,
	})


static func _team(team: Dictionary, refs: Dictionary) -> Dictionary:
	var symbol := _named(refs["symbol"])
	symbol["geometryKey"] = refs["symbol"]["geometryKey"]
	var livery := _named(refs["livery"])
	livery["patternKey"] = refs["livery"]["patternKey"]
	return {"id": team["id"], "name": team["name"], "primaryColor": team["primaryColor"],
			"secondaryColor": team["secondaryColor"], "country": _named(refs["country"]), "symbol": symbol,
			"livery": livery}


static func _investor(accepted: Dictionary, offer: Dictionary) -> Dictionary:
	return {"id": offer["id"], "namePtBr": offer["namePtBr"], "nameEn": offer["nameEn"],
			"profileId": offer["profileId"], "profileNamePtBr": offer["profileNamePtBr"],
			"profileNameEn": offer["profileNameEn"], "capitalCents": accepted["capitalCents"],
			"targetConstructorsPosition": accepted["targetConstructorsPosition"],
			"acceptedSeason": accepted["acceptedSeason"], "acceptedMonth": accepted["acceptedMonth"],
			"acceptedDay": accepted["acceptedDay"]}


## Instalações do estado com nomes do catálogo; [] se alguma referência falta.
static func _facilities(owned: Array, catalog: Dictionary) -> Array:
	var out: Array = []
	for f: Dictionary in owned:
		var c: Dictionary = catalog.get(f["facilityId"], {})
		if c.is_empty():
			return []
		out.append({"id": f["id"], "facilityId": f["facilityId"], "namePtBr": c["namePtBr"],
				"nameEn": c["nameEn"], "level": f["level"], "maxLevel": c["maxLevel"],
				"mandatoryCore": c["mandatoryCore"], "costCents": f["costCents"]})
	return out


## Livro-caixa com o nome da referência (investidor ou instalação), "" se ela não
## tem nome no catálogo; [] se alguma referência for inválida.
static func _ledger(state: Dictionary, investor: Dictionary, facilities: Array, index: Dictionary) -> Array:
	var names := {investor["id"]: investor}
	for f: Dictionary in facilities:
		names[f["id"]] = f
	var out: Array = []
	for e: Dictionary in state["finance"]["ledger"]:
		var ref: Dictionary = names.get(e["referenceId"], {})
		if ref.is_empty() and not CareerState.is_ledger_reference(e["referenceId"], state, index):
			return []
		var line: Dictionary = e.duplicate(true)
		line["referenceNamePtBr"] = ref.get("namePtBr", "")
		line["referenceNameEn"] = ref.get("nameEn", "")
		out.append(line)
	return out


static func _find(items: Array, id: Variant) -> Dictionary:
	for it: Dictionary in items:
		if it["id"] == id:
			return it
	return {}


static func _named(c: Dictionary) -> Dictionary:
	return {"id": c["id"], "namePtBr": c["namePtBr"], "nameEn": c["nameEn"]}


static func _unknown(field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "unknown_reference", "field": field})
