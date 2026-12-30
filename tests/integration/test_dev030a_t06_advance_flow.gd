extends RefCounted
## DEV-030A T06 — avançar pela tela: painel desenhado antes do primeiro passo, resumo,
## salvar e carregar, toque duplo, parar, segundo plano, fechar no meio, trava em cada
## parte e a vida do resumo. M5 a M8, M11, M20, M29, M31 e M32.

const App := preload("res://tests/fixtures/time/time_app.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")


static func _day(month: int, day: int, hour: int = 0) -> Dictionary:
	return D.at(month, day, hour)


func test_whole_flow(t) -> void:
	var a = await App.created()
	var before: Dictionary = a.snapshot()
	var start: Dictionary = a.now()
	var seen: Array = []  # "drawn" quando o painel é desenhado, "step" a cada passo
	a.break_step(0).before_step = func() -> void: seen.append("step")
	a.app.screen.turn_button.activated.emit()
	var loading = a.loading()
	t.is_true(a.advancing() and loading != null and loading.is_open(), "painel aberto no toque")
	loading.panel.draw.connect(func() -> void: seen.append("drawn"))
	t.eq([a.now(), seen], [start, []], "nenhum passo no toque")
	await a.finish()
	t.is_true(seen.find("drawn") == 0 and seen.count("step") > 0, "nenhum passo antes de o painel ser desenhado")
	t.is_true(a.loading() == null and not a.advancing(), "painel fechado e trava solta")
	var twin := App.twin(before)
	t.is_true(ExactCompare.equals(a.snapshot(), twin.capture_snapshot().value), "estado, sequência e RNG iguais aos de TurnService.advance(72)")
	t.eq(a.app.screen.save_status_label.text, "Não salvo desde 1 jan", "nada foi salvo sozinho")
	t.is_true(a.text(a.app.screen.panel.find_child("AdvanceCard", true, false)).contains("De 1 jan a 4 jan"), "resumo no Painel")
	t.is_true(a.h.viewport.gui_get_focus_owner() != null and a.app.screen.panel.is_ancestor_of(a.h.viewport.gui_get_focus_owner()), "foco no resultado")
	a.app.screen.save_button.activated.emit()
	await a.h.settle(2)
	t.eq(a.app.screen.save_status_label.text, "Salvo em 4 jan", "salvo com a data nova")
	await a.menu()
	await a.load_slot(1)
	t.is_true(ExactCompare.equals(a.snapshot(), twin.capture_snapshot().value), "carregado igual")
	await a.advance("month")
	t.eq(a.now(), App.D.position(_months(twin)), "até o fim do mês, dos mesmos turnos dados à mão")
	a.close()


static func _months(s: RefCounted) -> RefCounted:
	for hours in [72, 72, 72, 72, 72, 72, 72, 72, 72, 23]:
		D.turn(s, hours)
	return s


func test_double_tap_and_steps_between_frames(t) -> void:
	var a = await App.created()
	var s = a.break_step(0)
	a.app.screen.turn_button.activated.emit()
	a.app.screen.turn_button.activated.emit()
	a.app.screen.month_button.activated.emit()
	t.eq(a.app.get_children().filter(func(c: Node) -> bool: return c is App.UiLoading).size(), 1, "um painel só")
	var most := 0
	var last: int = 0
	while a.advancing():
		await a.h.host.get_tree().process_frame
		most = maxi(most, s.steps - last)
		last = s.steps
	t.eq([a.app._ctx.last_advance["to"], most], [_day(1, 4), 1], "um avanço só, no máximo um passo por quadro")
	a.close()


func test_stop_and_back(t) -> void:
	for how in ["stop", "back", "cancel"]:
		var a = await App.created()
		await a.hold("month")
		match how:
			"stop":
				a.loading().stop_button.activated.emit()
			"back":
				a.app.handle_back()
			"cancel":
				var key := InputEventAction.new()
				key.action = &"ui_cancel"
				key.pressed = true
				a.h.viewport.push_input(key)
		t.is_true(a.loading().stop_button.disabled, "%s: pedido de parar uma vez só" % how)
		await a.resume()
		var r: Dictionary = a.app._ctx.last_advance
		t.eq([r["stoppedBy"], r["to"], a.app.current_route_id()], ["stopped", _day(1, 4), "manager_home"], "%s: termina o turno e fica no Início" % how)
		t.is_true(a.text().contains("Parou por: pedido seu"), "%s: motivo na tela" % how)
		a.close()
	var b = await App.created()
	await b.hold("turn")
	t.is_false(b.loading().stop_button.is_visible_in_tree(), "um turno não se interrompe")
	b.app.handle_back()
	await b.resume()
	t.eq([b.app._ctx.last_advance["stoppedBy"], b.now()["instant"]], ["limit", _day(1, 4)], "voltar não corta o turno")
	b.close()


func test_background(t) -> void:
	var a = await App.created()
	var before: Dictionary = a.snapshot()
	await a.hold("month", 3)
	var at: Dictionary = a.now()
	for i in 20:
		await a.h.host.get_tree().process_frame
	t.is_true(a.now() == at and a.advancing(), "pausado entre dois passos")
	a.app.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	a.app.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	a.app.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await a.finish()
	var twin := App.twin(before, 10)
	D.turn(twin, 23)
	t.is_true(ExactCompare.equals(a.snapshot(), twin.capture_snapshot().value), "nenhum passo perdido nem repetido")
	a.close()


func test_quit_while_advancing(t) -> void:
	for mode in ["turn", "month"]:
		for accept in [true, false]:
			var label := "%s, %s" % [mode, "confirma" if accept else "cancela"]
			var a = await App.created()
			await a.hold(mode)
			a.app.request_quit()
			a.app.request_quit()
			await a.h.settle(2)
			t.eq([a.app.dialog.is_open(), a.fx.quit_calls], [false, 0], "%s: nada se abre no meio" % label)
			await a.resume()
			t.eq([a.now()["instant"], a.app.dialog.is_open()], [_day(1, 4), true], "%s: turno inteiro, e só então a pergunta" % label)
			t.is_true(a.app.dialog.message_label.text.contains("Agora: 4 jan. Último save: 1 jan."), "%s: datas do jogo" % label)
			(a.app.dialog.confirm_button if accept else a.app.dialog.cancel_button).activated.emit()
			await a.h.settle(2)
			t.eq([a.fx.quit_calls, a.advancing()], [1 if accept else 0, false], label)
			a.close()


## Cada parte que lê a trava recusa, com o avanço parado no meio.
func test_everything_else_refuses(t) -> void:
	var a = await App.open({1: SF.created_snapshot(11), 2: SF.created_snapshot(22)}, 1)
	await a.hold("month", 2)
	var app = a.app
	var before: Dictionary = a.snapshot()
	var session: RefCounted = app.session
	var screen: Control = app.screen
	var saved := func() -> Array: return ["a", "b"].map(func(copy: String) -> PackedByteArray: return SF.read_bytes(SF.file(a.root, 1, "copy_%s.f1s" % copy)))
	var files: Array = saved.call()
	var place: int = app._ctx.area_router.serial  # muda se a sessão for trocada, mesmo que volte
	for route: int in [Router.Route.MAIN_MENU, Router.Route.SETTINGS, Router.Route.SLOTS]:
		t.eq(app.navigate(route).context.get("reason"), "advancing", "navegar para %d" % route)
	if app.screen != screen:
		return a.close()  # sem a tela, o avanço parado nunca terminaria
	for call: Array in [["salvar", app.slots.save_now], ["menu: continuar", app.career.on_menu_action.bind("continue")], ["menu: carregar", app.career.on_menu_action.bind("load")],
			["nova carreira", app.career.start_new], ["nova no slot", app.career.start_new.bind("slot:3")], ["carregar", app.career.load_from_slot.bind("slot:2", 1)],
			["slot: carregar", app.slots.on_slot_action.bind("load", "slot:2")], ["slot: excluir", app.slots.on_slot_action.bind("delete", "slot:1")],
			["confirmação", app.confirmations.open_text.bind("quit", "x", "x", "x", {})], ["confirmação de painel", app.confirmations.open_for_panel.bind({"title": "x", "message": "x", "confirm": "x"}, func() -> void: pass)],
			["aplicar configurações", app.settings.apply_requested.bind({})], ["configurações temporárias", app.settings.temporary_requested.bind({})],
			["sair das configurações", app.settings.back], ["outro avanço", app.time.advance.bind("turn")], ["menu principal", func() -> void: screen.main_menu_requested.emit()],
			["salvar pelo botão", func() -> void: screen.save_requested.emit()], ["comando do painel", func() -> void: screen.confirm_requested.emit({"title": "x", "message": "x", "confirm": "x"}, func() -> void: pass)]]:
		call[1].call()
		await a.h.settle(1)
		t.eq([app.session == session, app.screen == screen, app.dialog.is_open(), a.advancing(), a.fx.compose_calls.size(), app._ctx.area_router.serial], [true, true, false, true, 0, place], call[0])
	t.is_true(ExactCompare.equals(a.snapshot(), before), "a carreira não mudou")
	t.is_true(files.any(func(f: PackedByteArray) -> bool: return not f.is_empty()), "o save existe")
	t.eq(saved.call(), files, "nenhum save gravado")
	await a.resume()
	t.eq(a.app._ctx.last_advance["to"], _day(1, 31, 23), "e o avanço termina inteiro")
	await a.menu()
	t.eq(app.current_route_id(), "main_menu", "depois, tudo responde")
	a.close()


func test_lock_is_released_after_failure(t) -> void:
	var a = await App.created()
	a.break_step(1)
	var r: Dictionary = await a.advance("month")
	t.eq([r["stoppedBy"], a.advancing(), a.loading()], ["error", false, null], "falha: trava solta, painel fechado")
	r = await a.advance("turn")
	t.eq([r["stoppedBy"], r["to"]], ["limit", _day(1, 4)], "e o avanço seguinte funciona")
	a.close()


## §4.4: o resumo segue a sessão.
func test_life_of_the_summary(t) -> void:
	var a = await App.open({1: SF.created_snapshot(11), 2: SF.created_snapshot(22), 3: SF.draft_snapshot(33)}, 1)
	var ctx = a.app._ctx
	t.eq(ctx.last_advance, {}, "carreira aberta: vazio")
	var first: Dictionary = await a.advance()
	var second: Dictionary = await a.advance()
	t.eq([first["to"], second["from"], ctx.last_advance], [_day(1, 4), _day(1, 4), second], "outro avanço substitui")
	await a.menu()
	await a.fx.menu_press(a.h, "settings")
	Locale.set_language("en")
	a.app.handle_back()
	await a.h.settle(3)
	await a.fx.menu_press(a.h, "continue")
	t.is_true(ctx.last_advance == second and a.text().contains("From 4 Jan to 7 Jan"), "menu, configurações e volta: mantido, no idioma novo")
	Locale.set_language("pt_BR")
	a.app.screen.save_button.activated.emit()
	await a.h.settle(2)
	await a.menu()
	await a.fx.menu_press(a.h, "load")
	a.app.screen.buttons["delete|slot:3"].activated.emit()
	await a.h.settle(2)
	await a.confirm()
	t.eq(ctx.last_advance, second, "salvar e excluir outro slot: mantido")
	var held: Dictionary = ctx.swap_session(ctx.session, "career:other")
	t.eq(ctx.last_advance, {}, "trocar de sessão apaga")
	ctx.restore_session(held)
	t.eq(ctx.last_advance, second, "a troca que falhou devolve")
	a.app.screen.buttons["load|slot:2"].activated.emit()
	await a.h.settle(4)
	t.eq([a.app.current_route_id(), ctx.last_advance], ["manager_home", {}], "outra carreira: apagado")
	await a.advance()
	await a.menu()
	await a.fx.menu_press(a.h, "load")
	a.app.screen.buttons["delete|slot:2"].activated.emit()
	await a.h.settle(2)
	await a.confirm()
	t.eq([ctx.session, ctx.last_advance], [null, {}], "excluir o slot da carreira aberta: apagado")
	a.close()
