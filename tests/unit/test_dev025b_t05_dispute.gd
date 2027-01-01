extends RefCounted
## DEV-025B T05 — a disputa com rivais e com o contrato atual, e a tabela de envio e
## resposta da §4.7. Alvos das M11, M12, M17 e M41.

const Resolution := preload("res://core/domain/market/offer_resolution.gd")
const TeamMarket := preload("res://core/domain/market/team_market.gd")
const MarketSection := preload("res://core/domain/market/market_section.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const V := preload("res://tests/fixtures/modules/review_lab.gd")

const ME := "team:1"
const ASKING := 400000


static func _person(contract: Variant = null) -> Dictionary:
	return {"free": contract == null, "askingCents": ASKING, "kind": "salary_other", "groupId": "facility:headquarters", "functionId": P.ADMINISTRATIVE, "contract": contract}


static func _contract(team_id: String, monthly: int = ASKING, seasons: int = 1, fee: int = 0) -> Dictionary:
	return {"contractId": "staff_contract:9", "teamId": team_id, "monthlyCents": monthly, "seasonsLeft": seasons, "feeCents": fee}


static func _bid(number: int, team_id: String, monthly: int = ASKING, from: Variant = null, person: String = "person:1", seasons: int = 1) -> Dictionary:
	return P.bid(number, team_id, person, monthly, seasons).merged({"fromTeamId": from, "bandAtSend": null})


static func _resolve(bids: Array, people: Dictionary, draws: Array = [], teams: Dictionary = {}, lost: Dictionary = {}) -> Dictionary:
	var all := {}
	for id: String in [ME, "rival_team:arrecife", "rival_team:karoo", "rival_team:kolvanen"] + bids.map(func(b: Dictionary) -> String: return b["teamId"]):
		all[id] = teams.get(id, {})
	return Resolution.resolve(bids, P.context(D.at(3, 2), people, all).merged({"lost": lost}), V.market_slice(), P.C.ScriptedDraws.new(draws.duplicate()))


static func _reasons(got: Dictionary) -> Array:
	return got.values()


## Propostas iguais: o jogador, depois a ordem do catálogo, não a do ID nem a do nome
## (PEND-025A-06, M11).
func test_ties(t) -> void:
	var people := {"person:1": _person()}
	var got := _resolve([_bid(1, "rival_team:karoo"), _bid(2, "rival_team:arrecife"), _bid(3, ME)], people)
	t.eq(got, {"market_offer:3": "", "market_offer:2": "outbid", "market_offer:1": "outbid"}, "o jogador primeiro")
	got = _resolve([_bid(1, "rival_team:tamborine"), _bid(2, "rival_team:kolvanen")], people)
	t.eq(got, {"market_offer:2": "", "market_offer:1": "outbid"}, "Kolvanen vem antes de Tamborine no catálogo")
	# O sorteio segue a mesma ordem: o primeiro fator é o do jogador.
	got = _resolve([_bid(1, "rival_team:karoo"), _bid(3, ME)], people, [0, 2000])
	t.eq(got["market_offer:1"], "", "o segundo fator é o da rival")


func test_forty_two_teams(t) -> void:
	var bids: Array = []
	for id: String in R.slice()["byId"]:
		bids.append(_bid(bids.size() + 1, id))
	bids.append(_bid(42, ME))
	var got := _resolve(bids, {"person:1": _person()})
	t.eq([got.size(), got.values().count(""), got["market_offer:42"]], [42, 1, ""], "uma contratação entre 42")
	bids[20]["monthlyCents"] = ASKING * 2
	t.eq(_resolve(bids, {"person:1": _person()})["market_offer:21"], "", "a melhor oferta vence, seja de quem for")


## Com 41 propostas e o contrato atual em qualquer lugar da ordem, a ordenação é a mesma
## de uma conta à parte: muda para a melhor, se ela vence o contrato.
func test_forty_one_teams_for_one_contracted_person(t) -> void:
	var from := "rival_team:karoo"
	var ids: Array = [ME] + R.slice()["byId"].keys().filter(func(id: String) -> bool: return id != from)
	for shift: int in range(0, 41, 4):
		var bids: Array = range(41).map(func(i: int) -> Dictionary: return _bid(i + 1, ids[i], ASKING + 4000 * ((i * 7 + shift) % 41), from))
		for rank: int in [0, 20, 40]:
			var got := _resolve(bids, {"person:1": _person(_contract(from, ASKING + 4000 * rank))})
			var winners: Array = bids.filter(func(b: Dictionary) -> bool: return got[b["id"]] == "")
			t.eq(winners.map(func(b: Dictionary) -> int: return b["monthlyCents"]), [] if rank == 40 else [ASKING + 160000], "contrato no lugar %d, ordem %d" % [rank, shift])
			t.eq(got.values().count("outbid") + got.values().count("stayed_with_team") + winners.size(), 41, "todas respondidas")


## O contrato atual vence, perde e empata; no empate a pessoa fica (M12).
func test_current_contract(t) -> void:
	var at_karoo := {"person:1": _person(_contract("rival_team:karoo"))}
	var mine := [_bid(1, ME, ASKING, "rival_team:karoo")]
	t.eq(_reasons(_resolve(mine, at_karoo)), ["stayed_with_team"], "empate: fica")
	t.eq(_reasons(_resolve([mine[0].merged({"monthlyCents": ASKING * 2}, true)], at_karoo)), [""], "oferta melhor: muda")
	t.eq(_reasons(_resolve([_bid(1, ME, ASKING + 4000, "rival_team:karoo")], at_karoo, [0, 2000])), ["stayed_with_team"], "com o mesmo fator sorteado dos dois lados")
	t.eq(_reasons(_resolve([mine[0].merged({"monthlyCents": ASKING - 1}, true)], at_karoo)), ["below_asking"], "a proposta cobre o pedido da faixa")
	var loyal := {"person:1": _person(_contract("rival_team:karoo", ASKING, 5))}
	t.eq(_reasons(_resolve([_bid(1, ME, ASKING + 4000, "rival_team:karoo")], loyal)), ["stayed_with_team"], "as temporadas que faltam pesam")
	t.eq(_reasons(_resolve([_bid(1, ME, ASKING + 4000, "rival_team:karoo")], at_karoo, [], {"rival_team:karoo": {"reputationTenths": 1000}})), ["stayed_with_team"],
			"e a reputação da equipe atual")
	var both := _resolve([_bid(1, ME, ASKING + 40000, "rival_team:karoo"), _bid(2, "rival_team:arrecife", ASKING, "rival_team:karoo")], at_karoo)
	t.eq(both, {"market_offer:1": "", "market_offer:2": "outbid"}, "quem perde para outra proposta ouve `outbid`")


## As cinco linhas da §4.7.
func test_sent_and_answered(t) -> void:
	for case: Array in [[null, null, "", "livre nas duas"], [null, _contract("rival_team:karoo", 1), "person_unavailable", "contratada na véspera não sai com multa (M41)"],
			["rival_team:karoo", _contract("rival_team:karoo", 1), "", "na mesma equipe: disputa"], ["rival_team:karoo", null, "", "rescindiu: regra dos livres"],
			["rival_team:karoo", _contract("rival_team:arrecife", 1), "person_unavailable", "mudou de equipe"]]:
		t.eq(_reasons(_resolve([_bid(1, ME, ASKING, case[0])], {"person:1": _person(case[1])})), [case[2]], case[3])


## Duas pessoas da mesma equipe no mesmo instante: só a primeira sai (M17). Quem já
## perdeu alguém no mês não perde outra.
func test_one_loss(t) -> void:
	var people := {"person:1": _person(_contract("rival_team:karoo", 1)), "person:2": _person(_contract("rival_team:karoo", 1)), "person:3": _person(_contract(ME, 1))}
	var bids := [_bid(1, ME, ASKING, "rival_team:karoo"), _bid(2, "rival_team:arrecife", ASKING, "rival_team:karoo", "person:2"),
			_bid(3, "rival_team:arrecife", ASKING, ME, "person:3")]
	t.eq(_reasons(_resolve(bids, people)), ["", "team_loss_limit", ""], "por ID")
	t.eq(_reasons(_resolve(bids, people, [], {}, {ME: true})), ["", "team_loss_limit", "team_loss_limit"], "o jogador também")
	bids[0]["monthlyCents"] = ASKING - 1
	t.eq(_reasons(_resolve(bids, people)), ["below_asking", "", ""], "recusada não conta como perda")


## Salário até 31/12 + multa contra o caixa livre; a multa fica fora do teto.
func test_fee_in_the_cash_check(t) -> void:
	var person := _person(_contract("rival_team:karoo", 1, 1, 1000)).merged({"kind": "salary_capped", "groupId": "facility:garage", "functionId": P.MECHANIC}, true)
	var cost := 0
	for cash: int in range(ASKING * 9, ASKING * 11, 100):
		if _reasons(_resolve([_bid(1, ME, ASKING, "rival_team:karoo")], {"person:1": _person(_contract("rival_team:karoo", 1))}, [], {ME: {"freeCashCents": cash}})) == [""]:
			cost = cash
			break
	t.is_true(cost > ASKING * 9, "controle: o custo sem multa é %d" % cost)
	for case: Array in [[{"freeCashCents": cost + 1000}, ""], [{"freeCashCents": cost}, "insufficient_free_cash"], [{"freeMarginCents": cost}, ""], [{"freeMarginCents": cost - 200}, "cap_margin_exceeded"]]:
		t.eq(_reasons(_resolve([_bid(1, ME, ASKING, "rival_team:karoo")], {"person:1": person}, [], {ME: case[0]})), [case[1]], "%s" % [case[0]])


## Envio: por equipe, uma proposta por pessoa; a equipe que já perdeu alguém no mês da
## resposta recusa; na virada do mês, não. A rival que não passa é cancelada (IA-001).
func test_sending(t) -> void:
	var at := D.at(3, 5)
	var section: Dictionary = TeamMarket.open(MarketSection.empty("career:x"), P.market_slice(), D.at(1, 1), P.stream()).value["section"]
	section["losses"] = [{"teamId": "rival_team:karoo", "personId": "person:7", "at": D.at(3, 2)}]
	var request := {"personId": "person:1", "role": "", "monthlyCents": ASKING, "durationSeasons": 1}
	var seats := {"facility:headquarters": 1}
	var team := {"teamId": ME, "nextEntityId": 600, "section": section}
	var held := _person(_contract("rival_team:karoo"))
	t.eq(TeamMarket.send(team, P.market_slice(), at, request, held, seats).context.get("reason"), "team_loss_limit", "já perdeu em março")
	t.ok(TeamMarket.send(team, P.market_slice(), D.at(3, 31, 9), request, held, seats), "resposta em 1/4: outro mês")
	t.eq(TeamMarket.send(team, P.market_slice(), at, request, _person(_contract(ME)), seats).context.get("reason"), "person_unavailable", "ninguém propõe ao próprio")
	var rows: Array = ["rival_team:arrecife", "rival_team:arrecife", "rival_team:kolvanen"].map(func(id: String) -> Dictionary: return request.merged({"teamId": id, "fromTeamId": null}))
	var sent: Dictionary = TeamMarket.send_all(section, 700, P.market_slice(), at, rows + [request.merged({"teamId": "rival_team:karoo", "fromTeamId": ME})],
			{"person:1": _person()}).value
	t.eq([sent["section"]["offers"].map(func(o: Dictionary) -> String: return o["teamId"]), sent["newIds"].size(), sent["events"]],
			[["rival_team:arrecife", "rival_team:kolvanen"], 2, []], "a repetida e a de origem trocada caem, sem evento ao jogador")
