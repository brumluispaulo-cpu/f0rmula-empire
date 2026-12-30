extends RefCounted
## DEV-027A T02 — fluxos do controlador raiz pelas partes novas.
## DEV-027A T05 — painel de teste ligado por uma linha de registro: abrir, aba,
## comando, falha de leitura, confirmação aceita, cancelada e vencida, posição
## mantida ou reiniciada conforme a §4.2.

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const Flaky := preload("res://tests/fixtures/career/flaky_session.gd")
const Probe := preload("res://tests/fixtures/ui/probe_panel.gd")
const AreaPanels := preload("res://ui/composition/area_panels.gd")
const PrefStore := preload("res://persistence/preferences/preferences_store.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Result := preload("res://core/contracts/result.gd")

const HOME := {"area": "start", "tab": "panel"}
const DEALS := {"area": "company", "tab": "deals"}

var _root := ""


## O registro de produção com duas áreas ligadas: uma linha cada.
static func _registry() -> Array:
	return AreaPanels.AREAS.map(func(row: Dictionary) -> Dictionary:
		if row["id"] == "company":
			return row.merged({"panel": Probe, "tabs": [{"id": "money"}, {"id": "deals"}, {"id": "soon", "blockedReason": "shell.blocked", "version": "0.4.0"}]}, true)
		return row.merged({"panel": Probe, "tabs": []}, true) if row["id"] == "market" else row)


## Slots 1 e 2 com equipe criada, 3 com rascunho; aberta a carreira do slot 1.
func _open(slot: int = 1) -> Array:
	_root = SF.new_root()
	var store = SF.store(_root)
	store.write_snapshot("slot:1", SF.created_snapshot(11))
	store.write_snapshot("slot:2", SF.created_snapshot(22))
	store.write_snapshot("slot:3", SF.draft_snapshot(33))
	var h = Fx.Harness.create(Vector2i(1280, 720), Fx.Tokens.Profile.NORMAL)
	var fx = Fx.new(null, store)
	fx.app.configure_preferences(PrefStore.new(Faulty.new(), _root + "/preferences"), null)
	fx.app.configure_areas(_registry())
	h.host.add_child(fx.app)
	await h.settle(4)
	if slot > 0:
		await _load(h, fx, slot)
	return [h, fx, fx.app]


func _load(h, fx, slot: int) -> void:
	await fx.menu_press(h, "load")
	fx.app.screen.buttons["load|slot:%d" % slot].activated.emit()
	await h.settle(3)
	if fx.app.dialog.is_open():
		await _confirm(h, fx.app)


func _confirm(h, app) -> void:
	app.dialog.confirm_button.activated.emit()
	await h.settle(3)


func _menu(h, app) -> void:
	app.navigate(Router.Route.MAIN_MENU)
	await h.settle(3)


func _close(h) -> void:
	h.dispose()
	SF.wipe(_root)


# --- T02 --------------------------------------------------------------------

func test_flows(t) -> void:
	var o: Array = await _open(0)
	var h = o[0]
	var fx = o[1]
	var app = o[2]
	await fx.menu_press(h, "new")
	var use = app.screen.buttons["use|slot:4"]
	use.activated.emit()
	use.activated.emit()  # toque duplo
	await h.settle(4)
	t.eq([app.current_route_id(), app.new_career_requests, fx.compose_calls.size()], ["team_creation", 1, 1], "criar: um só pedido")
	F.set_draft(app.session, F.ready_patch(F.options(app.session), 0))
	await fx.confirm_current(h)
	t.eq(app.current_route_id(), "manager_home", "Início depois de criar")
	app.screen.save_button.activated.emit()
	await h.settle(2)
	t.eq([app.saves.saved != null, app.saves.is_dirty(app.session)], [true, false], "salvar")
	app.request_quit()
	t.eq([fx.quit_calls, app.dialog.is_open()], [1, false], "sair sem nada a perder: direto")
	app.screen.panel.state_changed.emit()
	var live = app.session
	await _menu(h, app)
	await fx.menu_press(h, "continue")
	t.eq([app.current_route_id(), is_same(app.session, live)], ["manager_home", true], "continuar: a mesma sessão")
	await _menu(h, app)
	await _load(h, fx, 2)
	t.eq([app.current_route_id(), app.saves.slot, is_same(app.session, live)], ["manager_home", "slot:2", false], "carregar troca a sessão")
	await _menu(h, app)
	await fx.menu_press(h, "load")
	app.screen.buttons["delete|slot:2"].activated.emit()
	await h.settle(2)
	await _confirm(h, app)
	t.eq([app.current_route_id(), app.session, app._ctx.career_id, app.saves.slot], ["main_menu", null, null, ""], "excluir o slot ativo encerra a sessão")
	await fx.menu_press(h, "settings")
	app.screen.buttons["language|en"].activated.emit()
	await h.settle(2)
	app.screen.apply_button.activated.emit()
	await h.settle(3)
	t.eq([Locale.language(), app.current_route_id()], ["en", "settings"], "configurar")
	_close(h)


func test_quit_with_unsaved_progress(t) -> void:
	var o: Array = await _open()
	var h = o[0]
	var fx = o[1]
	var app = o[2]
	app.screen.open_area("company")
	t.is_true(app.screen.panel.decline(), "comando")
	app.request_quit()
	await h.settle(2)
	t.eq([app.dialog.is_open(), fx.quit_calls], [true, 0], "há o que perder: pergunta")
	await _confirm(h, app)
	t.eq(fx.quit_calls, 1, "confirmado")
	await _menu(h, app)
	app.request_quit()
	await h.settle(2)
	var late: Callable = app.confirmations._on_dialog_confirmed
	app.dialog.cancel_button.activated.emit()
	late.call()
	t.eq(fx.quit_calls, 1, "cancelada: uma confirmação atrasada não sai")
	_close(h)


# --- T05 --------------------------------------------------------------------

func test_open_tab_and_command(t) -> void:
	var o: Array = await _open()
	var h = o[0]
	var app = o[2]
	var home = app.screen
	t.eq(app._ctx.area_router.place(), HOME, "carregada: no Início")
	t.is_false(home.open_area("garage"), "área sem painel continua bloqueada")
	t.is_false(home.open_area("company", "soon"), "aba bloqueada também")
	t.eq(app._ctx.area_router.place(), HOME, "e a posição não muda")
	var rail = home.rail
	home._item("company").pressed.emit()
	await h.settle(2)
	t.eq([app._ctx.area_router.place(), home.panel is Probe, home.panel.tab], [{"area": "company", "tab": "money"}, true, "money"], "pelo menu lateral")
	t.is_true(app.screen == home and home.rail == rail, "o menu lateral não é remontado")
	t.is_true(is_same(home.panel.session, app.session) and is_same(home.panel.names, app._ctx.names), "o painel recebe a sessão e os nomes")
	var panel = home.panel
	panel.open_area_requested.emit("company", "deals", "")
	await h.settle(2)
	t.eq([app._ctx.area_router.place(), home.panel == panel, panel.tab], [DEALS, true, "deals"], "aba pedida pelo painel: o mesmo painel")
	t.is_true(panel.button.has_focus(), "atalho do painel: o foco vai ao conteúdo")
	var clean: String = home.save_status_label.text
	t.is_true(panel.decline(), "comando aceito")
	t.is_true(home.save_status_label.text != clean and app.saves.is_dirty(app.session), "o estado do salvamento acompanha")
	home.save_button.activated.emit()
	await h.settle(2)
	t.is_false(app.saves.is_dirty(app.session), "e salva")
	panel.open_area_requested.emit("market", "", "")
	await h.settle(2)
	t.eq([app._ctx.area_router.place(), home.panel == panel], [{"area": "market", "tab": ""}, false], "outra área: outro painel")
	_close(h)


func test_back_order(t) -> void:
	var o: Array = await _open()
	var h = o[0]
	var app = o[2]
	app.screen.open_area("company")
	app.screen.open_area("company", "deals")
	app.screen.panel.detail = true
	app.screen.panel.ask_decline()
	await h.settle(2)
	app.handle_back()
	await h.settle(2)
	t.eq([app.dialog.is_open(), app.screen.panel.detail], [false, true], "primeiro o diálogo")
	app.handle_back()
	t.eq([app.screen.panel.detail, app._ctx.area_router.place()], [false, DEALS], "depois o detalhe, na mesma aba")
	app.handle_back()
	await h.settle(2)
	t.eq([app._ctx.area_router.place(), app.current_route_id()], [HOME, "manager_home"], "depois o Início, sem passar pela outra aba")
	t.is_true(app.screen._item("start").has_focus(), "com o foco no destino")
	app.handle_back()
	await h.settle(2)
	t.eq(app.current_route_id(), "main_menu", "e então o menu")
	_close(h)


func test_read_failure(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	fx.wrap = func(s) -> RefCounted: return Flaky.new(s)
	app.configure_areas(_registry())
	await fx.create_team(h)
	app.session.failing_queries = [Probe.QUERY] as Array[String]
	t.is_true(app.screen.open_area("company"), "abre")
	await h.settle(2)
	var home = app.screen
	t.eq([home.refresh_failed, home.retry_button.visible, home.panel.label.text, home._item("company").disabled], [true, true, "", true], "falhou: sem dado, com Tentar novamente")
	t.is_false(home._item("start").disabled, "as outras áreas seguem ativas")
	home.retry_button.activated.emit()
	t.is_true(home.refresh_failed, "falha persistente")
	app.session.heal()
	home.retry_button.activated.emit()
	await h.settle(2)
	t.eq([home.refresh_failed, home.retry_button.visible, home._item("company").disabled], [false, false, false], "leu de novo")
	app.session.failing_queries = [Probe.QUERY] as Array[String]
	home.reload()
	app.session.heal()  # o Início também lê as ofertas (DEV-030A)
	home.open_area("start")
	await h.settle(2)
	t.eq([home.refresh_failed, home._item("company").disabled], [false, false], "sair para outra área desfaz o erro")
	h.dispose()


## Nomes que não puderam ser lidos ao montar voltam em "Tentar novamente".
func test_names_recover_on_retry(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	fx.wrap = func(s) -> RefCounted: return Flaky.new(s)
	app.configure_areas(_registry())
	await fx.create_team(h)
	await _menu(h, app)
	app._ctx.names = CatalogNames.new()
	app.session.failing_queries = ["career:get_catalog_names", Probe.QUERY] as Array[String]
	await fx.menu_press(h, "continue")
	app.screen.open_area("company")
	t.eq([app.screen.refresh_failed, app._ctx.names.name_of("facility:garage")], [true, CatalogNames.NO_NAME], "sem leitura, sem nome")
	app.session.heal()
	app.screen.retry_button.activated.emit()
	t.eq([app.screen.refresh_failed, app.screen.panel.names.name_of("facility:garage")], [false, "Garagem"], "leu de novo, com os nomes")
	h.dispose()


func test_panel_confirmation(t) -> void:
	var o: Array = await _open()
	var h = o[0]
	var fx = o[1]
	var app = o[2]
	var count := func() -> int: return app.screen.panel.offers.size()
	app.screen.open_area("company")
	var total: int = count.call()
	app.screen.panel.ask_decline()
	await h.settle(2)
	t.eq([app.dialog.is_open(), app.dialog.cancel_button.button.has_focus()], [true, true], "diálogo do raiz, com o foco em Cancelar")
	await _confirm(h, app)
	t.eq(count.call(), total - 1, "aceita: executa uma vez")
	app.screen.panel.ask_decline()
	await h.settle(2)
	app.dialog.cancel_button.activated.emit()
	app.confirmations._on_dialog_confirmed()
	t.eq(count.call(), total - 1, "cancelada: não executa, nem atrasada")
	# Vencida: a troca acontece com o diálogo aberto; a confirmação chega depois.
	for change: Array in [
		["outra área", func() -> void: app.screen.open_area("market")],
		["ida e volta", func() -> void:
			app.screen.open_area("market")
			app.screen.open_area("company")],
		["outra aba", func() -> void: app.screen.open_area("company", "deals")],
		["outra tela", func() -> void: app.navigate(Router.Route.MAIN_MENU)],
		["outra sessão", func() -> void: app._ctx.session = Flaky.new(app.session)],
	]:
		if app.current_route_id() == "main_menu":
			await fx.menu_press(h, "continue")
		app.screen.open_area("company", "money")
		await h.settle(2)
		var panel = app.screen.panel
		var before: Dictionary = app.session.capture_snapshot().value
		panel.ask_decline()
		await h.settle(2)
		var held: Array = [app.confirmations._dialog_action, app.confirmations._dialog_payload, app.confirmations._dialog_binding]
		(change[1] as Callable).call()
		await h.settle(2)
		app.confirmations._dialog_action = held[0]
		app.confirmations._dialog_payload = held[1]
		app.confirmations._dialog_binding = held[2]
		app.confirmations._on_dialog_confirmed()
		if change[0] == "outra sessão":
			app._ctx.session = app.session.inner
		t.is_true(ExactCompare.equals(app.session.capture_snapshot().value, before), "%s: vencida, não executa" % change[0])
		app.dialog.cancel()
		await h.settle(2)
	_close(h)


## Idioma e tamanho só se trocam pelo menu; a posição sobrevive à volta.
func test_place_survives_the_menu(t) -> void:
	var o: Array = await _open()
	var h = o[0]
	var fx = o[1]
	var app = o[2]
	app.screen.open_area("company", "deals")
	await _menu(h, app)
	await fx.menu_press(h, "settings")
	for key in ["language|en", "textSize|large"]:
		app.screen.buttons[key].activated.emit()
		await h.settle(2)
	app.screen.apply_button.activated.emit()
	await h.settle(3)
	app.handle_back()
	await h.settle(3)
	await fx.menu_press(h, "continue")
	t.eq([Locale.language(), app._ctx.area_router.place(), app.screen.panel is Probe, app.screen.panel.tab], ["en", DEALS, true, "deals"], "mesma área e aba")
	t.eq(app.screen._item("company").button_pressed, true, "marcada no menu lateral")
	app.screen.save_button.activated.emit()
	await h.settle(2)
	t.eq(app._ctx.area_router.place(), DEALS, "salvar não muda a posição")
	_close(h)


func test_place_restarts_with_the_session(t) -> void:
	var o: Array = await _open()
	var h = o[0]
	var fx = o[1]
	var app = o[2]
	var places: RefCounted = app._ctx.area_router
	var away := func() -> void:
		app.screen.open_area("company", "deals")
		await _menu(h, app)
	await away.call()
	await _load(h, fx, 2)
	t.eq([places.place(), app.screen.panel is Probe], [HOME, false], "carreira carregada: Início")
	app.screen.open_area("company")
	t.eq(places.place()["tab"], "money", "e sem a última aba da anterior")
	await away.call()
	await fx.menu_press(h, "load")
	app.screen.buttons["delete|slot:3"].activated.emit()
	await h.settle(2)
	await _confirm(h, app)
	t.eq(places.place(), DEALS, "excluir outro slot não muda")
	var live = app.session
	_break_navigation(app)
	app.career.load_from_slot("slot:1", 0)
	t.eq([is_same(app.session, live), places.place()], [true, DEALS], "a carga falhou depois da troca: a posição volta com a sessão")
	app.career.start_new("slot:4")
	t.eq([is_same(app.session, live), places.place(), app._ctx.creating], [true, DEALS, false], "a criação também")
	app.career._navigate = app.navigate
	app.career.load_from_slot("slot:5", 0)
	fx.fail_compose = true
	app.career.start_new("slot:4")
	fx.fail_compose = false
	t.eq([is_same(app.session, live), places.place()], [true, DEALS], "recusa antes da troca: não muda")
	app.screen.buttons["delete|slot:2"].activated.emit()
	await h.settle(2)
	await _confirm(h, app)
	t.eq([app.session, places.place()], [null, HOME], "slot ativo excluído: reinicia")
	await _load(h, fx, 1)
	await away.call()
	await fx.menu_press(h, "new")
	app.screen.buttons["use|slot:4"].activated.emit()
	await h.settle(4)
	t.eq([app.current_route_id(), places.place()], ["team_creation", HOME], "carreira nova: reinicia antes de montar")
	_close(h)


static func _break_navigation(app) -> void:
	app.career._navigate = func(_to: int) -> Result: return Result.failure(Result.INVALID_STATE, {"reason": "probe", "field": "route"})
