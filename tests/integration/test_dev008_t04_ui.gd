extends RefCounted
## DEV-008 T04 — UI com armazenamento real (diretório temporário): menu,
## nova carreira por slot, salvar rascunho e equipe, estado fiel, restart
## lógico (novo controlador sobre os mesmos arquivos), Continuar pelo último
## salvamento, 5 slots cheios, cancelamentos, alterações não salvas, falha
## de gravação e de carregamento sem descartar a sessão, recuperação com
## aviso, exclusão (inclusive do slot em uso) e saída.

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Entropy := preload("res://tests/fixtures/app/scripted_entropy.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")


func _open(root: String, fs = null, source = null) -> Array:
	return await Fx.open(Vector2i(1280, 720), Fx.Tokens.Profile.NORMAL, source, SF.store(root, fs))


func _labels(n: Node) -> String:
	return "\n".join(Fx.Harness.find_all(n, "Label").map(func(l): return (l as Label).text))


func _press(h, app, key: String) -> void:
	app.screen.buttons[key].activated.emit()
	await h.settle(3)


func _confirm(h, app) -> void:
	app.dialog.confirm_button.activated.emit()
	await h.settle(4)


func test_new_save_restart_continue(t) -> void:
	var root := SF.new_root()
	var o: Array = await _open(root)
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	var m = app.screen
	t.is_true(m.is_enabled("load") and not m.is_enabled("continue"), "Carregar disponível; Continuar sem saves bloqueado")
	t.is_true(m.notice.text.contains("Salvar é manual"), "aviso de salvamento manual")
	await fx.menu_press(h, "new")
	t.eq(app.current_route_id(), "slots", "Nova carreira escolhe slot")
	t.eq(app.screen.buttons.keys().filter(func(k): return k.begins_with("use|")).size(), 5, "cinco slots vazios")
	await _press(h, app, "use|slot:2")
	t.eq(app.current_route_id(), "team_creation", "criação após escolher o slot")
	t.eq(DirAccess.dir_exists_absolute(root + "/slot_2"), false, "slot reservado só em memória")
	var c = app.screen
	t.is_true(c.save_status_label.text.contains("Slot 2 · ainda não salvo"), "estado: ainda não salvo")
	F.set_draft(app.session, {"name": "Brum Salva"})
	c.changed.emit()
	c.save_button.activated.emit()
	await h.settle(2)
	t.is_true(c.save_status_label.text.contains("salvo (cópia nº 1)"), "salvo: %s" % c.save_status_label.text)
	F.set_draft(app.session, {"countryId": "country:br"})
	c.changed.emit()
	t.is_true(c.save_status_label.text.contains("alterações não salvas"), "alteração detectada")
	c.save_button.activated.emit()
	await h.settle(2)
	t.is_true(c.save_status_label.text.contains("cópia nº 2"), "segunda cópia")
	var draft_snap: Dictionary = app.session.capture_snapshot().value
	h.dispose()
	var o2: Array = await _open(root)
	h = o2[0]
	app = o2[1].app
	t.is_true(app.screen.is_enabled("continue") and app.screen.buttons["continue"].reason_text() == "" , "restart: Continuar habilitado")
	t.is_true(_labels(app.screen).contains("Retoma o último salvamento: Brum Salva (slot 2)"), "resumo real do último save")
	await o2[1].menu_press(h, "continue")
	t.eq(app.current_route_id(), "team_creation", "rascunho retomado")
	t.is_true(ExactCompare.equals(app.session.capture_snapshot().value, draft_snap), "rascunho exato após restart")
	F.set_draft(app.session, F.ready_patch(F.options(app.session), 2))
	await o2[1].confirm_current(h)
	t.eq(app.current_route_id(), "manager_home", "equipe criada")
	var home = app.screen
	t.is_true(home.save_status_label.text == "Não salvo desde 1 jan" and not home.save_button.disabled, "Salvar no shell")
	home.save_button.activated.emit()
	await h.settle(2)
	t.eq([home.save_status_label.text, app.saves.status(app.session)["text"].contains("salvo (cópia nº 3)")], ["Salvo em 1 jan", true], "equipe salva")
	h.dispose()
	var o3: Array = await _open(root)
	h = o3[0]
	app = o3[1].app
	await o3[1].menu_press(h, "continue")
	t.eq(app.current_route_id(), "manager_home", "restart: Início")
	t.is_true(_labels(app.screen).contains("Equipe Fixture") and not _labels(app.screen).contains("facility:"), "painel com nomes reais")
	t.eq([app.screen.save_status_label.text, app.saves.status(app.session)["text"].contains("salvo (cópia nº 3)")], ["Salvo em 1 jan", true], "estado fiel após carregar (sem alterações)")
	h.dispose()
	SF.wipe(root)


func test_full_slots_cancel_unsaved_and_delete(t) -> void:
	var root := SF.new_root()
	var st = SF.store(root)
	for i in 5:
		st.write_snapshot("slot:%d" % (i + 1), SF.draft_snapshot(100 + i, "Cheio %d" % (i + 1)))
	var o: Array = await _open(root)
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await fx.menu_press(h, "new")
	var s = app.screen
	t.is_true(s.message_badge.visible and s.message_badge.text.contains("Os cinco slots estão ocupados"), "cinco ocupados: aviso")
	t.eq(s.buttons.keys().filter(func(k): return k.begins_with("use|")).size(), 0, "nenhum slot para usar")
	await _press(h, app, "delete|slot:4")
	t.is_true(app.dialog.is_open() and app.dialog.title_label.text.contains("Excluir o slot 4"), "exclusão confirmada explicitamente")
	app.dialog.cancel_button.activated.emit()
	await h.settle(2)
	t.eq(st.inspect("slot:4").value["state"], "ok", "cancelar não exclui")
	await _press(h, app, "delete|slot:4")
	await _confirm(h, app)
	t.eq(st.inspect("slot:4").value["state"], "empty", "slot 4 excluído")
	t.is_true(app.screen.buttons.has("use|slot:4"), "slot liberado para nova carreira")
	await _press(h, app, "use|slot:4")
	var session = app.session
	F.set_draft(session, {"name": "Não salva"})
	app.navigate(Router.Route.MAIN_MENU)
	await h.settle(2)
	await fx.menu_press(h, "load")
	await _press(h, app, "load|slot:1")
	t.is_true(app.dialog.is_open() and app.dialog.message_label.text.contains("progresso não salvo"), "carregar com alterações não salvas pede confirmação")
	app.dialog.cancel_button.activated.emit()
	await h.settle(2)
	t.is_true(app.session == session and app.current_route_id() == "slots", "cancelar preserva sessão e rota")
	await _press(h, app, "load|slot:1")
	await _confirm(h, app)
	t.is_true(app.session != session and F.state(app.session)["draft"]["name"] == "Cheio 1", "slot 1 carregado")
	t.eq(app.saves.slot, "slot:1", "sessão vinculada ao slot 1")
	app.navigate(Router.Route.MAIN_MENU)
	await h.settle(2)
	await fx.menu_press(h, "load")
	await _press(h, app, "delete|slot:1")
	t.is_true(app.dialog.message_label.text.contains("carreira em uso nesta sessão também será encerrada"), "exclusão do slot em uso avisa as duas perdas")
	await _confirm(h, app)
	t.eq([app.session, app.current_route_id(), st.inspect("slot:1").value["state"]], [null, "main_menu", "empty"], "slot e sessão encerrados após o commit")
	h.dispose()
	SF.wipe(root)


func test_save_and_load_failures_keep_session(t) -> void:
	var root := SF.new_root()
	var fs := Faulty.new()
	var o: Array = await _open(root, fs)
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await fx.menu_press(h, "new")
	await _press(h, app, "use|slot:1")
	F.set_draft(app.session, {"name": "Primeira"})
	app.screen.save_button.activated.emit()
	await h.settle(2)
	var saved: Dictionary = app.session.capture_snapshot().value
	F.set_draft(app.session, {"name": "Segunda"})
	var live: Dictionary = app.session.capture_snapshot().value
	fs.deny = ["rename"]
	app.screen.save_button.activated.emit()
	await h.settle(2)
	t.is_true(app.screen.save_status_label.text.contains("Falha ao salvar: não foi possível concluir a gravação."), "falha visível (motivo traduzido, sem código interno): %s" % app.screen.save_status_label.text)
	t.is_true(ExactCompare.equals(app.session.capture_snapshot().value, live), "sessão intacta")
	t.is_true(ExactCompare.equals(fx.app.saves.store.load_slot("slot:1").value["envelope"], saved), "último salvamento íntegro")
	fs.deny = []
	app.screen.save_button.activated.emit()
	await h.settle(2)
	t.is_true(app.screen.save_status_label.text.contains("cópia nº 2"), "nova tentativa grava")
	var session = app.session
	var st = app.saves.store
	st.write_snapshot("slot:3", SF.draft_snapshot(300, "Outro"))
	for c: Dictionary in st.inspect("slot:3").value["copies"]:
		var p := SF.file(root, 3, c["file"])
		var b := SF.read_bytes(p)
		b[b.size() - 1] = b[b.size() - 1] ^ 0xFF
		SF.write_bytes(p, b)
	st.write_snapshot("slot:2", SF.draft_snapshot(200, "Recuperável 1"))
	st.write_snapshot("slot:2", SF.draft_snapshot(200, "Recuperável 2"))
	for c: Dictionary in st.inspect("slot:2").value["copies"]:
		if c["generation"] == 2:
			var p := SF.file(root, 2, c["file"])
			var b := SF.read_bytes(p)
			b[b.size() - 2] = b[b.size() - 2] ^ 0xFF
			SF.write_bytes(p, b)
	app.navigate(Router.Route.MAIN_MENU)
	await h.settle(2)
	await fx.menu_press(h, "load")
	var s = app.screen
	t.is_true(_labels(s.cards["slot:3"]).contains("Corrompido"), "slot 3 corrompido em texto")
	t.eq(s.buttons.keys().filter(func(k): return k.ends_with("|slot:3")), ["delete|slot:3"], "corrompido: só excluir")
	t.is_true(s.buttons.has("recover|slot:2") and _labels(s.cards["slot:2"]).contains("Cópia anterior válida disponível: nº 1"), "recuperação oferecida")
	await _press(h, app, "recover|slot:2")
	t.is_true(app.dialog.message_label.text.contains("progresso posterior a ela pode ter sido perdido"), "aviso de perda possível")
	fs.deny = ["read"]  # o carregamento confirmado não consegue ler
	await _confirm(h, app)
	fs.deny = []
	t.is_true(app.session == session and app.current_route_id() == "slots", "falha de leitura: sessão e rota preservadas")
	t.is_true(s.error_badge.visible and s.error_badge.text.contains("Não foi possível carregar"), "erro de carregamento visível")
	await _press(h, app, "recover|slot:2")
	await _confirm(h, app)
	t.eq([F.state(app.session)["draft"]["name"], app.saves.slot], ["Recuperável 1", "slot:2"], "cópia anterior carregada")
	t.is_true(app.saves.is_dirty(app.session) == false, "sessão igual à cópia carregada")
	h.dispose()
	SF.wipe(root)


func test_quit_only_confirms_unsaved(t) -> void:
	var root := SF.new_root()
	var o: Array = await _open(root)
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await fx.menu_press(h, "new")
	await _press(h, app, "use|slot:5")
	app.request_quit()
	await h.settle(1)
	t.is_true(app.dialog.is_open(), "nunca salvo: confirma")
	app.dialog.cancel_button.activated.emit()
	await h.settle(1)
	app.screen.save_button.activated.emit()
	await h.settle(2)
	app.request_quit()
	await h.settle(1)
	t.eq([app.dialog.is_open(), fx.quit_calls], [false, 1], "salvo e intacto: sai sem perguntar")
	h.dispose()
	SF.wipe(root)
