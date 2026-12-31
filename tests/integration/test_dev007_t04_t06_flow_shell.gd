extends RefCounted
## DEV-007 T04 — fluxo real menu -> criação (DEV-006, dados reais) ->
## confirmação única -> Início; ida e volta com rascunho e com equipe criada,
## estado/sequência/RNG exatos quando só se navega, nenhuma gravação.
## DEV-007 T06 — shell: 8 destinos na ordem, 7 bloqueados, Menu principal,
## Salvar indisponível, rotas inválidas/repetidas, voltar e modal, sem
## alterar a sessão.

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const Result := preload("res://core/contracts/result.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const DEST := ["Início", "Empresa", "Pessoas", "Mercado", "Engenharia", "Garagem", "Competição", "Análises"]


func _user_files() -> Array:
	var out: Array = []
	for d in ["user://", "user://saves"]:
		if DirAccess.dir_exists_absolute(d):
			out.append_array(DirAccess.get_files_at(d))
	return out


func _snap(app) -> Dictionary:
	return app.session.capture_snapshot().value


func test_real_flow_and_round_trips(t) -> void:
	var files_before := _user_files()
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await fx.new_career(h)
	t.eq(app.current_route_id(), "team_creation", "Nova carreira abre a criação do DEV-006")
	t.is_false(app.screen.options.is_empty(), "criação com opções reais do catálogo")
	F.set_draft(app.session, {"name": "Equipe Ida e Volta"})
	var draft_snap := _snap(app)
	for i in 3:
		app.screen.main_menu_requested.emit()
		await h.settle(3)
		t.eq(app.current_route_id(), "main_menu", "menu (volta %d)" % i)
		await fx.menu_press(h, "continue")
		t.eq(app.current_route_id(), "team_creation", "Continuar retoma a criação (%d)" % i)
		t.eq(app.screen.name_field.text(), "Equipe Ida e Volta", "rascunho reconstruído da sessão (%d)" % i)
	t.is_true(ExactCompare.equals(_snap(app), draft_snap), "só navegar: estado, sequência e RNG exatos (rascunho)")
	# UX-INV-01: Ambicioso exige 30
	F.set_draft(app.session, F.ready_patch(F.options(app.session), 2, ["facility:research_aero"]))
	app.screen._reload()
	app.screen.go_to_step(app.screen.Step.SUMMARY)
	await h.settle(3)
	app.screen.confirm_button.activated.emit()
	await h.settle(2)
	var creation = app.screen
	creation.dialog.confirm_button.activated.emit()
	creation.dialog.confirm_button.activated.emit()
	t.eq(creation.confirm_requests, 1, "uma única confirmação")
	await h.settle(5)
	t.eq(app.current_route_id(), "manager_home", "confirmação leva ao Início")
	t.eq(F.state(app.session)["phase"], "team_created", "equipe constituída")
	var created_snap := _snap(app)
	t.eq(created_snap["payload"]["state"]["nextEntitySequence"], 10216,
			"IDs alocados uma única vez: sede e instalações até 6, as 14 ofertas da abertura (DEV-015), as 60 parcelas de manutenção (DEV-018) os 105 profissionais (DEV-019+020) os 30 pilotos (DEV-022), os 12 jovens (DEV-023) e, das 41 rivais (DEV-025A), os 9.988 de instalações, patrocínios, obrigações, pessoas e contratos")
	for i in 3:
		app.screen.main_menu_requested.emit()
		await h.settle(3)
		await fx.menu_press(h, "continue")
		t.eq(app.current_route_id(), "manager_home", "Continuar com equipe criada abre o Início (%d)" % i)
	t.is_true(ExactCompare.equals(_snap(app), created_snap), "só navegar: estado, sequência e RNG exatos (criada)")
	t.eq(fx.compose_calls.size(), 1, "nenhuma carreira recriada ao continuar")
	t.eq(_user_files(), files_before, "nenhuma gravação em user://")
	h.dispose()


func test_shell_destinations_and_actions(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	await fx.create_team(h)
	var home = fx.app.screen
	var snap := _snap(fx.app)
	var items: Array = home.rail.items()
	t.eq(items.map(func(i): return i.full_label), DEST, "oito destinos, os abertos primeiro (V-03)")
	t.is_false(items[0].disabled, "Início funcional")
	t.is_true(items[1].toggle_mode and not items[1].disabled, "Empresa aberta (DEV-027B)")
	for i in [2, 3]:
		t.is_true(items[i].toggle_mode and not items[i].disabled, "%s aberta (DEV-028A)" % DEST[i])
	for i in range(4, 8):
		t.is_true(not items[i].toggle_mode and items[i].focus_mode == Control.FOCUS_ALL, "%s bloqueado, e responde ao toque" % DEST[i])
		t.is_true(items[i].accessibility_description.begins_with("%s: chega na versão 0." % DEST[i])
				and items[i].accessibility_description.contains("Previsto:"), "%s: motivo e subáreas acessíveis" % DEST[i])
		items[i].pressed.emit()
		t.eq([home.blocked_label.text, home.blocked_label.is_visible_in_tree()], [items[i].accessibility_description, true], "%s: motivo na faixa" % DEST[i])
		home.rail.item_selected.emit(items[i].item_id)
	await h.settle(2)
	t.eq(fx.app.current_route_id(), "manager_home", "destinos bloqueados não navegam")
	t.is_true(fx.app.screen == home, "mesma tela")
	t.is_true(items[0].button_pressed, "Início continua selecionado")
	t.is_true(home.save_button.disabled and home.save_button.text == "Salvar (indisponível)"
			and home.save_button.button.accessibility_description.begins_with("Indisponível"), "Salvar indisponível com motivo em texto")
	home.save_button.activated.emit()
	t.is_false(home.menu_button.disabled, "Menu principal separado dos destinos")
	t.is_true(ExactCompare.equals(_snap(fx.app), snap), "nada alterado na sessão")
	home.menu_button.activated.emit()
	await h.settle(3)
	t.eq(fx.app.current_route_id(), "main_menu", "Menu principal pelo shell")
	h.dispose()


func test_router_contract(t) -> void:
	var r := Router.new()
	t.eq(r.go(99).context.get("reason"), "unknown_route", "rota desconhecida")
	t.eq(r.go(Router.Route.MAIN_MENU).context.get("reason"), "same_route", "rota repetida")
	t.eq(r.go(Router.Route.MANAGER_HOME).is_ok, true, "menu -> Início permitido")
	t.eq(r.go(Router.Route.CREDITS).context.get("reason"), "navigation_in_progress", "reentrância recusada")
	r.finish(Router.Route.MANAGER_HOME, true)
	t.eq(r.go(Router.Route.CREDITS).context.get("reason"), "transition_not_allowed", "Início -> créditos não existe")
	t.eq(r.go(Router.Route.TEAM_CREATION).context.get("reason"), "transition_not_allowed", "Início -> criação não existe")
	t.ok(r.go(Router.Route.MAIN_MENU), "Início -> menu")
	r.finish(Router.Route.MAIN_MENU, false)
	t.eq(r.current, Router.Route.MANAGER_HOME, "tela não montada: rota anterior permanece")
	for from in Router.TRANSITIONS:
		for to in Router.TRANSITIONS[from]:
			t.is_true(Router.can_go(from, to) and Router.IDS.has(to), "transição %s -> %s declarada" % [Router.id_of(from), Router.id_of(to)])


func test_invalid_navigation_from_app_keeps_everything(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	var menu = fx.app.screen
	t.eq(fx.app.navigate(Router.Route.MANAGER_HOME).context.get("reason"), "no_session", "Início sem sessão: recusado")
	t.eq(fx.app.navigate(Router.Route.TEAM_CREATION).context.get("reason"), "no_session", "criação sem sessão: recusada")
	t.eq(fx.app.navigate(Router.Route.MAIN_MENU).context.get("reason"), "same_route", "repetida")
	t.is_true(fx.app.screen == menu and fx.app.current_route_id() == "main_menu" and fx.app.session == null, "nada mudou")
	h.dispose()


func test_back_and_modal_interception(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	app.handle_back()
	await h.settle(2)
	t.eq(fx.quit_calls, 1, "menu sem sessão: voltar sai sem confirmação")
	await fx.new_career(h)
	F.set_draft(app.session, F.ready_patch(F.options(app.session), 0))
	app.screen._reload()
	app.screen.go_to_step(app.screen.Step.INFRASTRUCTURE)
	await h.settle(2)
	app.handle_back()
	await h.settle(2)
	t.eq([app.current_route_id(), app.screen.step], ["team_creation", app.screen.Step.INVESTOR], "voltar na criação: passo anterior")
	app.screen.go_to_step(app.screen.Step.SUMMARY)
	await h.settle(2)
	app.screen.confirm_button.activated.emit()
	await h.settle(2)
	t.is_true(app.screen.dialog.is_open(), "diálogo de criação aberto")
	h.key_action(&"ui_cancel")
	await h.settle(2)
	t.is_false(app.screen.dialog.is_open(), "Escape fecha o diálogo antes de navegar")
	t.eq([app.current_route_id(), F.state(app.session)["phase"]], ["team_creation", "setup_pending"], "nada confirmado, mesma rota")
	app.screen.go_to_step(app.screen.Step.IDENTITY)
	await h.settle(2)
	app.handle_back()
	await h.settle(3)
	t.eq(app.current_route_id(), "main_menu", "primeiro passo: voltar leva ao menu")
	t.eq(F.state(app.session)["draft"]["name"], "Equipe Fixture", "rascunho preservado")
	app.handle_back()
	await h.settle(2)
	t.is_true(app.dialog.is_open(), "menu com sessão: confirmação de saída")
	app.handle_back()
	await h.settle(2)
	t.is_false(app.dialog.is_open(), "voltar fecha a confirmação")
	t.eq(fx.quit_calls, 1, "cancelar não sai")
	app.request_quit()
	await h.settle(2)
	app.dialog.confirm_button.activated.emit()
	await h.settle(2)
	t.eq(fx.quit_calls, 2, "saída confirmada explicitamente")
	await fx.menu_press(h, "credits")
	app.handle_back()
	await h.settle(3)
	t.eq(app.current_route_id(), "main_menu", "créditos: voltar ao menu")
	h.dispose()
