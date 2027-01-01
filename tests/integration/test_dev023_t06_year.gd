extends RefCounted
## DEV-023+024 T06 — financiar, pagar e treinar ao longo do ano (§4.3 e §4.4,
## A04 e A05). Alvos das M4, M5, M10 e M13.

const Evolution := preload("res://core/domain/drivers/evolution.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const A := preload("res://tests/fixtures/modules/academy_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const ENTRY := 774194  # 16 de 31 dias de US$ 15 mil
const ENTRY_BP := 5161
const ATTRIBUTES := ["values", "potentials", "progress", "gainsThisSeason"]


## O treino esperado do jovem, pela regra pura.
func _trained(s: RefCounted, youth: Dictionary, priorities: Array, fraction: int) -> Dictionary:
	var person := PeopleSection.find(P.people(s)["persons"], "id", youth["personId"])
	return Evolution.train(youth, priorities, fraction, PeopleSection.age_on_jan_1(person, D.now(s)), P.people_slice()["drivers"]["development"])


## Salvar e reabrir em cada mês (R1), troca de prioritários em junho, um
## encerramento em agosto, e ninguém mais do elenco evolui.
func test_the_year(t) -> void:
	var s := A.career()
	P.hire_driver(s, P.TITULAR)
	s = A.open(A.snapshot(s))
	var untouched: Array = P.people(s)["drivers"]
	var youths: Array = A.youth_ids(s).slice(0, 4)
	var free: Dictionary = A.youth(s, A.youth_ids(s)[5])
	var expected := {}
	var priorities := {}
	C.go_to(s, D.at(1, 17, 5))
	for i in 4:
		priorities[youths[i]] = [i, i + 4, 15].slice(0, i)
		expected[youths[i]] = A.youth(s, youths[i])
		t.ok(A.fund(s, youths[i], priorities[youths[i]]), "financia")
	var entry := 725806  # 15 de 31 dias
	t.eq(L.entries(s, "academy_fee").map(func(e: Array) -> int: return e[0]), [-entry, -entry, -entry, -entry], "a entrada, no ato")
	t.eq(A.fees(s, A.section(s)["fundings"][0]["id"]), range(2, 13), "e os dias 1 até dezembro")
	for month in range(2, 13):
		C.go_to(s, D.at(month, 1, 1))
		var funded: Array = youths if month < 9 else youths.slice(1)
		for id: String in funded:
			expected[id] = _trained(s, expected[id], priorities[id], Evolution.BP + (4838 if month == 2 else 0))
			t.eq(A.youth(s, id), expected[id], "%d: %s treina" % [month, id])
			var line: Dictionary = A.row(s, id)["funding"]
			t.eq([line["paidFeesCents"], line["monthPaid"]], [entry + A.FEE * (month - 1), true], "%d: pago" % month)
		var saved := A.snapshot(s)
		var again := M.restore(saved, A.registry())
		t.ok(again, "%d: abre" % month)
		t.eq(A.snapshot(again.value), saved, "%d: idêntico" % month)
		t.eq([A.section(s)["lastEvolutionAt"], A.section(s)["nextEvolutionAt"]], [{"season": 1, "month": month, "day": 1},
				{"season": 1, "month": month + 1, "day": 1} if month < 12 else null], "%d: datas" % month)
		s = again.value
		if month == 6:
			var before := A.youth(s, youths[3])
			priorities[youths[3]] = [9]
			t.ok(A.run(s, "set_priorities", {"personId": youths[3], "priorities": A.ids([9])}), "troca de prioritários")
			t.eq(A.youth(s, youths[3]), before, "preserva o progresso (Rodada 54)")
		if month == 8:
			var funding: String = A.section(s)["fundings"][0]["id"]
			t.ok(A.run(s, "end_funding", {"personId": youths[0]}), "encerra")
			t.eq([A.fees(s, funding), A.ask(s, "capacity").value["free"], A.row(s, youths[0])["funding"]], [[], 1, null], "sem parcelas, com a vaga livre")
	var total := 0
	for e: Array in L.entries(s, "academy_fee"):
		total -= e[0]
	t.eq(total, 4 * entry + (3 * 11 + 7) * A.FEE, "nada a mais, sem multa nem crédito (LAC-07)")
	t.is_true(expected[youths[3]]["gainsThisSeason"].max() >= 1 and expected[youths[3]]["gainsThisSeason"].max() <= 6, "controle: houve ganho")
	t.eq([A.youth(s, youths[0]), A.youth(s, free["personId"])], [expected[youths[0]], free], "quem não é financiado não treina")
	t.eq(P.people(s)["drivers"].slice(0, untouched.size()), untouched, "pilotos, contratado inclusive, sem ganho na 0.2.0 (L1, A09)")
	t.eq(P.ask(s, "people:drivers").value.size(), 1, "financiado não entra no elenco (LAC-09)")
	C.go_to(s, D.at(12, 31))
	t.eq([D.turn(s).value["stoppedBy"], P.ask(s, "academy:next_due").value], ["season_end", null], "nada depois de 1/12")


func test_entry(t) -> void:
	var s := A.career()
	var ids := A.youth_ids(s)
	t.eq(A.ask(s, "quote", {"personId": ids[0]}).value.merged({"freeCashCents": 0}, true), {"personId": ids[0], "monthlyCents": A.FEE, "entryCents": ENTRY,
			"untilSeasonEndCents": ENTRY + 11 * A.FEE, "freeCashCents": 0, "evolvesThisSeason": true, "blockedBy": null}, "cotação em 16/1")
	var before: int = E.balance(s)["cashCents"]
	var asked: Array = A.fund(s, ids[0]).value["events"].filter(func(e: Dictionary) -> bool: return e["type"] == "academy.obligation_requested")
	t.eq(asked.map(func(e: Dictionary) -> Array: return [e["payload"]["kind"], e["payload"]["voluntary"]]), [["academy_fee", false]], "compromisso obrigatório: a crise não o recusa")
	t.eq([before - E.balance(s)["cashCents"], A.section(s)["fundings"][0]["pendingEntryBp"]], [ENTRY, ENTRY_BP], "o pago vira fração de treino (M1)")
	t.eq(A.ask(s, "quote", {"personId": ids[0]}).value["blockedBy"], "already_funded", "a cotação dá o motivo do comando")
	C.go_to(s, D.at(2, 1, 1))
	t.eq(A.section(s)["fundings"][0]["pendingEntryBp"], 0, "gasta na evolução seguinte")
	A.fund(s, ids[1])
	t.eq(A.section(s)["fundings"][1]["pendingEntryBp"], 10000, "em 1/2, depois da evolução, o mês inteiro espera")
	C.go_to(s, D.at(3, 1, 1))
	var got := A.youth(s, ids[1])
	t.eq(got["progress"], _trained(s, A.youth(A.career(), ids[1]), [0, 1, 2], 20000)["progress"], "e em 1/3 treina dois meses")

	C.go_to(s, D.at(12, 10))
	var quote: Dictionary = A.ask(s, "quote", {"personId": ids[2]}).value
	t.eq([quote["evolvesThisSeason"], quote["untilSeasonEndCents"] == quote["entryCents"], quote["blockedBy"]], [false, true, null], "dezembro: só a entrada, e o aviso (B2)")
	t.ok(A.fund(s, ids[2]), "financia em dezembro")
	t.eq([A.fees(s, A.section(s)["fundings"][2]["id"]), A.section(s)["fundings"][2]["pendingEntryBp"]], [[], 7096], "sem parcelas; a fração espera a virada")
	t.ok(A.run(s, "end_funding", {"personId": ids[2]}), "encerra sem parcela pendente")


## B4: o caixa precisa cobrir a entrada e todas as mensalidades (M13).
func test_cash_until_the_end_of_the_season(t) -> void:
	var total := ENTRY + 11 * A.FEE
	for case: Array in [[ENTRY, "cash_unavailable"], [total - 1, "cash_unavailable"], [total, null]]:
		var s := A.career()
		var id: String = A.youth_ids(s)[0]
		P.leave_cash(s, case[0])
		var before := M.fingerprint(s)
		t.eq([A.ask(s, "quote", {"personId": id}).value["blockedBy"], A.ask(s, "quote", {"personId": id}).value["freeCashCents"]], [case[1], case[0]], "cotação com %d" % case[0])
		var r := A.fund(s, id)
		t.eq(r.context.get("reason") if not r.is_ok else null, case[1], "comando com %d" % case[0])
		if not r.is_ok:
			t.eq([r.context["cause"], M.fingerprint(s) == before], ["insufficient_free_cash", true], "com a causa, e nada muda")


## LAC-05: mês não pago não treina nem conta nos 150%; pago depois, volta a
## contar, mas o ganho daquele mês não volta.
func test_overdue(t) -> void:
	var s := A.career()
	var ids := A.youth_ids(s)
	A.fund(s, ids[0])
	C.go_to(s, D.at(4, 29))
	A.fund(s, ids[1])
	var paid: int = A.row(s, ids[0])["funding"]["paidFeesCents"]
	t.eq(paid, ENTRY + 3 * A.FEE, "controle: três meses pagos")
	E.emit(s, [["obligation_requested", E.commitment("ralo", [E.due(E.balance(s)["cashCents"], D.at(4, 30))])]])
	C.go_to(s, D.at(4, 30, 5))
	t.eq(E.balance(s)["cashCents"], 0, "controle: sem caixa")
	var before := [A.youth(s, ids[0]), A.youth(s, ids[1])]
	var entry_bp: int = A.section(s)["fundings"][1]["pendingEntryBp"]
	C.go_to(s, D.at(5, 1, 5))
	t.eq([A.youth(s, ids[0]), A.youth(s, ids[1])], before, "maio não foi pago: ninguém treina (M4)")
	t.eq([A.section(s)["fundings"][1]["pendingEntryBp"], entry_bp], [666, 666], "e a fração já paga espera (C13)")
	t.eq([A.row(s, ids[0])["funding"]["paidFeesCents"], A.row(s, ids[0])["funding"]["monthPaid"], A.fees(s, A.section(s)["fundings"][0]["id"], "overdue")], [paid, false, [5]],
			"vencida, fora dos 150% (M5)")
	t.ok(M.restore(A.snapshot(s), A.registry()), "o save com vencida abre")
	var bad := A.snapshot(s)
	var late: Dictionary = bad["payload"]["modules"]["economy"]["data"]["obligations"].filter(func(o: Dictionary) -> bool: return o["status"] == "overdue" and o["requester"] == "academy")[0]
	late["key"] = "academy_funding:%d" % F.state(s)["nextEntitySequence"]
	t.eq(L.deep(M.restore(bad, A.registry())), "academy_fees_mismatch", "mas não com a vencida de um financiamento que ainda não existe")
	E.emit(s, [["income_requested", E.charge("sponsor_income", 10000000000, "socorro")]])
	C.go_to(s, D.at(5, 3))
	t.eq([A.row(s, ids[0])["funding"]["paidFeesCents"], A.row(s, ids[0])["funding"]["monthPaid"], A.youth(s, ids[0])], [paid + A.FEE, true, before[0]],
			"paga depois: volta aos 150%, sem recuperar o ganho (B2)")
	C.go_to(s, D.at(6, 1, 1))
	t.eq(A.youth(s, ids[1]), _trained(s, before[1], [0, 1, 2], 10666), "junho pago: um mês e a fração")
	t.eq(A.section(s)["fundings"][1]["pendingEntryBp"], 0, "gasta")


## A vencida continua devida depois do encerramento, e financiar de novo recomeça a soma.
func test_end_with_overdue_and_fund_again(t) -> void:
	var s := A.career()
	var id: String = A.youth_ids(s)[0]
	A.fund(s, id)
	var first: String = A.section(s)["fundings"][0]["id"]
	C.go_to(s, D.at(2, 27))
	E.emit(s, [["obligation_requested", E.commitment("ralo", [E.due(E.balance(s)["cashCents"], D.at(2, 28))])]])
	C.go_to(s, D.at(3, 1, 5))
	t.ok(A.run(s, "end_funding", {"personId": id}), "encerra com vencida")
	t.eq([A.fees(s, first), A.fees(s, first, "overdue")], [[3], [3]], "só a vencida fica")
	t.ok(M.restore(A.snapshot(s), A.registry()), "e o save abre")
	E.emit(s, [["income_requested", E.charge("sponsor_income", 10000000000, "socorro")]])
	C.go_to(s, D.at(3, 17))
	t.ok(A.fund(s, id), "financia de novo")
	t.eq([A.section(s)["fundings"][0]["id"] != first, A.row(s, id)["funding"]["paidFeesCents"]], [true, 725806], "soma nova (B4)")


func test_refusals(t) -> void:
	var s := A.career(2)
	var ids := A.youth_ids(s)
	var before := M.fingerprint(s)
	var fund := func(id: Variant, priorities: Variant) -> Array: return L.why(A.run(s, "fund", {"personId": id, "priorities": priorities}))
	for case: Array in [["person:999", [], "not_youth"], [P.people(s)["drivers"][0]["personId"], [], "not_youth"], [P.people(s)["staff"][0]["personId"], [], "not_youth"],
			[ids[0], A.ids([0, 1, 2, 3]), "too_many_priorities"], [ids[0], ["driver_attribute:x"], "priority_unknown"], [ids[0], [3], "priority_unknown"],
			[ids[0], A.ids([4, 4]), "priority_repeated"]]:
		t.eq(fund.call(case[0], case[1]), ["INVALID_STATE", case[2]], str(case[2]))
	for bad: Dictionary in [{}, {"personId": ids[0]}, {"personId": 3, "priorities": []}, {"personId": ids[0], "priorities": {}}, {"personId": ids[0], "priorities": [], "x": 1}]:
		t.eq(L.why(A.run(s, "fund", bad)), ["INVALID_ARGUMENT", "invalid_payload"], str(bad))
	t.eq([L.why(A.run(s, "end_funding", {"personId": ids[0]})), L.why(A.run(s, "set_priorities", {"personId": ids[0], "priorities": []}))],
			[["INVALID_STATE", "not_funded"], ["INVALID_STATE", "not_funded"]], "sem financiamento")
	t.eq(M.fingerprint(s), before, "nada muda")
	for i in 2:
		t.ok(A.fund(s, ids[i], []), "sem prioritários também vale")
	t.eq([fund.call(ids[0], []), fund.call(ids[2], [])], [["INVALID_STATE", "already_funded"], ["INVALID_STATE", "no_vacancy"]], "duas vagas")
	t.eq(L.why(A.run(s, "set_priorities", {"personId": ids[0], "priorities": A.ids([1, 1])})), ["INVALID_STATE", "priority_repeated"], "troca com as mesmas recusas")
	var draft := M.session(P.registry())
	for name: String in ["fund", "end_funding", "set_filter", "watch", "unwatch", "set_priorities"]:
		t.eq(L.why(A.run(draft, name, {})), ["INVALID_STATE", "career_not_created"], "%s no rascunho" % name)
	for name: String in ["list", "capacity", "quote"]:
		t.eq(L.why(A.ask(draft, name, {"personId": "x"} if name == "quote" else {})), ["INVALID_STATE", "career_not_created"], "%s no rascunho" % name)
		t.eq(L.why(A.ask(s, name, {"x": 1})), ["INVALID_ARGUMENT", "unexpected_params"], "%s com parâmetro a mais" % name)
