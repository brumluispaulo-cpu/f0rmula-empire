extends RefCounted
## DEV-027B T06 — as oito ações de Empresa pela tela, com os módulos de produção: aceita,
## cancelada, recusada com a lista desatualizada, toque duplo e confirmação vencida; o texto
## do diálogo; salvar e reabrir depois de cada uma; e a venda recusada por vaga ocupada.
## M2, M4, M5, M9, M10, M11, M19, M26 e M37.

const Co := preload("res://tests/fixtures/ui/company_app.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const Text := preload("res://ui/screens/app_text.gd")
const A := preload("res://tests/fixtures/modules/academy_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const GARAGE := "facility:garage"
const FACTORY := "facility:factory"
const MAIN := "sponsor_slot:main"
const UNCHANGED := " Nada mudou."

static var _base: Dictionary = {}


## 5/1: centro de pesquisa no nível 1, um empréstimo de US$ 200.000 e obra na fábrica.
static func _session() -> RefCounted:
	if _base.is_empty():
		var s: RefCounted = Composition.create_new("career:" + "7".repeat(32), 7).value
		F.set_draft(s, F.ready_patch(F.options(s), 1, [L.AERO]))
		F.confirm(s)
		K.take(s, 20000000)
		C.go_to(s, D.at(1, 5))
		L.upgrade(s, FACTORY)
		_base = s.capture_snapshot().value
	return Composition.restore(_base).value


## "ready": até o botão; "button"; "command"; "asks": o diálogo; "stale": o que outro
## caminho faz antes de confirmar; "reason": a recusa que resulta.
static func _actions() -> Array:
	var loans := func(c) -> void:
		await c.tab("finances")
		await c.section("loans")
	var facility := func(id: String) -> Callable:
		return func(c) -> void:
			await c.tab("contracts")  # trocar de aba fecha o detalhe aberto
			await c.tab("facilities")
			await c.tap(id)
	var slot := func(c) -> void:
		await c.tab("finances")
		await c.tab("contracts")
		await c.tap(MAIN)
	return [
		{"id": "contratar", "ready": loans, "button": "TakeLoan", "command": "economy:take_loan", "asks": true,
				"stale": func(s) -> void: K.take(s, K.ask(s, "debt_limit").value["availableCents"]), "reason": "O empréstimo passa do limite de dívida da equipe."},
		{"id": "quitar", "ready": func(c) -> void:
				await loans.call(c)
				await c.tap(K.loans(c.session())[0]["id"]), "button": "RepayLoan", "command": "economy:repay_loan", "asks": false,
				"stale": func(s) -> void: K.repay(s, K.loans(s)[0]["id"]), "reason": "Este empréstimo já foi quitado."},
		{"id": "construir", "ready": facility.call(L.TRAINING), "button": "OrderWork", "command": "facilities:order_build", "asks": false,
				"stale": func(s) -> void: L.build(s, L.TRAINING), "reason": "Já há uma obra em andamento nesta instalação."},
		{"id": "melhorar", "ready": facility.call(GARAGE), "button": "OrderWork", "command": "facilities:order_upgrade", "asks": false,
				"stale": func(s) -> void: L.upgrade(s, GARAGE), "reason": "Já há uma obra em andamento nesta instalação."},
		{"id": "vender o nível 1", "ready": facility.call(L.AERO), "button": "SellLevel", "command": "facilities:sell_level", "asks": true,
				"stale": func(s) -> void: L.sell(s, L.AERO), "reason": "Esta instalação não foi encontrada."},
		{"id": "cancelar obra", "ready": facility.call(FACTORY), "button": "CancelWork", "command": "facilities:cancel_work", "asks": true,
				"stale": func(s) -> void: L.cancel(s, L.ask(s, "works").value[0]["id"]), "reason": "Esta obra não está mais em andamento."},
		{"id": "assinar", "ready": slot, "button": "Accept", "command": "commercial:accept_offer", "asks": true,
				"stale": func(s) -> void: C.decline(s, C.offer(s, MAIN)["id"]), "reason": "Esta oferta não está mais disponível."},
		{"id": "recusar", "ready": slot, "button": "Decline", "command": "commercial:decline_offer", "asks": true,
				"stale": func(s) -> void: C.decline(s, C.offer(s, MAIN)["id"]), "reason": "Esta oferta não está mais disponível."},
	]


static func _names(commands: Array) -> Array:
	return commands.map(func(c: Array) -> String: return c[0])


func test_cancelled_and_expired(t) -> void:
	var c = await Co.open(_session())
	for action: Dictionary in _actions().filter(func(x: Dictionary) -> bool: return x["asks"]):
		var before := M.fingerprint(c.session())
		await action["ready"].call(c)
		await c.press(action["button"])
		t.is_true(c.dialog().is_open() and c.dialog().cancel_button.button.has_focus(), "%s: diálogo, com foco em Cancelar" % action["id"])
		c.dialog().cancel_button.activated.emit()
		await c.settle()
		t.eq([c.dialog().is_open(), c.commands, M.fingerprint(c.session())], [false, [], before], "%s: cancelada" % action["id"])
		await c.press(action["button"])
		c.home().open_area("company", "contracts" if c.panel()._tab != "contracts" else "finances")
		await c.settle()
		await c.confirm()
		t.eq([c.commands, M.fingerprint(c.session())], [[], before], "%s: confirmação de outra aba não executa" % action["id"])
	c.close()


func test_refused_with_an_old_screen(t) -> void:
	var c = await Co.open(_session())
	for action: Dictionary in _actions():
		await c.show(_session())
		await action["ready"].call(c)
		if action["asks"]:
			await c.press(action["button"])
		action["stale"].call(c.session())
		var before := M.fingerprint(c.session())
		c.commands.clear()
		if action["asks"]:
			await c.confirm()
		else:
			await c.press(action["button"])
		t.eq([_names(c.commands), c.note(), M.fingerprint(c.session())], [[action["command"]], action["reason"] + UNCHANGED, before], "%s: motivo no lugar, nada muda" % action["id"])
		t.is_true(c.node("Note").label.has_focus(), "%s: com o foco" % action["id"])
	c.close()


## Toque duplo de verdade: dois `pressed` no mesmo quadro, no botão e no diálogo.
func test_accepted_once_saved_and_reopened(t) -> void:
	var c = await Co.open(_session())
	for action: Dictionary in _actions():
		await c.show(_session())
		var id: String = action["id"]
		await action["ready"].call(c)
		var changes := [0]
		c.panel().state_changed.connect(func() -> void: changes[0] += 1)
		c.commands.clear()
		var cash: int = E.balance(c.session())["cashCents"]
		var button = c.node(action["button"]).button
		button.pressed.emit()
		button.pressed.emit()
		await c.settle(1)
		t.eq(c.dialog().is_open(), action["asks"], "%s: %s" % [id, "pergunta" if action["asks"] else "não pergunta"])
		if action["asks"]:
			t.eq(c.commands, [], "%s: nada antes de confirmar" % id)
			var yes = c.dialog().confirm_button.button
			yes.pressed.emit()
			yes.pressed.emit()
		await c.settle()
		t.eq([_names(c.commands), changes[0], c.dialog().is_open()], [[action["command"]], 1, false], "%s: um comando, um aviso, nenhum outro diálogo" % id)
		t.is_true(c.note() != "" and not c.note().contains("Nada mudou") and c.node("Note").label.has_focus(), "%s: %s" % [id, c.note()])
		var now: int = E.balance(c.session())["cashCents"]
		t.eq(c.home().header.cash_label.text, "Caixa: " + Text.currency(now), "%s: moldura atualizada" % id)
		if now != cash and id != "melhorar" and id != "construir" and id != "quitar":
			t.is_true(c.note().contains(Text.currency(now - cash)) or id == "assinar", "%s: o valor é o que entrou" % id)
		var state: Dictionary = c.a.snapshot()
		c.home().save_button.activated.emit()
		await c.settle()
		await c.a.menu()
		await c.a.load_slot(2)
		t.eq([c.a.app.current_route_id(), c.a.snapshot() == state], ["manager_home", true], "%s: salvo e reaberto igual" % id)
	c.close()


func test_dialog_texts(t) -> void:
	var c = await Co.open(_session())
	var asked := {}
	for action: Dictionary in _actions().filter(func(x: Dictionary) -> bool: return x["asks"]):
		await action["ready"].call(c)
		await c.press(action["button"])
		asked[action["id"]] = c.asked()
		c.dialog().cancel()
	var offer: Dictionary = C.offer(c.session(), MAIN)
	var brand: String = c.home()._names.name_of(offer["sponsorId"])
	var quote: Dictionary = K.ask(c.session(), "loan_quote", {"amountCents": K.MIN, "termMonths": 12}).value
	t.eq(asked["contratar"], ["Contratar US$ 10.000?", "Entram US$ 10.000 no caixa agora.\nParcela de %s por mês, por 12 meses. Juros totais: %s.\n" % [
			Text.currency(quote["installmentCents"]), Text.currency(quote["totalInterestCents"])]
			+ "11 parcelas vencem até 31/12; as demais ficam para as próximas temporadas.\nAs parcelas são obrigatórias. Depois de contratar, só dá para sair quitando o saldo.",
			"Contratar US$ 10.000"], "empréstimo")
	var sale: Dictionary = L.ask(c.session(), "quote", {"instanceId": L.of(c.session(), L.AERO)["id"]}).value
	t.eq(asked["vender o nível 1"], ["Vender Pesquisa: aerodinâmica?", "Entram %s no caixa.\nA instalação deixa de existir.\nVagas para engenheiros: de 5 para 0\nNão dá para desfazer. Refazer o nível custa o preço cheio." % Text.currency(sale["saleCents"]),
			"Vender por " + Text.currency(sale["saleCents"])], "venda")
	var work: Dictionary = L.ask(c.session(), "works").value[0]
	var back := Text.currency(work["cancelRefundCents"])
	t.eq(asked["cancelar obra"], ["Cancelar a obra de Fábrica?", "Voltam %s; perdem-se %s.\nO nível atual continua." % [back, Text.currency(work["costCents"] - work["cancelRefundCents"])],
			"Cancelar e receber " + back], "obra")
	var plan: Dictionary = C.ask(c.session(), "offers").value["slots"][0]["offers"][0]["plan"]
	t.eq([asked["assinar"][0], asked["assinar"][2]], ["Assinar com %s?" % brand, "Assinar com " + brand], "patrocínio: título e botão")
	for part: String in ["Principal. ", "31/12 da temporada %d" % offer["durationSeasons"], "Entram ao assinar: " + Text.currency(plan["dueNowCents"]),
			"Por mês, no dia 1: %s, %d vezes" % [Text.currency(plan["installmentCents"]), plan["installments"]],
			Text.currency(plan["finalShareCents"]) + " dependem do resultado da temporada, que chega na versão 0.4.0. Não conte com este valor.",
			"As outras ofertas deste espaço saem.", "Não dá para rescindir."]:
		t.is_true(asked["assinar"][1].contains(part), "patrocínio: %s em %s" % [part, asked["assinar"][1]])
	t.eq(asked["recusar"], ["Recusar a oferta de %s?" % brand, "A oferta sai de vez.\nOutra pode chegar em 1 fev.", "Recusar oferta"], "recusa")
	t.is_false(str(asked).contains("contas vencidas"), "sem vencida, sem o aviso")
	c.close()


## O simulado é o contratado, e o seletor não passa do disponível (A04; M12 e M13).
func test_loan_picker(t) -> void:
	var c = await Co.open(_session())
	await c.section("loans")
	var limit: Dictionary = K.ask(c.session(), "debt_limit").value
	var picker = c.node("AmountPicker")
	var most: int = limit["availableCents"] / 100 * 100
	t.eq([picker.value(), picker.min_label.text, picker.max_label.text], [limit["minimumPrincipalCents"], "Mínimo: US$ 10.000", "Máximo: " + Text.currency(most)], "abre no mínimo")
	picker.more_button.pressed.emit()
	t.eq(picker.value(), 2 * limit["minimumPrincipalCents"], "um passo = o mínimo")
	for typed: Array in [["250.000", 25000000], ["US$ 37500", 3750000], ["1", 1000000], ["9.999.999.999", most], ["12,50", most], ["abc", most], ["-5", most], ["", most]]:
		picker.input.text = typed[0]
		picker.commit()
		t.eq(picker.value(), typed[1], "digitado: %s" % typed[0])
	t.is_true(picker.error_label.visible, "e avisa o que não serve")
	picker.input.text = "123.456"
	c.node("TermPicker").more_button.pressed.emit()
	await c.press("TakeLoan")
	t.eq(c.asked()[2], "Contratar US$ 123.456", "o digitado vale ao tocar no botão")
	var quote: Dictionary = K.ask(c.session(), "loan_quote", {"amountCents": 12345600, "termMonths": 24}).value
	t.is_true(c.all_text().contains("Total a pagar: " + Text.currency(quote["principalCents"] + quote["totalInterestCents"])), "total")
	await c.confirm()
	var loan: Dictionary = K.ask(c.session(), "loans").value[-1]
	t.eq([loan["principalCents"], loan["termMonths"], loan["installmentCents"], loan["futureInterestCents"]], [12345600, 24, quote["installmentCents"], quote["totalInterestCents"]], "contratado = simulado")
	c.close()


## Vaga ocupada por funcionário, por jovem e pelos dois (L-09).
func test_occupied_places(t) -> void:
	var staff := "Libere vagas em Pessoas / Funcionários."
	var youths := "Há jovens financiados nestas vagas. Encerre um financiamento em Pessoas / Academia."
	for case: Array in [[true, false, staff, ["people", "staff", ""]], [false, true, youths, ["people", "academy", "funded"]], [true, true, staff, ["people", "staff", ""]]]:
		var s := A.career(4, [])
		if case[0]:
			P.hire(s, P.DRIVERS)
		if case[1]:
			t.ok(A.fund(s, A.ask(s, "list").value[0]["personId"]), "financia")
		var c = await Co.open(s, "facilities")
		for open in [false, true]:
			c.panel().version_of = func(_area: String, _tab: String) -> String: return "" if open else "0.2.0"
			var gone: Array = []
			await c.tab("contracts")
			await c.tab("facilities")
			c.panel().open_area_requested.connect(func(area: String, tab: String, item: String) -> void: gone.append([area, tab, item]))
			await c.tap(L.TRAINING)
			var before := M.fingerprint(c.session())
			await c.press("SellLevel")
			await c.confirm()
			var what := "%s, %s" % [case, open]
			t.eq([c.note(), c.node("SellLevel"), M.fingerprint(c.session())], ["As vagas deste nível estão ocupadas. Libere as vagas antes de vender." + UNCHANGED, null, before], "%s: recusa no lugar do botão" % what)
			var row: Button = c.row("people" if case[0] else "academy")
			t.eq([row.title_label.text, row.disabled], [case[2], not open], "%s: o que fazer" % what)
			t.eq(row.details_label == null, open, "%s: a versão só com a área bloqueada" % what)
			if open:
				row.pressed.emit()
				t.eq(gone, [case[3]], "%s: leva ao lugar" % what)
		if case[0] and case[1]:
			P.terminate(c.session(), P.contract(c.session(), _staff_id(c.session()))["id"])
			await c.tab("contracts")
			await c.tab("facilities")
			await c.tap(L.TRAINING)
			await c.press("SellLevel")
			await c.confirm()
			t.eq(c.row("academy").title_label.text, youths, "liberado um, aparece o outro")
		c.close()


static func _staff_id(s: RefCounted) -> String:
	for department: Dictionary in P.ask(s, "people:staff").value:
		if not department["staff"].is_empty():
			return department["staff"][0]["personId"]
	return ""

