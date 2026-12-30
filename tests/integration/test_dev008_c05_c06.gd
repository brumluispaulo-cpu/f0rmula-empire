extends RefCounted
## DEV-008 — correções da auditoria, rodada 2.
## C05: listagem devolve DTO compacto (sem sessões retidas); falha na
##      releitura da candidata entre a varredura e o resumo nunca aparece
##      como slot válido, e o menu não quebra; recuperação na leitura seguinte.
## C06: estado indeterminado persiste até prova (reconciliação ou gravação
##      confirmada), inclusive após falha posterior antes do commit; erros de
##      identidade/composição aparecem na tela de slots, com a sessão intacta.

const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const Entropy := preload("res://tests/fixtures/app/scripted_entropy.gd")
const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const Result := preload("res://core/contracts/result.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")


## Verdadeiro se `v` só contém valores primitivos (nenhum Object).
func _plain(v: Variant) -> bool:
	match typeof(v):
		TYPE_OBJECT:
			return false
		TYPE_ARRAY:
			return (v as Array).all(func(x: Variant) -> bool: return _plain(x))
		TYPE_DICTIONARY:
			for k in v:
				if not _plain(k) or not _plain(v[k]):
					return false
	return true


func test_c05_listing_is_compact_dto_without_sessions(t) -> void:
	var root := SF.new_root()
	var st = SF.store(root)
	for i in 5:
		var snap: Dictionary = SF.created_snapshot(2100 + i) if i % 2 == 0 else SF.draft_snapshot(2100 + i, "Rascunho %d" % i)
		st.write_snapshot("slot:%d" % (i + 1), snap)
	var objects_before := Performance.get_monitor(Performance.OBJECT_COUNT)
	var listed: Array = st.list_slots()
	var retained := Performance.get_monitor(Performance.OBJECT_COUNT) - objects_before
	t.is_true(_plain(listed), "listagem só com valores primitivos (nenhuma sessão retida)")
	t.is_true(retained <= 0, "nenhum objeto retido após listar cinco slots cheios (delta %d)" % retained)
	t.is_false(listed.any(func(i: Dictionary) -> bool: return i.has("validated") or i.has("envelope")), "sem sessão nem envelope no DTO")
	t.eq(listed[1]["summary"]["name"], "Rascunho 1", "resumo compacto do rascunho")
	t.eq(listed[0]["summary"]["phase"], "team_created", "resumo da equipe criada")
	var size := var_to_bytes(listed).size()
	t.is_true(size < 8192, "cinco DTOs ocupam %d bytes serializados" % size)
	var co := Coordinator.new(st)
	var cards: Dictionary = co.slot_cards("load", null)
	t.is_true(_plain(cards), "cartões só com valores primitivos")
	t.is_false((cards["cards"] as Array).any(func(c: Dictionary) -> bool: return c.has("info")), "cartões não carregam o DTO bruto")
	t.eq(cards["cards"][1]["lines"][0], "Rascunho 1", "nome no cartão a partir do resumo")
	t.eq(Coordinator.summary_lines(null), [], "resumo ausente: nenhuma linha, sem erro")
	t.eq(Coordinator.summary_lines({}), [], "resumo vazio: nenhuma linha")
	SF.wipe(root)


func test_c05_reread_failure_is_explicit_and_recovers(t) -> void:
	var root := SF.new_root()
	var fs := Faulty.new()
	var st = SF.store(root, fs)
	st.write_snapshot("slot:1", SF.draft_snapshot(2201, "Único"))
	var bytes := SF.read_bytes(SF.file(root, 1, "copy_a.f1s"))
	fs.fail_on = ["read", fs.count("read") + 2]  # 1ª: varredura; 2ª: releitura da candidata
	var info: Dictionary = st.inspect("slot:1").value
	fs.fail_on = []
	t.eq([info["state"], info["loadGeneration"], info["summary"], info["olderValid"]], ["io_error", 0, {}, false],
			"releitura falhou: slot não aparece como válido nem oferece geração")
	t.eq(SF.read_bytes(SF.file(root, 1, "copy_a.f1s")), bytes, "nada alterado")
	t.eq(st.inspect("slot:1").value["state"], "ok", "leitura seguinte recupera")
	# Menu: a mesma falha durante a listagem do Continuar não quebra a tela.
	var o: Array = await Fx.open(Vector2i(1280, 720), Fx.Tokens.Profile.NORMAL, null, SF.store(root, fs))
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	t.is_true(app.screen.is_enabled("continue"), "Continuar disponível")
	fs.fail_on = ["read", fs.count("read") + 2]
	app.career.refresh_menu()
	await h.settle(2)
	fs.fail_on = []
	t.eq(app.current_route_id(), "main_menu", "menu sem erro de execução")
	t.is_false(app.screen.is_enabled("continue"), "slot com releitura falha: Continuar indisponível")
	t.is_true(app.screen._reason("continue").contains("slot 1"), "motivo explícito: %s" % app.screen._reason("continue"))
	app.career.refresh_menu()
	await h.settle(2)
	await fx.menu_press(h, "continue")
	t.eq([app.current_route_id(), F.state(app.session)["draft"]["name"]], ["team_creation", "Único"], "recuperação: carrega")
	h.dispose()
	SF.wipe(root)


## Leituras de uma gravação idêntica: a última é a releitura pós-rename.
func _reads_of_second_save(seed_value: int) -> int:
	var root := SF.new_root()
	var fs := Faulty.new()
	var co := Coordinator.new(SF.store(root, fs))
	var s = SF.session(seed_value)
	co.bind_new("slot:1")
	co.save(s)
	F.set_draft(s, {"name": "Depois"})
	var before := fs.count("read")
	co.save(s)
	SF.wipe(root)
	return fs.count("read") - before


func test_c06_indeterminate_survives_later_precommit_failure(t) -> void:
	var reads := _reads_of_second_save(2301)
	var root := SF.new_root()
	var fs := Faulty.new()
	var st = SF.store(root, fs)
	var co := Coordinator.new(st)
	var s = SF.session(2301)
	co.bind_new("slot:1")
	t.ok(co.save(s), "primeiro salvamento")
	F.set_draft(s, {"name": "Depois"})
	var published: Dictionary = s.capture_snapshot().value
	fs.fail_from = ["read", fs.count("read") + reads]  # rename feito, mídia deixa de ler
	var renames := fs.count("rename")
	t.eq(co.save(s).context.get("reason"), "commit_unverified", "1ª: indeterminado")
	t.eq(fs.count("rename"), renames + 1, "o commit aconteceu")
	var r2: Result = co.save(s)  # mídia ainda falhando: recusa antes do commit
	t.is_false(r2.is_ok or r2.context.get("indeterminate") == true, "2ª: falha antes do commit (%s)" % r2.context.get("reason"))
	t.eq(fs.count("rename"), renames + 1, "nada novo publicado")
	t.is_true(co.indeterminate, "a incerteza anterior não some com a falha seguinte")
	t.is_true(co.status(s)["text"].contains("Não foi possível confirmar"), "estado continua indeterminado")
	t.is_false(co.status(s)["text"].contains("preservado"), "não afirma save preservado")
	t.is_true(co.is_dirty(s), "sair ou trocar de carreira ainda pede confirmação")
	var b := co.binding()
	co.bind_new("slot:9")
	co.restore_binding(b)
	t.is_true(co.indeterminate, "vínculo restaurado mantém a incerteza")
	# Mídia volta; nova tentativa falha antes do commit por outro motivo, mas
	# a reconciliação prévia comprova o commit anterior.
	fs.fail_from = []
	fs.deny = ["write"]
	var r3: Result = co.save(s)
	fs.deny = []
	t.is_false(r3.is_ok, "3ª: escrita negada")
	t.is_false(co.indeterminate, "reconciliação comprovou a gravação incerta")
	t.is_true(ExactCompare.equals(co.saved.envelope(), published) and not co.is_dirty(s), "referência = o que está no disco")
	t.eq(st.load_slot("slot:1").value["envelope"]["payload"]["state"]["draft"]["name"], "Depois", "disco confere")
	F.set_draft(s, {"name": "Final"})
	t.ok(co.save(s), "recuperação: nova gravação")
	t.is_false(co.indeterminate or co.is_dirty(s), "limpo")
	SF.wipe(root)


func test_c06_unproven_commit_stays_indeterminate(t) -> void:
	var reads := _reads_of_second_save(2401)
	var root := SF.new_root()
	var fs := Faulty.new()
	var st = SF.store(root, fs)
	var co := Coordinator.new(st)
	var s = SF.session(2401)
	co.bind_new("slot:1")
	co.save(s)
	F.set_draft(s, {"name": "Talvez"})
	fs.fail_from = ["read", fs.count("read") + reads]
	co.save(s)
	fs.fail_from = []
	# Outra cópia sobrescreve o slot por fora: a gravação incerta não pode ser provada.
	var other: Dictionary = st.load_slot("slot:1").value
	t.is_true(co.indeterminate, "indeterminado")
	SF.write_bytes(SF.file(root, 1, "copy_b.f1s"), PackedByteArray([1, 2, 3]))
	fs.deny = ["write"]
	co.save(s)
	fs.deny = []
	t.is_true(co.indeterminate, "sem prova (slot divergente), a incerteza continua")
	t.is_true(other.has("envelope"), "fixture: slot legível antes da divergência")
	SF.wipe(root)


func test_c06_identity_and_compose_errors_show_on_slots(t) -> void:
	var root := SF.new_root()
	var o: Array = await Fx.open(Vector2i(1280, 720), Fx.Tokens.Profile.NORMAL, Entropy.for_careers(1), SF.store(root))
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await fx.menu_press(h, "new")
	app.screen.buttons["use|slot:1"].activated.emit()
	await h.settle(3)
	var session = app.session
	F.set_draft(session, {"name": "Em memória"})
	app.navigate(Router.Route.MAIN_MENU)
	await h.settle(2)
	await fx.menu_press(h, "new")
	app.screen.buttons["use|slot:2"].activated.emit()
	await h.settle(3)
	app.dialog.confirm_button.activated.emit()  # descarta, mas a entropia acabou
	await h.settle(4)
	t.eq([app.current_route_id(), app.session], ["slots", session], "falha de identidade: rota e sessão preservadas")
	t.is_true(app.screen.error_badge.visible and app.screen.error_badge.text.contains("Não foi possível concluir"), "erro visível na tela de slots: %s" % app.screen.error_badge.text)
	fx.entropy.chunks = Entropy.for_careers(1).chunks
	fx.fail_compose = true
	app.screen.buttons["use|slot:2"].activated.emit()
	await h.settle(3)
	app.dialog.confirm_button.activated.emit()
	await h.settle(4)
	t.eq([app.current_route_id(), app.session], ["slots", session], "falha de composição: rota e sessão preservadas")
	t.is_true(app.screen.error_badge.visible, "erro de composição visível")
	t.eq(F.state(app.session)["draft"]["name"], "Em memória", "progresso intacto")
	h.dispose()
	SF.wipe(root)
