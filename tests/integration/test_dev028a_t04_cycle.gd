extends RefCounted
## DEV-028A T04 — o ciclo inteiro pela tela (A02), por toque e por teclado, com save no
## meio: propor, avançar, ver a resposta, achar a pessoa no quadro, rescindir e achá-la
## livre de novo. O save fica igual ao dos mesmos comandos sem a tela (A13).

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Text := preload("res://ui/screens/app_text.gd")
const P := Lab.P


func test_cycle_by_touch(t) -> void:
	await _cycle(t, false)


func test_cycle_by_keyboard(t) -> void:
	await _cycle(t, true)


func _cycle(t, keyboard: bool) -> void:
	var lab = await Lab.open_saved(11)
	var twin := Lab.App.twin(lab.app.snapshot())
	await lab.app.advance()
	# Quadro vazio, que é o que todo jogador vê primeiro, e dali ao Mercado.
	await lab.use(lab.home._item("people"), keyboard)
	t.is_true(lab.text().contains("Você ainda não tem funcionários."), "começa sem ninguém")
	await lab.use((lab.node("Empty") as Variant).action_button.button, keyboard)
	t.eq([lab.app.app._ctx.area_router.place()["area"], lab.panel().place], ["market", "staff"], "do vazio às funções")
	await lab.use_row(P.MECHANIC, keyboard)
	var person: Dictionary = P.available(lab.session(), P.MECHANIC)[0]
	await lab.use_row(person["personId"], keyboard)
	var form = lab.panel().form
	await lab.use(form.salary.more_button, keyboard)
	await lab.use(form.seasons.more_button, keyboard)
	var monthly: int = person["askingMonthlyCents"] + 10000
	t.eq([form.salary.value(), form.seasons.value()], [monthly, 2], "valores escolhidos")
	var quoted: Dictionary = form.quote
	await lab.use_button("Send", keyboard)
	t.is_true(lab.panel().form == null and lab.text().contains("Proposta enviada: US$ %s por mês, 2 temporadas." % Text.currency(monthly).trim_prefix("US$ ")), "enviada")
	t.ok(P.offer(twin, person["personId"], monthly, 2), "o mesmo sem tela")
	# Save no meio, menu principal e volta.
	await lab.use(lab.home.save_button.button, keyboard)
	await lab.app.menu()
	await lab.app.load_slot(1)
	lab.home = lab.app.app.screen
	await lab.go("market", "offers")
	t.is_true(lab.row(person["personId"]) != null, "aguarda, depois de reabrir")
	var cash: int = _cash(lab)
	await lab.app.advance()
	Lab.D.turn(twin)
	t.eq(cash - _cash(lab), quoted["immediateCents"], "custo cotado igual ao cobrado")
	await lab.go("market", "offers")
	await lab.use_row(person["personId"], keyboard)
	t.is_true(lab.text().contains("Aceita em"), "a resposta")
	await lab.use_button("SeeInTeam", keyboard)
	t.eq([lab.app.app._ctx.area_router.place()["area"], lab.panel().person_id], ["people", person["personId"]], "da resposta à pessoa")
	await lab.use_button("Terminate", keyboard)
	t.is_true(lab.dialog().is_open() and lab.dialog().cancel_button.button.has_focus(), "Cancelar com o foco inicial")
	await lab.use(lab.dialog().confirm_button.button, keyboard)
	t.is_true(lab.text().contains("Contrato rescindido") and lab.panel().person_id.is_empty(), "volta ao quadro")
	t.ok(P.terminate(twin, P.contract(twin, person["personId"])["id"]), "o mesmo sem tela")
	await lab.go("market", person["personId"])
	t.is_true(lab.panel().form != null, "livre de novo")
	t.is_true(ExactCompare.equals(lab.app.snapshot()["payload"], twin.capture_snapshot().value["payload"]), "save igual ao dos mesmos comandos sem a tela")
	lab.close()


static func _cash(lab) -> int:
	return P.ask(lab.session(), "economy:balance").value["cashCents"]
