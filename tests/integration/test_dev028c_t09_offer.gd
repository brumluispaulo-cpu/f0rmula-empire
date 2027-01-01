extends RefCounted
## DEV-028C T09 — proposta ao jovem pela Academia e o destino das respostas (§4.7, A10,
## A11). Alvos de M19, M20, M21, M25 e M26.

const Y := preload("res://tests/fixtures/ui/youth_lab.gd")
const Text := preload("res://ui/screens/app_text.gd")
const A := Y.A
const C := Y.C
const D := Y.D
const P := Y.P
const LEAVES := "Ao assinar, ele deixa a academia: o financiamento termina e o treino para. Pilotos contratados não evoluem nesta versão."


static func _place(lab) -> Array:
	var place: Dictionary = lab.app.app._ctx.area_router.place()
	return [place["area"], place["tab"]]


func test_form_and_warnings(t) -> void:
	var s := A.career()
	var two: Array = A.birthdays(s).slice(0, 2).map(func(x: Array) -> String: return x[0])
	A.fund(s, two[0])
	Y.adults(s, 2)
	var lab = await Y.open(s)
	var view = await Y.go(lab, two[0])
	t.is_true((lab.node("GoToAction") as Variant).text == "Fazer proposta" and lab.text().contains("Ao assinar, o treino termina"), "ação principal")
	var q: Dictionary = P.ask(s, "market:quote", {"personId": two[0], "role": "titular"}).value
	t.eq([view.form.salary.value(), view.form.quote], [q["askingMonthlyCents"], q], "a cotação do Mercado")
	var lines: Array = lab.lines(view.form)
	var send: int = lines.find((lab.node("Send") as Variant).text)
	var pending: int = A.row(s, two[0])["funding"]["pendingCents"]
	t.is_true(pending > 0, "controle: há reserva")
	t.eq(lines.slice(send - 3, send), [LEAVES, "%s em mensalidades até 31/12 continuam reservados até a resposta. Se faltar caixa livre, você pode encerrar o financiamento antes." % Text.currency(pending),
			"Vale a faixa salarial de hoje, mesmo que ele evolua até a resposta."], "os avisos junto do envio")
	t.is_true(lab.text().contains("Faixa salarial: ") and lab.text().contains("Define o salário pedido."), "faixa é preço")
	await Y.go(lab, two[1])
	lines = lab.lines(view.form)
	t.is_true(lines.has("Pilotos contratados não evoluem nesta versão.") and not lines.has(LEAVES) and not lab.text(view.form).contains("continuam reservados"), "sem financiamento, só a segunda frase")
	t.is_true((lab.node("GoToAction") as Variant).text == "Fazer proposta" and not lab.text().contains("Ao assinar, o treino termina"), "e sem o aviso ao lado")
	lab.close()


func test_underage(t) -> void:
	var s := A.career()
	var id: String = A.birthdays(s)[0][0]
	var lab = await Y.open(s)
	var view = await Y.go(lab, id)
	t.is_true(view.form == null and lab.node("Send") == null and lab.text().contains("Pode assinar a partir dos 18 anos."), "17: sem formulário")
	t.is_false(lab.text().contains("Faixa salarial") or lab.text().contains("Como titular"), "nem faixa nem pedido")
	t.eq((lab.node("GoToAction") as Variant).text, "Financiar", "a ação é financiar")
	A.fund(s, id)
	lab.home.reload()
	await lab.settle()
	t.eq((lab.node("GoToAction") as Variant).text, "Prioritários", "e depois os prioritários")
	lab.close()


## Com proposta pendente não há botão principal; financiar continua, com o aviso (N1).
func test_pending(t) -> void:
	var s := A.career()
	var two := Y.adults(s, 2)
	A.fund(s, two[0])
	P.offer_driver(s, two[1], "reserve", A.row(s, two[1])["reserveMonthlyCents"])
	var lab = await Y.open(s)
	var view = await Y.go(lab, two[0])
	await lab.press("Send")
	t.is_true(lab.spy.count("market:offer") == 1 and view.form == null and lab.node("GoToAction") == null, "enviada uma vez, sem botão principal")
	t.is_true(lab.text().contains("Titular: Proposta enviada") and lab.node("EndFunding") != null and lab.node("Priorities") != null, "o financiamento continua")
	await Y.go(lab, two[1])
	t.is_true(lab.node("GoToAction") == null and lab.node("Fund") != null and lab.text(lab.node("FundingCard")).contains("Se for aceita, o financiamento termina e a entrada não volta."), "financiar, com o aviso")
	await lab.back()
	t.is_true("\n".join(lab.lines(lab.row(two[0]))).contains("Proposta enviada"), "na lista")
	lab.close()


## Caixa preso pelas mensalidades: encerrar o financiamento libera a proposta.
func test_cash_held_by_the_fees(t) -> void:
	var s := A.career()
	var id: String = A.birthdays(s)[0][0]
	A.fund(s, id)
	Y.adults(s)
	var need: int = P.ask(s, "market:quote", {"personId": id, "role": "reserve"}).value["untilSeasonEndCents"]
	P.leave_cash(s, need - 1)
	var lab = await Y.open(s)
	var view = await Y.go(lab, id)
	view.form._on_role("reserve")
	t.is_true(view.form.send_button.disabled, "não cabe")
	await lab.press("EndFunding")
	await lab.confirm()
	await lab.settle()
	view.form._on_role("reserve")
	t.is_false(view.form.send_button.disabled, "cabe depois de encerrar")
	lab.close()


## Um jovem e um piloto recusados no mesmo dia, cada um no seu destino; o aceito, em Pilotos.
func test_answers(t) -> void:
	var s := A.career()
	var two := Y.adults(s, 2)
	A.fund(s, two[0])
	A.run(s, "watch", {"personId": two[0]})
	var driver: Dictionary = P.drivers(s)[0]
	t.ok(P.offer_driver(s, two[0], "titular", A.row(s, two[0])["titularMonthlyCents"]), "a aceitar")
	t.ok(P.offer_driver(s, two[1], "titular", A.row(s, two[1])["titularMonthlyCents"] - 100000), "abaixo do pedido")
	t.ok(P.offer_driver(s, driver["personId"], "titular", driver["titularMonthlyCents"] - 100000), "abaixo do pedido")
	var lab = await Y.open(s)
	await lab.go("market", "offers")
	await lab.tap(two[0])
	t.eq([_place(lab), lab.panel().academy.person_id], [["people", "academy"], two[0]], "pendente de jovem abre a Academia")
	C.go_to(s, D.at(D.now(s)["month"], D.now(s)["day"] + 1, 1))
	t.eq([P.answer(s, two[0]), P.answer(s, two[1])[0], P.answer(s, driver["personId"])[0]], [[true, null], false, false], "controle")
	for case: Array in [[two[1], "OfferAgain", ["people", "academy"]], [driver["personId"], "OfferAgain", ["market", "hiring"]], [two[0], "SeeInTeam", ["people", "drivers"]]]:
		await lab.go("market", "offers")
		await lab.tap(case[0])
		await lab.press(case[1])
		var panel = lab.panel()
		t.eq([_place(lab), panel.academy.person_id if case[2][1] == "academy" else panel.person_id], [case[2], case[0]], "%s" % [case[2]])
	t.eq([A.ask(s, "filter").value["watched"], A.ask(s, "capacity").value["occupied"]], [0, 0], "quem assina sai da observação e da vaga")
	# Assinou e foi rescindido: hoje é piloto livre, e está no Mercado.
	P.terminate(s, P.contract(s, two[0])["id"])
	await lab.go("market", two[0])
	t.eq([_place(lab), lab.panel().person_id], [["market", "hiring"], two[0]], "no Mercado")
	lab.close()


## Sem saber quem é jovem, a lista mostra o erro e não adivinha.
func test_answers_without_the_list(t) -> void:
	var s := A.career()
	var id: String = Y.adults(s)[0]
	P.offer_driver(s, id, "titular", A.row(s, id)["titularMonthlyCents"])
	var lab = await Y.open(s)
	await lab.go("market", "offers")
	lab.spy.failing_queries = ["academy:list"] as Array[String]
	lab.panel().reload()
	await lab.settle()
	t.is_true(lab.node("ReadError") != null and lab.panel().lists.is_empty(), "erro, sem lista")
	lab.spy.heal()
	(lab.node("ReadError") as Variant).action_requested.emit()
	await lab.settle()
	t.is_true(lab.row(id) != null, "tentar novamente")
	lab.close()


func test_refused_and_after_the_season(t) -> void:
	var s := A.career()
	var id: String = Y.adults(s)[0]
	var lab = await Y.open(s)
	var view = await Y.go(lab, id)
	lab.spy.failing_commands = ["market:offer"] as Array[String]
	view.form._on_send()
	await lab.settle()
	t.is_true(view.form != null and lab.text(view.form.situation).contains("Nada foi cobrado."), "recusada: o formulário fica")
	lab.spy.failing_commands = [] as Array[String]
	C.go_to(s, D.at(12, 31, 5))
	lab.home.reload()
	await lab.settle()
	view.form._on_send()
	await lab.settle()
	t.eq([lab.dialog().is_open(), P.market(s)["offers"].size()], [true, 0], "resposta depois de 31/12: confirma")
	await lab.confirm()
	t.eq(P.market(s)["offers"].size(), 1, "e envia")
	lab.close()
