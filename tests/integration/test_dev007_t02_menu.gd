extends RefCounted
## DEV-007 T02 — menu inicial: seis opções na ordem do GDD, estados com
## sessão ausente/rascunho/criada, bloqueadas sem operação, motivos em texto,
## foco explícito, aviso de não salvamento e créditos reais.
## DEV-009: "Configurações" passou a ser ativa (rota settings); só o
## Tutorial segue bloqueado por versão.

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const ORDER := ["continue", "new", "load", "settings", "tutorial", "credits"]
const LABELS := ["Continuar carreira", "Nova carreira", "Carregar partida", "Configurações", "Tutorial", "Créditos"]


func _check_menu(t, app, continue_enabled: bool, reason_part: String, label: String) -> void:
	var m = app.screen
	t.eq(app.current_route_id(), "main_menu", "%s: no menu" % label)
	t.eq(m.buttons.keys(), ORDER, "%s: ordem do GDD" % label)
	for i in ORDER.size():
		t.eq(m.buttons[ORDER[i]].text, LABELS[i], "%s: rótulo %s" % [label, ORDER[i]])
	t.eq(m.is_enabled("continue"), continue_enabled, "%s: Continuar" % label)
	for id in ["new", "settings", "credits"]:
		t.is_true(m.is_enabled(id) and not m.buttons[id].disabled, "%s: %s disponível" % [label, id])
	for id in ["load", "tutorial"]:
		var b = m.buttons[id]
		t.is_true(b.disabled and b.is_reason_visible() and b.reason_text().begins_with("Indisponível"),
				"%s: %s bloqueado com motivo em texto e ícone" % [label, id])
		t.eq(b.button.focus_mode, Control.FOCUS_NONE, "%s: %s fora da ordem de foco" % [label, id])
		t.eq(b.button.accessibility_description, b.reason_text(), "%s: motivo acessível de %s" % [label, id])
	var text_all := ""
	for l in Fx.Harness.find_all(m, "Label"):
		text_all += (l as Label).text + "\n"
	t.is_true(text_all.contains(reason_part), "%s: motivo/descrição de Continuar ('%s')" % [label, reason_part])
	t.is_true(m.notice.visible and m.notice.text.contains("não salva"), "%s: aviso permanente de não salvamento" % label)


func test_menu_states_without_draft_and_created(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	_check_menu(t, fx.app, false, "Nenhuma carreira em andamento", "sem sessão")
	await fx.new_career(h)
	fx.app.navigate(fx.app.Router.Route.MAIN_MENU)
	await h.settle(3)
	_check_menu(t, fx.app, true, "Retoma a criação", "rascunho")
	await fx.create_team(h)
	t.eq(fx.app.current_route_id(), "manager_home", "equipe criada leva ao Início")
	fx.app.navigate(fx.app.Router.Route.MAIN_MENU)
	await h.settle(3)
	_check_menu(t, fx.app, true, "Retoma a equipe Equipe Fixture", "criada")
	h.dispose()


func test_blocked_options_do_nothing(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	var events: Array = []
	fx.app.route_changed.connect(func(r: String) -> void: events.append(r))
	for id in ["continue", "load", "tutorial"]:
		fx.app.screen.buttons[id].activated.emit()
		fx.app.screen.buttons[id].button.pressed.emit()
		fx.app.screen._on_activated(id)
		fx.app.career.on_menu_action(id)
		await h.settle(2)
	t.eq(events, [], "nenhuma navegação")
	t.eq([fx.app.session, fx.compose_calls.size(), fx.entropy.calls], [null, 0, 0], "nenhuma sessão, composição ou entropia")
	t.is_false(fx.app.dialog.is_open(), "nenhum diálogo")
	h.dispose()


func test_focus_order_and_keyboard(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	var m = fx.app.screen
	var new_btn: Button = m.buttons["new"].button
	var settings_btn: Button = m.buttons["settings"].button
	var credits_btn: Button = m.buttons["credits"].button
	t.is_true(new_btn.has_focus(), "foco inicial na primeira opção habilitada")
	t.eq(new_btn.get_node(new_btn.focus_next), settings_btn, "próximo foco pula opções bloqueadas")
	t.eq(settings_btn.get_node(settings_btn.focus_next), credits_btn, "Tutorial bloqueado fica fora")
	t.eq(credits_btn.get_node(credits_btn.focus_next), new_btn, "foco circular")
	h.key_action(&"ui_down")
	await h.settle(2)
	h.key_action(&"ui_down")
	await h.settle(2)
	t.is_true(credits_btn.has_focus(), "seta para baixo segue a ordem explícita")
	h.key_action(&"ui_accept")
	await h.settle(3)
	t.eq(fx.app.current_route_id(), "credits", "Enter ativa a opção focada")
	h.dispose()


func test_credits_real_and_back_preserves_session(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	await fx.new_career(h)
	F.set_draft(fx.app.session, {"name": "Rascunho Vivo"})
	var session = fx.app.session
	var before: Dictionary = session.capture_snapshot().value
	fx.app.navigate(fx.app.Router.Route.MAIN_MENU)
	await h.settle(3)
	await fx.menu_press(h, "credits")
	var c = fx.app.screen
	t.eq(fx.app.current_route_id(), "credits", "créditos abertos")
	var text_all := ""
	for l in Fx.Harness.find_all(c, "Label"):
		text_all += (l as Label).text + "\n"
	var v := Engine.get_version_info()
	t.is_true(text_all.contains("Godot Engine %d.%d.%d" % [v["major"], v["minor"], v["patch"]]), "versão real do motor")
	t.is_true(text_all.contains(Engine.get_license_text().get_slice("\n", 0)), "licença real do motor")
	t.eq(c.third_party_count, Engine.get_copyright_info().size(), "todos os componentes de terceiros do motor")
	t.is_true(text_all.contains("Motorsport Empire"), "marca Motorsport Empire (DEV-010-M)")
	for provisional in ["nome de trabalho", "Fórmula 1000", "Formula Empire"]:
		t.is_false(text_all.contains(provisional), "sem texto provisório (%s)" % provisional)
	for invented in ["Patrocín", "Produtor", "Diretor", "http"]:
		t.is_false(text_all.contains(invented), "nada inventado (%s)" % invented)
	c.back_button.activated.emit()
	await h.settle(3)
	t.eq(fx.app.current_route_id(), "main_menu", "volta ao menu")
	t.is_true(fx.app.session == session, "mesma sessão")
	t.is_true(ExactCompare.equals(session.capture_snapshot().value, before), "estado, sequência e RNG intactos")
	h.dispose()
