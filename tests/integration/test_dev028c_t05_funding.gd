extends RefCounted
## DEV-028C T05 e T06 — financiar, mensalidades, encerrar e escolher atributos (§4.4, A05,
## A06, A07). Alvos de M2, M8, M9, M11, M12, M13, M14 e M29.

const Y := preload("res://tests/fixtures/ui/youth_lab.gd")
const Text := preload("res://ui/screens/app_text.gd")
const A := Y.A
const C := Y.C
const D := Y.D
const P := Y.P


static func _card(lab) -> Array:
	return lab.lines(lab.node("FundingCard"))


static func _reason(lab, button: String) -> String:
	return (lab.node(button) as Variant).disabled_reason


static func _works(lab, ready: Dictionary) -> void:
	lab.spy.replace["facilities:works"] = func(_v: Array) -> Array: return [{"facilityId": Y.L.TRAINING, "completesAt": ready}]


## Entrada, mensalidade e total da cotação, e o que o comando cobra.
func test_costs(t) -> void:
	for day: Array in [[2, 1, 5], [1, 16, 1], [11, 20, 5]]:
		var s := A.career()
		if day[0] > 1:
			C.go_to(s, D.at(day[0], day[1], day[2]))
		var id: String = A.youth_ids(s)[0]
		var lab = await Y.open(s)
		await Y.go(lab, id)
		var q: Dictionary = A.ask(s, "quote", {"personId": id}).value
		var label := "%d/%d" % [day[1], day[0]]
		t.eq(_card(lab).slice(1, 5), ["Entrada, paga agora, pelo resto do mês: %s" % Text.currency(q["entryCents"]), "Mensalidade, todo dia 1: %s" % Text.currency(q["monthlyCents"]),
				"Total até 31/12, entrada incluída: %s" % Text.currency(q["untilSeasonEndCents"]), "Caixa livre: %s. Fora do teto de gastos." % Text.currency(q["freeCashCents"])], label)
		t.is_true(_card(lab).has("Nenhum prioritário: todos os atributos treinam no ritmo menor."), "avisa sem impedir")
		t.eq((lab.node("Fund") as Variant).text, "Financiar: %s agora" % Text.currency(q["entryCents"]), "%s: o botão diz a entrada" % label)
		var before: int = Y.E.balance(s)["cashCents"]
		await lab.press("Fund")
		t.eq([lab.spy.count("academy:fund"), lab.dialog().is_open(), before - Y.E.balance(s)["cashCents"]], [1, false, q["entryCents"]], "%s: um envio, sem diálogo" % label)
		t.eq(q["entryCents"] + A.row(s, id)["funding"]["pendingCents"], q["untilSeasonEndCents"], "%s: o total se confirma" % label)
		t.is_true(lab.node("Fund") == null and lab.node("EndFunding") != null, "%s: toque repetido não tem onde cair" % label)
		lab.close()


func test_confirms_only_without_training(t) -> void:
	for case: Array in [[D.at(11, 30, 23), false], [D.at(12, 1, 0), true], [D.at(12, 2), true]]:
		var s := A.career()
		C.go_to(s, case[0])
		var id: String = A.youth_ids(s)[0]
		var lab = await Y.open(s)
		await Y.go(lab, id)
		var q: Dictionary = A.ask(s, "quote", {"personId": id}).value
		t.eq(q["evolvesThisSeason"], not case[1], "controle %s" % case[0])
		await lab.press("Fund")
		t.eq([lab.dialog().is_open(), lab.spy.count("academy:fund")], [case[1], 0 if case[1] else 1], "dia %s" % case[0])
		if case[1]:
			t.is_true(lab.dialog().message_label.text.contains("esta versão para em 31/12. A entrada de %s é cobrada agora. Financiar mesmo assim?" % Text.currency(q["entryCents"])), lab.dialog().message_label.text)
			await lab.back()
			t.eq([lab.dialog().is_open(), A.row(s, id)["funding"]], [false, null], "cancelar não financia")
			await lab.press("Fund")
			await lab.confirm()
			await lab.settle()
			t.is_true(A.row(s, id)["funding"] != null and lab.node("EndFunding") != null, "confirmado")
		lab.close()


func test_blocked(t) -> void:
	# Sem centro; em primeira obra, que termina antes e depois de 31/12.
	var s := P.career()
	C.go_to(s, D.at(1, 3))
	var id: String = A.youth_ids(s)[0]
	var lab = await Y.open(s)
	await Y.go(lab, id)
	t.is_true(_reason(lab, "Fund") == "A academia precisa de um Centro de treinamento." and _card(lab).has("Construa um Centro de treinamento."), "sem centro")
	t.ok(Y.L.build(s, Y.L.TRAINING), "obra")
	var ready: Dictionary = P.ask(s, "facilities:works").value[0]["completesAt"]
	lab.home.reload()
	await lab.settle()
	t.is_true(_card(lab).has("O centro fica pronto em %s" % Text.date_short(ready)) and not _card(lab).has("Construa um Centro de treinamento."), "em obra: a data")
	_works(lab, D.at(1, 5).merged({"season": 2}, true))
	lab.home.reload()
	await lab.settle()
	t.is_true(lab.text().contains("O centro fica pronto em 5 jan · temporada 2; esta versão para em 31/12"), "depois do fim")
	await lab.press("SeeCentre")
	t.eq(lab.app.app._ctx.area_router.place(), {"area": "company", "tab": "facilities"}, "atalho, mesmo em obra")
	lab.close()


func test_full_centre(t) -> void:
	var s := A.career(1)
	var ids := A.youth_ids(s)
	A.fund(s, ids[0])
	var lab = await Y.open(s)
	await Y.go(lab, ids[1])
	t.is_true(_reason(lab, "Fund") == "Todas as vagas estão ocupadas." and _card(lab).has("Melhorar o centro abre mais uma vaga."), "cheio")
	_works(lab, D.at(5, 2))
	for item in [ids[1], "funded"]:
		await Y.go(lab, item)
		t.is_true(lab.text().contains("A melhoria do centro termina em 2 mai e abre mais uma vaga") and not lab.text().contains("Melhorar o centro abre"), "melhoria em curso, %s" % item)
	t.is_true(lab.text().contains("Vagas: 1 de 1 ocupadas"), "as vagas de agora valem")
	lab.close()
	s = A.career(4)
	for i in 4:
		A.fund(s, ids[i])
	lab = await Y.open(s)
	for item in [ids[5], "funded"]:
		await Y.go(lab, item)
		t.is_true(lab.text().contains("As vagas não aumentam acima de 4.") and lab.node("SeeCentre") == null, "no máximo, %s" % item)
	lab.close()


func test_no_cash(t) -> void:
	var s := A.career()
	P.leave_cash(s, 1000)
	var lab = await Y.open(s)
	await Y.go(lab, A.youth_ids(s)[0])
	t.eq(_reason(lab, "Fund"), "O caixa livre não cobre a entrada e as mensalidades até o fim da temporada.", "motivo")
	t.is_true(lab.text().contains("Caixa livre: US$ 10") and lab.text().contains("Total até 31/12"), "com os dois números")
	lab.close()


## Recusa depois do toque: motivo no lugar, e as escolhas ficam.
func test_refused(t) -> void:
	var s := A.career()
	var id: String = A.youth_ids(s)[0]
	var lab = await Y.open(s)
	var view = await Y.go(lab, id)
	view._on_priorities(A.ids([2, 3]))
	lab.spy.failing_commands = ["academy:fund"] as Array[String]
	await lab.press("Fund")
	t.is_true(lab.text(lab.node("FundingCard")).contains("Nada foi cobrado.") and view._priorities == A.ids([2, 3]), "recusado")
	t.is_true(A.row(s, id)["funding"] == null and lab.node("Fund") != null, "nada mudou")
	lab.close()


func test_month_overdue(t) -> void:
	var s := A.career()
	var id: String = A.youth_ids(s)[0]
	A.fund(s, id)
	Y.miss_fee(s, 3)
	var lab = await Y.open(s)
	await Y.go(lab, id)
	t.is_true(lab.text().contains("Mensalidade de 1 mar vencida: sem treino neste mês. Pagar depois não recupera o treino."), "vencida")
	t.is_true(lab.text().contains("Vencido: %s" % Text.currency(A.FEE)) and lab.text().contains("Sem treino: mensalidade vencida"), "valor e estado")
	await lab.press("SeeFinances")
	t.eq(lab.app.app._ctx.area_router.place(), {"area": "company", "tab": "finances"}, "a Finanças")
	# Quitada no mesmo mês: fala só do dinheiro.
	Y.money(s)
	C.go_to(s, D.at(3, 2, 5))
	await Y.go(lab, id)
	t.is_true(_card(lab).has("Mensalidade de 1 mar: nada em aberto") and not lab.text().contains("Vencido"), "quitada")
	for banned in ["treinou", "está paga.", "foi paga"]:
		t.is_false("\n".join(_card(lab)).contains(banned), "não diz '%s'" % banned)
	# Vencida antiga com o mês corrente em dia: as duas linhas são independentes.
	lab.spy.replace["academy:list"] = func(v: Array) -> Array: return v.map(func(y: Dictionary) -> Dictionary:
		return y if y["funding"] == null else y.merged({"funding": y["funding"].merged({"overdueCents": 700, "monthPaid": true}, true)}, true))
	await Y.go(lab, id)
	t.is_true(_card(lab).has("Mensalidade de 1 mar: nada em aberto") and _card(lab).has("Vencido: US$ 7"), "antiga e mês em dia")
	t.is_false(lab.text().contains("sem treino"), "sem dizer que não treina")
	lab.close()


func test_ending(t) -> void:
	var s := A.career()
	var id: String = A.youth_ids(s)[0]
	A.fund(s, id)
	Y.miss_fee(s, 3)
	var lab = await Y.open(s)
	await Y.go(lab, id)
	await lab.press("EndFunding")
	t.eq(lab.spy.count("academy:end_funding"), 0, "pergunta antes")
	t.eq(lab.dialog().message_label.text.split("\n"), PackedStringArray(["Não há multa, e o que já foi pago não volta.", "%s em mensalidades até 31/12 deixam de ser cobrados." % Text.currency(9 * A.FEE),
			"%s vencidos continuam devidos." % Text.currency(A.FEE), "O jovem continua com o que evoluiu, e a vaga fica livre.", "Financiar de novo cobra outra entrada, mesmo neste mês."]), "as cinco linhas")
	t.is_true(lab.dialog().cancel_button.button.has_focus(), "Cancelar com o foco")
	await lab.confirm()
	await lab.settle()
	t.is_true(A.row(s, id)["funding"] == null and lab.node("Fund") != null, "encerrado, no mesmo detalhe")
	lab.close()
	s = A.career()
	C.go_to(s, D.at(12, 2))
	A.fund(s, id)
	lab = await Y.open(s)
	await Y.go(lab, id)
	await lab.press("EndFunding")
	t.eq(lab.dialog().message_label.text.split("\n").size(), 3, "em dezembro, nada a cancelar nem vencido")
	lab.close()


# --- Escolha de atributos (T06) ---------------------------------------------------

static func _marked(lab) -> Array:
	return Y.academy(lab).choice.list.rows().filter(func(r) -> bool: return r.badge != null and r.badge.text == "Escolhido").map(func(r) -> String: return r.item_id)


func test_choice(t) -> void:
	var s := A.career()
	var id: String = A.youth_ids(s)[0]
	var ids := A.ids(range(16))
	var lab = await Y.open(s)
	await Y.go(lab, id)
	await lab.press("Priorities")
	t.eq(Y.shown(lab), ids, "os 16, na ordem do catálogo")
	t.is_true("\n".join(lab.lines(lab.row(ids[3]))).contains("Estimativa: %d" % A.row(s, id)["attributes"][3]["value"]), "com a estimativa")
	for i in [5, 0, 9]:
		await lab.tap(ids[i])
	t.is_true(lab.text().contains("3 de 3 escolhidos") and lab.row(ids[9]).has_focus(), "três, com o foco na linha")
	await lab.tap(ids[2])
	t.eq(_marked(lab), A.ids([0, 5, 9]), "o quarto não marca")
	t.is_true(lab.text().contains("O limite é 3. Desmarque um para trocar."), "e diz por quê")
	await lab.tap(ids[5])
	await lab.tap(ids[2])
	t.eq(_marked(lab), A.ids([0, 2, 9]), "desmarcar abre lugar")
	t.eq(lab.spy.count("academy:set_priorities"), 0, "nada enviado")
	await lab.back()
	t.is_true(lab.text().contains("Prioritários: nenhum") and lab.node("Priorities").button.has_focus(), "voltar descarta, no mesmo lugar")
	await lab.press("Priorities")
	t.eq([_marked(lab), (lab.node("Use") as Variant).disabled], [[], true], "sem mudança, bloqueado")
	await lab.tap(ids[4])
	await lab.tap(ids[1])
	await lab.press("Use")
	await lab.press("Fund")
	t.eq(A.row(s, id)["funding"]["priorities"], A.ids([1, 4]), "vão com o financiamento")
	lab.close()


## O limite é o do catálogo, e não um número da tela (M2).
func test_choice_limit_of_the_catalog(t) -> void:
	var s: RefCounted = Y.M.restore(A.snapshot(A.career()), P.registry([], true, P.Production.random_source, P.academy_slice().merged({"maxPriorities": 2}, true))).value
	var lab = await Y.open(s)
	await Y.go(lab, A.youth_ids(s)[0])
	await lab.press("Priorities")
	for i in 3:
		await lab.tap(A.ids([i])[0])
	t.eq(_marked(lab), A.ids([0, 1]), "dois")
	t.is_true(lab.text().contains("2 de 2 escolhidos"), "e diz dois")
	lab.close()


func test_change_keeps_the_gains(t) -> void:
	var s := A.career()
	var id: String = A.youth_ids(s)[0]
	A.fund(s, id, [0, 1, 2])
	C.go_to(s, D.at(8, 2))
	var before: Array = A.row(s, id)["attributes"]
	t.is_true(before.any(func(a: Dictionary) -> bool: return a["gain"] > 0), "controle: ganhou")
	var lab = await Y.open(s)
	await Y.go(lab, id)
	var marked: Array = Y.academy(lab).detail.attributes.rows().filter(func(r) -> bool: return r.gain_label != null and r.gain_label.text.begins_with("Prioritário"))
	t.eq(marked.size(), 3, "os três levam a palavra")
	await lab.press("Priorities")
	await lab.tap(A.ids([0])[0])
	await lab.press("Use")
	t.eq([lab.spy.count("academy:set_priorities"), A.row(s, id)["funding"]["priorities"], A.row(s, id)["attributes"]], [1, A.ids([1, 2]), before], "imediato, sem diálogo, e o ganho fica")
	t.is_false(lab.dialog().is_open(), "sem confirmar")
	lab.close()
