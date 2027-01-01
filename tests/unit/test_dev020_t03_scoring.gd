extends RefCounted
## DEV-020 T03 — razão, escore, fator e desempate (§4.5, O-02), com sorteios
## roteirizados. Alvos das M3, M8, M9 e M11.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Scoring := preload("res://core/domain/market/offer_scoring.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const MECHANIC := {"free": true, "askingCents": 250000, "kind": "salary_capped", "groupId": "facility:garage", "functionId": P.MECHANIC}
const CLERK := {"free": true, "askingCents": 200000, "kind": "salary_other", "groupId": "facility:headquarters", "functionId": P.ADMINISTRATIVE}

## A ordem do catálogo, que decide o sorteio e o empate desde a DEV-025B (PEND-025A-06).
const ORDER := {"team:2": 0, "team:3": 1, "team:10": 2}


func _resolve(offers: Array, people: Dictionary, teams: Dictionary, draws: Array = [], at: Dictionary = D.at(12, 10)) -> Array:
	var source := C.ScriptedDraws.new(draws)
	var got := Resolution.resolve(offers, P.context(at, people, teams), P.market_slice().merged({"teamOrder": ORDER}, true), source)
	return [offers.map(func(o: Dictionary) -> String: return got[o["id"]]), source.bounds]


func test_ratio(t) -> void:
	for case: Array in [[250000, 10000], [250001, 10000], [250025, 10001], [374999, 14999], [375000, 15000], [375001, 15000], [500000, 15000],
			[Int64.MAX, 15000], [249999, 9999]]:
		t.eq(Scoring.ratio_bp(case[0], 250000, 15000), case[1], "oferta %d" % case[0])
	t.eq(Scoring.ratio_bp(700, 300, 25000), 23333, "limite acima de 2")
	t.eq(Scoring.ratio_bp(1000, 300, 25000), 25000, "limitada")


func test_score(t) -> void:
	var scoring: Dictionary = P.market_slice()["scoring"]
	t.eq(Scoring.score(scoring, 375000, 250000, 1000, 5), 100000, "máximo")
	t.eq(Scoring.score(scoring, 250000, 250000, 0, 1), 43000, "pedido exato, sem reputação, 1 temporada")
	t.eq(Scoring.score(scoring, 250000, 250000, 101, 1), 45525, "reputação em décimos")
	t.eq(Scoring.score(scoring, 300000, 250000, 100, 3), 48000 + 2500 + 9000, "60/25/15")


## O sorteio só existe na disputa: uma vez por proposta, em ordem de equipe.
func test_factor_is_drawn_only_in_a_dispute(t) -> void:
	var people := {"person:1": MECHANIC}
	t.eq(_resolve([P.bid(1, "team:1", "person:1", 250000)], people, {"team:1": {}}), [[""], []], "uma proposta: aceita, sem sorteio")
	t.eq(_resolve([P.bid(1, "team:1", "person:1", 250000), P.bid(2, "team:2", "person:1", 249999)], people, {"team:1": {}, "team:2": {}}),
			[["", "below_asking"], []], "a segunda não cobre o pedido: sem disputa (M3)")
	# Equipe 10 depois da 2: a ordem é a do catálogo. A primeira gaveta é da equipe 2.
	t.eq(_resolve([P.bid(1, "team:10", "person:1", 250000), P.bid(2, "team:2", "person:1", 250000)], people, {"team:10": {}, "team:2": {}}, [0, 1]),
			[["", "outbid"], [2001, 2001]], "a equipe 10 ficou com o fator maior")
	t.eq(_resolve([P.bid(1, "team:10", "person:1", 250000), P.bid(2, "team:2", "person:1", 250000)], people, {"team:10": {}, "team:2": {}}, [1, 0])[0],
			["outbid", ""], "e a 2, na ordem inversa")


## A08: a maior oferta não vence sempre; pesam reputação, duração e o fator.
func test_highest_offer_does_not_always_win(t) -> void:
	var people := {"person:1": MECHANIC}
	var bids := [P.bid(1, "team:1", "person:1", 270000), P.bid(2, "team:2", "person:1", 250000)]
	t.eq(_resolve(bids, people, {"team:1": {}, "team:2": {}}, [1000, 1000])[0], ["", "outbid"], "tudo igual: vence o salário")
	t.eq(_resolve(bids, people, {"team:1": {}, "team:2": {"reputationTenths": 600}}, [1000, 1000])[0], ["outbid", ""], "reputação maior (M8)")
	bids[1]["durationSeasons"] = 3
	t.eq(_resolve(bids, people, {"team:1": {}, "team:2": {}}, [1000, 1000])[0], ["outbid", ""], "contrato mais longo")
	bids[1]["durationSeasons"] = 1
	t.eq(_resolve(bids, people, {"team:1": {}, "team:2": {}}, [0, 2000])[0], ["outbid", ""], "fator de 0,9 contra 1,1")


## M9: empate na primeira do catálogo, em qualquer ordem de chegada.
func test_tie(t) -> void:
	var people := {"person:1": MECHANIC}
	var teams := {"team:2": {}, "team:10": {}, "team:3": {}}
	for order: Array in [["team:2", "team:3", "team:10"], ["team:10", "team:3", "team:2"], ["team:3", "team:10", "team:2"], ["team:10", "team:2", "team:3"]]:
		var bids: Array = range(3).map(func(i: int) -> Dictionary: return P.bid(i + 1, order[i], "person:1", 260000, 2))
		t.eq(_resolve(bids, people, teams, [700, 700, 700])[0], order.map(func(id: String) -> String: return "" if id == "team:2" else "outbid"), str(order))


## R7: a vencedora sem recursos é recusada pelo motivo dela e a próxima no
## escore é avaliada, sem novo sorteio.
func test_next_in_score(t) -> void:
	var bids := [P.bid(1, "team:1", "person:1", 375000, 5), P.bid(2, "team:2", "person:1", 300000, 3), P.bid(3, "team:3", "person:1", 250000)]
	var broke := {"freeCashCents": 0}
	t.eq(_resolve(bids, {"person:1": MECHANIC}, {"team:1": broke, "team:2": {}, "team:3": {}}, [1000, 1000, 1000]),
			[["insufficient_free_cash", "", "outbid"], [2001, 2001, 2001]], "a segunda leva")
	t.eq(_resolve(bids, {"person:1": MECHANIC}, {"team:1": broke, "team:2": {"freeMarginCents": 0}, "team:3": {"vacancies": {}}}, [1000, 1000, 1000])[0],
			["insufficient_free_cash", "cap_margin_exceeded", "capacity_exceeded"], "ninguém consegue")


## M11: caixa, margem e vagas aceitos no instante contam para as seguintes, por equipe.
func test_accumulates_per_team(t) -> void:
	var at := D.at(12, 1)  # dezembro inteiro, sem parcela: custo = salário
	var people := {"person:1": MECHANIC, "person:2": MECHANIC, "person:3": CLERK, "person:4": CLERK}
	var bids := [P.bid(1, "team:1", "person:1", 250000), P.bid(2, "team:1", "person:2", 250000), P.bid(3, "team:1", "person:3", 200000)]
	for case: Array in [[{}, ["", "", ""]],
			[{"freeCashCents": 700000}, ["", "", ""]], [{"freeCashCents": 699999}, ["", "", "insufficient_free_cash"]],
			[{"freeCashCents": 450000}, ["", "insufficient_free_cash", ""]],
			[{"freeMarginCents": 499999}, ["", "cap_margin_exceeded", ""]], [{"freeMarginCents": 500000}, ["", "", ""]],
			[{"vacancies": {"facility:garage": 1, "facility:headquarters": 1}}, ["", "capacity_exceeded", ""]]]:
		t.eq(_resolve(bids, people, {"team:1": case[0]}, [], at)[0], case[1], str(case[0]))
	bids[1]["teamId"] = "team:2"
	t.eq(_resolve(bids, people, {"team:1": {"freeCashCents": 450000}, "team:2": {"freeCashCents": 250000}}, [], at)[0], ["", "", ""], "cada equipe com o seu")


func test_refusals_and_failures(t) -> void:
	var people := {"person:1": MECHANIC, "person:2": MECHANIC.merged({"free": false}, true)}
	var bids := [P.bid(1, "team:1", "person:2", 300000), P.bid(2, "team:1", "person:9", 300000), P.bid(3, "team:1", "person:1", 249999)]
	t.eq(_resolve(bids, people, {"team:1": {}})[0], ["person_unavailable", "person_unavailable", "below_asking"], "motivos")
	t.eq(_resolve([P.bid(1, "team:1", "person:1", Int64.MAX)], people, {"team:1": {}})[0], ["calculation_failed"], "conta que não cabe (B5)")
	var closed := Resolution.resolve([P.bid(1, "team:1", "person:1", 250000), P.bid(2, "team:2", "person:1", 250000), P.bid(3, "team:2", "person:1", 1)],
			P.context(D.at(5, 1), people, {"team:1": {}, "team:2": {}}), P.market_slice(), BrokenDraws.new())
	t.eq(closed.values(), ["below_asking", "calculation_failed", "calculation_failed"], "sorteio indisponível")


class BrokenDraws extends RefCounted:
	func next_int(_bound: int) -> Result:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "x"})
