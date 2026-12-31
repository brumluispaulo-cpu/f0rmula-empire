extends RefCounted
## DEV-028B T04 — o ciclo inteiro pela tela (A02), por toque e por teclado, com save no
## meio: comparar, propor aos dois papéis, ver as respostas, achar os dois no elenco,
## rescindir um e achá-lo livre na faixa dele. O save fica igual ao dos mesmos comandos
## sem a tela (A13).

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const P := Lab.P


func test_cycle_by_touch(t) -> void:
	await _cycle(t, false)


func test_cycle_by_keyboard(t) -> void:
	await _cycle(t, true)


func _cycle(t, keyboard: bool) -> void:
	var lab = await Lab.open_saved(11)
	var twin := Lab.App.twin(lab.app.snapshot())
	await lab.app.advance()
	await lab.go("people", "", "drivers")
	t.is_true(lab.text().contains("Você ainda não tem pilotos."), "começa sem ninguém")
	await lab.use((lab.node("Empty") as Variant).action_button.button, keyboard)
	t.eq([lab.app.app._ctx.area_router.place()["area"], lab.panel().place], ["market", "drivers"], "do vazio aos pilotos livres")
	var free := P.drivers(lab.session(), P.ROOKIE)
	var first: Dictionary = free[0]
	var second: Dictionary = free[1]
	await lab.use_row(first["personId"], keyboard)
	await lab.use_button("Compare", keyboard)
	await lab.use(_row_in(lab.panel().compare_view.lists, second["personId"]), keyboard)
	t.is_true(lab.panel().compare_view.comparisons.size() == 3 and lab.text().contains(_name(second)), "os dois lado a lado")
	await lab.back()
	await lab.back()
	t.eq([lab.panel().flow, lab.panel().person_id], [null, first["personId"]], "de volta ao primeiro")
	await lab.use_button("Send", keyboard)
	t.ok(P.offer_driver(twin, first["personId"], P.TITULAR, first["titularMonthlyCents"]), "titular, sem tela")
	t.is_true(lab.panel().form == null and lab.text().contains("Titular: Proposta enviada"), "enviada")
	await lab.back()
	await lab.use_row(second["personId"], keyboard)
	var form = lab.panel().form
	await lab.use(form.roles.options()[1], keyboard)
	await lab.use(form.salary.more_button, keyboard)
	var monthly: int = second["reserveMonthlyCents"] + 10000
	t.eq([form.salary.value(), form.quote["role"]], [monthly, P.RESERVE], "reserva, um passo acima do pedido dele")
	await lab.use_button("Send", keyboard)
	t.ok(P.offer_driver(twin, second["personId"], P.RESERVE, monthly), "reserva, sem tela")
	await lab.use(lab.home.save_button.button, keyboard)
	await lab.app.menu()
	await lab.app.load_slot(1)
	lab.home = lab.app.app.screen
	await lab.go("market", "offers")
	t.is_true(lab.row(first["personId"]) != null and lab.row(second["personId"]) != null, "as duas aguardam, depois de reabrir")
	await lab.app.advance()
	Lab.D.turn(twin)
	await lab.go("market", "offers")
	await lab.use_row(first["personId"], keyboard)
	t.is_true(lab.text().contains("Aceita em"), "a resposta")
	await lab.use_button("SeeInTeam", keyboard)
	t.eq([lab.app.app._ctx.area_router.place(), lab.panel().person_id], [{"area": "people", "tab": "drivers"}, first["personId"]], "da resposta ao piloto, na aba dele")
	await lab.back()
	t.eq(_ids(lab)[0].slice(0, 1) + _ids(lab)[1].slice(0, 1), [first["personId"], second["personId"]], "os dois no elenco, cada um no papel")
	await lab.use_row(first["personId"], keyboard)
	await lab.use_button("Terminate", keyboard)
	t.is_true(lab.dialog().is_open() and lab.dialog().message_label.text.contains("A equipe fica sem titular."), lab.dialog().message_label.text)
	await lab.use(lab.dialog().confirm_button.button, keyboard)
	t.is_true(lab.text().contains("Contrato rescindido") and lab.row(first["personId"]) == null, "sai do elenco")
	t.ok(P.terminate(twin, P.contract(twin, first["personId"])["id"]), "o mesmo sem tela")
	await lab.go("market", "drivers")
	var listed: Array = _ids(lab)[0]
	var expected: Array = _by_band(lab.session())
	t.eq(listed, expected, "livre de novo, na faixa dele e não no fim")
	t.is_true(listed.has(first["personId"]) and listed.find(first["personId"]) < listed.size() - 1, "e aparece")
	t.is_true(ExactCompare.equals(lab.app.snapshot()["payload"], twin.capture_snapshot().value["payload"]), "save igual ao dos mesmos comandos sem a tela")
	lab.close()


func test_filter(t) -> void:
	var s := Lab.rich()
	var lab = await Lab.open(s)
	await lab.go("market", "drivers")
	t.eq(_ids(lab)[0], _by_band(s), "todas: da menor faixa para a maior, e código")
	t.is_true(lab.text().contains("Vagas: 2 de titular, 2 de reserva"), "vagas")
	var bands = lab.panel()._bands
	t.eq(bands.options().map(func(o) -> String: return o.item_id), [""] + P.ask(s, "people:driver_bands").value.map(func(b: Dictionary) -> String: return b["bandId"]), "cinco faixas e todas")
	await _filter(lab, P.ELITE)
	var elite := P.drivers(s, P.ELITE).map(func(p: Dictionary) -> String: return p["personId"])
	t.eq([_ids(lab)[0].size(), _ids(lab)[0].filter(func(id: String) -> bool: return not elite.has(id))], [elite.size(), []], "só a faixa")
	t.is_true(lab.panel()._bands.options().any(func(o) -> bool: return o.has_focus()), "o foco continua no filtro")
	await lab.tap(elite[2])
	await lab.back()
	t.eq([lab.panel().band, lab.row(elite[2]).has_focus()], [P.ELITE, true], "o filtro e a posição ficam ao voltar")
	# Faixa sem ninguém continua no filtro, com o aviso.
	lab.spy.replace["market:list"] = func(v: Array) -> Array: return v.filter(func(p: Dictionary) -> bool: return str(p["band"]) != P.ELITE)
	lab.home.reload()
	await lab.settle()
	t.is_true(lab.text().contains("Nenhum piloto livre nesta faixa agora.") and lab.panel()._bands.options().size() == 6, "faixa vazia")
	# Código alto em faixa baixa, como o de um jovem formado: vai à faixa dele, e não ao fim.
	var last: String = P.drivers(s)[-1]["personId"]
	lab.spy.replace["market:list"] = func(v: Array) -> Array: return v.map(func(p: Dictionary) -> Dictionary:
		return p.merged({"band": P.ROOKIE}, true) if p["personId"] == last else p)
	await lab.go("market", "drivers")
	t.eq(_ids(lab)[0].find(last), P.drivers(s, P.ROOKIE).size(), "depois do último iniciante")
	lab.spy.replace.clear()
	await lab.go("market", "drivers")
	t.eq(lab.panel().band, "", "o atalho põe o filtro em Todas")
	lab.close()


## Save antigo: a safra de pilotos ainda não nasceu.
func test_before_the_drivers(t) -> void:
	var s: RefCounted = Lab.C.M.restore(P.as_dev020(P.career().capture_snapshot().value), P.registry()).value
	t.eq(P.drivers(s), [], "controle: nenhum livre")
	var lab = await Lab.open(s)
	await lab.go("market", "drivers")
	t.is_true(lab.text().contains("Os pilotos chegam no próximo avanço."), "aviso")
	t.is_true(lab.panel().lists.is_empty(), "sem lista vazia")
	lab.close()


## A ordem da tela contada à parte: faixa do catálogo e número do código.
static func _by_band(s: RefCounted) -> Array:
	var order := {}
	for b: Dictionary in P.ask(s, "people:driver_bands").value:
		order[b["bandId"]] = b["order"]
	var free := P.drivers(s)
	free.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [order[a["band"]], a["personId"].get_slice(":", 1).to_int()] < [order[b["band"]], b["personId"].get_slice(":", 1).to_int()])
	return free.map(func(p: Dictionary) -> String: return p["personId"])


static func _ids(lab) -> Array:
	return lab.panel().lists.map(func(l) -> Array: return l.rows().map(func(r) -> String: return r.item_id))


static func _row_in(lists: Array, id: String) -> Button:
	for l in lists:
		for r in l.rows():
			if r.item_id == id:
				return r
	return null


static func _name(p: Dictionary) -> String:
	return "%s %s" % [p["name"]["given"], p["name"]["family"]]


static func _filter(lab, band: String) -> void:
	for option in lab.panel()._bands.options():
		if option.item_id == band:
			option.pressed.emit()
	await lab.settle()
