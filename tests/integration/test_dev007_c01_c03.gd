extends RefCounted
## DEV-007 — correções da auditoria, rodada 1.
## C01: rotas de carreira guardadas pela fase lida da sessão (chamada direta,
##      sinal espúrio, leitura falha, rota válida), sem comandos.
## C02: colisão verificada contra o careerId registrado pelo controlador,
##      mesmo com a leitura da sessão falhando.
## C03: retry explícito no menu, confirmação raiz vinculada à tela/sessão,
##      foco e Início desabilitado na falha do painel.

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Flaky := preload("res://tests/fixtures/career/flaky_session.gd")
const Entropy := preload("res://tests/fixtures/app/scripted_entropy.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")


func _open_flaky(source: RefCounted = null) -> Array:
	var o: Array = await Fx.open(Vector2i(1280, 720), Fx.Tokens.Profile.NORMAL, source)
	o[1].wrap = func(s) -> RefCounted: return Flaky.new(s)
	return o


func _same(t, app, screen, route: String, snap: Dictionary, label: String) -> void:
	t.is_true(app.screen == screen and app.current_route_id() == route, "%s: rota e tela preservadas" % label)
	t.is_true(ExactCompare.equals(app.session.inner.capture_snapshot().value, snap), "%s: estado, sequência e RNG intactos" % label)


func test_c01_phase_guards(t) -> void:
	var o: Array = await _open_flaky()
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await fx.new_career(h)
	var flaky = app.session
	var creation = app.screen
	var snap: Dictionary = flaky.inner.capture_snapshot().value
	var executed: Dictionary = flaky.executed.duplicate()
	t.eq(app.navigate(Router.Route.MANAGER_HOME).context.get("reason"), "phase_mismatch", "rascunho: Início recusado")
	_same(t, app, creation, "team_creation", snap, "chamada direta")
	creation.team_created.emit(F.state(flaky.inner))
	await h.settle(2)
	_same(t, app, creation, "team_creation", snap, "sinal espúrio")
	flaky.failing_queries = [H.QRY_GET_STATE] as Array[String]
	t.eq(app.navigate(Router.Route.MANAGER_HOME).context.get("reason"), "state_unreadable", "leitura falha: recusado")
	_same(t, app, creation, "team_creation", snap, "leitura falha")
	t.ok(app.navigate(Router.Route.MAIN_MENU), "voltar ao menu nunca é bloqueado")
	await h.settle(2)
	t.eq(app.navigate(Router.Route.TEAM_CREATION).context.get("reason"), "state_unreadable", "criação com leitura falha: recusada")
	flaky.heal()
	F.set_draft(flaky.inner, F.ready_patch(F.options(flaky.inner), 0))
	app.screen.retry_button.activated.emit()
	await h.settle(2)
	await fx.menu_press(h, "continue")
	await fx.confirm_current(h)
	t.eq(app.current_route_id(), "manager_home", "rota válida: Início após team_created lido")
	app.navigate(Router.Route.MAIN_MENU)
	await h.settle(2)
	var menu = app.screen
	var created: Dictionary = flaky.inner.capture_snapshot().value
	t.eq(app.navigate(Router.Route.TEAM_CREATION).context.get("reason"), "phase_mismatch", "equipe criada: criação recusada")
	_same(t, app, menu, "main_menu", created, "criação com equipe criada")
	flaky.failing_queries = [H.QRY_GET_OVERVIEW] as Array[String]
	t.ok(app.navigate(Router.Route.MANAGER_HOME), "fase criada confirmada: painel de erro aceito")
	await h.settle(2)
	t.is_true(app.screen.refresh_failed, "Início com erro e retry")
	t.eq(flaky.executed.get(H.CMD_CONFIRM_CREATION), 1, "nenhum comando repetido")
	t.eq(flaky.executed.get(H.CMD_SET_DRAFT, 0), executed.get(H.CMD_SET_DRAFT, 0), "nenhum patch pela navegação")
	h.dispose()


func test_c02_collision_checked_against_owned_identity(t) -> void:
	var src := Entropy.new([Entropy.id_block(0x11), Entropy.u32(500), Entropy.id_block(0x11), Entropy.id_block(0x22),
			Entropy.u32(600)])
	var o: Array = await _open_flaky(src)
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await fx.new_career(h)
	var live := "career:" + "11".repeat(16)
	t.eq([app._ctx.career_id, F.state(app.session.inner)["careerId"]], [live, live], "identidade registrada na composição")
	app.navigate(Router.Route.MAIN_MENU)
	await h.settle(2)
	app.session.failing_queries = [H.QRY_GET_STATE] as Array[String]
	await fx.new_career(h)
	t.eq(fx.compose_calls.size(), 2, "nova carreira composta com a leitura falhando")
	t.eq(fx.compose_calls[1][0], "career:" + "22".repeat(16), "colisão com a carreira viva detectada sem ler a sessão")
	t.eq(app._ctx.career_id, fx.compose_calls[1][0], "identidade atualizada só após sucesso")
	h.dispose()


func test_c03_menu_retry_read(t) -> void:
	var o: Array = await _open_flaky()
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await fx.new_career(h)
	var flaky = app.session
	var snap: Dictionary = flaky.inner.capture_snapshot().value
	flaky.failing_queries = [H.QRY_GET_STATE] as Array[String]
	app.navigate(Router.Route.MAIN_MENU)
	await h.settle(3)
	var menu = app.screen
	t.is_true(menu.retry_button != null and menu.retry_button.visible and menu.error_badge.visible, "erro e Tentar ler novamente")
	t.is_false(menu.is_enabled("continue"), "Continuar bloqueado")
	menu.retry_button.activated.emit()
	await h.settle(2)
	t.is_false(menu.is_enabled("continue"), "retry com falha persistente")
	flaky.heal()
	menu.retry_button.activated.emit()
	await h.settle(2)
	t.is_true(menu.is_enabled("continue") and menu.retry_button == null and not menu.error_badge.visible, "retry recupera na mesma rota")
	t.is_true(app.screen == menu and app.session == flaky and fx.compose_calls.size() == 1, "sem recriar tela de rota nem sessão")
	t.is_true(ExactCompare.equals(flaky.inner.capture_snapshot().value, snap), "estado intacto")
	h.dispose()


func test_c03_root_dialog_bound_to_screen_and_session(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await fx.new_career(h)
	app.navigate(Router.Route.MAIN_MENU)
	await h.settle(2)
	await fx.menu_press(h, "new")
	t.is_true(app.dialog.is_open(), "descarte aberto")
	app.navigate(Router.Route.CREDITS)
	await h.settle(2)
	t.is_false(app.dialog.is_open(), "troca de tela fecha o diálogo")
	app.navigate(Router.Route.MAIN_MENU)
	await h.settle(2)
	app.confirmations._dialog_action = "discard"
	app.confirmations._on_dialog_confirmed()
	await h.settle(2)
	t.eq([fx.compose_calls.size(), app.current_route_id()], [1, "main_menu"], "confirmação atrasada após ida e volta: ignorada")
	app.request_quit()
	await h.settle(1)
	var stale: Dictionary = app.confirmations._dialog_binding.duplicate()
	app.navigate(Router.Route.CREDITS)
	await h.settle(1)
	app.navigate(Router.Route.MAIN_MENU)
	await h.settle(1)
	app.confirmations._dialog_action = "quit"
	app.confirmations._dialog_binding = stale
	app.confirmations._on_dialog_confirmed()
	t.eq(fx.quit_calls, 0, "saída atrasada de outra tela: ignorada")
	await fx.menu_press(h, "new")
	app.dialog.cancel_button.activated.emit()
	await h.settle(1)
	app.confirmations._dialog_action = "discard"
	app.confirmations._on_dialog_confirmed()
	await h.settle(2)
	t.eq(fx.compose_calls.size(), 1, "cancelar invalida a confirmação")
	await fx.menu_press(h, "new")
	app.dialog.confirm_button.activated.emit()
	await h.settle(3)
	t.eq([fx.compose_calls.size(), app.current_route_id()], [2, "team_creation"], "confirmação válida continua funcionando")
	h.dispose()


func test_c03_dashboard_failure_focus(t) -> void:
	var o: Array = await _open_flaky()
	var h = o[0]
	var fx = o[1]
	await fx.create_team(h)
	var flaky = fx.app.session
	fx.app.navigate(Router.Route.MAIN_MENU)
	await h.settle(2)
	flaky.failing_queries = [H.QRY_GET_OVERVIEW] as Array[String]
	await fx.menu_press(h, "continue")
	await h.settle(2)
	var home = fx.app.screen
	var start = home.rail.items()[0]
	t.is_true(start.disabled and start.focus_mode == Control.FOCUS_NONE, "Início indisponível durante a falha")
	t.is_true(home.retry_button.button.has_focus(), "foco em Tentar novamente")
	t.is_false(home.menu_button.disabled, "Menu principal disponível")
	flaky.heal()
	home.retry_button.activated.emit()
	await h.settle(2)
	t.is_false(start.disabled, "Início reabilitado após leitura")
	h.dispose()


## C04: comando aceito e primeira leitura boa; a releitura da guarda falha.
## Sem sucesso falso, com motivo e retry só de navegação; um único comando.
func test_c04_guard_failure_after_creation_then_recovery(t) -> void:
	var o: Array = await _open_flaky()
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	var routes: Array = []
	app.route_changed.connect(func(r: String) -> void: routes.append(r))
	await fx.new_career(h)
	var flaky = app.session
	F.set_draft(flaky.inner, F.ready_patch(F.options(flaky.inner), 1))
	var creation = app.screen
	creation._reload()
	creation.go_to_step(creation.Step.SUMMARY)
	await h.settle(2)
	creation.confirm_button.activated.emit()
	await h.settle(2)
	flaky.state_reads_before_failure = 1  # a releitura da tela passa; a da guarda falha
	creation.dialog.confirm_button.activated.emit()
	await h.settle(3)
	var snap: Dictionary = flaky.inner.capture_snapshot().value
	t.eq(snap["payload"]["state"]["phase"], "team_created", "comando aceito")
	t.eq(app.current_route_id(), "team_creation", "guarda falhou: continua na criação")
	t.is_true(creation.is_created() and creation.transition_failed, "tela criada com falha de transição")
	t.is_true(creation.error_badge.visible and creation.error_badge.text.contains("Início não pôde ser aberto"), "motivo visível")
	t.is_true(creation.retry_button.visible, "Tentar novamente disponível")
	creation.retry_button.activated.emit()
	await h.settle(2)
	t.eq(app.current_route_id(), "team_creation", "retry com falha persistente: mesma rota")
	t.eq(creation.confirm_requests, 1, "retry não gera nova requisição de criação")
	flaky.heal()
	creation.retry_button.activated.emit()
	await h.settle(3)
	t.eq(app.current_route_id(), "manager_home", "retry abre o Início")
	t.eq(flaky.executed.get(H.CMD_CONFIRM_CREATION), 1, "um único comando de confirmação")
	t.eq(routes.count("manager_home"), 1, "Início aberto uma vez")
	t.is_true(ExactCompare.equals(flaky.inner.capture_snapshot().value, snap), "estado, sequência e RNG intactos pela recuperação")
	h.dispose()


## C04: Continuar falha com o menu antes legível: recuperação na própria rota.
func test_c04_continue_failure_recovers_on_menu(t) -> void:
	var o: Array = await _open_flaky()
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await fx.new_career(h)
	var flaky = app.session
	var snap: Dictionary = flaky.inner.capture_snapshot().value
	app.navigate(Router.Route.MAIN_MENU)
	await h.settle(2)
	t.is_true(app.screen.is_enabled("continue"), "menu legível")
	flaky.failing_queries = [H.QRY_GET_STATE] as Array[String]
	await fx.menu_press(h, "continue")
	var menu = app.screen
	t.eq(app.current_route_id(), "main_menu", "continua no menu")
	t.is_true(menu.retry_button != null and menu.error_badge.visible and not menu.is_enabled("continue"),
			"Continuar bloqueado, erro e Tentar ler novamente")
	t.is_true(app.session == flaky, "sessão mantida")
	flaky.heal()
	menu.retry_button.activated.emit()
	await h.settle(2)
	await fx.menu_press(h, "continue")
	t.eq(app.current_route_id(), "team_creation", "recuperado: Continuar retoma a criação")
	t.is_true(ExactCompare.equals(flaky.inner.capture_snapshot().value, snap) and fx.compose_calls.size() == 1, "nada alterado nem recriado")
	h.dispose()
