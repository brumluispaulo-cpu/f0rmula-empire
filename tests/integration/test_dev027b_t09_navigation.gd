extends RefCounted
## DEV-027B T09 — voltar, posição da lista, atalhos da §4.7, item que sumiu, falha de
## leitura de cada vista, vazio, e troca de idioma e de tamanho. M17, M23, M24, M25, M31,
## M32, M33 e M36.

const Co := preload("res://tests/fixtures/ui/company_app.gd")
const Lab := preload("res://tests/fixtures/time/advance_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")

const GARAGE := "facility:garage"
const MAIN := "sponsor_slot:main"
const GONE := "Este item não está mais disponível."


static func _place(c: RefCounted) -> Dictionary:
	return c.a.app._ctx.area_router.place()


## Atalho como o do Início: aba e, sempre, o item.
static func _go(c: RefCounted, tab: String, item: String) -> void:
	c.home()._open_shortcut("company", tab, item)
	await c.settle()


func test_back_and_position(t) -> void:
	var s := Co.career([L.AERO])
	K.take(s, 1000000)
	for i in 6:
		K.take(s, 1000000)
	var c = await Co.open(s, "facilities", Vector2i(960, 540))
	var scroll: ScrollContainer = c.home().shell.content_scroll
	for case: Array in [["facilities", "facility:research_hybrid"], ["contracts", C.SLOTS[5]], ["finances", K.loans(s)[5]["id"]]]:
		await c.tab(case[0])
		if case[0] == "finances":
			await c.section("loans")
		var row: Button = c.row(case[1])
		row.grab_focus()
		await c.settle()
		var was := scroll.scroll_vertical
		t.is_true(was > 0, "%s: rolada" % case[0])
		await c.tap(case[1])
		t.eq([scroll.scroll_vertical, c.row(case[1])], [0, null], "%s: detalhe do alto" % case[0])
		c.a.app.handle_back()
		await c.settle()
		t.eq([scroll.scroll_vertical, c.row(case[1]).has_focus(), _place(c)["tab"]], [was, true, case[0]], "%s: lista na mesma posição" % case[0])
	c.a.app.handle_back()
	await c.settle()
	t.eq(_place(c), {"area": "start", "tab": "panel"}, "trocar de aba e de seção não cria passo: daí, ao Início")
	c.close()


func test_dialog_comes_first(t) -> void:
	var c = await Co.open(Co.career([L.AERO]), "facilities")
	await c.tap(L.AERO)
	await c.press("SellLevel")
	c.a.app.handle_back()
	await c.settle()
	t.eq([c.asked(), c.node("SaleCard") != null, c.commands], [[], true, []], "fecha o diálogo sem confirmar e fica no detalhe")
	c.a.app.handle_back()
	await c.settle()
	t.is_true(c.row(L.AERO) != null, "depois, a lista")
	c.close()


func test_due_dates_and_back(t) -> void:
	var s := Co.career()
	K.take(s, 20000000)
	var c = await Co.open(s)
	await c.press("AllDue")
	t.eq([c.panel().find_children("DueMonth_*", "", true, false).size(), c.node("CashCard")], [12, null], "todos, por mês, a começar pela manutenção de 1/1")
	c.a.app.handle_back()
	await c.settle()
	t.is_true(c.node("CashCard") != null, "voltar: o Resumo")
	c.close()


## A última seção vale para o menu e a aba, e nunca para o atalho.
func test_section_kept_but_not_for_shortcuts(t) -> void:
	var c = await Co.open(Co.career())
	await c.section("loans")
	c.home().open_area("start", "panel")
	c.home().open_area("company", "")
	await c.settle()
	t.eq(c.panel().finance.section, "loans", "o menu volta à última seção")
	await c.tab("contracts")
	await c.tab("finances")
	t.is_true(c.node("LimitCard") != null, "a aba também")
	for from: String in ["loans", "movements"]:
		await c.section(from)
		await _go(c, "finances", "")
		t.eq([c.panel().finance.section, c.node("CashCard") != null, c.note()], ["summary", true, ""], "o atalho abre o Resumo")
	t.eq([c.panel().open_item(""), c.panel().open_item("loan:1")], [true, false], "Finanças não tem itens")
	await c.settle()
	t.eq(c.note(), GONE, "e avisa")
	c.close()


func test_items(t) -> void:
	var s := Co.career()
	C.go_to(s, D.at(1, 3))
	var c = await Co.open(s, "facilities")
	# Obra: antes, durante e depois, pelo código da instalação; nunca pelo da obra.
	await _go(c, "facilities", L.TRAINING)
	t.eq([c.node("OrderWork") != null, c.node("WorkCard")], [true, null], "antes")
	L.build(c.session(), L.TRAINING)
	var work: String = L.ask(c.session(), "works").value[0]["id"]
	c.home().reload()
	await _go(c, "facilities", L.TRAINING)
	t.is_true(c.node("WorkCard") != null and c.all_text().contains("Termina em 18 jan"), "durante")
	await _go(c, "facilities", work)
	t.eq([c.note(), c.row(GARAGE) != null], [GONE, true], "o código da obra não é item")
	C.go_to(c.session().real if c.session().get(&"real") != null else s, D.at(1, 19))
	c.home().reload()
	await _go(c, "facilities", L.TRAINING)
	t.is_true(c.node("WorkCard") == null and c.all_text().contains("Nível 1 de"), "depois de concluir")
	# Oferta: vigente, vencida; contrato: no espaço dele.
	await _go(c, "contracts", MAIN)
	t.is_true(c.node("Offer") != null, "oferta vigente")
	for slot: Dictionary in C.ask(s, "offers").value["slots"]:
		if slot["slotId"] == MAIN:
			for offer: Dictionary in slot["offers"]:
				C.decline(s, offer["id"])
	c.home().reload()
	await _go(c, "contracts", MAIN)
	t.eq([c.node("Offer"), c.note(), c.all_text()], [null, "", "Principal\nSem ofertas. Novas ofertas em 1 fev"], "vencida: o espaço vago")
	var other: Dictionary = C.offer(s, C.SLOTS[1])
	C.accept(s, other["id"])
	c.home().reload()
	var contract: Dictionary = C.ask(s, "contracts").value[0]
	await _go(c, "contracts", contract["id"])
	t.eq([c.panel().contracts._open, c.node("ContractCard") != null], [C.SLOTS[1], true], "contrato assinado")
	for case: Array in [["contracts", "sponsor_offer:999"], ["contracts", "sponsor_contract:999"], ["facilities", "facility:none"]]:
		await _go(c, case[0], case[1])
		t.eq([c.note(), c.home().panel.open_item(case[1])], [GONE, false], "%s: a lista com o aviso" % case[1])
		t.is_true(c.row(MAIN if case[0] == "contracts" else GARAGE) != null, "%s: e a lista" % case[1])
	for tab: String in ["facilities", "contracts"]:
		await _go(c, tab, GARAGE if tab == "facilities" else MAIN)
		await _go(c, tab, "")
		t.eq([c.panel().open_item(""), c.note(), c.row(GARAGE if tab == "facilities" else MAIN) != null], [true, "", true], "%s: vazio abre a lista, sem detalhe" % tab)
	c.close()


## Uma vista com erro limpa só a si mesma, e "Tentar novamente" a traz de volta.
func test_read_failures(t) -> void:
	var s := Co.career()
	var c = await Co.open(s)
	for case: Array in [["finances", "summary", "economy:projection", "o resumo das finanças", "CashCard"], ["finances", "summary", "economy:cap", "o resumo das finanças", "CashCard"], ["finances", "movements", "economy:monthly_report", "as movimentações", "ReportCard"],
			["finances", "movements", "economy:movements", "as movimentações", "ReportCard"], ["finances", "loans", "economy:loans", "os empréstimos", "LimitCard"],
			["facilities", "", "facilities:overview", "as instalações", "Owned"], ["contracts", "", "commercial:reputation", "os contratos", "Slots"]]:
		await c.tab(case[0])
		if case[1] != "":
			await c.section(case[1])
		t.is_true(c.node(case[4]) != null, "%s: antes" % case[2])
		c.session().failing_queries = [case[2]] as Array[String]
		t.is_true(c.panel().reload(), "%s: a moldura não esconde a área" % case[2])
		await c.settle()
		var state: Control = c.node("ReadError")
		t.is_true(state != null and c.texts(state).has("Não foi possível ler %s" % case[3]), "%s: %s" % [case[2], c.texts()])
		t.eq([c.node(case[4]), c.all_text().contains("US$")], [null, false], "%s: nenhum dado antigo" % case[2])
		for other: String in ["finances", "facilities", "contracts"]:
			if other != case[0]:
				await c.tab(other)
				t.eq(c.node("ReadError"), null, "%s não derruba %s" % [case[2], other])
		await c.tab(case[0])
		c.session().failing_queries = [] as Array[String]
		c.node("ReadError").action_requested.emit()
		await c.settle()
		t.eq([c.node(case[4]) != null, c.node("ReadError")], [true, null], "%s: de volta" % case[2])
	# Item pedido durante a falha: verdadeiro, e abre depois.
	for case: Array in [["facilities", GARAGE, "SituationCard"], ["contracts", MAIN, "Offer"]]:
		await c.tab("finances")
		c.session().failing_queries = ["calendar:now"] as Array[String]
		await c.tab(case[0])
		t.eq([c.panel().open_item(case[1]), c.node(case[2])], [true, null], "%s: erro e verdadeiro" % case[0])
		c.session().failing_queries = [] as Array[String]
		await c.settle()
		c.node("ReadError").action_requested.emit()
		await c.settle()
		t.is_true(c.node(case[2]) != null, "%s: tentar de novo abre o item" % case[0])
	c.close()


func test_empty_states(t) -> void:
	var s := Co.career()
	var c = await Co.open(s)
	await c.section("loans")
	t.is_true(c.all_text().contains("A equipe não tem empréstimos."), "sem empréstimos")
	C.go_to(s, D.at(12, 2))
	for slot: Dictionary in C.ask(s, "offers").value["slots"]:
		for offer: Dictionary in slot["offers"]:
			C.decline(s, offer["id"])
	await c.section("summary")
	t.is_true(c.texts(c.node("DueCard")).has("Nenhum vencimento até 31/12."), "sem vencimentos: %s" % [c.texts(c.node("DueCard"))])
	await c.tab("contracts")
	t.is_true(c.row_text(MAIN).ends_with("Sem ofertas até o fim desta versão"), c.row_text(MAIN))
	c.close()


## Save de antes de haver ofertas, aberto em 1/1: as novas chegam em 2/1.
func test_first_offers_date(t) -> void:
	var c = await Co.open(Co.career(), "contracts")
	t.is_true(c.row_text(MAIN).ends_with(_vacant(C.ask(c.session(), "offers").value)), c.row_text(MAIN))
	c.close()


static func _vacant(offers: Dictionary) -> String:
	return "2 ofertas até 31 jan" if not offers["slots"][0]["offers"].is_empty() else "Sem ofertas. Novas ofertas em 2 jan"


## Mês passado mostra o do mês; dívida, compromissos e margem só no atual (A03).
func test_months(t) -> void:
	var s := Co.career()
	K.take(s, 20000000)
	C.go_to(s, D.at(3, 5))
	var c = await Co.open(s)
	await c.section("movements")
	var today_only := ["Dívida atual", "Já comprometido", "Margem do teto"]
	var has := func() -> Array: return today_only.filter(func(w: String) -> bool: return c.all_text().contains(w))
	t.eq([has.call(), c.node("MonthPicker").more_button.disabled, c.texts(c.node("ReportCard"))[0]], [today_only, true, "Até hoje"], "mês atual")
	c.node("MonthPicker").less_button.pressed.emit()
	await c.settle()
	t.eq([has.call(), c.texts(c.node("ReportCard"))[0]], [[], "fev · temporada 1"], "mês passado não mostra o que só existe hoje")
	c.node("MonthPicker").less_button.pressed.emit()
	await c.settle()
	t.eq([c.node("MonthPicker").less_button.disabled, c.texts(c.node("ReportCard"))[0]], [true, "jan · temporada 1"], "o primeiro é o da criação")
	await c.tap("income")
	t.is_true(c.node("Lines_income") != null and c.texts(c.node("Lines_income")).size() > 0, "receitas por tipo")
	# Idioma e tamanho com a tela aberta: seção e mês ficam.
	c.a.h.set_profile(Tokens.Profile.LARGE)
	c.panel().reload()
	await c.settle()
	t.eq([c.texts(c.node("ReportCard"))[0], c.node("Lines_income") != null], ["jan · temporada 1", true], "tamanho grande, no mesmo mês")
	Locale.set_language("en")
	c.a.app._rebuild_current()
	await c.settle()
	t.eq([c.panel().finance.section, c.texts(c.node("ReportCard"))[0]], ["movements", "Jan · season 1"], "em inglês, no mesmo mês")
	Locale.set_language("pt_BR")
	c.close()
