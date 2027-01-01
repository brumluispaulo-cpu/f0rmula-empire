extends RefCounted
## DEV-023+024 T07 — venda do centro com vaga ocupada e assinatura do jovem a
## partir dos 18 (§4.5, A03, A06, A09). Alvos das M9, M15 e M17.

const PeopleSection := preload("res://core/domain/people/people_section.gd")
const DriverBand := preload("res://core/domain/people/driver_band.gd")
const Evolution := preload("res://core/domain/drivers/evolution.gd")
const A := preload("res://tests/fixtures/modules/academy_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


func test_selling_the_centre(t) -> void:
	var s := A.career(1)
	A.fund(s, A.youth_ids(s)[0])
	var before := M.fingerprint(s)
	t.eq([L.deep(L.sell(s, L.TRAINING)), M.fingerprint(s) == before], ["capacity_occupied", true], "vaga ocupada, nada muda")
	A.run(s, "end_funding", {"personId": A.youth_ids(s)[0]})
	t.ok(L.sell(s, L.TRAINING), "sem financiado, vende")
	t.eq(L.why(A.fund(s, A.youth_ids(s)[0])), ["INVALID_STATE", "no_vacancy"], "e não há mais vaga")
	t.ok(M.restore(A.snapshot(s), A.registry(1)), "o save abre")


func test_underage(t) -> void:
	var s := A.career()
	var first: Array = A.birthdays(s)[0]
	t.is_true(A.birthdays(s).size() >= 2, "controle: há quem faça 18 no ano")
	var eve: Dictionary = first[1].merged({"day": first[1]["day"] - 1}, true)
	t.is_true(eve["day"] >= 1, "controle: a véspera é do mesmo mês")
	C.go_to(s, A.day(eve))
	for r: Array in [L.why(P.offer_driver(s, first[0], "titular", 1000000)), L.why(P.ask(s, "market:quote", {"personId": first[0], "role": "titular"}))]:
		t.eq(r, ["INVALID_STATE", "underage"], "aos 17, nem proposta nem cotação")
	t.eq(A.row(s, first[0])["band"], null, "nem faixa")
	C.go_to(s, A.day(first[1]))
	t.eq(P.ask(s, "market:quote", {"personId": first[0], "role": "titular"}).value["askingMonthlyCents"], A.row(s, first[0])["titularMonthlyCents"], "aos 18, cotação")
	t.ok(P.offer_driver(s, first[0], "titular", A.row(s, first[0])["titularMonthlyCents"]), "e proposta")
	t.eq(P.market(s)["offers"][0]["bandAtSend"], A.row(s, first[0])["band"], "com a faixa do envio")
	t.eq(L.why(P.offer_driver(s, first[0], "", 1000000)), ["INVALID_ARGUMENT", "invalid_role"], "papel é obrigatório")


## Titular financiado e observado; reserva não financiado.
func test_signing(t) -> void:
	var s := A.career()
	var two: Array = A.birthdays(s).slice(0, 2)
	A.fund(s, two[0][0])
	A.fund(s, A.youth_ids(s)[11] if A.youth_ids(s)[11] != two[0][0] else A.youth_ids(s)[10])
	for x: Array in two:
		A.run(s, "watch", {"personId": x[0]})
	C.go_to(s, A.day(two[1][1]))
	var funding: Dictionary = A.section(s)["fundings"].filter(func(f: Dictionary) -> bool: return f["personId"] == two[0][0])[0]
	var before := {}
	for x: Array in two:
		before[x[0]] = A.youth(s, x[0]).merged({"band": A.row(s, x[0])["band"]})
	t.is_true(before[two[0][0]]["progress"].max() > 0, "controle: treinou")
	t.ok(P.offer_driver(s, two[0][0], "titular", A.row(s, two[0][0])["titularMonthlyCents"], 2), "titular")
	t.ok(P.offer_driver(s, two[1][0], "reserve", A.row(s, two[1][0])["reserveMonthlyCents"]), "reserva")
	C.go_to(s, D.at(D.now(s)["month"], D.now(s)["day"] + 1, 1))
	t.eq([P.answer(s, two[0][0]), P.answer(s, two[1][0])], [[true, null], [true, null]], "aceitas pelo pedido do papel")
	var section := P.people(s)
	for x: Array in two:
		var driver := PeopleSection.find(section["drivers"], "personId", x[0])
		var expected: Dictionary = before[x[0]].merged({"reserved": PeopleSection.RESERVED})
		expected.erase(PeopleSection.FUNDER)  # só do jovem (DEV-025B)
		t.eq(driver, expected, "conserva atributos, progresso e consumo do limite (A09)")
		t.eq([A.youth(s, x[0]), A.row(s, x[0])], [{}, {}], "deixa de ser jovem")
	t.eq(section["drivers"].map(func(d: Dictionary) -> int: return int(d["personId"].get_slice(":", 1))).max(), int(section["drivers"][-1]["personId"].get_slice(":", 1)), "na ordem das pessoas")
	t.eq([A.section(s)["fundings"].size(), A.section(s)["watchlist"], A.fees(s, funding["id"])], [1, [], []], "vaga livre, fora da observação e sem parcelas (M17)")
	t.eq([L.entries(s, "transfer_fee").size(), L.entries(s, "contract_termination").size()], [0, 0], "sem compensação")
	t.eq(P.ask(s, "people:drivers").value.map(func(d: Dictionary) -> String: return d["role"]), ["titular", "reserve"], "no elenco")
	t.eq(P.contract(s, two[0][0])["endSeason"], 2, "com o contrato pedido")
	var saved := A.snapshot(s)
	t.eq(A.snapshot(A.open(saved)), saved, "o save abre igual")
	var trained: Array = section["drivers"].duplicate(true)
	C.go_to(s, D.at(12, 1, 1))
	t.eq(P.people(s)["drivers"], trained, "e não evolui mais na 0.2.0 (M10)")
	P.terminate(s, P.contract(s, two[1][0])["id"])
	t.is_true(P.drivers(s).any(func(d: Dictionary) -> bool: return d["personId"] == two[1][0]), "rescindido, vai para o mercado como piloto")


## Financiados não ocupam vaga do elenco (M9); com 2 + 2, o jovem não cabe.
func test_roster(t) -> void:
	var s := A.career()
	for i in 4:
		A.fund(s, A.youth_ids(s)[i])
	P.hire_driver(s, "titular", 2)
	t.eq(P.staff_count(s), 2, "quatro financiados e dois titulares")
	var first: Array = A.birthdays(s)[0]
	C.go_to(s, A.day(first[1]))
	t.eq(L.why(P.offer_driver(s, first[0], "titular", 100000000)), ["INVALID_STATE", "roster_full"], "elenco cheio")
	t.ok(P.offer_driver(s, first[0], "reserve", A.row(s, first[0])["reserveMonthlyCents"]), "como reserva, cabe")


## Save com o jovem a um passo de mudar de faixa, com um vencimento que para o
## tempo em `month`/1 antes de `notice`.
func _near_the_next_band(month: int) -> Array:
	var s := A.career()
	var id: String = A.birthdays(s)[0][0]
	A.fund(s, id)
	C.go_to(s, D.at(month - 1, 28, 1))
	var edited := A.snapshot(s).duplicate(true)
	var youth := PeopleSection.find(edited["payload"]["modules"]["people"]["data"]["youths"], "personId", id)
	for i in 16:  # soma 45 × 16: empate entre a 1ª e a 2ª faixa, que dá a menor
		youth.merge({"values": youth["values"], "potentials": youth["potentials"]}, true)
		youth["values"][i] = 45
		youth["potentials"][i] = 80
		youth["progress"][i] = Evolution.UNIT - 1
		youth["gainsThisSeason"][i] = 0
	var clock := D.owner("clock", [D.item(D.at(month, 1), "income", "parada")])
	var bare := A.registry(4, [D.owner("clock")])
	edited["payload"]["modules"]["clock"] = M.restore(edited, bare).value.capture_snapshot().value["payload"]["modules"]["clock"]
	edited["payload"]["modules"]["clock"]["data"]["items"] = [D.item(D.at(month, 1), "income", "parada")]
	return [M.restore(edited, A.registry(4, [clock])).value, id]


## R2.3: a proposta sai em 1/M, antes do treino do dia; o treino muda a faixa e a
## resposta, em 2/M, ainda usa a do envio (M15).
func test_band_at_send(t) -> void:
	var made := _near_the_next_band(10)
	var s: RefCounted = made[0]
	D.step(s, D.at(10, 1, 5))
	t.eq(D.position(s), L.now(D.at(10, 1), "income"), "controle: antes da evolução")
	t.eq(A.row(s, made[1])["band"], P.ROOKIE, "faixa menor no envio")
	var asking: int = A.row(s, made[1])["titularMonthlyCents"]
	t.ok(P.offer_driver(s, made[1], "titular", asking), "propõe")
	C.go_to(s, D.at(10, 1, 5))
	t.eq(A.row(s, made[1])["band"], P.PROSPECT, "o treino mudou a faixa da consulta")
	t.eq(L.why(P.ask(s, "market:quote", {"personId": made[1], "role": "titular"}))[0], "OK", "cotação de hoje")
	t.is_true(A.row(s, made[1])["titularMonthlyCents"] > asking, "e o pedido de uma proposta nova")
	C.go_to(s, D.at(10, 2, 1))
	t.eq(P.answer(s, made[1]), [true, null], "o pedido do envio vale na resposta")
	t.eq(PeopleSection.find(P.people(s)["drivers"], "personId", made[1])["band"], P.ROOKIE, "e a faixa também (D4)")


## A resposta vem antes no mesmo dia 1: o treino pedido é ignorado, sem parar o tempo.
func test_answer_on_day_one(t) -> void:
	var s := A.career()
	var first: Array = A.birthdays(s)[0]
	A.fund(s, first[0])
	var month: int = first[1]["month"]
	var length: int = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][month - 1]
	C.go_to(s, D.at(month, length, 1))
	var before := A.youth(s, first[0])
	t.ok(P.offer_driver(s, first[0], "reserve", A.row(s, first[0])["reserveMonthlyCents"]), "propõe na véspera do dia 1")
	t.ok(D.turn(s), "o turno segue")
	t.eq(P.answer(s, first[0]), [true, null], "assinou em 1/%d" % (month + 1))
	t.eq(PeopleSection.find(P.people(s)["drivers"], "personId", first[0])["progress"], before["progress"], "sem o treino do dia")
	t.eq([A.section(s)["fundings"], A.section(s)["lastEvolutionAt"]["month"]], [[], month + 1], "e a evolução do mês ficou registrada")
	t.ok(M.restore(A.snapshot(s), A.registry()), "o save abre")


func test_band_uses_the_internal_average(t) -> void:
	var s := A.career()
	var first: Array = A.birthdays(s)[0]
	C.go_to(s, A.day(first[1]))
	t.eq(A.row(s, first[0])["band"], DriverBand.of(A.youth(s, first[0])["values"], P.people_slice()["drivers"]["centres"]), "média interna")
	t.is_true(not P.ask(s, "market:list", {"kind": "driver"}).value.any(func(p: Dictionary) -> bool: return p["personId"] == first[0]), "não entra em market:list")
