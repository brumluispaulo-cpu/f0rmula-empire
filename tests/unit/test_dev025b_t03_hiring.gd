extends RefCounted
## DEV-025B T03 — que vaga, quem e por quanto: a ordem da D05, o livre primeiro, a
## exceção da agressiva, o fator e o empate. Alvos das M1, M3, M9, M35 e M52.

const Obligations := preload("res://core/domain/economy/obligations.gd")
const Hiring := preload("res://core/domain/rivals/rival_hiring.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const V := preload("res://tests/fixtures/modules/review_lab.gd")

const ROOKIE := "rookie"


static func _is_role(role: String) -> Callable:
	return func(c: Dictionary) -> bool: return c["role"] == role


static func _works_as(function_id: String) -> Callable:
	return func(c: Dictionary) -> bool: return c["functionId"] == function_id


static func _offered(done: Dictionary) -> Array:
	return done["offers"].map(func(o: Dictionary) -> Array: return [o["personId"], o["role"], o["monthlyCents"], o["durationSeasons"], o["fromTeamId"]])


## Nasce completa: nada a contratar. Sem um titular e sem um mecânico, um de cada,
## titular antes da reserva; no mês, nunca duas propostas do mesmo tipo (M3).
func test_seats(t) -> void:
	var team := V.rich(V.team())
	var all := V.contracts(team)
	t.eq([Hiring.shortages(team, R.slice(), all), Hiring.open_role(team, P.people_slice(), all), Hiring.open_function(team, R.slice(), all)], [{}, "", ""], "quadro completo")
	var short := V.without(V.without(V.without(all, _is_role("titular")), _is_role("reserve")), _works_as(P.MECHANIC), 2)
	t.eq([Hiring.shortages(team, R.slice(), short), Hiring.open_role(team, P.people_slice(), short), Hiring.open_function(team, R.slice(), short)],
			[{P.MECHANIC: 2}, "titular", P.MECHANIC], "a maior falta")
	var market := V.market([V.staff(10, P.MECHANIC, 1, 250000), V.staff(11, P.MECHANIC, 1, 250000), V.staff(12, P.ENGINEER, 1, 1)],
			[V.driver(20, ROOKIE, 1000000, 50, 60), V.driver(21, ROOKIE, 1000000, 40, 60)])
	var done := V.decide(team, short, market)
	t.eq(_offered(done).map(func(o: Array) -> Array: return [o[0], o[1]]), [["person:20", "titular"], ["person:10", ""]], "um piloto e um mecânico, de menor ID no empate")
	t.eq(done["orders"].map(func(o: Dictionary) -> String: return o["reason"]), ["open_seat:titular", "open_seat:" + P.MECHANIC], "motivo de cada decisão")
	t.is_true(done["orders"].all(func(o: Dictionary) -> bool: return o["maxCents"] > 0), "com o valor máximo")


## Salário e duração de cada perfil sobre o mesmo pedido.
func test_terms_by_profile(t) -> void:
	for index in 6:
		var team := V.rich(V.team(index))
		var rules: Dictionary = R.slice()["decisions"]["profiles"][team["managementProfileId"]]
		var done := V.decide(team, V.without(V.contracts(team), _works_as(P.MECHANIC)), V.market([V.staff(10, P.MECHANIC, 1, 250001)]))
		t.eq(_offered(done), [["person:10", "", roundi(250001 * (10000 + rules["offerBonusBp"]) / 10000.0), rules["offerSeasons"], null]], team["managementProfileId"])


## Só procura quem tem equipe se nenhum livre serve; a agressiva compara todos (R-05).
func test_free_first(t) -> void:
	var team := V.rich(V.team())
	var short := V.without(V.contracts(team), _works_as(P.MECHANIC))
	var taken := V.staff(10, P.MECHANIC, 1, 250000, {"teamId": "rival_team:karoo", "feeCents": 900000})
	var free := V.staff(11, P.MECHANIC, 5, 250000)
	t.is_true(R.slice()["weights"][R.BRONZE]["staff"][0] > R.slice()["weights"][R.BRONZE]["staff"][4], "controle: a faixa do contratado vale mais")
	t.eq(_offered(V.decide(V.as_profile(team, "balanced"), short, V.market([free], [], [taken])))[0].slice(0, 1), ["person:11"], "equilibrada: o livre")
	var bold := V.rich(V.team(5))
	t.eq(_offered(V.decide(bold, V.without(V.contracts(bold), _works_as(P.MECHANIC)), V.market([free], [], [taken])))[0].slice(0, 1), ["person:10"], "agressiva: o melhor")
	var offer: Array = _offered(V.decide(V.as_profile(team, "balanced"), short, V.market([], [], [taken])))[0]
	t.eq([offer[0], offer[4]], ["person:10", "rival_team:karoo"], "sem livre, o contratado, com a equipe de origem")
	t.eq(V.decide(team, short, V.market([], [], [taken.merged({"teamId": team["teamId"]}, true)]))["offers"], [], "nunca o próprio")


## O fator muda a escolha entre próximos, e não entre distantes (M9).
func test_factor(t) -> void:
	var team := V.rich(V.team())
	var short := V.without(V.contracts(team), _is_role("titular"))
	var near := V.market([], [V.driver(20, ROOKIE, 1000000, 60, 70), V.driver(21, ROOKIE, 1000000, 55, 70)])
	var far := V.market([], [V.driver(20, ROOKIE, 1000000, 60, 70), V.driver(21, ROOKIE, 1000000, 40, 50)])
	for case: Array in [[near, [0, 2000], "person:21"], [near, [2000, 0], "person:20"], [far, [0, 2000], "person:20"]]:
		var draws := P.C.ScriptedDraws.new(case[1].duplicate())
		t.eq([_offered(V.decide(team, short, case[0], draws))[0][0], draws.bounds.slice(0, 2)], [case[2], [2001, 2001]], "%s" % [case[1]])
	var tie := V.market([], [V.driver(21, ROOKIE, 1000000, 60, 70), V.driver(20, ROOKIE, 1000000, 60, 70)])
	t.eq(_offered(V.decide(team, short, tie))[0][0], "person:20", "empate: o menor ID, não a ordem da lista")


## Só a formadora soma o potencial estimado, e só o de quem está livre (M52).
func test_potential(t) -> void:
	var team := V.rich(V.team())
	var short := V.without(V.contracts(team), _is_role("titular"))
	var rows := [V.driver(20, ROOKIE, 1000000, 60, 60), V.driver(21, ROOKIE, 1000000, 55, 90)]
	t.eq(_offered(V.decide(V.as_profile(team, "developer"), short, V.market([], rows)))[0][0], "person:21", "formadora: o potencial")
	t.eq(_offered(V.decide(V.as_profile(team, "balanced"), short, V.market([], rows)))[0][0], "person:20", "equilibrada: o valor de hoje")
	var elsewhere: Array = rows.map(func(r: Dictionary) -> Dictionary: return r.merged({"teamId": "rival_team:karoo", "feeCents": 1}))
	t.eq(_offered(V.decide(V.as_profile(team, "developer"), short, V.market([], [], elsewhere)))[0][0], "person:20", "contratado: nem para a formadora")


## A reserva segura o funcionário, e não o piloto do 2 + 2 (M1, M35); com conta vencida,
## nem ele.
func test_reserve_and_arrears(t) -> void:
	var team := V.team(4)
	var all := V.contracts(team)
	var market := V.market([V.staff(10, all[0]["functionId"], 1, 300000)], [V.driver(20, ROOKIE, 300000, 50, 50)])
	var short := V.without(V.without(all, _is_role("titular")), _works_as(all[0]["functionId"]))
	var spare: int = 50000000 - R.cursor(team)["team"]["cashCents"]
	for o: Dictionary in team["economy"]["obligations"]:
		spare += o["amountCents"]
	var tight := V.rich(team, spare)
	var done := V.decide(tight, short, market)
	t.eq(_offered(done).map(func(o: Array) -> String: return o[1]), ["titular"], "só o piloto cabe: US$ 500 mil livres ficam abaixo da reserva")
	t.eq(_offered(V.decide(V.rich(tight), short, market)).size(), 2, "controle: com caixa, os dois")
	var late := V.rich(tight)
	late["economy"]["obligations"][0]["status"] = Obligations.OVERDUE
	t.eq(V.decide(late, short, market), {"teams": [late], "newIds": [], "offers": [], "orders": []}, "com vencida, nenhum gasto voluntário")


## A multa entra no custo de quem tem equipe.
func test_fee_counts(t) -> void:
	var team := V.as_profile(V.rich(V.team()), "balanced")
	var short := V.without(V.contracts(team), _works_as(P.MECHANIC))
	var row := V.staff(10, P.MECHANIC, 1, 250000, {"teamId": "rival_team:karoo", "feeCents": 777})
	var cost: int = V.decide(team, short, V.market([], [], [row]))["orders"][0]["maxCents"]
	t.eq(cost - V.decide(team, short, V.market([], [], [row.merged({"feeCents": 0}, true)]))["orders"][0]["maxCents"], 777, "até 31/12, mais a multa")
	t.eq(V.decide(team, short, V.market([], [], [row.merged({"feeCents": 1000000000000}, true)]))["offers"], [], "multa que não cabe")
