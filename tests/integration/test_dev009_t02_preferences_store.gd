extends RefCounted
## DEV-009 T02 — arquivo de preferências: padrões, validação estrita,
## persistência e reinício, corrupção e versão desconhecida preservadas,
## falhas injetadas em cada operação crítica, temporários e isolamento total
## dos saves de carreira (oráculo de bytes dos cinco slots).

const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const Store := preload("res://persistence/preferences/preferences_store.gd")
const SlotStore := preload("res://persistence/saves/local_slot_store.gd")
const Prefs := preload("res://core/contracts/preferences.gd")
const Result := preload("res://core/contracts/result.gd")

const CANONICAL := "{\n\t\"preferences\": {\n\t\t\"language\": \"en\",\n\t\t\"maxFps\": 60,\n\t\t\"textSize\": \"large\",\n\t\t\"volumeAlerts\": 0,\n\t\t\"volumeEngines\": 50,\n\t\t\"volumeInterface\": 100\n\t},\n\t\"schemaVersion\": 1\n}\n"


static func custom() -> Dictionary:
	return {"language": "en", "textSize": "large", "maxFps": 60, "volumeEngines": 50, "volumeInterface": 100, "volumeAlerts": 0}


func _files(dir: String) -> Dictionary:
	var out := {}
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			out[f] = SF.read_bytes(dir.path_join(f))
	return out


func _career_files(root: String) -> Dictionary:
	var out := {}
	for i in 5:
		out[i] = _files("%s/slot_%d" % [root, i + 1])
	return out


func test_defaults_roundtrip_canonical_and_restart(t) -> void:
	var root := SF.new_root()
	var dir := root + "/preferences"
	var st := Store.new(Faulty.new(), dir)
	var first: Dictionary = st.load_prefs()
	t.eq([first["state"], first["prefs"]], ["missing", Prefs.defaults()], "sem arquivo: padrões")
	t.is_false(DirAccess.dir_exists_absolute(dir), "ler não cria pasta nem arquivo")
	t.eq(Prefs.defaults(), {"language": "pt_BR", "textSize": "normal", "maxFps": 30, "volumeEngines": 100,
			"volumeInterface": 100, "volumeAlerts": 100}, "padrões da especificação")
	t.ok(st.save_prefs(custom()), "grava")
	t.eq(SF.read_bytes(dir + "/settings.json").get_string_from_ascii(), CANONICAL, "JSON canônico exato (inteiros sem fração)")
	var again := Store.new(Faulty.new(), dir)  # reinício do aplicativo
	var r: Dictionary = again.load_prefs()
	t.eq([r["state"], r["prefs"]], ["ok", custom()], "reinício: mesmos valores")
	t.eq(typeof(r["prefs"]["maxFps"]), TYPE_INT, "inteiro exato")
	t.ok(again.save_prefs(Prefs.defaults()), "segunda gravação")
	t.eq(Store.decode(SF.read_bytes(dir + "/settings.prev.json"))["prefs"], custom(), "anterior válido preservado")
	t.is_false(FileAccess.file_exists(dir + "/settings.tmp"), "sem temporário")
	SF.wipe(root)


func test_strict_validation_refuses_without_writing(t) -> void:
	var root := SF.new_root()
	var dir := root + "/preferences"
	var st := Store.new(Faulty.new(), dir)
	var bad := [
		["maxFps", 45], ["maxFps", 30.0], ["maxFps", "30"], ["volumeEngines", 101], ["volumeAlerts", -1],
		["volumeInterface", 50.5], ["language", "fr"], ["language", &"en"], ["textSize", "huge"], ["textSize", null],
	]
	for b in bad:
		var p := Prefs.defaults()
		p[b[0]] = b[1]
		var r: Result = st.save_prefs(p)
		t.eq([r.is_ok, r.context.get("field")], [false, b[0]], "recusa %s = %s" % [b[0], b[1]])
	var extra := Prefs.defaults()
	extra["theme"] = "dark"
	t.eq(st.save_prefs(extra).context.get("reason"), "unknown_key", "chave desconhecida recusada")
	var missing := Prefs.defaults()
	missing.erase("volumeAlerts")
	t.eq(st.save_prefs(missing).context.get("reason"), "missing_key", "chave ausente recusada")
	t.is_false(DirAccess.dir_exists_absolute(dir), "nada gravado")
	SF.wipe(root)


func test_strict_decode_corruption_and_unknown_version(t) -> void:
	var good := CANONICAL
	var cases := {
		"duplicada": good.replace("\"maxFps\": 60,", "\"maxFps\": 60,\n\t\t\"maxFps\": 30,"),
		"vírgula sobrando": good.replace("\"volumeInterface\": 100\n", "\"volumeInterface\": 100,\n"),
		"float": good.replace("\"maxFps\": 60", "\"maxFps\": 60.0"),
		"expoente": good.replace("\"volumeInterface\": 100", "\"volumeInterface\": 1e2"),
		"espaços": good.replace("\t", "  "),
		"chave extra": good.replace("\"volumeInterface\": 100\n", "\"volumeInterface\": 100,\n\t\t\"zzz\": 1\n"),
		"vazio": "",
		"não JSON": "language=en\n",
		"valor fora": good.replace("\"volumeEngines\": 50", "\"volumeEngines\": 500"),
		"sem versão": good.replace(",\n\t\"schemaVersion\": 1", ""),
		"versão texto": good.replace("\"schemaVersion\": 1", "\"schemaVersion\": \"1\""),
	}
	for label: String in cases:
		t.eq(Store.decode((cases[label] as String).to_utf8_buffer())["kind"], "corrupt", "corrompido: %s" % label)
	var nul := good.to_ascii_buffer()
	nul[10] = 0
	t.eq(Store.decode(nul)["reason"], "not_ascii", "NUL recusado antes do parser")
	var accented := good.replace("\"en\"", "\"é\"").to_utf8_buffer()
	t.eq(Store.decode(accented)["reason"], "not_ascii", "não ASCII recusado")
	var big := PackedByteArray()
	big.resize(Store.MAX_BYTES + 1)
	big.fill(0x20)
	t.eq(Store.decode(big)["reason"], "size", "limite de tamanho")
	var future := good.replace("\"schemaVersion\": 1", "\"schemaVersion\": 2").to_ascii_buffer()
	t.eq(Store.decode(future)["kind"], "unknown_version", "versão desconhecida")
	t.eq(Store.decode(good.to_ascii_buffer())["kind"], "ok", "controle positivo")


func test_corrupt_and_unknown_files_are_preserved(t) -> void:
	for kind in ["corrupt", "unknown_version", "recovered"]:
		var root := SF.new_root()
		var dir := root + "/preferences"
		var st := Store.new(Faulty.new(), dir)
		if kind == "recovered":
			st.save_prefs(custom())
			st.save_prefs(Prefs.defaults())  # anterior = custom
		DirAccess.make_dir_recursive_absolute(dir)
		var odd := (CANONICAL.replace("\"schemaVersion\": 1", "\"schemaVersion\": 7") if kind == "unknown_version" else "{lixo").to_ascii_buffer()
		SF.write_bytes(dir + "/settings.json", odd)
		var before := _files(dir)
		var r: Dictionary = st.load_prefs()
		t.eq(r["state"], kind, "%s: estado" % kind)
		t.eq(r["prefs"], custom() if kind == "recovered" else Prefs.defaults(), "%s: valores efetivos" % kind)
		t.eq(_files(dir), before, "%s: leitura não altera nada" % kind)
		var refused: Result = st.save_prefs(Prefs.defaults())
		t.eq([refused.is_ok, refused.context.get("reason")], [false, "invalid_file_present"], "%s: não substitui sem confirmação" % kind)
		t.eq(_files(dir), before, "%s: bytes intactos após a recusa" % kind)
		t.ok(st.save_prefs(Prefs.defaults(), true), "%s: com confirmação explícita grava" % kind)
		t.eq(SF.read_bytes(dir + "/settings.rejected.json"), odd, "%s: arquivo antigo guardado, não apagado" % kind)
		t.eq(st.load_prefs()["state"], "ok", "%s: arquivo novo válido" % kind)
		SF.wipe(root)


func test_injected_failures_precommit_and_indeterminate(t) -> void:
	# Gravação com atual válido e sem anterior (C01): leituras = atual (1),
	# temporário (2), atual em bytes para a cópia (3), conferência da cópia
	# (4), conferência final (5); escritas = temporário (1), cópia (2);
	# renames = cópia -> anterior (1), temporário -> atual [COMMIT] (2).
	var cases := [
		["make_dir", 1, "dir_unavailable", false],
		["write", 1, "write_failed", false],
		["read", 1, "current_unreadable", false],
		["read", 2, "verify_failed", false],
		["read", 3, "current_unreadable", false],
		["write", 2, "backup_failed", false],
		["read", 4, "backup_failed", false],
		["rename", 1, "backup_failed", false],
		["rename", 2, "commit_failed", false],
		["read", 5, "commit_unverified", true],
	]
	for c in cases:
		var root := SF.new_root()
		var dir := root + "/preferences"
		var fs := Faulty.new()
		var st := Store.new(fs, dir)
		st.save_prefs(Prefs.defaults())
		var base := {"make_dir": fs.count("make_dir"), "write": fs.count("write"), "read": fs.count("read"), "rename": fs.count("rename")}
		fs.fail_on = [c[0], base[c[0]] + c[1]]
		fs.partial_write = c[0] == "write"
		var r: Result = st.save_prefs(custom())
		fs.fail_on = []
		var label := "%s nº %d" % [c[0], c[1]]
		t.eq([r.is_ok, r.context.get("reason"), r.context.get("indeterminate")], [false, c[2], c[3]], "%s: %s" % [label, c[2]])
		t.is_false(FileAccess.file_exists(dir + "/settings.tmp") or FileAccess.file_exists(dir + "/settings.prev.tmp"),
				"%s: temporários removidos" % label)
		if not c[3]:
			t.eq(Store.decode(SF.read_bytes(dir + "/settings.json"))["prefs"], Prefs.defaults(), "%s: atual intacto no lugar" % label)
		var after: Dictionary = Store.new(Faulty.new(), dir).load_prefs()
		if c[3]:
			t.eq(after["prefs"], custom(), "%s: releitura resolve (novo publicado)" % label)
		else:
			t.eq(after["prefs"], Prefs.defaults(), "%s: valem as anteriores" % label)
			t.eq(after["state"], "ok", "%s: estado ok (o atual nunca sai do lugar)" % label)
		SF.wipe(root)


func test_leftover_temp_ignored_and_replaced(t) -> void:
	var root := SF.new_root()
	var dir := root + "/preferences"
	DirAccess.make_dir_recursive_absolute(dir)
	SF.write_bytes(dir + "/settings.tmp", "resto de gravação interrompida".to_utf8_buffer())
	var st := Store.new(Faulty.new(), dir)
	t.eq(st.load_prefs()["state"], "missing", "temporário ignorado na leitura")
	t.ok(st.save_prefs(custom()), "gravação sobrescreve o temporário")
	t.is_false(FileAccess.file_exists(dir + "/settings.tmp"), "temporário consumido pelo commit")
	SF.wipe(root)


func test_isolated_from_career_saves(t) -> void:
	t.is_false(Store.DEFAULT_ROOT.begins_with(SlotStore.DEFAULT_ROOT) or SlotStore.DEFAULT_ROOT.begins_with(Store.DEFAULT_ROOT),
			"pastas separadas: %s e %s" % [Store.DEFAULT_ROOT, SlotStore.DEFAULT_ROOT])
	var root := SF.new_root()
	var saves = SF.store(root)
	for i in 5:
		saves.write_snapshot("slot:%d" % (i + 1), SF.draft_snapshot(9100 + i, "Carreira %d" % i))
	var careers := _career_files(root)
	var dir := root + "/preferences"
	var st := Store.new(Faulty.new(), dir)
	st.save_prefs(custom())
	SF.write_bytes(dir + "/settings.json", "{".to_ascii_buffer())
	st.load_prefs()
	st.save_prefs(Prefs.defaults(), true)
	t.eq(_career_files(root), careers, "cinco slots com bytes idênticos depois de gravar, corromper e restaurar preferências")
	SF.wipe(root)


# --- Auditoria, rodada 1: C01 (nenhuma cópia guardada é destruída) ---------

static func _future_bytes() -> PackedByteArray:
	return CANONICAL.replace("\"schemaVersion\": 1", "\"schemaVersion\": 9").to_ascii_buffer()


func test_c01_unknown_previous_is_never_overwritten(t) -> void:
	var root := SF.new_root()
	var dir := root + "/preferences"
	var st := Store.new(Faulty.new(), dir)
	st.save_prefs(Prefs.defaults())
	SF.write_bytes(dir + "/settings.prev.json", _future_bytes())
	t.ok(st.save_prefs(custom()), "atual válido + anterior desconhecido: grava")
	t.eq(SF.read_bytes(dir + "/settings.prev.json"), _future_bytes(), "anterior de versão desconhecida intacto")
	t.eq(st.load_prefs()["prefs"], custom(), "novo valor publicado")
	DirAccess.remove_absolute(dir + "/settings.json")
	var r: Dictionary = st.load_prefs()
	t.eq([r["state"], r["prefs"]], ["preserved", Prefs.defaults()], "sem atual e com anterior guardado: não diz 'missing'")
	SF.wipe(root)


func test_c01_consecutive_authorized_replacements(t) -> void:
	var root := SF.new_root()
	var dir := root + "/preferences"
	var st := Store.new(Faulty.new(), dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var junk := ["{x".to_ascii_buffer(), _future_bytes(), "{x".to_ascii_buffer(), "{z".to_ascii_buffer()]
	for b: PackedByteArray in junk:
		SF.write_bytes(dir + "/settings.json", b)
		t.ok(st.save_prefs(custom(), true), "substituição autorizada de %d bytes" % b.size())
	t.eq([SF.read_bytes(dir + "/settings.rejected.json"), SF.read_bytes(dir + "/settings.rejected.2.json"),
			SF.read_bytes(dir + "/settings.rejected.3.json")], [junk[0], junk[1], junk[3]],
			"cada arquivo diferente guardado num nome livre; bytes repetidos reaproveitados")
	var last := "{w".to_ascii_buffer()
	SF.write_bytes(dir + "/settings.json", last)
	var before := _files(dir)
	var r: Result = st.save_prefs(Prefs.defaults(), true)
	t.eq([r.is_ok, r.context.get("reason")], [false, "rejected_full"], "nomes cheios: recusa em vez de sobrescrever")
	t.eq(_files(dir), before, "nada alterado na recusa")
	SF.wipe(root)


func test_c01_failure_while_preserving_keeps_current(t) -> void:
	for c in [["write", 2, "preserve_failed"], ["rename", 1, "commit_failed"]]:
		var root := SF.new_root()
		var dir := root + "/preferences"
		DirAccess.make_dir_recursive_absolute(dir)
		SF.write_bytes(dir + "/settings.json", _future_bytes())
		var fs := Faulty.new()
		var st := Store.new(fs, dir)
		fs.fail_on = [c[0], c[1]]
		fs.partial_write = c[0] == "write"
		var r: Result = st.save_prefs(custom(), true)
		fs.fail_on = []
		var label := "%s nº %d" % [c[0], c[1]]
		t.eq([r.is_ok, r.context.get("reason"), r.context.get("indeterminate")], [false, c[2], false], "%s: falha antes do commit" % label)
		t.eq(SF.read_bytes(dir + "/settings.json"), _future_bytes(), "%s: arquivo desconhecido continua no lugar" % label)
		var copy_ok := not FileAccess.file_exists(dir + "/settings.rejected.json") \
				or SF.read_bytes(dir + "/settings.rejected.json") == _future_bytes()
		t.is_true(copy_ok, "%s: nenhuma cópia parcial ocupa o nome" % label)
		var restart: Dictionary = Store.new(Faulty.new(), dir).load_prefs()
		t.eq([restart["state"], restart["prefs"]], ["unknown_version", Prefs.defaults()], "%s: reinício com aviso coerente" % label)
		SF.wipe(root)
