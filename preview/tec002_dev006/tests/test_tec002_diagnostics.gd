extends RefCounted
## TEC-002.1 — diagnóstico local da prévia: restrição à versão de teste,
## registro do fluxo real sem dados pessoais, captura de avisos e exceções,
## preservação em fechamento inesperado, limites de armazenamento, limpeza com
## confirmação, relatório ZIP (TXT e JSON), compartilhamento manual,
## transparência do intermediário da sessão e ausência de rede no código.

const Harness := preload("res://tests/support/ui_harness.gd")
const ErrorCapture := preload("res://tests/support/error_capture.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const Screen := preload("res://ui/screens/team_creation/team_creation_screen.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Checker := preload("res://tools/dependency_checker.gd")
const PreviewScene := preload("res://preview/tec002_dev006/preview_main.tscn")
const Diagnostics := preload("res://preview/tec002_dev006/diagnostics/diagnostics.gd")
const Store := preload("res://preview/tec002_dev006/diagnostics/diag_store.gd")
const Privacy := preload("res://preview/tec002_dev006/diagnostics/diag_privacy.gd")
const DiagSession := preload("res://preview/tec002_dev006/diagnostics/diag_session.gd")
const Device := preload("res://preview/tec002_dev006/diagnostics/diag_device.gd")
const Report := preload("res://preview/tec002_dev006/diagnostics/diag_report.gd")
const DIAG_DIR := "res://preview/tec002_dev006/diagnostics"
const ROOT := "user://tec002_diag_testes"
const SECRET_NAME := "Zebra Secreta Kq7319"
const THREAD_PATH := "res://preview/tec002_dev006/diagnostics/diag_store.gd"
const SECRET_COLORS := ["#13579B", "#2468AC"]


static func _rm(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	for sub in d.get_directories():
		_rm(path.path_join(sub))
	for f in d.get_files():
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


static func _fresh(name: String) -> String:
	var p := ROOT.path_join(name)
	_rm(p)
	return p


static func _all_text(dir: String) -> String:
	var out := ""
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for sub in d.get_directories():
		out += _all_text(dir.path_join(sub))
	for f in d.get_files():
		var p := dir.path_join(f)
		if f.ends_with(".zip"):
			var z := ZIPReader.new()
			if z.open(p) == OK:
				for e in z.get_files():
					out += z.read_file(e).get_string_from_utf8()
				z.close()
		else:
			out += FileAccess.get_file_as_string(p)
	return out


static func _events(dir: String) -> Array:
	var s := Store.new()
	s.dir = dir
	return s.read_events()["eventos"]


static func _of(events: Array, kind: String) -> Array:
	return events.filter(func(e): return e.get("tipo") == kind)


func _buttons(root: Node, text: String) -> Array:
	return Harness.find_all(root, "VBoxContainer").filter(func(b): return b is UiButton and b.text == text)


func _press(h, b: UiButton) -> void:
	b.button.pressed.emit()  # o toque real dispara Button.pressed -> UiButton.activated
	await h.settle(3)


func _open_preview(dir: String) -> Array:
	var h = Harness.create(Vector2i(1280, 720))
	var p = PreviewScene.instantiate()
	p.diagnostics_test_dir = dir
	h.host.add_child(p)
	await h.settle(6)
	return [h, p]


func test_restricted_to_test_build(t) -> void:
	t.is_false(Diagnostics.allowed(), "fora do APK experimental (sem a feature tec002_preview) o diagnóstico não é permitido")
	_rm(Store.DEFAULT_DIR)
	var h = Harness.create(Vector2i(1280, 720))
	var p = PreviewScene.instantiate()
	h.host.add_child(p)
	await h.settle(6)
	t.eq(p.diagnostics, null, "sem a feature, a prévia não inicia o diagnóstico")
	t.is_false(p.diag_button.visible, "botão Diagnóstico oculto")
	t.is_false(p.banner_info.text.contains("diagnóstico"), "faixa não anuncia diagnóstico")
	t.is_false(DirAccess.dir_exists_absolute(Store.DEFAULT_DIR), "nada gravado na pasta de diagnóstico")
	h.dispose()
	var cfg := ConfigFile.new()
	cfg.load("res://export_presets.cfg")
	for s in ["preset.0", "preset.1"]:
		t.eq(cfg.get_value(s, "custom_features"), "", "%s sem a feature: diagnóstico nunca ativo" % s)
	t.eq(cfg.get_value("preset.2", "custom_features"), "tec002_preview", "só o preset experimental ativa")
	t.eq(cfg.get_value("preset.2.options", "version/name"), "0.0.1-tec002.2", "versão de teste identificada")
	t.eq(cfg.get_value("preset.2.options", "version/code"), 2, "versionCode 2 (atualiza a prévia anterior)")


func test_full_flow_recorded_without_personal_data(t) -> void:
	var dir := _fresh("fluxo")
	var o: Array = await _open_preview(dir)
	var h = o[0]
	var p = o[1]
	t.is_true(p.diagnostics != null and p.diag_button.visible, "diagnóstico ativo e botão visível")
	t.is_true(p.banner_info.text.contains("diagnóstico local ativo"), "faixa anuncia o diagnóstico")
	var screen: Screen = p.screen
	t.is_true(screen.session is DiagSession and screen.session.inner == p.session, "tela fala com o intermediário sobre a sessão real")
	screen.name_field.input.grab_focus()
	h.type_text(SECRET_NAME)
	await h.settle(3)
	await _press(h, _buttons(screen, "Brasil")[0])  # tira o foco do campo
	for i in 2:
		var f: String = ["primaryColor", "secondaryColor"][i]
		screen.color_fields[f].input.grab_focus()
		h.type_text(SECRET_COLORS[i])
		await h.settle(2)
	await _press(h, _buttons(screen, "Órbita")[0])
	await _press(h, _buttons(screen, "Faixa")[0])
	await _press(h, _buttons(screen, "Avançar")[0])
	await _press(h, _buttons(screen, "Escolher")[0])
	screen.go_to_step(Screen.Step.SUMMARY)
	await h.settle(3)
	await _press(h, screen.confirm_button)
	await _press(h, screen.dialog.confirm_button)
	await h.settle(3)
	t.eq(p.screen.session.inner.query(Query.create(H.QRY_GET_STATE).value).value["phase"], "team_created", "equipe criada pela sessão real")
	p.diagnostics._flush_metrics()
	var old_session: WeakRef = weakref(p.session)
	await _press(h, p.restart_button)
	await _press(h, p.restart_dialog.confirm_button)
	await h.settle(3)
	t.is_true(p.diagnostics.session_proxy.inner == p.session, "intermediário acompanha a sessão nova")
	t.eq(old_session.get_ref(), null, "sessão anterior liberada após reiniciar (sem acúmulo)")
	await _press(h, p.diag_button)
	t.is_true(p.diag_panel.is_open(), "painel do diagnóstico aberto pelo botão")
	await _press(h, p.diag_panel.share_button)
	t.is_true(p.diag_panel.last_report.get("ok", false), "relatório ZIP gerado")
	t.eq(p.diag_panel.last_share.get("metodo"), "indisponivel", "fora do Android, compartilhamento indisponível com o caminho")
	t.is_true(p.diag_panel.result_label.visible and p.diag_panel.result_label.text.contains("só no Android"), "resultado mostrado ao jogador")
	var ev := _events(dir)
	var kinds := ev.map(func(e): return e["tipo"])
	for k in ["inicio", "sessao_de_jogo", "navegacao", "acao", "comando", "campo_editado", "dialogo", "equipe_criada",
			"metricas", "reinicio_previa", "painel_diagnostico", "relatorio_gerado", "compartilhamento"]:
		t.is_true(kinds.has(k), "evento %s registrado" % k)
	var nav := _of(ev, "navegacao").map(func(e): return e["dados"]["para"])
	t.is_true(nav.has("investidor") and nav.has("resumo"), "navegação entre etapas: %s" % [nav])
	var acoes := _of(ev, "acao").map(func(e): return e["dados"]["controle"])
	t.is_true(acoes.has("Brasil") and acoes.has("Reiniciar prévia") and acoes.has("Avançar"), "ações com o rótulo do controle: %s" % [acoes])
	t.is_false(acoes.has(Privacy.LABEL_OMITTED), "todo botão do fluxo real tem rótulo da lista fechada (sincronia)")
	t.is_true(_of(ev, "acao").all(func(e): return e["dados"]["resposta_ms"] >= 0), "tempo de resposta das ações")
	var names := _of(ev, "comando").filter(func(e): return e["dados"].get("alteracoes", {}).has("name"))
	t.is_true(not names.is_empty(), "comandos de nome registrados")
	t.is_true(names.all(func(e): return e["dados"]["alteracoes"]["name"].get("omitido", false)), "nome sempre omitido")
	t.eq(int(names[-1]["dados"]["alteracoes"]["name"]["caracteres"]), SECRET_NAME.length(), "só o número de caracteres do nome")
	t.is_true(_of(ev, "comando").any(func(e): return e["dados"].get("alteracoes", {}).get("countryId") == "country:br"), "seleção por toque registrada (ID de catálogo)")
	t.is_true(_of(ev, "comando").all(func(e): return typeof(e["dados"]["tempo_ms"]) == TYPE_FLOAT), "tempo de resposta das operações")
	var device: Dictionary = _of(ev, "inicio")[0]["dados"]["aparelho"]
	var m: Dictionary = _of(ev, "metricas")[0]["dados"]
	t.is_true(m["fps"] > 0 and m.has("quadro_max_ms") and m.has("video_mb"), "FPS: %s" % [m])
	t.is_true(m["memoria_godot_estatica_mb"] > 0, "memória estática do Godot, com nome próprio (C03)")
	t.is_true(m["memoria_processo_mb"] > m["memoria_godot_estatica_mb"], "RAM do processo distinta e maior (C03): %s" % [m])
	t.eq(device["compilacao"], {"disponivel": false}, "fora do APK, metadados da compilação declarados indisponíveis (C03)")
	t.is_true((m["operacoes"] as Dictionary).keys().any(func(k): return k.begins_with("consulta ")), "tempos agregados das consultas")
	var campo: Dictionary = _of(ev, "campo_editado")[0]["dados"]
	t.eq(int(campo["caracteres"]), SECRET_NAME.length(), "campo editado: só caracteres e edições")
	t.is_true(device.keys().all(func(k): return Device.ALLOWED_KEYS.has(k)), "aparelho: só campos da lista fechada")
	# Privacidade em TODOS os arquivos gravados, inclusive dentro do ZIP.
	var all := _all_text(dir)
	t.is_false(all.contains(SECRET_NAME) or all.contains("Zebra") or all.contains("Kq7319"), "nome digitado ausente de todos os registros")
	for c: String in SECRET_COLORS:
		t.is_false(all.containsn(c.substr(1)), "cor digitada %s ausente" % c)
	var uid := OS.get_unique_id()
	t.is_true(uid.is_empty() or not all.contains(uid), "identificador do aparelho ausente")
	t.is_false(all.contains(OS.get_environment("HOME")) and not OS.get_environment("HOME").is_empty(), "sem caminhos pessoais do ambiente")
	h.dispose()
	await Harness.tree().process_frame
	t.eq(_events(dir)[-1]["tipo"], "fim", "encerramento limpo registrado ao fechar")


func test_zip_report_contents(t) -> void:
	var dir := _fresh("zip")
	var s := Store.new()
	t.is_true(s.open(dir), "armazenamento aberto")
	s.append("teste", {"x": 1})
	var r := Report.build_zip(s, Device.collect())
	t.is_true(r["ok"] and r["bytes"] > 0, "ZIP gerado: %s" % [r])
	var z := ZIPReader.new()
	t.eq(z.open(r["caminho"]), OK, "ZIP legível")
	var names := Array(z.get_files())
	names.sort()
	var expected := Report.FILES.duplicate()
	expected.sort()
	t.eq(names, expected, "conteúdo: TXT e JSON")
	t.eq(typeof(JSON.parse_string(z.read_file("eventos.json").get_string_from_utf8())), TYPE_DICTIONARY, "eventos.json válido")
	t.eq(typeof(JSON.parse_string(z.read_file("dispositivo.json").get_string_from_utf8())), TYPE_DICTIONARY, "dispositivo.json válido")
	t.is_true(z.read_file("resumo.txt").get_string_from_utf8().contains("Abertura atual"), "resumo legível")
	t.is_true(z.read_file("LEIAME.txt").get_string_from_utf8().contains("NÃO contém"), "LEIAME declara o que não é registrado")
	t.is_true(z.read_file("eventos.txt").get_string_from_utf8().contains("teste"), "eventos legíveis")
	z.close()
	var r2 := Report.build_zip(s, Device.collect())
	t.eq(s.export_files().size(), 1, "só o relatório mais recente é mantido")
	t.eq(Report.share(r2["caminho"])["ok"], false, "compartilhar fora do Android não finge sucesso")
	s.close()


func test_logger_captures_warnings_and_exceptions(t) -> void:
	var dir := _fresh("logger")
	var h = Harness.create(Vector2i(640, 360))
	var d := Diagnostics.new()
	h.host.add_child(d)
	t.is_true(d.start(dir, null), "diagnóstico iniciado")
	# Sentinelas (C01): texto curto, caminho absoluto, credencial e nome
	# digitado, nas mensagens do motor. Nada disso pode aparecer em arquivo algum.
	var sentinels := [SECRET_NAME, "Zé", "/home/fulano/segredo.txt", "senha=Kq7319", "token_ABC123xyz"]
	push_warning("aviso de teste com " + " ".join(sentinels))
	d.logger._log_error("_on_x", "res://preview/tec002_dev006/preview_main.gd", 42, "Invalid access to " + sentinels[2], "detalhe " + " ".join(sentinels),
			false, Logger.ERROR_TYPE_SCRIPT, [] as Array[ScriptBacktrace])
	d.logger._log_error("f", "/home/fulano/projeto/x.gd", 7, sentinels[3], "", false, Logger.ERROR_TYPE_ERROR, [] as Array[ScriptBacktrace])
	var ev := _events(dir)
	var avisos := _of(ev, "aviso")
	t.is_true(avisos.size() >= 1, "aviso real do motor capturado pelo Logger")
	var exc := _of(ev, "excecao")
	t.eq(exc.size(), 1, "exceção de script registrada")
	t.eq(int(exc[0]["dados"]["linha"]), 42, "linha da exceção")
	t.eq(exc[0]["dados"]["arquivo"], "res://preview/tec002_dev006/preview_main.gd", "script existente do projeto é mantido")
	t.eq(exc[0]["dados"]["funcao"], "_on_x", "função de script confiável mantida")
	t.eq(exc[0]["dados"]["categoria"], "acesso_invalido", "categoria da lista fechada")
	t.is_false(exc[0]["dados"].has("detalhe") or exc[0]["dados"].has("codigo"), "texto da mensagem nunca gravado")
	var abs_err := _of(ev, "erro").filter(func(e): return int(e["dados"]["linha"]) == 7)
	t.eq(abs_err[0]["dados"]["arquivo"], Privacy.OMITTED, "caminho absoluto omitido")
	# Saída comum (print) não é registrada; mensagens de erro só como categoria.
	var n_msgs := _of(_events(dir), "mensagem_erro").size()
	d.logger._log_message("saida comum de teste\n", false)
	t.eq(_of(_events(dir), "mensagem_erro").size(), n_msgs, "saída comum (print) não registrada")
	d.logger._log_message("Can't open " + sentinels[2] + "\n", true)
	var msg: Dictionary = _of(_events(dir), "mensagem_erro")[-1]["dados"]
	t.eq(msg.get("categoria"), "arquivo", "mensagem de erro registrada só como categoria")
	t.eq(msg.keys().size(), 2, "só categoria e número de caracteres: %s" % [msg])
	# Rótulos: só textos conhecidos da interface; o resto é omitido por padrão.
	var b := Button.new()
	b.text = "Equipe " + SECRET_NAME
	h.host.add_child(b)
	var known := Button.new()
	known.text = "Fechar"
	h.host.add_child(known)
	await h.settle(2)
	b.pressed.emit()
	await h.settle(3)
	known.pressed.emit()
	await h.settle(3)
	var acoes := _of(_events(dir), "acao").map(func(e): return str(e["dados"]["controle"]))
	t.is_true(acoes.has(Privacy.LABEL_OMITTED), "rótulo desconhecido omitido: %s" % [acoes])
	t.is_true(acoes.has("Fechar"), "rótulo conhecido registrado")
	var all := _all_text(dir)
	for sn: String in sentinels:
		t.is_false(all.contains(sn), "sentinela ausente de todos os arquivos: %s" % sn)
	for i in 80:
		d.logger._log_error("f", "res://x.gd", i, "erro em massa", "", false, Logger.ERROR_TYPE_ERROR, [] as Array[ScriptBacktrace])
	t.is_true(d.logger.suppressed > 0, "limite por minuto contém enxurrada de erros (%d suprimidos)" % d.logger.suppressed)
	t.is_true(_of(_events(dir), "erro").size() <= Diagnostics.DiagLogger.MAX_PER_MINUTE, "no máximo %d por minuto" % Diagnostics.DiagLogger.MAX_PER_MINUTE)
	# Uma só trava entre logger e armazenamento (sem impasse entre threads).
	t.is_true(d.logger._mutex == d.store.lock_object(), "logger usa a trava do armazenamento")
	var antes := _events(dir).size()
	d.store._writing = true  # simula um erro do motor no meio de uma gravação
	d.store.append("aninhado", {})
	d.store._writing = false
	t.eq(d.store.dropped_nested, 1, "gravação aninhada descartada e contada")
	t.eq(_events(dir).size(), antes, "nenhuma linha intercalada")
	# Logger chamado de outra thread enquanto a principal grava.
	d.logger._window_count = 0
	var worker := Thread.new()
	worker.start(func():
		for i in 40:
			d.logger._log_error("f", THREAD_PATH, i, "erro na thread", "", false, Logger.ERROR_TYPE_ERROR, [] as Array[ScriptBacktrace]))
	for i in 40:
		d.store.append("principal", {"i": i})
	worker.wait_to_finish()
	var data: Dictionary = d.store.read_events()
	t.eq(data["linhas_invalidas"], 0, "gravação concorrente sem linhas corrompidas")
	t.eq(_of(data["eventos"], "principal").size(), 40, "eventos da thread principal completos")
	t.eq(data["eventos"].filter(func(e): return e["tipo"] == "erro" and str(e["dados"]["arquivo"]) == THREAD_PATH).size(), 40, "erros da outra thread completos")
	var logger = d.logger
	h.dispose()
	await Harness.tree().process_frame
	t.is_false(is_instance_valid(d), "nó liberado")
	t.is_false(logger.store.enabled, "armazenamento encerrado e logger removido ao sair da árvore")


func test_unexpected_close_preserved_and_detected(t) -> void:
	var dir := _fresh("queda")
	var s1 = Store.new()
	s1.open(dir)
	for i in 3:
		s1.append("antes_da_queda", {"i": i})
	var cur: String = s1.event_files()[-1]
	s1 = null  # sem close(): processo "morre"; nada além do já gravado
	var f := FileAccess.open(cur, FileAccess.READ_WRITE)
	f.seek_end()
	f.store_string("{\"seq\": 99, \"tipo\": \"cort")  # linha cortada pela queda
	f.close()
	var s2 := Store.new()
	t.is_true(s2.open(dir), "reabre após a queda")
	t.eq(s2.launch_number, 2, "segunda abertura")
	t.eq(s2.previous_launch.get("encerramento_limpo"), false, "abertura anterior sem encerramento normal detectada")
	t.is_true(Report.classify(s2.previous_launch).contains("inesperado"), "interpretação: fechamento inesperado em uso")
	s2.append("depois_da_queda", {})
	var data: Dictionary = s2.read_events()
	t.eq(_of(data["eventos"], "antes_da_queda").size(), 3, "eventos anteriores preservados")
	t.eq(data["linhas_invalidas"], 1, "linha cortada ignorada e contada")
	t.eq(_of(data["eventos"], "depois_da_queda").size(), 1, "evento novo não colado na linha cortada")
	s2.mark_lifecycle("pausa", false)
	s2 = null  # Android encerrou em segundo plano
	var s3 := Store.new()
	s3.open(dir)
	t.is_true(Report.classify(s3.previous_launch).contains("segundo plano"), "pausa seguida de encerramento: provável encerramento pelo sistema")
	s3.close()
	var s4 := Store.new()
	s4.open(dir)
	t.eq(s4.previous_launch.get("encerramento_limpo"), true, "encerramento limpo reconhecido")
	s4.close()
	# O diagnóstico, ao iniciar depois de uma queda, registra o ocorrido.
	var s5 := Store.new()
	s5.open(dir)
	s5 = null  # nova queda, sem encerramento
	var h = Harness.create(Vector2i(640, 360))
	var d := Diagnostics.new()
	h.host.add_child(d)
	t.is_true(d.start(dir, null), "diagnóstico iniciado após a queda")
	var aviso := _of(_events(dir), "abertura_anterior_sem_encerramento")
	t.eq(aviso.size(), 1, "abertura anterior sem encerramento registrada no início")
	t.is_true(aviso.size() == 1 and str(aviso[0]["dados"]["interpretacao"]).contains("inesperado"), "com a interpretação do ocorrido")
	h.dispose()
	await Harness.tree().process_frame


func test_storage_limits(t) -> void:
	var dir := _fresh("limites")
	var s := Store.new()
	s.max_file_bytes = 4096
	s.max_files = 3
	s.open(dir)
	for i in 300:
		s.append("carga", {"i": i, "texto": "x".repeat(60)})
	s.append("grande", {"texto": "y".repeat(5000)})
	t.is_true(s.event_files().size() <= 3, "no máximo 3 arquivos (%d)" % s.event_files().size())
	t.is_true(s.total_bytes() <= 3 * 4096, "dentro do limite (%d bytes)" % s.total_bytes())
	var ev: Array = s.read_events()["eventos"]
	t.is_false(ev.any(func(e): return e["tipo"] == "carga" and e["dados"]["i"] == 0), "eventos mais antigos descartados")
	var big := _of(ev, "grande")
	t.is_true(big.size() == 1 and big[0]["dados"].get("truncado", false), "evento grande truncado")
	t.eq(Store.new().capacity_bytes(), Store.MAX_FILE_BYTES * Store.MAX_FILES, "capacidade padrão: 4 × 256 KB")
	# Falha de gravação (ex.: armazenamento cheio): o registro para e avisa.
	var antes: int = ev.size()
	s._file = FileAccess.open(s.event_files()[-1], FileAccess.READ)
	var scope: int = ErrorCapture.active.begin_scope()  # se o motor relatar a falha, é esperado
	s.append("apos_falha", {})
	ErrorCapture.active.end_scope(scope)
	t.is_false(s.enabled, "registro desligado após falha de gravação")
	t.is_true(s.error.contains("falha ao gravar"), "motivo guardado: %s" % s.error)
	t.eq(s.read_events()["eventos"].size(), antes, "nada gravado pela metade")
	s.close()


func test_clear_requires_confirmation(t) -> void:
	var dir := _fresh("limpar")
	var o: Array = await _open_preview(dir)
	var h = o[0]
	var p = o[1]
	await _press(h, p.diag_button)
	await _press(h, p.diag_panel.share_button)
	t.eq(p.diagnostics.store.export_files().size(), 1, "relatório gerado antes de limpar")
	var before := _events(dir).size()
	await _press(h, p.diag_panel.clear_button)
	t.is_true(p.diag_panel.clear_dialog.is_open(), "limpar pede confirmação")
	await _press(h, p.diag_panel.clear_dialog.cancel_button)
	t.is_true(_events(dir).size() >= before, "cancelar mantém os registros")
	await _press(h, p.diag_panel.clear_button)
	await _press(h, p.diag_panel.clear_dialog.confirm_button)
	var ev := _events(dir)
	t.eq(ev[0]["tipo"], "registros_limpos", "após confirmar, só o registro da limpeza (e o que vier depois)")
	t.is_false(ev.any(func(e): return e["tipo"] == "inicio"), "eventos anteriores apagados")
	t.eq(p.diagnostics.store.export_files().size(), 0, "relatórios apagados")
	t.is_true(p.diag_panel.status_label.text.contains("eventos"), "situação atualizada")
	h.dispose()


func test_panel_touch_and_safe_area(t) -> void:
	var dir := _fresh("painel")
	var o: Array = await _open_preview(dir)
	var h = o[0]
	var p = o[1]
	p.set_insets_override(SafeArea.from_logical(48, 0, 32, 16))
	await _press(h, p.diag_button)
	await h.settle(4)
	var safe := Rect2(48, 0, 1280 - 80, 720 - 16)
	for b: UiButton in [p.diag_button, p.diag_panel.share_button, p.diag_panel.clear_button, p.diag_panel.close_button]:
		t.is_true(Harness.rect(b).size.y >= 48, "%s: alvo de toque ≥ 48" % b.text)
		t.is_true(Harness.contains(safe, Harness.rect(b)), "%s dentro da área segura" % b.text)
	await _press(h, p.diag_panel.close_button)
	t.is_false(p.diag_panel.is_open(), "fechar")
	h.dispose()


func test_session_proxy_is_transparent(t) -> void:
	var direct = Composition.create_new("career:tec002-preview", 20261207).value
	var real = Composition.create_new("career:tec002-preview", 20261207).value
	var dir := _fresh("proxy")
	var s := Store.new()
	s.open(dir)
	var proxy := DiagSession.new(real, s, Privacy.new())
	var opts: Dictionary = direct.query(Query.create(H.QRY_GET_CREATION_OPTIONS).value).value
	var patches := [{"name": "Equipe X"}, {"countryId": opts["countries"][2]["id"], "primaryColor": "#101010"},
			{"name": " inválido"}, {"investorId": opts["initialInvestors"][0]["id"]}]
	for patch in patches:
		var a = direct.execute(Command.create(H.CMD_SET_DRAFT, patch).value)
		var b = proxy.execute(Command.create(H.CMD_SET_DRAFT, patch).value)
		t.eq([b.is_ok, b.code, b.context], [a.is_ok, a.code, a.context], "mesmo resultado com e sem intermediário")
	for q in [H.QRY_GET_STATE, H.QRY_GET_CREATION_QUOTE]:
		t.eq(proxy.query(Query.create(q).value).value, direct.query(Query.create(q).value).value, "%s idêntico" % q)
	t.eq(proxy.inner, real, "repassa à sessão real")
	var failed := _of(s.read_events()["eventos"], "comando").filter(func(e): return not e["dados"]["resultado"]["ok"])
	t.is_true(failed.size() == 1 and failed[0]["dados"]["resultado"].has("reason"), "falha registrada com o motivo, sem o valor")
	t.is_false(_all_text(dir).contains("inválido"), "valor recusado não gravado")
	# Seleção inválida (formato de ID, fora do catálogo): recusada e omitida (C01).
	var bad = proxy.execute(Command.create(H.CMD_SET_DRAFT, {"countryId": "country:kq7319zz"}).value)
	t.is_false(bad.is_ok, "domínio recusa ID fora do catálogo")
	var last: Dictionary = _of(s.read_events()["eventos"], "comando")[-1]["dados"]
	t.eq(last["alteracoes"]["countryId"], Privacy.REJECTED, "ID recusado não é gravado")
	t.is_false(_all_text(dir).contains("kq7319"), "valor da seleção inválida ausente")
	# Código fora da lista fechada é omitido, mesmo com formato de código.
	t.eq(Privacy.safe_code("zebra_secreta"), Privacy.CODE_OMITTED, "código desconhecido omitido")
	t.eq(Privacy.safe_code("colors_low_contrast"), "colors_low_contrast", "código conhecido mantido")
	t.eq(Privacy.safe_path("/data/user/0/app/files/x.gd"), Privacy.OMITTED, "caminho absoluto omitido")
	t.eq(Privacy.safe_path("res://../x.gd"), Privacy.OMITTED, "caminho com .. omitido")
	t.eq(Privacy.safe_path("core/object/object.cpp"), Privacy.ENGINE_SOURCE, "fonte do motor só como [motor]")
	t.eq(Privacy.safe_path("res://zebra_kq7319.gd"), Privacy.OMITTED, "res:// inexistente omitido: padrão não prova origem (C04)")
	t.eq(Privacy.safe_ident("Object::emit_signalp", Privacy.ENGINE_SOURCE), Privacy.OMITTED, "função do motor omitida")
	t.eq(Privacy.safe_ident("zebra_kq", Privacy.OMITTED), Privacy.OMITTED, "função de origem não confiável omitida")
	# Tipos e chaves só da lista fechada (C04).
	t.eq(Privacy.safe_type("career:zebra_kq7319"), Privacy.TYPE_OMITTED, "tipo fora da lista omitido")
	t.eq(Privacy.safe_route("zebra_kq7319"), Privacy.OMITTED, "rota fora da lista omitida")
	var desc: Dictionary = Privacy.new().describe_patch({"zebraKq": "Kq7319", "countryId": "country:br"}, true)
	t.eq(desc, {"countryId": "country:br", "chaves_nao_catalogadas": 1}, "chave desconhecida: nem chave nem valor gravados")
	s.close()


## Armazenamento com remoção que falha (simula arquivo preso ou sem permissão).
static func _store_with_failing_remove() -> RefCounted:
	var sc := GDScript.new()
	sc.source_code = "extends \"res://preview/tec002_dev006/diagnostics/diag_store.gd\"\nvar deny := false\nfunc _remove(path: String) -> bool:\n\tif deny:\n\t\treturn false\n\treturn super(path)\n"
	sc.reload()
	return sc.new()


func test_storage_failures_are_handled(t) -> void:
	# Amostra final de métricas gravada no encerramento (C02).
	var dir := _fresh("falhas_fim")
	var h = Harness.create(Vector2i(640, 360))
	var d := Diagnostics.new()
	h.host.add_child(d)
	d.start(dir, null)
	await h.settle(3)
	var before := _of(_events(dir), "metricas").size()
	d.shutdown()
	t.eq(_of(_events(dir), "metricas").size(), before + 1, "amostra final de métricas gravada no encerramento")
	h.dispose()
	await Harness.tree().process_frame
	# estado.json não gravável: o registro segue e o problema fica visível.
	dir = _fresh("falhas_estado")
	var s := Store.new()
	s.open(dir)
	DirAccess.make_dir_recursive_absolute(dir.path_join(Store.STATE_FILE + ".tmp").path_join("bloqueio"))
	s.mark_lifecycle("pausa", false)
	t.is_false(s.state_error.is_empty(), "falha ao gravar o estado relatada: %s" % s.state_error)
	s.append("segue", {})
	t.eq(_of(s.read_events()["eventos"], "segue").size(), 1, "eventos continuam gravados")
	s.close()
	# Rotação sem conseguir apagar o mais antigo: para, sem ultrapassar o limite.
	dir = _fresh("falhas_rotacao")
	var r = _store_with_failing_remove()
	r.max_file_bytes = 2048
	r.max_files = 2
	r.open(dir)
	r.deny = true
	for i in 100:
		r.append("carga", {"texto": "x".repeat(100)})
	t.is_false(r.enabled, "registro parado quando o arquivo antigo não pode ser apagado")
	t.is_true(r.error.contains("limite"), "motivo guardado: %s" % r.error)
	t.is_true(r.event_files().size() <= 2, "limite de arquivos respeitado (%d)" % r.event_files().size())
	# Limpeza com falha: relatada ao chamador, e o registro continua possível.
	t.is_false(r.clear(), "limpeza com falha devolve false")
	t.is_true(r.error.contains("não apagado"), "motivo da limpeza: %s" % r.error)
	r.deny = false
	t.is_true(r.clear(), "limpeza sem falha devolve true")
	t.eq(r.event_files().size(), 1, "só o arquivo novo após limpar")
	# ZIP: falha na montagem preserva o último relatório íntegro.
	var ok := Report.build_zip(r, {})
	t.is_true(ok["ok"], "primeiro relatório gerado")
	var partial: String = r.dir.path_join(Store.EXPORT_DIR).path_join("relatorio" + Store.PARTIAL_SUFFIX)
	DirAccess.make_dir_recursive_absolute(partial.path_join("bloqueio"))  # o parcial não pode ser criado
	var scope: int = ErrorCapture.active.begin_scope()  # o motor pode relatar a falha ao abrir
	var bad := Report.build_zip(r, {})
	ErrorCapture.active.end_scope(scope)
	t.is_false(bad["ok"], "falha na montagem relatada: %s" % bad.get("erro"))
	t.eq(r.export_files(), [ok["caminho"]] as Array[String], "relatório anterior preservado")
	var z := ZIPReader.new()
	t.eq(z.open(ok["caminho"]), OK, "relatório anterior continua legível")
	z.close()
	r.close()


## C04: atualização por cima de uma versão anterior. Registros, estado e ZIP
## do esquema antigo (gravados antes das listas fechadas) nunca entram no
## relatório novo; são contados e apagados pela limpeza.
func test_upgrade_never_exports_legacy_records(t) -> void:
	var legacy := _fresh("legado_v1")
	var dir := _fresh("atual_v2")
	var sentinel := "Legado Zebra Kq7319"
	DirAccess.make_dir_recursive_absolute(legacy.path_join("exportacao"))
	var f := FileAccess.open(legacy.path_join("eventos-000001.jsonl"), FileAccess.WRITE)
	f.store_line(JSON.stringify({"seq": 1, "abertura": 3, "tipo": "acao", "dados": {"controle": sentinel}}))
	f.close()
	f = FileAccess.open(legacy.path_join("estado.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"abertura": 3, "encerramento_limpo": false, "ultimo_ciclo": sentinel}))
	f.close()
	var z := ZIPPacker.new()
	z.open(legacy.path_join("exportacao/diagnostico-tec002-antigo.zip"))
	z.start_file("eventos.txt")
	z.write_file(sentinel.to_utf8_buffer())
	z.close_file()
	z.close()
	# Linha sem esquema dentro da pasta atual (cópia manual, por exemplo): ignorada.
	DirAccess.make_dir_recursive_absolute(dir)
	f = FileAccess.open(dir.path_join("eventos-000001.jsonl"), FileAccess.WRITE)
	f.store_line(JSON.stringify({"seq": 1, "tipo": "acao", "dados": {"controle": sentinel}}))
	f.close()
	f = FileAccess.open(dir.path_join("estado.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"abertura": 9, "encerramento_limpo": false, "ultimo_ciclo": sentinel}))
	f.close()
	var h = Harness.create(Vector2i(640, 360))
	var d := Diagnostics.new()
	d.store.legacy_dirs = [legacy] as Array[String]
	h.host.add_child(d)
	t.is_true(d.start(dir, null), "diagnóstico iniciado sobre a instalação anterior")
	t.eq(d.store.previous_launch, {}, "estado sem o esquema atual ignorado")
	t.eq(Store.DEFAULT_DIR, "user://tec002_diagnostico_v2", "pasta própria do esquema 2")
	t.is_true(Store.LEGACY_DIRS.has("user://tec002_diagnostico"), "pasta da versão anterior tratada como legado")
	var r := d.build_report()
	t.is_true(r["ok"], "relatório gerado")
	var zr := ZIPReader.new()
	zr.open(r["caminho"])
	var inside := ""
	for name in zr.get_files():
		inside += zr.read_file(name).get_string_from_utf8()
	zr.close()
	t.is_false(inside.contains("Kq7319"), "nada do legado nem da linha sem esquema no ZIP novo")
	t.is_true(inside.contains("\"linhas_de_outro_esquema\": 1"), "linha de outro esquema só contada")
	t.is_true(d.store.legacy_bytes() > 0, "legado detectado e medido")
	t.is_true(d.status().get("legado_bytes", 0) > 0, "painel informa o legado")
	t.is_true(d.clear_records(), "limpeza explícita concluída")
	t.is_false(DirAccess.dir_exists_absolute(legacy), "pasta legada apagada pela limpeza")
	t.is_false(_all_text(dir).contains("Kq7319"), "nada do legado na pasta atual")
	h.dispose()
	await Harness.tree().process_frame


## C05: encerramento com falha na última gravação, limpeza sem ultrapassar o
## limite, parciais apagados e falha de publicação preservando o último ZIP.
func test_close_clear_and_publish_failures(t) -> void:
	var dir := _fresh("c05")
	var r = _store_with_failing_remove()
	r.legacy_dirs = [] as Array[String]
	r.max_file_bytes = 1200
	r.max_files = 1
	r.open(dir)
	while r._file.get_length() < r.max_file_bytes - 150:
		r.append("carga", {"texto": "x".repeat(40)})
	r.deny = true
	r.max_file_bytes = r._file.get_length() + 10  # a linha "fim" força a rotação, que falha
	r.close()  # _file fica nulo durante o close: sem erro de script
	t.is_false(r.enabled, "registro encerrado mesmo com a falha na última gravação")
	# Limpeza com falha de exclusão: não cria arquivo acima do limite.
	r.max_files = 1
	t.is_false(r.clear(), "limpeza com falha não diz que limpou")
	t.is_true(r.event_files().size() <= 1, "limite de arquivos respeitado após falha (%d)" % r.event_files().size())
	t.is_false(r.enabled, "registro parado em vez de passar do limite")
	r.max_file_bytes = 1200
	r.max_files = 5  # há espaço para reabrir: mesmo assim, falha de exclusão = false
	t.is_false(r.clear(), "falha de exclusão relatada mesmo com o registro reaberto")
	t.is_true(r.error.contains("não apagado"), "motivo: %s" % r.error)
	r.deny = false
	r.max_files = 1
	t.is_true(r.clear(), "limpeza normal")
	var partial: String = dir.path_join(Store.EXPORT_DIR).path_join("relatorio" + Store.PARTIAL_SUFFIX)
	DirAccess.make_dir_recursive_absolute(partial.get_base_dir())
	var pf := FileAccess.open(partial, FileAccess.WRITE)
	pf.store_string("parcial")
	pf.close()
	t.is_true(r.clear(), "limpeza com parcial")
	t.is_false(FileAccess.file_exists(partial), "parcial apagado pela limpeza")
	# Publicação: novo publicado antes de remover o anterior; colisão de nome.
	var first := Report.build_zip(r, {}, "fixo")
	t.is_true(first["ok"] and first["caminho"].ends_with("fixo.zip"), "primeiro relatório")
	var second := Report.build_zip(r, {}, "fixo")
	t.is_true(second["ok"] and second["caminho"].ends_with("fixo-2.zip"), "colisão de nome resolvida: %s" % second.get("caminho"))
	t.eq(r.export_files(), [second["caminho"]] as Array[String], "anterior removido só depois de publicar o novo")
	for n in range(1, 101):
		DirAccess.make_dir_recursive_absolute(dir.path_join(Store.EXPORT_DIR).path_join("bloq" + (".zip" if n == 1 else "-%d.zip" % n)))
	var failed := Report.build_zip(r, {}, "bloq")
	t.is_false(failed["ok"], "publicação impossível relatada: %s" % failed.get("erro"))
	t.eq(r.export_files(), [second["caminho"]] as Array[String], "último relatório íntegro preservado")
	t.is_false(FileAccess.file_exists(partial), "parcial descartado após a falha")
	# C03: memória não medida aparece como indisponível, nunca como zero.
	var summary := Report.summary_text(r, {}, [{"tipo": "metricas", "dados": {"fps": 60.0, "memoria_processo_pico_mb": -1.0}}], 0)
	t.is_true(summary.contains("RAM do processo indisponível"), "RAM indisponível distinta de zero")
	t.is_true(summary.contains("memória estática do Godot indisponível"), "métrica ausente também indisponível")
	r.close()


## Erro do motor DURANTE o execute (C01): só a categoria entra no registro.
class FailingSession:
	extends RefCounted
	var payload_text := ""
	func execute(command):
		push_error("falha ao aplicar " + str(command.payload()))
		return null
	func query(_q):
		return null


func test_engine_error_during_execute_is_not_recorded_as_text(t) -> void:
	var dir := _fresh("erro_execute")
	var h = Harness.create(Vector2i(640, 360))
	var d := Diagnostics.new()
	h.host.add_child(d)
	d.start(dir, null)
	var proxy = d.wrap_session(FailingSession.new())
	var scope: int = ErrorCapture.active.begin_scope()  # push_error esperado
	proxy.execute(Command.create(H.CMD_SET_DRAFT, {"name": SECRET_NAME, "countryId": "country:br"}).value)
	ErrorCapture.active.end_scope(scope)
	var ev := _events(dir)
	t.eq(_of(ev, "erro").size(), 1, "erro do motor durante o execute registrado")
	t.is_false(_of(ev, "erro")[0]["dados"].has("detalhe"), "sem o texto da mensagem")
	t.eq(_of(ev, "comando")[-1]["dados"]["alteracoes"]["countryId"], Privacy.REJECTED, "sem resultado válido: seleção omitida")
	t.is_false(_all_text(dir).contains("Zebra") or _all_text(dir).contains("Kq7319"), "nome ausente de todos os arquivos")
	h.dispose()
	await Harness.tree().process_frame


## A lista fechada de códigos cobre todo reason/field/cause escrito em core/ e ui/.
func test_known_codes_in_sync(t) -> void:
	var re := RegEx.create_from_string("\"(reason|field|cause)\": *\"([A-Za-z0-9_]+)\"")
	var missing: Array = []
	for root in ["res://core", "res://ui"]:
		for path in _gd_files(root):
			for m in re.search_all(FileAccess.get_file_as_string(path)):
				if not Privacy.KNOWN_CODES.has(m.get_string(2)) and not missing.has(m.get_string(2)):
					missing.append(m.get_string(2))
	t.eq(missing, [], "códigos ausentes da lista fechada")
	var tre := RegEx.create_from_string("const (?:CMD|QRY)_[A-Z_]+ *:?= *\"([a-z]+:[a-z_]+)\"")
	for path in _gd_files("res://core"):
		for m in tre.search_all(FileAccess.get_file_as_string(path)):
			t.is_true(Privacy.KNOWN_TYPES.has(m.get_string(1)), "tipo %s na lista fechada" % m.get_string(1))
	var rc := FileAccess.get_file_as_string("res://core/contracts/result.gd")
	for m in RegEx.create_from_string("const [A-Z_]+ := \"([A-Z_]+)\"").search_all(rc):
		t.is_true(Privacy.RESULT_CODES.has(m.get_string(1)), "código de Result %s na lista" % m.get_string(1))
	for l: String in Diagnostics.FIXED_LABELS:
		t.is_true(FileAccess.get_file_as_string("res://preview/tec002_dev006/preview_main.gd").contains("\"%s\"" % l)
				or FileAccess.get_file_as_string("res://preview/tec002_dev006/diagnostics/diag_panel.gd").contains("\"%s\"" % l),
				"rótulo fixo existe na prévia: %s" % l)


static func _gd_files(root: String) -> Array:
	var out := []
	var d := DirAccess.open(root)
	if d == null:
		return out
	for sub in d.get_directories():
		out.append_array(_gd_files(root.path_join(sub)))
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(root.path_join(f))
	return out


func test_no_network_identifiers_or_production_reference(t) -> void:
	var d := DirAccess.open(DIAG_DIR)
	var files: Array = Array(d.get_files()).filter(func(f): return f.ends_with(".gd"))
	t.is_true(files.size() >= 8, "módulos de diagnóstico encontrados")
	for f: String in files:
		var code := Checker.strip_comments(FileAccess.get_file_as_string(DIAG_DIR.path_join(f)))
		for forbidden in ["HTTPRequest", "HTTPClient", "StreamPeerTCP", "StreamPeerTLS", "PacketPeerUDP", "UDPServer", "TCPServer",
				"WebSocket", "ENet", "WebRTC", "http://", "https://", "get_unique_id", "get_environment", "get_cmdline",
				"OS.execute", "create_process", "get_user_data_dir", "get_system_dir"]:
			t.is_false(code.contains(forbidden), "%s não usa %s" % [f, forbidden])
	var share_code := FileAccess.get_file_as_string(DIAG_DIR.path_join("diag_report.gd"))
	t.is_true(share_code.contains("ACTION_SEND") and share_code.contains(".fileprovider"), "compartilhamento manual pelo Android (FileProvider do Godot)")
	var sources := Checker.collect_project_sources()
	for path: String in sources:
		if path.begins_with("res://tests/"):
			continue
		t.is_false((sources[path] as String).contains("tec002_dev006/diagnostics"), "%s não referencia o diagnóstico" % path)
