extends RefCounted
## DEV-027B T08 — alerta, crise e carreira encerrada em Empresa, na sessão e depois de
## carregar; e o dinheiro que entra e paga a conta vencida, com o aviso no diálogo. M20,
## M21, M30, M34 e M39.

const Co := preload("res://tests/fixtures/ui/company_app.gd")
const Lab := preload("res://tests/fixtures/time/advance_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const Text := preload("res://ui/screens/app_text.gd")

const MAIN := "sponsor_slot:main"
const FACTORY := "facility:factory"
const CRISIS := "A equipe está em crise financeira. Este gasto volta quando as contas vencidas forem pagas."
const ENDED := "A carreira terminou. Só é possível consultar e salvar os dados."


## Um empréstimo, uma obra na fábrica até 15/6 e a conta impagável de 1/3.
static func _broke(day: Dictionary) -> RefCounted:
	var s := Co.career([L.AERO])
	K.take(s, 20000000)
	Lab.owe(s, "impagavel", Lab.UNPAYABLE, D.at(3, 1))
	Lab.go(s, day)
	return s


static func _card(c: RefCounted) -> Array:
	return c.texts(c.node("LateCard"))


func test_stages(t) -> void:
	for case: Array in [
			[D.at(5, 29), ["Em atraso: há contas vencidas. Elas são pagas sozinhas, da mais antiga para a mais nova, quando houver caixa.", "Dia 89: falta 1 para a crise", "Próximo marco: 30 mai"], false],
			[D.at(5, 30), ["Crise financeira: há contas vencidas há 90 dias ou mais. Desenvolvimento, marketing e obras voluntários estão bloqueados.", "Dia 90: faltam 30 para a insolvência",
					"Próximo marco: 29 jun", "Se as contas continuarem vencidas, a carreira termina em 30 dias."], true]]:
		var s := _broke(case[0])
		for loaded in [false, true]:
			var c = await Co.open(Co.copy(s) if loaded else s)
			var label := "dia %s, %s" % [case[0]["day"], "carregada" if loaded else "na sessão"]
			var card := _card(c)
			t.eq(card.slice(0, case[1].size()), case[1], "%s: estágio, dias e marco" % label)
			t.is_true(card.any(func(l: String) -> bool: return l.begins_with("Vencido: US$ 1.000.")), "%s: total" % label)
			t.eq(card.any(func(l: String) -> bool: return l.contains("carreira termina")), case[2], "%s: fim só com o próximo estágio" % label)
			t.is_true(card.has("Ofertas de patrocínio abertas") and card.has("Empréstimo") and card.has("Vender um nível de instalação"), "%s: o que traz dinheiro: %s" % [label, card])
			t.is_false(c.all_text().to_lower().contains("pague"), "%s: nada manda pagar" % label)
			await c.tab("facilities")
			await c.tap(L.TRAINING)
			t.eq(c.texts(c.node("OrderWork")).any(func(l: String) -> bool: return l.begins_with(CRISIS)), case[2], "%s: obra nova: %s" % [label, c.texts(c.node("OrderWork"))])
			await c.home().handle_back()
			await c.tap(L.AERO)
			t.is_false(c.node("SellLevel").disabled, "%s: venda livre" % label)
			await c.tab("contracts")
			await c.tap(MAIN)
			t.eq([c.node("Accept").disabled, c.node("Decline").disabled], [false, false], "%s: patrocínio livre" % label)
			await c.tab("finances")
			await c.section("loans")
			t.is_false(c.node("TakeLoan").disabled, "%s: empréstimo livre" % label)
			await c.press("TakeLoan")
			await c.confirm()
			t.eq(c.commands.size(), 1, "%s: e aceito" % label)
			c.close()


func test_ended(t) -> void:
	var s := _broke(D.at(6, 29))
	t.is_true(s.query(Lab.F.qry("economy:delinquency")).value["endedAt"] != null, "encerrada")
	for loaded in [false, true]:
		var c = await Co.open(Co.copy(s) if loaded else s)
		var before: Dictionary = c.a.snapshot()
		t.is_true(_card(c)[0].contains("A equipe não pagou as dívidas a tempo e a carreira terminou."), "aviso: %s" % [_card(c)])
		t.eq([c.node("HelpList"), c.all_text().contains("Próximo marco")], [null, false], "nada a fazer, sem marco")
		await c.section("movements")
		t.is_true(c.node("ReportCard") != null and c.node("MovementsCard") != null, "consulta livre")
		await c.section("loans")
		t.eq([c.node("TakeLoan").disabled, c.texts(c.node("TakeLoan")).back(), c.node("AmountPicker")], [true, ENDED, null], "sem empréstimo")
		await c.tap(K.loans(s)[0]["id"])
		t.eq([c.node("RepayLoan").disabled, c.texts(c.node("RepayLoan")).back()], [true, ENDED], "sem quitação")
		await c.tab("facilities")
		for id: String in [L.TRAINING, FACTORY, "facility:garage", L.AERO]:
			await c.tap(id)
			for name: String in ["OrderWork", "CancelWork", "SellLevel"]:
				if c.node(name) != null:
					t.eq([c.node(name).disabled, c.texts(c.node(name)).back()], [true, ENDED], "%s: %s" % [id, name])
			c.home().handle_back()
			await c.settle()
		await c.tab("contracts")
		for slot: Dictionary in C.ask(s, "offers").value["slots"]:
			if slot["offers"].is_empty():
				t.is_true(c.row_text(slot["slotId"]).ends_with(" · Sem ofertas"), "vago, sem data: " + c.row_text(slot["slotId"]))
			else:
				await c.tap(slot["slotId"])
				t.eq([c.node("Accept").disabled, c.node("Decline").disabled], [true, true], "oferta bloqueada")
				c.home().handle_back()
				await c.settle()
		t.is_false(c.all_text().contains("Novas ofertas"), "nenhuma data")
		t.eq([c.commands, c.a.snapshot() == before], [[], true], "nada mudou")
		c.close()


## Falta US$ 5.000 para a conta de 10/1: qualquer entrada a paga antes de virar caixa.
func test_income_pays_the_bill_first(t) -> void:
	var s := Co.career([L.AERO])
	Lab.go(s, D.at(1, 9))
	L.upgrade(s, FACTORY)
	var owed: int = E.balance(s)["cashCents"] + 500000
	Lab.owe(s, "quase", owed, D.at(1, 10))
	Lab.go(s, D.at(1, 10, 1))
	var warning := "A equipe tem %s em contas vencidas. O dinheiro que entra paga primeiro essas contas." % Text.currency(owed)
	var steps := {"TakeLoan": func(c) -> void: await c.section("loans"),
			"SellLevel": func(c) -> void:
				await c.tab("facilities")
				await c.tap(L.AERO),
			"CancelWork": func(c) -> void:
				await c.tab("facilities")
				await c.tap(FACTORY),
			"Accept": func(c) -> void:
				await c.tab("contracts")
				await c.tap(MAIN),
			"Decline": func(c) -> void:
				await c.tab("contracts")
				await c.tap(MAIN)}
	for button: String in steps:
		var c = await Co.open(Co.copy(s))
		t.is_true(_card(c).has("Vencido: " + Text.currency(owed)), "vencida à vista")
		await steps[button].call(c)
		await c.press(button)
		t.eq(c.asked()[1].contains(warning), button != "Decline", "%s: aviso só no que traz dinheiro" % button)
		await c.confirm()
		var left: int = E.balance(c.session())["overdueCents"]
		t.eq(left, 0 if button != "Decline" else owed, "%s: a conta foi paga pela entrada" % button)
		await c.tab("facilities")
		await c.tab("finances")
		await c.section("summary")
		t.eq(c.node("LateCard") == null, button != "Decline", "%s: o aviso sai com ela" % button)
		c.close()


## Os atalhos do aviso levam ao lugar sem executar nada.
func test_help_shortcuts(t) -> void:
	var c = await Co.open(_broke(D.at(5, 2)))
	c.commands.clear()
	var place := func() -> Array: return [c.a.app._ctx.area_router.place()["tab"], c.panel().facilities._open, c.panel().contracts._open, c.panel().finance.section]
	for case: Array in [["offers", ["contracts", "", "", "summary"]], ["loans", ["finances", "", "", "loans"]], ["sale", ["facilities", L.AERO, "", "summary"]]]:
		await c.tab("contracts")
		await c.tab("finances")
		await c.section("summary")
		await c.tap(case[0])
		t.eq([place.call(), c.asked(), c.commands], [case[1], [], []], "%s: só leva" % case[0])
	c.close()
