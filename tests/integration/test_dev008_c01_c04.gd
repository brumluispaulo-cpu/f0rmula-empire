extends RefCounted
## DEV-008 — correções da auditoria, rodada 1 (oráculo de bytes).
## C01: qualquer cópia incompatível/desconhecida/grande bloqueia gravação;
##      carreiras misturadas no slot; colisão entre slots na carga.
## C02: Continuar com ordem incerta (cabeçalho, IO, formato) ou empate;
##      gravação com leitura ilegível em outro slot; commit_unverified.
## C03: identidade evitando IDs de todos os slots, slot preenchido entre a
##      escolha e a confirmação, Continuar com alvo que mudou, v1 carregado.
## C04: limites simétricos na codificação, retenção só de metadados,
##      DEFLATE com bytes extras (sem laço infinito).

const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const Format := preload("res://persistence/saves/save_file_format.gd")
const FormatV1 := preload("res://tests/fixtures/saves/format_v1.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")
const Gen := preload("res://ui/composition/career_identity_generator.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const Entropy := preload("res://tests/fixtures/app/scripted_entropy.gd")
const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const Result := preload("res://core/contracts/result.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_snapshots.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")


func _files(root: String, slot: int) -> Dictionary:
	var out := {}
	var dir := "%s/slot_%d" % [root, slot]
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			out[f] = SF.read_bytes(dir + "/" + f)
	return out


func _path_of_gen(st, root: String, slot: int, gen: int) -> String:
	for c: Dictionary in st.inspect("slot:%d" % slot).value["copies"]:
		if c["generation"] == gen:
			return SF.file(root, slot, c["file"])
	return ""


func _rehash(b: PackedByteArray) -> PackedByteArray:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(b.slice(0, 80))
	var h := ctx.finish()
	for i in 32:
		b[80 + i] = h[i]
	return b


func _make_future(path: String) -> void:
	var b := SF.read_bytes(path)
	b.encode_u16(4, 3)
	SF.write_bytes(path, _rehash(b))


func test_c01_any_incompatible_or_unknown_copy_blocks_writing(t) -> void:
	var a := SF.draft_snapshot(1101, "A")
	for case_ in ["old_future", "newest_future", "foreign", "too_large"]:
		var root := SF.new_root()
		var st = SF.store(root)
		for i in 3:
			st.write_snapshot("slot:1", a)
		var victim_gen := 1 if case_ != "newest_future" else 3
		var p := _path_of_gen(st, root, 1, victim_gen)
		match case_:
			"old_future", "newest_future":
				_make_future(p)
			"foreign":
				SF.write_bytes(p, "outro formato qualquer".to_utf8_buffer())
			"too_large":
				var big := PackedByteArray()
				big.resize(Format.MAX_FILE + 1)
				SF.write_bytes(p, big)
		var files := _files(root, 1)
		var info: Dictionary = st.inspect("slot:1").value
		t.eq(info["state"], "incompatible", "%s: slot incompatível" % case_)
		var w: Result = st.write_snapshot("slot:1", a)
		t.is_false(w.is_ok, "%s: gravação recusada (%s)" % [case_, w.context.get("reason")])
		t.eq(_files(root, 1), files, "%s: bytes intactos" % case_)
		var l: Result = st.load_slot("slot:1")
		t.is_false(l.is_ok, "%s: carga só por escolha explícita" % case_)
		if info["olderValid"]:
			t.ok(st.load_slot("slot:1", info["loadGeneration"]), "%s: cópia compatível por escolha" % case_)
		t.eq(_files(root, 1), files, "%s: leitura não altera bytes" % case_)
		SF.wipe(root)


func test_c01_mixed_careers_and_cross_slot_collision(t) -> void:
	var root := SF.new_root()
	var st = SF.store(root)
	st.write_snapshot("slot:1", SF.draft_snapshot(1201, "A"))
	st.write_snapshot("slot:2", SF.draft_snapshot(1202, "B"))
	var b_bytes := SF.read_bytes(SF.file(root, 2, "copy_a.f1s"))
	var forged: PackedByteArray = Format.encode(1, 2, 3, SF.draft_snapshot(1202, "B")).value
	SF.write_bytes(SF.file(root, 1, "copy_b.f1s"), forged)
	var files := _files(root, 1)
	t.eq([st.inspect("slot:1").value["state"], st.inspect("slot:1").value["reason"]], ["corrupt", "mixed_careers"], "históricos misturados não carregam")
	var wm: Result = st.write_snapshot("slot:1", SF.draft_snapshot(1201, "A"))
	t.is_true(not wm.is_ok and wm.context.get("reason") in ["slot_corrupt", "slot_mixed_careers"], "nem gravam (%s)" % wm.context.get("reason"))
	t.eq(_files(root, 1), files, "bytes intactos")
	SF.write_bytes(SF.file(root, 1, "copy_b.f1s"), PackedByteArray())
	DirAccess.remove_absolute(SF.file(root, 1, "copy_b.f1s"))
	var copy: PackedByteArray = Format.encode(3, 1, 9, SF.draft_snapshot(1202, "B")).value
	DirAccess.make_dir_recursive_absolute(root + "/slot_3")
	SF.write_bytes(SF.file(root, 3, "copy_a.f1s"), copy)
	t.eq(st.load_slot("slot:3").context.get("reason"), "career_in_two_slots", "mesma carreira em dois slots: carga só por escolha (DEV-026A §4.8)")
	t.eq(SF.read_bytes(SF.file(root, 2, "copy_a.f1s")), b_bytes, "slot original intacto")
	SF.wipe(root)


func test_c02_uncertain_order_and_ties(t) -> void:
	var root := SF.new_root()
	var fs := Faulty.new()
	var st = SF.store(root, fs)
	st.write_snapshot("slot:1", SF.draft_snapshot(1301, "Velho"))
	st.write_snapshot("slot:2", SF.draft_snapshot(1302, "Novo"))
	t.eq(st.continue_target()["info"]["slot"], "slot:2", "ordem conhecida: slot 2")
	var p2 := SF.file(root, 2, "copy_a.f1s")
	var good := SF.read_bytes(p2)
	var bad := good.duplicate()
	bad[20] = bad[20] ^ 0xFF
	SF.write_bytes(p2, bad)
	var tgt: Dictionary = st.continue_target()
	t.eq([tgt["state"], tgt["reason"]], ["uncertain", "order_unknown"], "cabeçalho danificado em outro slot: sem escolha silenciosa")
	SF.write_bytes(p2, good)
	fs.deny = ["read"]
	t.eq(st.continue_target()["state"], "uncertain", "leitura falhando: incerto")
	fs.deny = []
	var tie: PackedByteArray = Format.encode(3, 1, 2, SF.draft_snapshot(1303, "Empate")).value
	DirAccess.make_dir_recursive_absolute(root + "/slot_3")
	SF.write_bytes(SF.file(root, 3, "copy_a.f1s"), tie)
	t.eq([st.continue_target()["state"], st.continue_target()["reason"]], ["uncertain", "order_tie"], "empate de commit: escolha explícita")
	DirAccess.remove_absolute(SF.file(root, 3, "copy_a.f1s"))
	fs.fail_on = ["read", fs.count("read") + 2]
	var before := _files(root, 1)
	var w: Result = st.write_snapshot("slot:1", SF.draft_snapshot(1301, "Velho 2"))
	t.eq(w.context.get("reason"), "order_uncertain", "cópia ilegível em outro slot: não grava ordem que pode repetir")
	t.eq(_files(root, 1), before, "nada gravado")
	fs.fail_on = []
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


func test_c02_commit_unverified_is_reconciled(t) -> void:
	var reads := _reads_of_second_save(1401)
	for case_ in ["reconciled", "still_indeterminate"]:
		var root := SF.new_root()
		var fs := Faulty.new()
		var st = SF.store(root, fs)
		var co := Coordinator.new(st)
		var s = SF.session(1401)
		co.bind_new("slot:1")
		t.ok(co.save(s), "%s: primeiro salvamento" % case_)
		F.set_draft(s, {"name": "Depois"})
		var verify_read := fs.count("read") + reads
		if case_ == "reconciled":
			fs.fail_on = ["read", verify_read]  # só a releitura pós-rename falha
		else:
			fs.fail_from = ["read", verify_read]  # a mídia para de responder
		var renames := fs.count("rename")
		var r: Result = co.save(s)
		fs.fail_on = []
		fs.fail_from = []
		t.eq(fs.count("rename"), renames + 1, "%s: o rename (commit) aconteceu" % case_)
		var published: Dictionary = st.load_slot("slot:1").value["envelope"]
		t.is_true(ExactCompare.equals(published, s.capture_snapshot().value), "%s: o novo save está publicado" % case_)
		if case_ == "reconciled":
			t.ok(r, "releitura do slot confirma o commit")
			t.is_false(co.indeterminate or co.is_dirty(s), "reconciliado: limpo")
		else:
			t.eq([r.is_ok, r.context.get("reason")], [false, "commit_unverified"], "sem releitura possível: indeterminado")
			t.is_true(co.indeterminate and co.is_dirty(s), "indeterminado não vira 'salvo' nem 'preservado'")
			t.ok(co.save(s), "nova tentativa com a mídia de volta")
			t.is_false(co.indeterminate, "nova gravação resolve o estado")
		SF.wipe(root)
	# Falha antes do commit não é indeterminada.
	var root2 := SF.new_root()
	var fs2 := Faulty.new()
	var co2 := Coordinator.new(SF.store(root2, fs2))
	var s2 = SF.session(1402)
	co2.bind_new("slot:1")
	co2.save(s2)
	F.set_draft(s2, {"name": "Sem leitura"})
	fs2.deny = ["read"]
	var writes := fs2.count("rename")
	var r2: Result = co2.save(s2)
	fs2.deny = []
	t.is_false(r2.is_ok, "sem leitura nada é confirmado")
	t.eq(fs2.count("rename"), writes, "recusa antes do commit")
	t.is_false(co2.indeterminate, "falha antes do commit não é indeterminada")
	SF.wipe(root2)


func test_c02_indeterminate_status_never_claims_not_published(t) -> void:
	var co := Coordinator.new(SF.store(SF.new_root()))
	var s = SF.session(1501)
	co.bind_new("slot:1")
	co.indeterminate = true
	co.last_error = "commit_unverified"
	var st: Dictionary = co.status(s)
	t.is_true(st["text"].contains("Não foi possível confirmar se o último salvamento foi gravado"), "estado indeterminado explícito")
	t.is_false(st["text"].contains("preservado"), "não promete que o novo save não foi publicado")
	t.is_true(co.is_dirty(s), "segue contando como não confirmado (pede confirmação ao sair)")


func test_c03_identity_avoids_all_slots_and_late_confirmation(t) -> void:
	var root := SF.new_root()
	var st = SF.store(root)
	st.write_snapshot("slot:3", SF.draft_snapshot(0x11, "Ocupa o ID"))
	var taken := "career:" + "%032x" % 0x11
	t.is_true(st.known_career_ids().has(taken), "IDs conhecidos dos slots")
	var src = Entropy.for_careers(3)
	var o: Array = await Fx.open(Vector2i(1280, 720), Fx.Tokens.Profile.NORMAL, src, SF.store(root))
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await fx.menu_press(h, "new")
	var gen := Gen.generate(Entropy.new([("%032x" % 0x11).hex_decode(), Entropy.id_block(0x33), Entropy.u32(5)]), [taken])
	t.eq(gen.value["careerId"], "career:" + "33".repeat(16), "gerador evita ID de qualquer slot")
	st.write_snapshot("slot:1", SF.draft_snapshot(0x44, "Chegou depois"))
	app.screen.buttons["use|slot:1"].activated.emit()
	await h.settle(3)
	t.eq([app.current_route_id(), app.session, fx.compose_calls.size()], ["slots", null, 0], "slot preenchido entre escolha e confirmação: recusa")
	t.is_true(app.screen.error_badge.visible and app.screen.error_badge.text.contains("deixou de estar vazio"), "motivo visível")
	t.is_false(app.screen.buttons.has("use|slot:1"), "cartões atualizados")
	# Caminho com diálogo: sessão com alterações, slot preenchido antes de confirmar.
	app.screen.buttons["use|slot:2"].activated.emit()
	await h.settle(3)
	var session = app.session
	F.set_draft(session, {"name": "Não salva"})
	app.navigate(Router.Route.MAIN_MENU)
	await h.settle(2)
	await fx.menu_press(h, "new")
	app.screen.buttons["use|slot:4"].activated.emit()
	await h.settle(3)
	t.is_true(app.dialog.is_open(), "alterações não salvas: confirmação")
	st.write_snapshot("slot:4", SF.draft_snapshot(0x55, "Chegou no meio"))
	var calls: int = fx.compose_calls.size()
	app.dialog.confirm_button.activated.emit()
	await h.settle(4)
	t.is_true(app.session == session and fx.compose_calls.size() == calls, "confirmação tardia recusada: sessão preservada")
	t.is_true(app.screen.error_badge.visible and app.screen.error_badge.text.contains("deixou de estar vazio"), "motivo visível após o diálogo")
	t.eq(F.state(app.session)["draft"]["name"], "Não salva", "progresso em memória intacto")
	h.dispose()
	SF.wipe(root)


func test_c03_continue_target_changed_and_v1_loaded(t) -> void:
	var root := SF.new_root()
	var st = SF.store(root)
	var v1 := Legacy.as_v1(SF.draft_snapshot(1601, "Legado"))
	DirAccess.make_dir_recursive_absolute(root + "/slot_2")
	var v1_bytes: PackedByteArray = FormatV1.encode(2, 1, 1, v1).value
	SF.write_bytes(SF.file(root, 2, "copy_a.f1s"), v1_bytes)
	var o: Array = await Fx.open(Vector2i(1280, 720), Fx.Tokens.Profile.NORMAL, null, SF.store(root))
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	t.is_true(app.screen.is_enabled("continue"), "v1 válido: Continuar")
	var p := SF.file(root, 2, "copy_a.f1s")
	var bad := v1_bytes.duplicate()
	bad[bad.size() - 1] = bad[bad.size() - 1] ^ 0xFF
	SF.write_bytes(p, bad)
	await fx.menu_press(h, "continue")
	t.eq([app.current_route_id(), app.session], ["main_menu", null], "alvo mudou: nada carregado")
	t.is_true(app.screen.error_badge.visible and not app.screen.is_enabled("continue"), "erro visível e menu atualizado")
	SF.write_bytes(p, v1_bytes)
	app.career.refresh_menu()
	await h.settle(2)
	await fx.menu_press(h, "continue")
	t.eq(app.current_route_id(), "team_creation", "v1 carregado")
	t.is_true(app.saves.migrated and not app.saves.is_dirty(app.session), "migração só em memória, sem contar como alteração")
	t.is_true(app.screen.save_status_label.text.contains("versão anterior carregada"), "estado da migração explícito")
	t.eq(SF.read_bytes(p), v1_bytes, "nada gravado automaticamente")
	app.screen.save_button.activated.emit()
	await h.settle(2)
	t.is_false(app.saves.migrated, "salvar grava no formato atual")
	t.eq(st.load_slot("slot:2").value["envelope"]["schemaVersion"], 6, "nova cópia v6; a v1 segue como backup")
	h.dispose()
	SF.wipe(root)


func test_c04_symmetric_limits_retention_and_deflate_tail(t) -> void:
	var wide: Array = []
	wide.resize(Codec.MAX_NODES)
	t.eq(Codec.encode(wide).context.get("reason"), "too_many_nodes", "contêiner acima do orçamento recusado antes de percorrer")
	var many: Array = []
	for i in 300:
		many.append("x".repeat(Codec.MAX_STRING_BYTES - 16))
	t.eq(Codec.encode(many).context.get("reason"), "too_large", "tamanho acumulado limitado antes de crescer o buffer")
	var moderate: Array = []
	for i in 20000:
		moderate.append({"i": i, "s": "v%d" % i})
	var e := Codec.encode(moderate)
	t.is_true(e.is_ok and Codec.decode(e.value).is_ok, "fixture moderada (60 mil nós) dentro dos limites")
	var root := SF.new_root()
	var st = SF.store(root)
	for i in 3:
		st.write_snapshot("slot:1", SF.created_snapshot(1701))
	var scan: Dictionary = st._scan(1)
	var keys := {}
	for c: Dictionary in scan["copies"]:
		for k in c:
			keys[k] = true
	t.is_false(keys.has("envelope") or keys.has("validated"), "varredura retém só metadados: %s" % [keys.keys()])
	t.is_false(scan["load"].has("envelope"), "candidata também só metadados até ser relida")
	var good: PackedByteArray = Format.encode(4, 1, 1, SF.draft_snapshot(1702)).value
	var tail := good + PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8])
	tail.encode_s64(40, tail.size() - Format.HEADER_SIZE)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(tail.slice(Format.HEADER_SIZE))
	var h := ctx.finish()
	for i in 32:
		tail[48 + i] = h[i]
	var d := Format.decode(_rehash(tail), 4)
	t.eq(d["kind"], "ok", "bytes inertes após o fim do DEFLATE: aceitos sem laço infinito (limitação documentada)")
	SF.wipe(root)
