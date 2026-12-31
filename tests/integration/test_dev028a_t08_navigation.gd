extends RefCounted
## DEV-028A T08 — cada linha das tabelas da §4.1: menu, atalhos, voltar, posição, item
## que sumiu e destino bloqueado; e a lista de funções da §4.3.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const Text := preload("res://ui/screens/app_text.gd")
const P := Lab.P
const GONE := "Este item não está mais disponível"
const FACILITIES := {"area": "company", "tab": "facilities"}


## 2 mecânicos e 1 comercial na equipe, 1 proposta aguardando, 1 resposta de cada.
static func _busy() -> RefCounted:
	var s := Lab.rich()
	P.propose(s, P.MECHANIC)
	P.propose(s, P.MECHANIC)
	P.propose(s, P.COMMERCIAL)
	var refused: Dictionary = P.available(s, P.RACE_ENGINEER)[0]
	P.offer(s, refused["personId"], refused["askingMonthlyCents"] - 100)
	Lab.C.go_to(s, Lab.D.at(1, 5))
	P.propose(s, P.TECHNICIAN)
	return s


func test_tabs(t) -> void:
	var lab = await Lab.open()
	for case: Array in [["people", "staff", {"drivers": "0.2.0", "academy": "0.2.0"}], ["market", "hiring", {"materials": "0.3.0", "components": "0.3.0"}]]:
		lab.home._item(case[0]).pressed.emit()
		lab.home.rail.item_selected.emit(case[0])
		await lab.settle()
		var place := {"area": case[0], "tab": case[1]}
		t.eq(lab.app.app._ctx.area_router.place(), place, "%s abre" % case[0])
		for tab in lab.home.tabs.tabs():
			if case[2].has(tab.item_id):
				tab.pressed.emit()
				t.is_true(lab.home.blocked_label.text.contains("chega na versão %s" % case[2][tab.item_id]), "%s: %s" % [tab.item_id, lab.home.blocked_label.text])
				t.eq(lab.app.app._ctx.area_router.place(), place, "%s: continua onde estava" % tab.item_id)
		t.eq(lab.home.tabs.tabs().size(), case[2].size() + 1, "%s: abas" % case[0])
	lab.close()


func test_people_places(t) -> void:
	var s := _busy()
	var lab = await Lab.open(s)
	await lab.go("people")
	t.eq([lab.panel().section, lab.panel().person_id], ["roster", ""], "sem item: quadro")
	var id: String = P.people(s)["contracts"][1]["personId"]
	t.is_true(lab.panel().open_item(id), "pessoa do quadro")
	t.eq(lab.panel().person_id, id, "detalhe")
	await lab.back()
	t.eq([lab.panel().person_id, lab.app.app.current_route_id(), lab.app.app._ctx.area_router.place()["area"]], ["", "manager_home", "people"], "voltar: à lista")
	t.is_false(lab.panel().open_item("person:99999"), "desconhecida")
	t.is_true(lab.text().contains(GONE) and lab.panel().section == "roster" and not lab.panel().lists.is_empty(), "quadro com o aviso")
	# Histórico é a última seção: o menu volta a ela, e o atalho vai ao quadro.
	await lab.pick("history")
	t.is_false(lab.panel().handle_back(), "trocar de seção não cria passo")
	lab.home.open_area("start")
	lab.home.open_area("people")
	await lab.settle()
	t.eq(lab.panel().section, "history", "pelo menu, a última seção")
	await lab.go("people")
	t.eq(lab.panel().section, "roster", "pelo atalho, o quadro")
	await lab.back()
	t.eq(lab.app.app._ctx.area_router.place()["area"], "start", "da lista ao Início")
	# Outra carreira não herda a seção.
	await lab.go("people")
	await lab.pick("history")
	lab.close()
	lab = await Lab.open(_busy())
	lab.home.open_area("people")
	await lab.settle()
	t.eq(lab.panel().section, "roster", "carreira nova começa no quadro")
	lab.close()


func test_market_places(t) -> void:
	var s := _busy()
	var lab = await Lab.open(s)
	for item in ["", "staff"]:
		await lab.go("market", item)
		t.eq(lab.panel().place, "staff", "'%s': funções" % item)
	t.is_true(lab.text().contains("Propostas (1)"), "quantas aguardam")
	await lab.go("market", "offers")
	t.eq([lab.panel().place, lab.panel().picker.selected()], ["offers", "offers"], "offers: propostas")
	lab.home.open_area("start")
	lab.home.open_area("market")
	await lab.settle()
	t.eq(lab.panel().place, "offers", "pelo menu, a última seção")
	var free: Dictionary = P.available(s, P.ADMINISTRATIVE)[2]
	await lab.go("market", free["personId"])
	t.is_true(lab.panel().form != null, "pessoa livre: com a proposta")
	await lab.back()
	t.eq([lab.panel().place, lab.panel().function_id], ["people", P.ADMINISTRATIVE], "voltar: à lista da função dela")
	await lab.back()
	t.eq(lab.panel().place, "staff", "depois às funções")
	await lab.back()
	t.eq(lab.app.app._ctx.area_router.place()["area"], "start", "e ao Início")
	await lab.go("market")
	var panel = lab.panel()
	t.is_false(panel.open_item("person:99999"), "desconhecida")
	t.is_true(lab.text().contains(GONE) and panel.place == "staff" and not panel.lists.is_empty(), "funções com o aviso")
	await lab.pick("offers")
	t.is_false(lab.panel().handle_back(), "trocar de seção não cria passo")
	lab.close()


func test_position_kept(t) -> void:
	var s := Lab.rich()
	var lab = await Lab.open(s, Vector2i(960, 540))
	await lab.go("market")
	await lab.use_row(P.COMMERCIAL)
	var people: Array = P.available(s, P.COMMERCIAL)
	var id: String = lab.panel().lists[0].rows()[11].item_id
	lab.home.shell.content_scroll.ensure_control_visible(lab.row(id))
	await lab.settle()
	var scroll: int = lab.home.shell.content_scroll.scroll_vertical
	t.is_true(scroll > 300 and people.size() > 11, "lista rolada: %d" % scroll)
	await lab.tap(id)
	t.eq(lab.home.shell.content_scroll.scroll_vertical, 0, "o detalhe começa no topo")
	await lab.back()
	t.eq([lab.home.shell.content_scroll.scroll_vertical, lab.row(id).has_focus()], [scroll, true], "mesma rolagem e mesmo foco")
	await lab.back()
	t.is_true(lab.row(P.COMMERCIAL).has_focus(), "e a função de onde veio")
	lab.close()
	# No quadro, também depois de rescindir: o foco fica na linha que tomou o lugar.
	s = _busy()
	lab = await Lab.open(s, Vector2i(960, 540))
	await lab.go("people")
	var list = lab.panel().lists[0]
	var ids: Array = list.rows().map(func(r) -> String: return r.item_id)
	t.is_true(ids.size() >= 2, "dois no mesmo departamento")
	lab.home.shell.content_scroll.ensure_control_visible(lab.row(ids[0]))
	await lab.settle()
	scroll = lab.home.shell.content_scroll.scroll_vertical
	await lab.tap(ids[0])
	await lab.back()
	t.eq([lab.home.shell.content_scroll.scroll_vertical, lab.row(ids[0]).has_focus()], [scroll, true], "quadro na mesma posição")
	await lab.tap(ids[0])
	await lab.press("Terminate")
	await lab.confirm()
	await lab.settle(8)
	t.eq([lab.row(ids[0]), lab.row(ids[1]).has_focus()], [null, true], "depois de rescindir, a linha que ficou no lugar")
	lab.close()


## O item aberto sumiu enquanto o tempo passava: a lista, com aviso, nunca tela vazia.
func test_item_gone(t) -> void:
	var s := _busy()
	var lab = await Lab.open(s)
	var contract: Dictionary = P.people(s)["contracts"][0]
	await lab.go("people", contract["personId"])
	P.terminate(s, contract["id"])
	lab.home.reload()
	await lab.settle()
	t.is_true(lab.text().contains(GONE) and lab.panel().person_id.is_empty() and lab.panel().detail == null and not lab.panel().lists.is_empty(), "Pessoas")
	var free: Dictionary = P.available(s, P.MECHANIC)[0]
	await lab.go("market", free["personId"])
	P.offer(s, free["personId"], free["askingMonthlyCents"])
	Lab.C.go_to(s, Lab.D.at(1, 7))
	lab.home.reload()
	await lab.settle()
	t.is_true(lab.text().contains(GONE) and lab.panel().place == "people" and not lab.panel().lists.is_empty(), "Mercado: a lista da função dela")
	lab.close()


func test_functions(t) -> void:
	var s := _busy()
	var lab = await Lab.open(s)
	await lab.go("market")
	var rows: Array = lab.panel().lists[0].rows()
	t.eq(rows.map(func(r) -> String: return r.item_id).size(), 7, "as sete")
	for group: Dictionary in P.ask(s, "people:capacity").value:
		for id: String in group["functionIds"]:
			var free: Array = P.available(s, id)
			var lowest: int = free.map(func(p: Dictionary) -> int: return p["askingMonthlyCents"]).min()
			var shown := "\n".join(lab.lines(lab.row(id)))
			var places: String = "Sem vaga" if group["free"] == 0 else "1 vaga" if group["free"] == 1 else "%d vagas" % group["free"]
			t.is_true(shown.contains("%d livres" % free.size()) and shown.contains("a partir de " + Text.currency(lowest)) and shown.contains(places), "%s: %s" % [id, shown])
	await lab.tap(P.MECHANIC)
	t.is_true(lab.text().contains("4 de 6 vagas livres, divididas com Engenheiro de corrida"), "quem divide")
	var listed: Array = lab.panel().lists[0].rows().map(func(r) -> String: return r.item_id)
	var expected := P.available(s, P.MECHANIC)
	expected.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [a["band"], a["personId"].get_slice(":", 1).to_int()] < [b["band"], b["personId"].get_slice(":", 1).to_int()])
	t.eq(listed, expected.map(func(p: Dictionary) -> String: return p["personId"]), "faixa, depois código")
	lab.spy.replace["market:list"] = func(v: Array) -> Array: return v.filter(func(p: Dictionary) -> bool: return p["functionId"] != P.MECHANIC)
	lab.home.reload()
	t.is_true(lab.text().contains("Nenhum profissional livre nesta função agora."), "vazio")
	await lab.back()
	t.is_true("\n".join(lab.lines(lab.row(P.MECHANIC))).contains("Nenhum livre"), "e na lista de funções")
	lab.close()


## Função sem vaga: diz quem a oferece e leva a Instalações; com o destino fechado, a versão.
func test_function_without_vacancy(t) -> void:
	var lab = await Lab.open(Lab.rich())
	await lab.go("market")
	await lab.tap(P.ENGINEER)
	lab.panel().version_of = func(_a: String, _t: String) -> String: return "0.2.0"
	lab.panel().reload()
	var link: Button = lab.node("FacilityLink").rows()[0]
	t.is_true(link.disabled and link.focus_mode == Control.FOCUS_NONE and "\n".join(lab.lines(link)).contains("Chega na versão 0.2.0"), "bloqueada, com a versão")
	t.is_true(lab.text().contains("Quem oferece a vaga: Centros de pesquisa") and not lab.panel().lists[0].rows().is_empty(), "e a consulta continua")
	await lab.go("market")
	t.eq(await _follow_facility(lab, P.ENGINEER), ["company", "facilities", ""], "centros são vários: sem instalação escolhida")
	t.eq(lab.app.app._ctx.area_router.place(), FACILITIES, "a lista das instalações")
	t.is_true(lab.node("OrderWork") == null and lab.node("SellLevel") == null, "nenhuma aberta")
	lab.spy.replace["people:capacity"] = func(v: Array) -> Array: return v.map(func(g: Dictionary) -> Dictionary: return g.merged({"free": 0, "occupied": g["capacity"]}, true))
	await lab.go("market")
	t.eq(await _follow_facility(lab, P.MECHANIC, "0 de 6 vagas livres", t), ["company", "facilities", P.GARAGE], "a instalação que oferece")
	t.eq(lab.app.app._ctx.area_router.place(), FACILITIES, "em Empresa")
	t.is_true(lab.node("OrderWork") != null, "no detalhe dela")
	lab.close()


## Abre a função e segue o atalho dela. Devolve o que o painel pediu à moldura.
func _follow_facility(lab, function_id: String, shows: String = "", t = null) -> Array:
	await lab.tap(function_id)
	if t != null:
		t.is_true(lab.text().contains(shows), shows)
	var asked: Array = []
	lab.panel().open_area_requested.connect(func(a: String, b: String, c: String) -> void: asked.assign([a, b, c]))
	lab.node("FacilityLink").rows()[0].pressed.emit()
	await lab.settle(6)
	return asked
