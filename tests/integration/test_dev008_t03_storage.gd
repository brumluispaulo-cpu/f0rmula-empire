extends RefCounted
## DEV-008 T03 — armazenamento: 5 slots isolados, gerações e rotação de 3
## cópias, falha injetada em CADA operação de uma gravação e de uma exclusão
## (oráculo: o slot carrega exatamente o snapshot antigo ou o novo), disco
## cheio, permissão, recuperação principal/backup1/backup2, todas inválidas,
## incompatível, temporário, ordem global, exclusão que não ressuscita,
## metadados falsos, colisão de carreira e estouro de contador.

const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const Format := preload("res://persistence/saves/save_file_format.gd")
const Result := preload("res://core/contracts/result.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")


func _loads(st, slot: String) -> Variant:
	var r: Result = st.load_slot(slot)
	return r.value["envelope"] if r.is_ok else null


func _files(root: String, slot: int) -> Dictionary:
	var out := {}
	var dir := "%s/slot_%d" % [root, slot]
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			out[f] = SF.read_bytes(dir + "/" + f)
	return out


func _flip(path: String, at: int) -> void:
	var b := SF.read_bytes(path)
	b[at] = b[at] ^ 0xFF
	SF.write_bytes(path, b)


func test_slots_isolation_rotation_and_order(t) -> void:
	var root := SF.new_root()
	var st = SF.store(root)
	t.eq(st.list_slots().map(func(i): return i["state"]), ["empty", "empty", "empty", "empty", "empty"], "cinco slots vazios")
	t.eq(DirAccess.dir_exists_absolute(root + "/slot_1"), false, "listar não cria nada")
	var a := SF.draft_snapshot(1, "A")
	var c := SF.created_snapshot(3)
	for i in 5:
		t.ok(st.write_snapshot("slot:1", a), "gravação %d no slot 1" % i)
	t.ok(st.write_snapshot("slot:3", c), "slot 3")
	var info: Dictionary = st.inspect("slot:1").value
	var gens: Array = info["copies"].map(func(x): return x["generation"])
	gens.sort()
	t.eq(gens, [3, 4, 5], "três cópias: as gerações mais recentes")
	t.eq([info["state"], info["loadGeneration"]], ["ok", 5], "principal = geração 5")
	t.eq(st.inspect("slot:3").value["maxCommit"], 6, "ordem global entre slots")
	t.eq(st.continue_target()["info"]["slot"], "slot:3", "último salvamento pela ordem gravada")
	t.is_true(ExactCompare.equals(_loads(st, "slot:3"), c), "slot 3 exato")
	t.ok(st.delete_slot("slot:1"), "exclui o slot 1")
	t.eq(st.inspect("slot:1").value["state"], "empty", "slot 1 vazio")
	t.is_true(ExactCompare.equals(_loads(st, "slot:3"), c), "slot 3 isolado")
	t.eq(st.continue_target()["info"]["slot"], "slot:3", "ordem preservada")
	for bad in ["slot:0", "slot:6", "slot_1", "../slot:1", "slot:1/../2", ""]:
		t.eq(st.write_snapshot(bad, a).context.get("reason"), "unknown_slot", "ID fora da enumeração: %s" % bad)
	SF.wipe(root)


## Falha em cada operação da gravação: antes do commit o slot carrega o
## antigo; depois, o novo. Nunca perde os dois.
func test_injected_failure_at_every_write_step(t) -> void:
	var old := SF.draft_snapshot(10, "Antigo")
	var new := SF.draft_snapshot(10, "Novo")
	var probe_root := SF.new_root()
	var probe := Faulty.new()
	var pst = SF.store(probe_root, probe)
	for k in 3:
		pst.write_snapshot("slot:1", old)
	var before := probe.log.size()
	pst.write_snapshot("slot:1", new)
	var ops: Array = probe.log.slice(before)
	SF.wipe(probe_root)
	var seen := {}
	var cases := 0
	for i in ops.size():
		var op: String = ops[i]
		seen[op] = int(seen.get(op, 0)) + 1
		var root := SF.new_root()
		var fs := Faulty.new()
		var st = SF.store(root, fs)
		for k in 3:
			st.write_snapshot("slot:1", old)  # três cópias: o alvo é uma cópia existente
		var files_before := _files(root, 1)
		var base := {}
		for k in ["make_dir", "write", "read", "rename", "remove"]:
			base[k] = fs.count(k)
		fs.fail_on = [op, base[op] + seen[op]]
		var r: Result = st.write_snapshot("slot:1", new)
		fs.fail_on = []
		var got: Variant = _loads(st, "slot:1")
		var label := "%s nº %d" % [op, seen[op]]
		t.is_true(ExactCompare.equals(got, old) or ExactCompare.equals(got, new), "%s: carrega o antigo ou o novo" % label)
		if not r.is_ok:
			var committed: bool = r.context.get("reason") == "commit_unverified"
			t.is_true(ExactCompare.equals(got, new if committed else old), "%s: falha (%s) deixa o último commit íntegro" % [label, r.context.get("reason")])
			if not committed:
				t.eq(_files(root, 1), files_before, "%s: nenhuma cópia confirmada foi tocada antes do commit" % label)
		t.is_false(FileAccess.file_exists(SF.file(root, 1, "write.tmp")) and r.is_ok, "%s: sem temporário após sucesso" % label)
		cases += 1
		SF.wipe(root)
	t.is_true(cases >= 8, "todas as operações exercitadas (%d)" % cases)


func test_disk_full_and_permission(t) -> void:
	var root := SF.new_root()
	var fs := Faulty.new()
	var st = SF.store(root, fs)
	var old := SF.draft_snapshot(20, "Antigo")
	st.write_snapshot("slot:2", old)
	var files := _files(root, 2)
	fs.partial_write = true
	fs.fail_on = ["write", fs.count("write") + 1]
	t.eq(st.write_snapshot("slot:2", SF.draft_snapshot(20, "Novo")).context.get("reason"), "write_failed", "disco cheio")
	t.eq(_files(root, 2), files, "nenhum arquivo confirmado mudou (temporário removido)")
	fs.fail_on = []
	fs.deny = ["rename"]
	t.eq(st.write_snapshot("slot:2", SF.draft_snapshot(20, "Novo")).context.get("reason"), "publish_failed", "sem permissão para publicar")
	t.is_true(ExactCompare.equals(_loads(st, "slot:2"), old), "último commit carrega")
	fs.deny = ["make_dir"]
	t.eq(st.write_snapshot("slot:4", old.duplicate(true)).context.get("reason"), "career_in_other_slot", "colisão verificada antes do disco")
	t.eq(st.write_snapshot("slot:4", SF.draft_snapshot(21)).context.get("reason"), "make_dir_failed", "diretório negado")
	SF.wipe(root)


func test_recovery_order_and_reads_do_not_modify(t) -> void:
	var root := SF.new_root()
	var st = SF.store(root)
	var snaps: Array = []
	for i in 3:
		snaps.append(SF.draft_snapshot(30, "G%d" % (i + 1)))
		st.write_snapshot("slot:1", snaps[i])
	var by_gen := {}
	for c: Dictionary in st.inspect("slot:1").value["copies"]:
		by_gen[c["generation"]] = SF.file(root, 1, c["file"])
	_flip(by_gen[3], Format.HEADER_SIZE + 3)
	var files := _files(root, 1)
	var info: Dictionary = st.inspect("slot:1").value
	t.eq([info["state"], info["loadGeneration"], info["reason"]], ["recoverable", 2, "payload_corrupt"], "principal danificada: backup 1")
	var r: Result = st.load_slot("slot:1")
	t.eq([r.is_ok, r.context.get("reason"), r.context.get("generation")], [false, "requires_confirmation", 2], "recuperação exige escolha")
	var rec: Result = st.load_slot("slot:1", 2)
	t.is_true(rec.is_ok and rec.value["recovered"] and ExactCompare.equals(rec.value["envelope"], snaps[1]), "backup 1 carregado com aviso")
	_flip(by_gen[2], 20)  # cabeçalho deste formato danificado (assinatura intacta)
	t.eq([st.inspect("slot:1").value["state"], st.inspect("slot:1").value["loadGeneration"]], ["recoverable", 1], "backup 2")
	t.is_true(ExactCompare.equals(st.load_slot("slot:1", 1).value["envelope"], snaps[0]), "backup 2 exato")
	_flip(by_gen[1], Format.HEADER_SIZE + 1)
	t.eq(st.inspect("slot:1").value["state"], "corrupt", "todas inválidas")
	t.fails(st.load_slot("slot:1", 1), Result.INVALID_STATE, "nada carrega")
	t.eq(st.write_snapshot("slot:1", SF.draft_snapshot(30)).context.get("reason"), "slot_corrupt", "slot corrompido não é sobrescrito")
	files = _files(root, 1)
	st.list_slots()
	st.load_slot("slot:1")
	t.eq(_files(root, 1), files, "leitura e listagem não alteram arquivos")
	SF.wipe(root)


func test_incompatible_temp_duplicates_and_wrong_slot(t) -> void:
	var root := SF.new_root()
	var st = SF.store(root)
	var a := SF.draft_snapshot(40, "A1")
	st.write_snapshot("slot:1", a)
	st.write_snapshot("slot:1", SF.draft_snapshot(40, "A2"))
	var newest := ""
	for c: Dictionary in st.inspect("slot:1").value["copies"]:
		if c["generation"] == 2:
			newest = SF.file(root, 1, c["file"])
	var b := SF.read_bytes(newest)
	b.encode_u16(4, 3)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(b.slice(0, 80))
	var h := ctx.finish()
	for i in 32:
		b[80 + i] = h[i]
	SF.write_bytes(newest, b)
	var info: Dictionary = st.inspect("slot:1").value
	t.eq([info["state"], info["olderValid"], info["loadGeneration"]], ["incompatible", true, 1], "principal incompatível não vira corrupção")
	t.fails(st.load_slot("slot:1"), Result.NOT_IMPLEMENTED, "sem escolha explícita não carrega")
	t.ok(st.load_slot("slot:1", 1), "cópia anterior só por escolha explícita")
	t.eq(st.write_snapshot("slot:1", a).context.get("reason"), "slot_incompatible", "incompatível nunca sobrescrito")
	st.write_snapshot("slot:2", SF.draft_snapshot(41))
	SF.write_bytes(SF.file(root, 2, "write.tmp"), PackedByteArray([1, 2, 3]))
	t.eq(st.inspect("slot:2").value["state"], "ok", "temporário interrompido ignorado")
	t.ok(st.write_snapshot("slot:2", SF.draft_snapshot(41, "B2")), "gravação substitui o temporário")
	t.is_false(FileAccess.file_exists(SF.file(root, 2, "write.tmp")), "temporário publicado")
	var first := SF.read_bytes(SF.file(root, 2, "copy_a.f1s"))
	SF.write_bytes(SF.file(root, 2, "copy_c.f1s"), first)
	t.eq([st.inspect("slot:2").value["state"], st.inspect("slot:2").value["reason"]], ["corrupt", "duplicate_generation"], "geração duplicada")
	DirAccess.make_dir_recursive_absolute(root + "/slot_3")
	SF.write_bytes(SF.file(root, 3, "copy_a.f1s"), first)
	t.eq(st.inspect("slot:3").value["copies"][0]["reason"], "wrong_slot", "cópia de outro slot recusada")
	t.eq(st.inspect("slot:3").value["state"], "corrupt", "metadado falso não vira save válido")
	SF.wipe(root)


func test_delete_transactional_and_no_resurrection(t) -> void:
	var root := SF.new_root()
	var fs := Faulty.new()
	var st = SF.store(root, fs)
	var a := SF.draft_snapshot(50, "Excluir")
	st.write_snapshot("slot:1", a)
	st.write_snapshot("slot:1", a)
	var files := _files(root, 1)
	fs.fail_on = ["rename", fs.count("rename") + 1]
	var r: Result = st.delete_slot("slot:1")
	t.eq([r.is_ok, r.context.get("reason")], [false, "delete_not_committed"], "marcador não publicado: nada excluído")
	t.eq(_files(root, 1), files, "cópias intactas")
	t.is_true(ExactCompare.equals(_loads(st, "slot:1"), a), "slot ainda carrega")
	fs.fail_on = ["remove", fs.count("remove") + 2]
	r = st.delete_slot("slot:1")
	t.eq([r.is_ok, r.context.get("reason"), r.context.get("committed")], [false, "cleanup_incomplete", true], "limpeza interrompida após o commit")
	t.eq(st.inspect("slot:1").value["state"], "deleting", "exclusão pendente: não ressuscita")
	t.eq(st.load_slot("slot:1").context.get("reason"), "deletion_pending", "não carrega")
	t.eq(st.write_snapshot("slot:1", SF.draft_snapshot(51)).context.get("reason"), "deletion_pending", "não aceita dados novos")
	fs.fail_on = []
	t.ok(st.delete_slot("slot:1"), "nova exclusão conclui")
	t.eq([st.inspect("slot:1").value["state"], _files(root, 1)], ["empty", {}], "slot vazio e limpo")
	t.ok(st.write_snapshot("slot:1", SF.draft_snapshot(51)), "slot reutilizável")
	SF.wipe(root)


func test_identity_collisions_and_counter_overflow(t) -> void:
	var root := SF.new_root()
	var st = SF.store(root)
	var a := SF.draft_snapshot(60, "A")
	st.write_snapshot("slot:1", a)
	t.eq(st.write_snapshot("slot:2", a).context.get("reason"), "career_in_other_slot", "mesma carreira em dois slots")
	t.eq(st.write_snapshot("slot:1", SF.draft_snapshot(61)).context.get("reason"), "slot_belongs_to_other_career", "outra carreira não sobrescreve")
	var forged: Dictionary = a.duplicate(true)
	forged["payload"]["confirmedSequence"] = -1
	t.eq(st.write_snapshot("slot:1", forged).context.get("reason"), "invalid_snapshot", "candidato inválido não é gravado")
	var path := ""
	for c: Dictionary in st.inspect("slot:1").value["copies"]:
		path = SF.file(root, 1, c["file"])
	var max_gen: PackedByteArray = Format.encode(1, 9223372036854775807, 1, a).value
	SF.write_bytes(path, max_gen)
	t.eq(st.write_snapshot("slot:1", a).context.get("reason"), "counter_overflow", "estouro de contador falha explicitamente")
	SF.wipe(root)


func test_store_reentrancy(t) -> void:
	var root := SF.new_root()
	var holder := {}
	var inner_results: Array = []
	# O serviço não valida mais o que grava (DEV-026A): a reentrada vem da leitura.
	var snapshot := SF.validated(SF.draft_snapshot(70))
	var index := func() -> Dictionary:
		if holder.has("st") and inner_results.is_empty():
			inner_results.append(holder["st"].write_snapshot("slot:2", snapshot))
		return {}
	var st = SF.Store.new(Faulty.new(), root, SF.Composition.slot_validator(), index)
	holder["st"] = st
	t.ok(st.write_snapshot("slot:1", snapshot), "gravação externa conclui")
	t.eq(inner_results[0].context.get("reason"), "store_busy", "gravação reentrante recusada")
	SF.wipe(root)


## Falha em cada operação da exclusão: ou nada muda (slot carrega igual), ou
## a exclusão está confirmada (pendente ou concluída) — nunca um meio-termo
## que ressuscite cópias.
func test_injected_failure_at_every_delete_step(t) -> void:
	var a := SF.draft_snapshot(80, "Del")
	var probe_root := SF.new_root()
	var probe := Faulty.new()
	var pst = SF.store(probe_root, probe)
	for i in 3:
		pst.write_snapshot("slot:1", a)
	var before := probe.log.size()
	pst.delete_slot("slot:1")
	var ops: Array = probe.log.slice(before)
	SF.wipe(probe_root)
	var seen := {}
	for op: String in ops:
		seen[op] = int(seen.get(op, 0)) + 1
		var root := SF.new_root()
		var fs := Faulty.new()
		var st = SF.store(root, fs)
		for i in 3:
			st.write_snapshot("slot:1", a)
		var files := _files(root, 1)
		fs.fail_on = [op, fs.count(op) + seen[op]]
		var r: Result = st.delete_slot("slot:1")
		fs.fail_on = []
		var state: String = st.inspect("slot:1").value["state"]
		var label := "%s nº %d" % [op, seen[op]]
		if r.is_ok or r.context.get("committed") == true:
			t.is_true(state in ["deleting", "empty"], "%s: exclusão confirmada não ressuscita (%s)" % [label, state])
		else:
			t.eq([state, _files(root, 1)], ["ok", files], "%s: exclusão não confirmada não altera nada" % label)
		t.ok(st.delete_slot("slot:1"), "%s: nova exclusão conclui" % label)
		t.eq(st.inspect("slot:1").value["state"], "empty", "%s: vazio ao fim" % label)
		SF.wipe(root)
