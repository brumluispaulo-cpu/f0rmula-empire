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
			pfs.fail_from = ["read", base + 5]  # conferência final e a releitura de reconciliação
		else:
			pfs.fail_on = ["read", base + 5]  # só a conferência final (5ª leitura, ver T02)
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


# --- Auditoria, rodada 1: C02 e C03 --------------------------------------

func _career_bytes(root: String) -> Dictionary:
	var out := {}
	for i in 5:
		var d := "%s/slot_%d" % [root, i + 1]
		if DirAccess.dir_exists_absolute(d):
			for f in DirAccess.get_files_at(d):
				out["%d/%s" % [i + 1, f]] = SF.read_bytes(d.path_join(f))
	return out


func test_c02_indeterminate_then_precommit_failure_keeps_new_draft(t) -> void:
	for media_back in [false, true]:
		var root := SF.new_root()
		var pfs := Faulty.new()
		var store := Store.new(pfs, root + "/preferences")
		store.save_prefs(Prefs.defaults())
		var o: Array = await Fx.open_with_prefs(store, Spy.new())
		var h = o[0]
		var fx = o[1]
		var app = fx.app
		var label := "mídia de volta" if media_back else "mídia falhando"
		await _open_settings(h, fx)
		await _press(h, app.screen.buttons["textSize|small"])  # A
		pfs.fail_from = ["read", pfs.count("read") + 5]
		await _press(h, app.screen.apply_button)
		t.is_true(app.prefs.indeterminate, "%s: A indeterminada" % label)
		if media_back:
			pfs.fail_from = []
		pfs.deny = ["write"]
		await _press(h, app.screen.buttons["maxFps|60"])  # B
		await _press(h, app.screen.apply_button)
		var s = app.screen
		t.eq([s.draft["maxFps"], s.draft["textSize"], s.is_edited()], [60, "small", true], "%s: rascunho B preservado" % label)
		t.eq(app.prefs.confirmed["maxFps"], 30, "%s: B não aplicada" % label)
		t.is_true(_status_text(s).contains("Não foi possível gravar as preferências"), "%s: erro de B visível" % label)
		t.eq(app.prefs.indeterminate, not media_back, "%s: incerteza de A só some com prova" % label)
		t.eq(_status_text(s).contains("Não foi possível confirmar"), not media_back, "%s: aviso de A coerente" % label)
		pfs.deny = []
		pfs.fail_from = []
		await _press(h, app.screen.apply_button)
		t.is_false(app.prefs.indeterminate or not app.prefs.last_error.is_empty(), "%s: nova tentativa grava B" % label)
		t.eq(Store.new(Faulty.new(), root + "/preferences").load_prefs()["prefs"]["maxFps"], 60, "%s: arquivo com B" % label)
		h.dispose()
		SF.wipe(root)


func test_c03_storage_failure_offers_session_only_apply(t) -> void:
	var root := SF.new_root()
	var saves = SF.store(root)
	for i in 5:
		saves.write_snapshot("slot:%d" % (i + 1), SF.draft_snapshot(7700 + i, "Carreira %d" % i))
	var careers := _career_bytes(root)
	var pfs := Faulty.new()
	pfs.deny = ["make_dir", "write", "rename"]  # armazenamento real inacessível
	var spy := Spy.new()
	var o: Array = await Fx.open_with_prefs(Store.new(pfs, root + "/preferences"), spy, Vector2i(1280, 720),
			Fx.Tokens.Profile.NORMAL, null, SF.store(root))
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await _open_settings(h, fx)
	t.eq(app.screen.temporary_button, null, "sem falha: nenhuma opção só de sessão")
	await _press(h, app.screen.buttons["language|en"])
	await _press(h, app.screen.apply_button)
	t.eq(app.prefs.confirmed["language"], "pt_BR", "falha de acesso: nada aplicado em silêncio")
	t.is_true(app.screen.temporary_button != null, "opção explícita de aplicar só nesta sessão")
	await _press(h, app.screen.temporary_button)
	t.is_true(app.dialog.is_open() and app.dialog.message_label.text.contains("sem serem gravadas"), "pede confirmação")
	app.dialog.confirm_button.activated.emit()
	await h.settle(3)
	t.eq([app.prefs.confirmed["language"], app.prefs.temporary, spy.last()["language"]], ["en", true, "en"], "aplicado só na sessão")
	t.is_true(_status_text(app.screen).contains("this session only"), "aviso de que não foi gravado")
	t.eq(_career_bytes(root), careers, "cinco slots de carreira com bytes idênticos")
	h.dispose()
	SF.wipe(root)


func test_c03_session_only_never_masks_unknown_version(t) -> void:
	var root := SF.new_root()
	var dir := root + "/preferences"
	DirAccess.make_dir_recursive_absolute(dir)
	var future: PackedByteArray = (Store.encode(Prefs.defaults()).value as PackedByteArray).get_string_from_ascii() \
			.replace("\"schemaVersion\": 1", "\"schemaVersion\": 4").to_ascii_buffer()
	SF.write_bytes(dir + "/settings.json", future)
	var pfs := Faulty.new()
	var o: Array = await Fx.open_with_prefs(Store.new(pfs, dir), Spy.new())
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await _open_settings(h, fx)
	await _press(h, app.screen.buttons["maxFps|60"])
	await _press(h, app.screen.apply_button)
	t.is_true(app.dialog.is_open(), "versão desconhecida: confirmação de substituição primeiro")
	pfs.deny = ["write"]
	app.dialog.confirm_button.activated.emit()
	await h.settle(3)
	t.is_true(app.screen.temporary_button != null, "substituição falhou: opção só de sessão")
	await _press(h, app.screen.temporary_button)
	app.dialog.confirm_button.activated.emit()
	await h.settle(3)
	var text := _status_text(app.screen)
	t.is_true(text.contains("só nesta sessão") and text.contains("outra versão do jogo"), "aviso do arquivo continua visível: %s" % text)
	t.is_true(app.prefs.needs_replace_confirmation(), "gravar depois ainda pede confirmação")
	t.eq(SF.read_bytes(dir + "/settings.json"), future, "arquivo desconhecido intacto")
	pfs.deny = []
	h.dispose()
	SF.wipe(root)


func test_c03_file_state_refreshed_after_failure(t) -> void:
	var root := SF.new_root()
	var dir := root + "/preferences"
	var o: Array = await Fx.open_with_prefs(Store.new(Faulty.new(), dir), Spy.new())
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await _open_settings(h, fx)
	DirAccess.make_dir_recursive_absolute(dir)
	SF.write_bytes(dir + "/settings.json", "{fora".to_ascii_buffer())  # surge por fora depois da abertura
	await _press(h, app.screen.buttons["maxFps|60"])
	await _press(h, app.screen.apply_button)
	t.is_false(app.dialog.is_open(), "situação antiga: tenta gravar e o arquivo recusa")
	t.is_true(_status_text(app.screen).contains("precisa da sua confirmação"), "motivo traduzido: %s" % _status_text(app.screen))
	t.eq(app.screen.temporary_button, null, "recusa que pede decisão não oferece 'só nesta sessão'")
	await _press(h, app.screen.apply_button)
	t.is_true(app.dialog.is_open(), "situação relida: agora pede a confirmação de substituição")
	app.dialog.confirm_button.activated.emit()
	await h.settle(3)
	t.eq([app.prefs.confirmed["maxFps"], SF.read_bytes(dir + "/settings.rejected.json")], [60, "{fora".to_ascii_buffer()],
			"gravado com o arquivo de fora guardado")
	h.dispose()
	SF.wipe(root)


# --- Auditoria final (PR nº 59): A01 e A02 -----------------------------------

func _future_settings(dir: String) -> PackedByteArray:
	DirAccess.make_dir_recursive_absolute(dir)
	var future: PackedByteArray = (Store.encode(Prefs.defaults()).value as PackedByteArray).get_string_from_ascii() \
			.replace("\"schemaVersion\": 1", "\"schemaVersion\": 4").to_ascii_buffer()
	SF.write_bytes(dir + "/settings.json", future)
	return future


## A01 pela rota real, com os dois tipos de falha: versão desconhecida
## identificada, confirmação de substituição, falha de acesso (leitura ou
## gravação) e "Aplicar só nesta sessão". O aviso da versão desconhecida, a
## confirmação e os bytes (preferências e cinco slots) se mantêm; nenhum texto
## afirma que valem os padrões; a falha de leitura aparece à parte.
## A02: com o acesso de volta, "Aplicar" grava os mesmos valores sem nova edição.
func test_a01_unknown_version_kept_after_read_or_write_failure(t) -> void:
	for denied: String in ["read", "write"]:
		var root := SF.new_root()
		var saves = SF.store(root)
		for i in 5:
			saves.write_snapshot("slot:%d" % (i + 1), SF.draft_snapshot(7800 + i, "Carreira %d" % i))
		var careers := _career_bytes(root)
		var dir := root + "/preferences"
		var future := _future_settings(dir)
		var pfs := Faulty.new()
		var spy := Spy.new()
		var o: Array = await Fx.open_with_prefs(Store.new(pfs, dir), spy, Vector2i(1280, 720),
				Fx.Tokens.Profile.NORMAL, null, SF.store(root))
		var h = o[0]
		var fx = o[1]
		var app = fx.app
		var label: String = "falha de " + str(denied)
		await _open_settings(h, fx)
		t.eq(app.prefs.file_state, "unknown_version", "%s: estado inicial" % label)
		t.is_true(_status_text(app.screen).contains("outra versão do jogo; valem os padrões"), "%s: aviso inicial com os padrões em vigor" % label)
		await _press(h, app.screen.buttons["maxFps|60"])
		await _press(h, app.screen.apply_button)
		t.is_true(app.dialog.is_open(), "%s: confirmação de substituição" % label)
		pfs.deny = [denied]
		app.dialog.confirm_button.activated.emit()
		await h.settle(3)
		t.eq(app.prefs.confirmed["maxFps"], 30, "%s: falha antes do commit, nada aplicado" % label)
		t.is_true(app.screen.temporary_button != null, "%s: opção só de sessão" % label)
		await _press(h, app.screen.temporary_button)
		t.is_true(app.dialog.is_open(), "%s: pede confirmação da aplicação temporária" % label)
		app.dialog.confirm_button.activated.emit()
		await h.settle(3)
		var text := _status_text(app.screen)
		t.eq([app.prefs.confirmed["maxFps"], app.prefs.temporary, spy.last()["maxFps"]], [60, true, 60], "%s: 60 FPS só na sessão" % label)
		t.eq(app.prefs.file_state, "unknown_version", "%s: última classificação comprovada mantida" % label)
		t.is_true(text.contains("só nesta sessão"), "%s: aviso de não gravado: %s" % [label, text])
		t.is_true(text.contains("outra versão do jogo"), "%s: aviso de versão desconhecida mantido: %s" % [label, text])
		t.is_false(text.contains("valem os padrões"), "%s: nenhum texto afirma os padrões com 60 FPS em vigor: %s" % [label, text])
		t.eq(text.contains("Não foi possível reler o arquivo de preferências"), denied == "read",
				"%s: falha de leitura sinalizada à parte só quando houve: %s" % [label, text])
		t.is_true(app.prefs.needs_replace_confirmation(), "%s: gravar ainda pede confirmação" % label)
		pfs.deny = []
		t.eq(SF.read_bytes(dir + "/settings.json"), future, "%s: arquivo desconhecido byte a byte igual" % label)
		t.eq(Store.new(Faulty.new(), dir).load_prefs()["state"], "unknown_version", "%s: arquivo ainda de versão desconhecida" % label)
		t.eq(_career_bytes(root), careers, "%s: cinco slots com bytes idênticos" % label)
		# A02: mesmos valores, acesso de volta, sem nova edição.
		var s = app.screen
		t.eq([s.is_edited(), s.apply_button.disabled], [false, false], "%s: Aplicar ativo sem nova edição" % label)
		await _press(h, s.apply_button)
		t.is_true(app.dialog.is_open() and app.dialog.message_label.text == Text.t("settings.replace_message"),
				"%s: regravar ainda passa pela confirmação de substituição" % label)
		app.dialog.confirm_button.activated.emit()
		await h.settle(3)
		t.eq([app.prefs.temporary, app.prefs.read_failed, app.prefs.file_state, app.prefs.last_error], [false, false, "ok", ""],
				"%s: gravado e comprovado" % label)
		t.eq(Store.new(Faulty.new(), dir).load_prefs()["prefs"]["maxFps"], 60, "%s: arquivo com 60 FPS" % label)
		t.eq(SF.read_bytes(dir + "/settings.rejected.json"), future, "%s: versão desconhecida guardada" % label)
		t.is_true(app.screen.apply_button.disabled, "%s: sem pendência, Aplicar volta a exigir alteração" % label)
		t.eq(_career_bytes(root), careers, "%s: cinco slots ainda idênticos" % label)
		h.dispose()
		SF.wipe(root)


## A01: a releitura que volta a ter acesso reclassifica normalmente (sem
## "travar" a classificação antiga) e limpa a falha de leitura.
func test_a01_read_failure_cleared_by_conclusive_reread(t) -> void:
	var root := SF.new_root()
	var dir := root + "/preferences"
	_future_settings(dir)
	var pfs := Faulty.new()
	var o: Array = await Fx.open_with_prefs(Store.new(pfs, dir), Spy.new())
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await _open_settings(h, fx)
	await _press(h, app.screen.buttons["maxFps|60"])
	await _press(h, app.screen.apply_button)
	pfs.deny = ["read"]
	app.dialog.confirm_button.activated.emit()
	await h.settle(3)
	t.eq([app.prefs.file_state, app.prefs.read_failed], ["unknown_version", true], "releitura inconclusiva")
	pfs.deny = ["write"]
	SF.write_bytes(dir + "/settings.json", "{fora".to_ascii_buffer())  # mudou por fora
	await _press(h, app.screen.apply_button)
	app.dialog.confirm_button.activated.emit()
	await h.settle(3)
	t.eq([app.prefs.file_state, app.prefs.read_failed], ["corrupt", false], "releitura conclusiva reclassifica")
	t.is_true(_status_text(app.screen).contains("está danificado; valem os padrões"), "texto do novo estado: %s" % _status_text(app.screen))
	t.eq(app.prefs.confirmed["maxFps"], 30, "nada aplicado")
	pfs.deny = []
	h.dispose()
	SF.wipe(root)


## A02: sem armazenamento algum, "Aplicar" sem alterações continua inativo
## (não há onde gravar) e a mensagem não promete gravação.
func test_a02_no_storage_keeps_apply_disabled(t) -> void:
	var o: Array = await Fx.open_with_prefs(null, Spy.new())
	var h = o[0]
	var fx = o[1]
	await _open_settings(h, fx)
	await _press(h, fx.app.screen.buttons["language|en"])
	await _press(h, fx.app.screen.apply_button)
	fx.app.dialog.confirm_button.activated.emit()
	await h.settle(3)
	t.is_true(fx.app.prefs.temporary, "aplicado só na sessão")
	t.is_true(fx.app.screen.apply_button.disabled, "sem armazenamento: nada a regravar")
	t.is_false(_status_text(fx.app.screen).contains("Tap Apply"), "sem promessa de gravação")
	h.dispose()


## A01: em cada estado de arquivo, o aviso só diz quais valores valem quando
## as preferências efetivas são exatamente as que a classificação põe em
## vigor; depois de aplicar só na sessão (ou com gravação incerta), usa a
## variante que descreve só o arquivo.
func test_a01_file_texts_follow_effective_prefs(t) -> void:
	var Coordinator := load("res://ui/composition/preferences_coordinator.gd")
	var sixty := Prefs.defaults()
	sixty["maxFps"] = 60
	for state: String in ["recovered", "corrupt", "unknown_version", "io_error", "preserved"]:
		var root := SF.new_root()
		var dir := root + "/preferences"
		var pfs := Faulty.new()
		var store := Store.new(pfs, dir)
		match state:
			"recovered":
				store.save_prefs(sixty)
				store.save_prefs(Prefs.defaults())
				SF.write_bytes(dir + "/settings.json", "{x".to_ascii_buffer())
			"corrupt":
				DirAccess.make_dir_recursive_absolute(dir)
				SF.write_bytes(dir + "/settings.json", "{x".to_ascii_buffer())
			"unknown_version":
				_future_settings(dir)
			"io_error":
				store.save_prefs(Prefs.defaults())
				pfs.deny = ["read"]
			"preserved":
				_future_settings(dir)
				DirAccess.rename_absolute(dir + "/settings.json", dir + "/" + Store.PREVIOUS)
		var c = Coordinator.new(store)
		c.startup()
		pfs.deny = []
		t.eq(c.file_state, state, "%s: classificação" % state)
		var keys: Array = c.status_entries().map(func(e): return e["key"])
		t.is_true(keys.has("settings.file_" + state), "%s: texto com os valores em vigor: %s" % [state, keys])
		var effective_text := Text.t("settings.file_" + state)
		t.is_true(effective_text.to_lower().contains("valem"), "%s: o texto de base afirma o que vale" % state)
		var other := sixty if state != "recovered" else Prefs.defaults()
		c.apply_temporary(other)
		keys = c.status_entries().map(func(e): return e["key"])
		t.is_true(keys.has("settings.file_%s_kept" % state) and not keys.has("settings.file_" + state),
				"%s: depois de aplicar só na sessão, só a situação do arquivo: %s" % [state, keys])
		t.is_false(Text.t("settings.file_%s_kept" % state).to_lower().contains("valem"), "%s: variante não afirma valores" % state)
		t.is_true(keys.has("settings.state_temporary_retry"), "%s: aviso temporário com nova tentativa" % state)
		t.is_true(c.can_reapply(), "%s: A02 regravar disponível" % state)
		SF.wipe(root)
