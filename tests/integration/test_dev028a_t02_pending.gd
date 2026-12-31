extends RefCounted
## DEV-028A T02 — a cotação com as propostas já enviadas (§4.4, §4.8): vaga, caixa e teto
## esgotados só pela soma, vaga dividida, fila com pilotos e jovens, e a previsão contra
## a resposta de verdade. Alvos de M2, M3, M5 e M24.

const A := preload("res://tests/fixtures/modules/academy_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const T01 := preload("res://tests/integration/test_dev028a_t01_quote.gd")

const SEEDS := 14


static func _both(quote: Dictionary) -> Array:
	return [quote["freeVacancies"], quote["blockedBy"], quote["pendingOffers"], quote["freeVacanciesWithPending"], quote["blockedWithPending"]]


## Mecânico e engenheiro de corrida dividem as seis vagas da garagem (M24).
func test_shared_places(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 1, 1))
	for i in 5:
		P.propose(s, P.MECHANIC, 1 + i % 5)
	var race: Array = P.available(s, P.RACE_ENGINEER)
	t.eq(_both(T01.ask(s, race[0]["personId"])), [6, null, 5, 1, null], "sobra uma")
	P.propose(s, P.RACE_ENGINEER)
	t.eq(_both(T01.ask(s, race[1]["personId"])), [6, null, 6, 0, "capacity_exceeded"], "nenhuma, só pela soma")
	t.eq(_both(T01.ask(s, P.available(s, P.TECHNICIAN)[0]["personId"])).slice(1), [null, 6, T01.ask(s, P.available(s, P.TECHNICIAN)[0]["personId"])["freeVacancies"], null], "outro grupo não muda")
	# A mais, pelo comando: a vaga nunca fica negativa.
	P.propose(s, P.MECHANIC, 1)
	P.propose(s, P.MECHANIC, 2)
	t.eq(_both(T01.ask(s, race[1]["personId"])), [6, null, 8, 0, "capacity_exceeded"], "nunca negativa")


## A pendente à própria pessoa não entra na conta dela.
func test_own_offer_is_left_out(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 1, 1))
	var sent := P.propose(s, P.MECHANIC)
	t.eq(_both(T01.ask(s, sent["personId"])), [6, null, 1, 6, null], "a mesma pessoa")


## Cabe sozinha e não cabe junto, por caixa e por teto; e não cabe nem sozinha (M2, M5).
func test_money_runs_out_by_the_sum(t) -> void:
	for case: Array in [["insufficient_free_cash", P.leave_cash], ["cap_margin_exceeded", P.leave_margin]]:
		var s := P.career()
		C.go_to(s, D.at(1, 1, 1))
		var people := P.available(s, P.MECHANIC, 1)
		var cost: int = T01.ask(s, people[0]["personId"])["untilSeasonEndCents"]
		case[1].call(s, cost * 2 - 1)
		t.eq(_both(T01.ask(s, people[1]["personId"])), [6, null, 0, 6, null], "%s: cabe" % case[0])
		t.ok(P.offer(s, people[0]["personId"], people[0]["askingMonthlyCents"]), "primeira")
		t.eq(_both(T01.ask(s, people[1]["personId"])), [6, null, 1, 5, case[0]], "%s: só junto não cabe" % case[0])
		var rich: Dictionary = P.available(s, P.MECHANIC, 5)[0]
		t.eq(T01.ask(s, rich["personId"])["blockedBy"], case[0], "%s: nem sozinha" % case[0])


## A fila é por ordem de envio: a nova vem depois das pendentes, e não antes (M3).
func test_new_one_comes_last(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 1, 1))
	for i in 6:
		P.propose(s, P.MECHANIC, 1 + i % 5)
	var extra: Dictionary = P.available(s, P.MECHANIC).filter(func(p: Dictionary) -> bool: return not p["offerPending"])[0]
	t.eq(_both(T01.ask(s, extra["personId"])), [6, null, 6, 0, "capacity_exceeded"], "as seis de antes ficam com as vagas")


## Piloto titular, reserva e jovem de 18 anos na mesma fila: cada um no seu lugar.
func test_drivers_and_youths_in_the_queue(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(12, 20, 1))
	var adult: Array = A.ask(s, "list").value.filter(func(y: Dictionary) -> bool: return y["age"] >= 18)
	t.is_true(adult.size() > 0, "há jovem de 18 anos em dezembro")
	P.propose_driver(s, P.TITULAR)
	P.propose_driver(s, P.TITULAR)
	P.propose_driver(s, P.RESERVE)
	var youth: String = adult[0]["personId"]
	var seats: int = T01.ask(s, youth, {"role": P.RESERVE})["freeVacancies"]
	t.eq([T01.ask(s, youth, {"role": P.TITULAR})["blockedWithPending"], T01.ask(s, youth, {"role": P.RESERVE})["freeVacanciesWithPending"]], ["roster_full", seats - 1], "elenco pela soma")
	t.ok(P.offer_driver(s, youth, P.RESERVE, T01.ask(s, youth, {"role": P.RESERVE})["askingMonthlyCents"]), "proposta ao jovem")
	t.eq(T01.ask(s, P.drivers(s)[5]["personId"], {"role": P.RESERVE})["freeVacanciesWithPending"], maxi(seats - 2, 0), "o jovem ocupa lugar")
	t.eq(T01.ask(s, P.available(s, P.MECHANIC)[0]["personId"])["freeVacanciesWithPending"], 6, "e não ocupa vaga de funcionário")


## A previsão de cada proposta, feita no envio, contra a resposta do dia seguinte (A05).
func test_prediction_is_the_answer(t) -> void:
	var sent := 0
	var refused := {}
	for seed_value in range(1, SEEDS + 1):
		var s := P.career([L.AERO] if seed_value % 2 == 0 else [], [], true, seed_value)
		C.go_to(s, D.at(1 + seed_value % 11, 1 + seed_value * 2 % 27, 3))
		if seed_value % 3 == 1:
			P.leave_cash(s, 30000000)
		elif seed_value % 3 == 2:
			P.leave_margin(s, 25000000)
		var predicted := {}
		var left := {}
		for i in 14:
			var quote := _next(s, i, seed_value)
			if quote.is_empty():
				continue
			predicted[quote["personId"]] = quote["blockedWithPending"]
		for function_id in P.FUNCTIONS:
			var other: Array = P.available(s, function_id).filter(func(p: Dictionary) -> bool: return not p["offerPending"])
			left[function_id] = T01.ask(s, other[0]["personId"])["freeVacanciesWithPending"]
		C.go_to(s, T01.ask(s, P.available(s, P.MECHANIC)[0]["personId"])["startsAt"].merged({"hour": 1}, true))
		for id: String in predicted:
			t.eq(P.answer(s, id), [predicted[id] == null, predicted[id]], "carreira %d, %s" % [seed_value, id])
			sent += 1
			refused[predicted[id]] = true
		for function_id in P.FUNCTIONS:
			t.eq(T01.ask(s, P.available(s, function_id)[0]["personId"])["freeVacancies"], left[function_id], "carreira %d, vagas de %s depois" % [seed_value, function_id])
	print("[dev028a] %d propostas previstas" % sent)
	t.is_true(sent >= 100, "%d propostas" % sent)
	for reason: Variant in [null, "capacity_exceeded", "insufficient_free_cash", "cap_margin_exceeded"]:
		t.is_true(refused.has(reason), "houve %s" % [reason])


## Cota e envia a proposta número `i`: funcionários de todas as funções e pilotos.
static func _next(s: RefCounted, i: int, seed_value: int) -> Dictionary:
	var params := {}
	if i % 5 == 4:
		var driver: Dictionary = P.drivers(s).filter(func(p: Dictionary) -> bool: return not p["offerPending"])[seed_value % 8]
		params = {"personId": driver["personId"], "role": P.TITULAR if i % 2 == 0 else P.RESERVE}
	else:
		# Um terço das carreiras insiste na garagem, para faltar vaga.
		var functions: Array = [P.MECHANIC, P.RACE_ENGINEER] if seed_value % 3 == 0 else P.FUNCTIONS
		var free := P.available(s, functions[(i * 3 + seed_value) % functions.size()]).filter(func(p: Dictionary) -> bool: return not p["offerPending"])
		params = {"personId": free[(i * 5 + seed_value) % free.size()]["personId"]}
	var quote: Dictionary = T01.ask(s, params["personId"], params)
	quote = T01.ask(s, params["personId"], params.merged({"monthlyCents": quote["askingMonthlyCents"] + 10000 * (i % 3), "durationSeasons": 1 + i % 5}))
	var payload: Dictionary = params.merged({"monthlyCents": quote["monthlyCents"], "durationSeasons": quote["durationSeasons"]})
	return quote if s.execute(P.F.cmd("market:offer", payload)).is_ok else {}
