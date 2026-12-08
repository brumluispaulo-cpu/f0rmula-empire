extends RefCounted
## DEV-009 T03 — tela de Configurações: acesso com carreira viva, editar /
## aplicar / voltar / descartar, falha antes do commit com rascunho mantido,
## gravação indeterminada, armazenamento indisponível (só na sessão),
## arquivo inválido (substituir só com confirmação), restaurar padrões,
## persistência independente da sessão e Continuar depois de voltar.
## Oráculos: arquivo de preferências, snapshot da carreira e escritas de save.

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const Spy := preload("res://tests/fixtures/prefs/spy_effects.gd")
const Store := preload("res://persistence/preferences/preferences_store.gd")
const Prefs := preload("res://core/contracts/preferences.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Text := preload("res://ui/screens/app_text.gd")


func _open_settings(h, fx) -> void:
	if fx.app.current_route_id() != "main_menu":
		fx.app.navigate(fx.app.Router.Route.MAIN_MENU)
		await h.settle(3)
	await fx.menu_press(h, "settings")


func _press(h, button) -> void:
	button.activated.emit()
	await h.settle(3)


func _status_text(screen) -> String:
	return "\n".join(screen.status_badges.map(func(b): return b.text))


func test_live_career_apply_language_and_back(t) -> void:
	var root := SF.new_root()
	var career_fs := Faulty.new()
	var pfs := Faulty.new()
	var spy := Spy.new()
	var o: Array = await Fx.open_with_prefs(Store.new(pfs, root + "/preferences"), spy, Vector2i(1280, 720),
			Fx.Tokens.Profile.NORMAL, null, SF.store(root, career_fs))
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	t.eq(spy.last(), Prefs.defaults(), "abertura aplica os padrões (sem arquivo)")
	await fx.menu_press(h, "new")
	app.screen.buttons["use|slot:1"].activated.emit()
	await h.settle(3)
	F.set_draft(app.session, {"name": "Rascunho Vivo"})
	app.screen.save_button.activated.emit()  # salvo no slot 1
	await h.settle(2)
	F.set_draft(app.session, {"name": "Rascunho Vivo 2"})  # e com alteração não salva
	var session = app.session
	var snap: Dictionary = session.capture_snapshot().value
	var binding: Dictionary = app.saves.binding()
	var writes: int = career_fs.count("write") + career_fs.count("rename")
	await _open_settings(h, fx)
	t.eq(app.current_route_id(), "settings", "Configurações abre com carreira viva")
	var s = app.screen
	t.is_true(s.apply_button.disabled and s.apply_button.reason_text() != "", "sem alteração: Aplicar desabilitado com motivo")
	await _press(h, s.buttons["language|en"])
	t.is_true(s.is_edited() and s.edited_badge.visible and not s.apply_button.disabled, "rascunho editado")
	t.eq(Text.t("menu.continue"), "Continuar carreira", "nada aplicado antes de Aplicar")
	app.handle_back()  # voltar com alteração: confirmação
	await h.settle(2)
	t.is_true(app.dialog.is_open(), "descartar pede confirmação")
	app.dialog.cancel_button.activated.emit()
	await h.settle(2)
	t.eq([app.current_route_id(), s.draft["language"]], ["settings", "en"], "cancelar mantém a tela e o rascunho")
	await _press(h, s.apply_button)
	s = app.screen
	t.eq(Text.t("menu.continue"), "Continue career", "idioma aplicado")
	t.eq(s.apply_button.text, "Apply", "tela reconstruída no novo idioma")
	t.is_true(s.buttons["language|en"].button.has_focus(), "foco restaurado no mesmo controle")
	t.eq(Store.new(Faulty.new(), root + "/preferences").load_prefs()["prefs"]["language"], "en", "gravado no arquivo de preferências")
	t.eq(spy.last()["language"], "en", "efeitos aplicados")
	t.is_true(app.session == session and ExactCompare.equals(session.capture_snapshot().value, snap), "sessão, sequência e RNG idênticos")
	t.eq(app.saves.binding(), binding, "slot e estado de salvamento idênticos")
	t.eq(career_fs.count("write") + career_fs.count("rename"), writes, "nenhuma escrita de save de carreira")
	await _press(h, s.back_button)
	t.eq(app.current_route_id(), "main_menu", "sem alterações: volta direto")
	t.eq(app.screen.buttons["continue"].text, "Continue career", "menu no novo idioma")
	await fx.menu_press(h, "continue")
	t.eq([app.current_route_id(), F.state(app.session)["draft"]["name"]], ["team_creation", "Rascunho Vivo 2"], "Continuar retoma a carreira intacta")
	h.dispose()
	SF.wipe(root)


func test_discard_unapplied_edits(t) -> void:
	var root := SF.new_root()
	var spy := Spy.new()
	var o: Array = await Fx.open_with_prefs(Store.new(Faulty.new(), root + "/preferences"), spy)
	var h = o[0]
	var fx = o[1]
	await _open_settings(h, fx)
	var s = fx.app.screen
	await _press(h, s.buttons["textSize|large"])
	await _press(h, s.buttons["volume_down|volumeAlerts"])
	t.eq([s.draft["textSize"], s.draft["volumeAlerts"]], ["large", 90], "rascunho editado")
	await _press(h, s.back_button)
	fx.app.dialog.confirm_button.activated.emit()
	await h.settle(3)
	t.eq(fx.app.current_route_id(), "main_menu", "descarte confirmado volta ao menu")
	t.eq([fx.app.prefs.confirmed, spy.applied.size()], [Prefs.defaults(), 1], "nada aplicado nem gravado")
	t.is_false(FileAccess.file_exists(root + "/preferences/settings.json"), "nenhum arquivo")
	await fx.menu_press(h, "settings")
	t.eq(fx.app.screen.draft, Prefs.defaults(), "reabrir mostra as preferências efetivas")
	h.dispose()
	SF.wipe(root)


func test_precommit_failure_keeps_previous_and_draft(t) -> void:
	var root := SF.new_root()
	var pfs := Faulty.new()
	var spy := Spy.new()
	var o: Array = await Fx.open_with_prefs(Store.new(pfs, root + "/preferences"), spy)
	var h = o[0]
	var fx = o[1]
	await _open_settings(h, fx)
	await _press(h, fx.app.screen.buttons["maxFps|60"])
	pfs.deny = ["write"]
	await _press(h, fx.app.screen.apply_button)
	var s = fx.app.screen
	t.eq(fx.app.prefs.confirmed["maxFps"], 30, "falha antes do commit: valem as anteriores")
	t.eq(spy.applied.size(), 1, "nenhum efeito novo")
	t.eq([s.draft["maxFps"], s.is_edited()], [60, true], "rascunho mantido para tentar de novo")
	t.is_true(_status_text(s).contains("Não foi possível gravar as preferências: falha ao gravar no armazenamento."), "falha traduzida: %s" % _status_text(s))
	t.is_false(_status_text(s).contains("write_failed"), "sem código interno na tela")
	pfs.deny = []
	await _press(h, s.apply_button)
	t.eq([fx.app.prefs.confirmed["maxFps"], spy.last()["maxFps"]], [60, 60], "nova tentativa aplica")
	t.is_true(_status_text(fx.app.screen).contains("Preferências gravadas"), "estado gravado")
	h.dispose()
	SF.wipe(root)


func test_indeterminate_write_is_explicit(t) -> void:
	for persistent in [false, true]:
		var root := SF.new_root()
		var pfs := Faulty.new()
		var store := Store.new(pfs, root + "/preferences")
		store.save_prefs(Prefs.defaults())
		var o: Array = await Fx.open_with_prefs(store, Spy.new())
		var h = o[0]
		var fx = o[1]
		await _open_settings(h, fx)
		await _press(h, fx.app.screen.buttons["textSize|small"])
		var base: int = pfs.count("read")
		if persistent:
			pfs.fail_from = ["read", base + 3]  # conferência final e a releitura de reconciliação
		else:
			pfs.fail_on = ["read", base + 3]  # só a conferência final
		await _press(h, fx.app.screen.apply_button)
		pfs.fail_on = []
		pfs.fail_from = []
		var s = fx.app.screen
		var label := "persistente" if persistent else "uma vez"
		t.eq(fx.app.prefs.confirmed["textSize"], "small", "%s: preferências passam a valer" % label)
		if persistent:
			t.is_true(fx.app.prefs.indeterminate and _status_text(s).contains("Não foi possível confirmar"), "%s: incerteza explícita" % label)
			t.is_false(s.apply_button.disabled, "%s: Aplicar disponível para gravar de novo" % label)
			await _press(h, s.apply_button)
			t.is_false(fx.app.prefs.indeterminate, "nova gravação resolve")
		else:
			t.is_false(fx.app.prefs.indeterminate, "%s: releitura comprova o commit" % label)
		t.eq(Store.new(Faulty.new(), root + "/preferences").load_prefs()["prefs"]["textSize"], "small", "%s: arquivo confere" % label)
		h.dispose()
		SF.wipe(root)


func test_storage_unavailable_applies_in_memory_only(t) -> void:
	var spy := Spy.new()
	var o: Array = await Fx.open_with_prefs(null, spy)
	var h = o[0]
	var fx = o[1]
	await _open_settings(h, fx)
	t.is_true(_status_text(fx.app.screen).contains("armazenamento local não está disponível"), "aviso de armazenamento")
	await _press(h, fx.app.screen.buttons["language|en"])
	await _press(h, fx.app.screen.apply_button)
	t.is_true(fx.app.dialog.is_open(), "pede confirmação para aplicar só na sessão")
	fx.app.dialog.confirm_button.activated.emit()
	await h.settle(3)
	t.eq([fx.app.prefs.confirmed["language"], fx.app.prefs.temporary, spy.last()["language"]], ["en", true, "en"], "aplicado em memória")
	t.is_true(_status_text(fx.app.screen).contains("this session only"), "aviso explícito de que não foi gravado")
	h.dispose()


func test_invalid_file_replace_and_reset(t) -> void:
	var root := SF.new_root()
	var dir := root + "/preferences"
	DirAccess.make_dir_recursive_absolute(dir)
	var future: PackedByteArray = (Store.encode(Prefs.defaults()).value as PackedByteArray).get_string_from_ascii().replace("\"schemaVersion\": 1", "\"schemaVersion\": 3").to_ascii_buffer()
	SF.write_bytes(dir + "/settings.json", future)
	var o: Array = await Fx.open_with_prefs(Store.new(Faulty.new(), dir), Spy.new())
	var h = o[0]
	var fx = o[1]
	await _open_settings(h, fx)
	t.is_true(_status_text(fx.app.screen).contains("outra versão do jogo"), "aviso de versão desconhecida")
	await _press(h, fx.app.screen.buttons["maxFps|60"])
	await _press(h, fx.app.screen.apply_button)
	t.is_true(fx.app.dialog.is_open(), "substituir pede confirmação")
	fx.app.dialog.cancel_button.activated.emit()
	await h.settle(2)
	t.eq(SF.read_bytes(dir + "/settings.json"), future, "cancelar: arquivo intacto")
	t.eq(fx.app.screen.draft["maxFps"], 60, "rascunho mantido")
	await _press(h, fx.app.screen.reset_button)
	t.is_true(fx.app.dialog.is_open(), "restaurar padrões pede confirmação")
	fx.app.dialog.confirm_button.activated.emit()
	await h.settle(3)
	t.eq(SF.read_bytes(dir + "/settings.rejected.json"), future, "arquivo desconhecido guardado, não apagado")
	t.eq(Store.new(Faulty.new(), dir).load_prefs(), {"state": "ok", "reason": "", "prefs": Prefs.defaults(), "currentKind": "ok"}, "padrões gravados")
	t.eq(fx.app.screen.draft, Prefs.defaults(), "rascunho descartado pelo restaurar")
	h.dispose()
	SF.wipe(root)


func test_preferences_persist_independently_of_career(t) -> void:
	var root := SF.new_root()
	var dir := root + "/preferences"
	var o: Array = await Fx.open_with_prefs(Store.new(Faulty.new(), dir), Spy.new())
	var h = o[0]
	var fx = o[1]
	await _open_settings(h, fx)
	await _press(h, fx.app.screen.buttons["language|en"])
	await _press(h, fx.app.screen.buttons["textSize|large"])
	await _press(h, fx.app.screen.apply_button)
	h.dispose()
	var spy := Spy.new()
	var o2: Array = await Fx.open_with_prefs(Store.new(Faulty.new(), dir), spy)  # novo processo, sem carreira
	var h2 = o2[0]
	var fx2 = o2[1]
	t.eq([spy.last()["language"], spy.last()["textSize"]], ["en", "large"], "reinício aplica o que foi gravado")
	t.eq(fx2.app.screen.buttons["new"].text, "New career", "menu no idioma salvo")
	t.eq(fx2.app.ThemeFactory.profile_of(fx2.app.screen), Fx.Tokens.Profile.LARGE, "tamanho do texto salvo")
	t.eq(fx2.app.session, null, "nenhuma carreira criada ou carregada")
	h2.dispose()
	SF.wipe(root)


func test_indeterminate_save_requires_confirmation_even_if_equal(t) -> void:
	# R-DEV008-02 (parecer final do DEV-008): incerteza exige confirmação ao sair.
	var root := SF.new_root()
	var o: Array = await Fx.open(Vector2i(1280, 720), Fx.Tokens.Profile.NORMAL, null, SF.store(root))
	var h = o[0]
	var fx = o[1]
	await fx.menu_press(h, "new")
	fx.app.screen.buttons["use|slot:1"].activated.emit()
	await h.settle(3)
	fx.app.screen.save_button.activated.emit()
	await h.settle(2)
	t.is_false(fx.app.saves.is_dirty(fx.app.session), "salvo e igual")
	fx.app.saves.indeterminate = true  # snapshot pendente igual à referência
	t.is_true(fx.app.saves.is_dirty(fx.app.session), "incerteza conta como não confirmado")
	fx.app.navigate(fx.app.Router.Route.MAIN_MENU)
	await h.settle(2)
	fx.app.request_quit()
	await h.settle(2)
	t.is_true(fx.app.dialog.is_open() and fx.quit_calls == 0, "sair pede confirmação")
	t.is_true(fx.app.saves.status(fx.app.session)["text"].contains("Não foi possível confirmar"), "estado indeterminado visível")
	h.dispose()
	SF.wipe(root)
