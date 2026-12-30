extends RefCounted
## DEV-007 T07 — falhas: leitura do painel que falha e retry, leitura do
## estado no menu, releitura após a criação que falha (sem entrar no Início
## até ler `team_created`), bloqueio sobre dados desatualizados, modal
## atrasado e navegação repetida sem telas ou listeners duplicados.

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Flaky := preload("res://tests/fixtures/career/flaky_session.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")


func _open_flaky() -> Array:
	var o: Array = await Fx.open()
	o[1].wrap = func(s) -> RefCounted: return Flaky.new(s)
	return o


func _labels(n: Node) -> String:
	return "\n".join(Fx.Harness.find_all(n, "Label").map(func(l): return (l as Label).text))


func test_dashboard_read_failure_and_retry(t) -> void:
	var o: Array = await _open_flaky()
	var h = o[0]
	var fx = o[1]
	await fx.create_team(h)
	var flaky = fx.app.session
	var snap: Dictionary = flaky.inner.capture_snapshot().value
	var executed_before: Dictionary = flaky.executed.duplicate()
	fx.app.screen.main_menu_requested.emit()
	await h.settle(3)
	flaky.failing_queries = [H.QRY_GET_OVERVIEW] as Array[String]
	await fx.menu_press(h, "continue")
	var home = fx.app.screen
	t.eq(fx.app.current_route_id(), "manager_home", "Início aberto")
	t.is_true(home.refresh_failed and home.retry_button.visible and home.error_badge.visible, "erro e Tentar novamente")
	t.eq(home.panel.get_child_count(), 0, "nenhum dado antigo exibido como atual")
	t.is_false(_labels(home).contains("Equipe Fixture"), "nome antigo não aparece")
	home.retry_button.activated.emit()
	await h.settle(2)
	t.is_true(home.refresh_failed, "retry com falha persistente")
	flaky.heal()
	home.retry_button.activated.emit()
	await h.settle(3)
	t.is_true(not home.refresh_failed and _labels(home).contains("Equipe Fixture") and not home.retry_button.visible, "recuperado")
	flaky.failing_queries = [H.QRY_GET_OVERVIEW] as Array[String]
	home.reload()
	await h.settle(2)
	t.is_true(home.refresh_failed and home.panel.get_child_count() == 0 and home.panel.overview.is_empty(),
			"falha depois de dados exibidos: painel limpo, nada antigo como atual")
	t.is_false(_labels(home).contains("Equipe Fixture"), "nome anterior removido do título")
	flaky.heal()
	home.reload()
	await h.settle(2)
	t.is_true(ExactCompare.equals(flaky.inner.capture_snapshot().value, snap), "leituras não alteram a sessão")
	t.eq(flaky.executed, executed_before, "nenhum comando pelo painel nem pela navegação")
	h.dispose()


func test_menu_state_read_failure(t) -> void:
	var o: Array = await _open_flaky()
	var h = o[0]
	var fx = o[1]
	await fx.new_career(h)
	var flaky = fx.app.session
	fx.app.screen.main_menu_requested.emit()
	await h.settle(3)
	flaky.failing_queries = [H.QRY_GET_STATE] as Array[String]
	fx.app.navigate(Router.Route.CREDITS)
	await h.settle(2)
	fx.app.navigate(Router.Route.MAIN_MENU)
	await h.settle(3)
	var m = fx.app.screen
	t.is_false(m.is_enabled("continue"), "estado ilegível: Continuar bloqueado")
	t.eq(m.buttons["continue"].reason_text(), "A carreira em memória não pôde ser lida agora.", "motivo textual")
	fx.app.career.continue_career()
	await h.settle(2)
	t.eq(fx.app.current_route_id(), "main_menu", "continuar com leitura falha não navega")
	t.is_true(m.error_badge.visible, "erro visível")
	t.is_true(fx.app.session == flaky, "sessão preservada")
	h.dispose()


func test_creation_read_failure_does_not_enter_home(t) -> void:
	var o: Array = await _open_flaky()
	var h = o[0]
	var fx = o[1]
	var routes: Array = []
	fx.app.route_changed.connect(func(r: String) -> void: routes.append(r))
	await fx.new_career(h)
	var flaky = fx.app.session
	F.set_draft(flaky.inner, F.ready_patch(F.options(flaky.inner), 0))
	var creation = fx.app.screen
	creation._reload()
	creation.go_to_step(creation.Step.SUMMARY)
	await h.settle(3)
	flaky.fail_queries_after = H.CMD_CONFIRM_CREATION
	creation.confirm_button.activated.emit()
	await h.settle(2)
	creation.dialog.confirm_button.activated.emit()
	await h.settle(4)
	t.eq(F.state(flaky.inner)["phase"], "team_created", "comando aceito")
	t.eq(fx.app.current_route_id(), "team_creation", "sem leitura confiável: não entra no Início")
	t.is_true(creation.refresh_failed and creation.step_box.get_child_count() == 0, "ações bloqueadas sobre dados desatualizados")
	creation.main_menu_requested.emit()
	await h.settle(3)
	t.eq(fx.app.current_route_id(), "main_menu", "Menu principal continua disponível e preserva a sessão")
	t.is_false(fx.app.screen.is_enabled("continue"), "menu também não lê o estado: Continuar bloqueado")
	flaky.heal()
	fx.app.navigate(Router.Route.CREDITS)
	await h.settle(2)
	fx.app.navigate(Router.Route.MAIN_MENU)
	await h.settle(3)
	await fx.menu_press(h, "continue")
	t.eq(fx.app.current_route_id(), "manager_home", "após recuperar: Início pela sessão, sem nova criação")
	t.eq(flaky.executed.get(H.CMD_CONFIRM_CREATION), 1, "uma única criação")
	t.eq(routes.count("manager_home"), 1, "Início aberto uma vez")
	h.dispose()


func test_late_modal_and_repeated_navigation(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	await fx.new_career(h)
	fx.app.screen.main_menu_requested.emit()
	await h.settle(3)
	var session = fx.app.session
	await fx.menu_press(h, "new")
	t.is_true(fx.app.dialog.is_open(), "confirmação de descarte aberta")
	fx.app.navigate(Router.Route.CREDITS)
	await h.settle(2)
	fx.app.confirmations._on_dialog_confirmed()
	fx.app.confirmations._dialog_action = "discard"
	fx.app.confirmations._on_dialog_confirmed()
	await h.settle(2)
	t.is_true(fx.app.session == session and fx.compose_calls.size() == 1, "confirmação atrasada fora do menu não descarta")
	fx.app.dialog.cancel()
	var routes: Array = []
	fx.app.route_changed.connect(func(r: String) -> void: routes.append(r))
	for i in 10:
		fx.app.navigate(Router.Route.MAIN_MENU)
		await h.settle(1)
		fx.app.navigate(Router.Route.CREDITS)
		await h.settle(1)
	await h.settle(3)
	t.eq(routes.size(), 20, "uma notificação por navegação")
	var screens: Array = fx.app.get_children().filter(func(c): return c != fx.app.dialog)
	t.eq(screens.size(), 1, "uma única tela montada (anteriores liberadas)")
	t.eq(fx.app.route_changed.get_connections().size(), 1, "sem listeners duplicados")
	t.is_true(fx.app.session == session, "sessão preservada")
	h.dispose()
