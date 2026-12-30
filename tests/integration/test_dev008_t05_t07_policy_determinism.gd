extends RefCounted
## DEV-008 T05 — política de momento seguro e ausência de salvamento
## automático (boot, criação, edição, navegação, fechamento, pausa).
## DEV-008 T06 — determinismo: restauração em sessão nova com estado,
## sequência e RNG exatos e a mesma sequência de comandos/resultados.
## DEV-008 T07 — caminhos fixos, raiz de produção intocada pelos testes,
## isolamento dos temporários, arquitetura (IO só no adaptador, UI sem
## persistência, sem rede/exportação).

const Composition := preload("res://ui/composition/career_composition.gd")
const SavePolicy := preload("res://core/application/career/save_policy.gd")
const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Store := preload("res://persistence/saves/local_slot_store.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const Checker := preload("res://tools/dependency_checker.gd")
const Result := preload("res://core/contracts/result.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")


func test_t05_manual_policy(t) -> void:
	var safe := {"sessionBlocked": false, "sportingSessionActive": false, "paused": false}
	t.ok(SavePolicy.manual_allowed(safe), "gerenciamento: permitido")
	for c in [[{"sessionBlocked": true, "sportingSessionActive": false, "paused": false}, "session_blocked"],
			[{"sessionBlocked": false, "sportingSessionActive": true, "paused": false}, "sporting_session_active"],
			[{"sessionBlocked": false, "sportingSessionActive": true, "paused": true}, "sporting_session_active"],
			[{"sessionBlocked": false, "sportingSessionActive": false, "paused": true}, "sporting_session_paused"],
			[{}, "session_blocked"]]:
		t.eq(SavePolicy.manual_allowed(c[0]).context.get("reason"), c[1], "recusa %s" % c[1])


func test_t05_autosave_only_once_per_confirmed_race(t) -> void:
	var ev := {"kind": "race_result_confirmed", "eventId": "event:1", "consequencesApplied": true}
	t.is_true(SavePolicy.autosave_due(ev, null), "resultado confirmado e aplicado")
	t.is_false(SavePolicy.autosave_due(ev, "event:1"), "uma vez por evento")
	t.is_false(SavePolicy.autosave_due({"kind": "race_result_confirmed", "eventId": "event:2", "consequencesApplied": false}, null), "consequências não aplicadas")
	for kind in ["session_paused", "race_started", "app_background", "app_close", "navigation", ""]:
		t.is_false(SavePolicy.autosave_due({"kind": kind, "eventId": "e", "consequencesApplied": true}, null), "sem autosave em %s" % kind)
	t.is_false(SavePolicy.autosave_due({"kind": "race_result_confirmed", "eventId": "", "consequencesApplied": true}, null), "evento sem ID")
	# DEV-027A: toda a composição, para nenhuma parte do controlador ficar de fora.
	var files := Array(DirAccess.get_files_at("res://ui/composition")).filter(func(f: String) -> bool: return f.ends_with(".gd"))
	for name in ["app_root.gd", "app_context.gd", "career_flow.gd", "slots_flow.gd", "settings_flow.gd", "confirmations.gd",
			"time_flow.gd", "screen_factory.gd", "save_coordinator.gd"]:
		t.is_true(files.has(name), "%s na varredura" % name)
	for f: String in files:
		t.is_false(FileAccess.get_file_as_string("res://ui/composition/" + f).contains("autosave_due"),
				"%s não dispara autosave nesta entrega (sem corridas)" % f)
	# DEV-030A: avançar o tempo não salva.
	for path in ["res://ui/composition/time_flow.gd", "res://core/application/time/advance_run.gd"]:
		var src := FileAccess.get_file_as_string(path)
		for word in ["autosave", "saves.", "save_now", "write_snapshot", "persistence"]:
			t.is_false(src.contains(word), "%s não chama %s" % [path, word])


func test_t05_no_write_without_manual_save(t) -> void:
	var root := SF.new_root()
	var fs := Faulty.new()
	var o: Array = await Fx.open(Vector2i(1280, 720), Fx.Tokens.Profile.NORMAL, null, SF.store(root, fs))
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await fx.menu_press(h, "new")
	app.screen.buttons["use|slot:1"].activated.emit()
	await h.settle(3)
	F.set_draft(app.session, F.ready_patch(F.options(app.session), 0))
	app.screen.changed.emit()
	app.screen.main_menu_requested.emit()  # "Menu principal" da criação
	await h.settle(2)
	await fx.menu_press(h, "continue")
	await fx.confirm_current(h)
	app.screen.main_menu_requested.emit()  # "Menu principal" do Início
	await h.settle(2)
	await fx.menu_press(h, "credits")
	app.handle_back()
	await h.settle(2)
	app.request_quit()
	await h.settle(1)
	app.dialog.cancel_button.activated.emit()
	app.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await h.settle(2)
	t.eq([fs.count("write"), fs.count("rename"), fs.count("make_dir")], [0, 0, 0], "boot, criação, edição, navegação, pausa e saída não gravam")
	t.eq(DirAccess.get_directories_at(root).size(), 0, "nada criado no disco")
	h.dispose()
	SF.wipe(root)


func test_t06_restore_is_deterministic(t) -> void:
	var root := SF.new_root()
	var st = SF.store(root)
	var a = M.session(M.production(), 97531)  # DEV-013: os slots restauram com o registro de produção
	# UX-INV-01: Ambicioso exige 30
	F.set_draft(a, F.ready_patch(F.options(a), 2, ["facility:research_aero"]))
	t.ok(st.write_snapshot("slot:1", a.capture_snapshot().value), "salvo")
	var loaded: Result = st.load_slot("slot:1")
	var b = Composition.open(loaded.value["validated"]).value
	t.is_true(ExactCompare.equals(b.capture_snapshot().value, a.capture_snapshot().value), "estado, sequência e RNG exatos")
	t.eq(b.last_sequence(), a.last_sequence(), "sequência confirmada")
	var ra: Result = F.confirm(a)
	var rb: Result = F.confirm(b)
	t.is_true(ra.is_ok and rb.is_ok and ExactCompare.equals(ra.value, rb.value), "mesmo resultado do mesmo comando")
	t.is_true(ExactCompare.equals(a.capture_snapshot().value, b.capture_snapshot().value), "mesmo estado depois")
	var before: Dictionary = a.capture_snapshot().value
	st.write_snapshot("slot:1", before)
	st.list_slots()
	st.load_slot("slot:1")
	t.is_true(ExactCompare.equals(a.capture_snapshot().value, before), "salvar, listar e carregar não consomem RNG nem alteram a sessão")
	SF.wipe(root)


func test_t07_paths_isolation_and_architecture(t) -> void:
	t.eq(Store.DEFAULT_ROOT, "user://careers", "raiz de produção fixa")
	t.eq(Store.slot_ids(), ["slot:1", "slot:2", "slot:3", "slot:4", "slot:5"] as Array[String], "IDs enumerados")
	t.is_false(DirAccess.dir_exists_absolute(Store.DEFAULT_ROOT), "testes não tocam a raiz de produção")
	var sources := Checker.collect_project_sources()
	var io_files: Array = []
	for p: String in sources:
		if p.begins_with("res://tests/") or p.begins_with("res://tools/"):
			continue
		var code := Checker.strip_comments(sources[p])
		if code.contains("FileAccess.open") or code.contains("DirAccess."):
			io_files.append(p)
		if p.begins_with("res://ui/screens/") or p.begins_with("res://ui/navigation/"):
			t.is_false(code.contains("persistence/") or code.contains("FileAccess") or code.contains("user://"), "%s sem arquivos" % p)
		for net in ["HTTPRequest", "HTTPClient", "StreamPeerTCP", "PacketPeerUDP", "WebSocketPeer", "OS.shell_open", "clipboard"]:
			t.is_false(code.contains(net), "%s sem rede/exportação (%s)" % [p, net])
	io_files.sort()
	t.eq(io_files, ["res://persistence/catalogs/res_catalog_source.gd", "res://persistence/saves/local_save_fs.gd"], "E/S de arquivos só nos adaptadores")
	t.eq(Checker.check(sources), [] as Array[String], "verificador sem violações")
	for f in ["local_slot_store", "local_save_fs", "plain_codec", "save_file_format"]:
		t.eq(Checker.layer_of("res://persistence/saves/%s.gd" % f), "persistence", "%s na camada persistência" % f)
	var R := "res://"
	var bad := {R + "ui/screens/x.gd": "extends Control\nconst S := preload(\"%spersistence/saves/local_slot_store.gd\")\n" % R,
			R + "persistence/saves/local_slot_store.gd": "extends RefCounted\n"}
	t.is_true(Checker.check(bad).size() >= 1, "tela importando a persistência é reprovada")
