extends RefCounted
## PERF-025 T03 — os slots conferem por inteiro só o que usam: bytes e SHA-256 de
## todas as cópias, validação da candidata ao carregar e de todas as do slot ao
## gravar; cópia aprovada não é validada de novo enquanto os bytes não mudam. O
## arquivo gravado é o mesmo de antes.

const Result := preload("res://core/contracts/result.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Store := preload("res://tests/fixtures/saves/envelope_store.gd")
const Format := preload("res://persistence/saves/save_file_format.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")

const PATH: Array[String] = ["payload", "state", "careerId"]


## Sistema de arquivos que entrega ou grava outra coisa.
class LyingFs extends "res://tests/fixtures/saves/faulty_fs.gd":
	var flip_on_write := -1
	var swap := []  # [n, bytes]: a n-ésima leitura entrega estes bytes

	func read(path: String, max_bytes: int):
		var r = super(path, max_bytes)
		return Result.success(swap[1]) if swap.size() == 2 and count("read") == swap[0] else r

	func write(path: String, bytes: PackedByteArray) -> Error:
		if flip_on_write >= 0:
			bytes = bytes.duplicate()
			bytes[flip_on_write] ^= 1
		return super(path, bytes)


## Um serviço novo sobre os mesmos arquivos, como ao abrir o jogo. `calls` recebe
## o nome do rascunho de cada validação; os nomes em `refuse` são recusados.
func _store(root: String, calls: Array, refuse: Dictionary = {}, fs = null) -> RefCounted:
	var real := Composition.slot_validator()
	return Store.new(fs if fs != null else Faulty.new(), root, func(snapshot: Dictionary) -> Result:
		var name: String = snapshot["payload"]["state"]["draft"]["name"]
		calls.append(name)
		return refuse[name] if refuse.has(name) else real.call(snapshot))


func _three_copies(root: String) -> void:
	var st = _store(root, [])
	for i in 3:
		st.write_snapshot("slot:1", SF.draft_snapshot(9001, "G%d" % (i + 1)))


func test_each_operation_validates_only_what_it_uses(t) -> void:
	var root := SF.new_root()
	_three_copies(root)
	var calls: Array = []
	var st = _store(root, calls)
	t.eq(st.known_career_ids(), ["career:%032x" % 9001], "identidades")
	t.eq(calls, [], "sem validar nada")
	var loaded: Result = st.load_slot("slot:1")
	t.eq([loaded.value["generation"], calls], [3, ["G3"]], "primeira carga: só a escolhida, uma vez")
	calls.clear()
	var info: Dictionary = st.inspect("slot:1").value
	t.eq([info["state"], info["summary"]["name"], calls], ["ok", "G3", []], "listar depois: nada a validar")
	info["summary"]["name"] = "Estragado"
	t.eq(st.inspect("slot:1").value["summary"]["name"], "G3", "mexer no cartão não altera a memória")
	t.ok(st.write_snapshot("slot:1", SF.draft_snapshot(9001, "G4")), "gravar")
	calls.sort()
	t.eq(calls, ["G1", "G2", "G4"], "a nova e as cópias que ninguém tinha conferido")
	calls.clear()
	t.ok(st.write_snapshot("slot:1", SF.draft_snapshot(9001, "G5")), "gravar de novo")
	t.eq(calls, ["G5"], "só a nova")
	t.eq([st.inspect("slot:1").value["summary"]["name"], calls], ["G5", ["G5"]], "o cartão da recém-gravada não a valida")
	t.eq(Composition.open(st.load_slot("slot:1").value["validated"]).value.is_blocked(), false, "carregar sempre devolve uma sessão nova")
	SF.wipe(root)


func test_same_bytes_as_the_reference_encoder(t) -> void:
	var root := SF.new_root()
	var snap := SF.created_snapshot(9002)
	var st = SF.store(root)
	st.write_snapshot("slot:1", snap)
	st.write_snapshot("slot:1", snap)
	t.is_true(SF.read_bytes(SF.file(root, 1, "copy_b.f1s")) == Format.encode(1, 2, 2, snap).value, "formato, geração e ordem iguais")
	SF.wipe(root)


func test_changed_bytes_are_never_trusted(t) -> void:
	var root := SF.new_root()
	_three_copies(root)
	var calls: Array = []
	var st = _store(root, calls)
	st.write_snapshot("slot:1", SF.draft_snapshot(9001, "G4"))  # aprova todas; a G4 fica no lugar da G1
	var path := SF.file(root, 1, "copy_a.f1s")
	var good := SF.read_bytes(path)
	for at: int in [Format.HEADER_SIZE + 5, good.size() - 1]:
		var bad := good.duplicate()
		bad[at] ^= 1
		SF.write_bytes(path, bad)
		var info: Dictionary = st.inspect("slot:1").value
		t.eq([info["state"], info["loadGeneration"], info["reason"]], ["recoverable", 3, "payload_corrupt"], "byte %d: aprovada antes, recusada agora" % at)
	calls.clear()
	SF.write_bytes(path, Format.encode(1, 4, 4, SF.draft_snapshot(9001, "GX")).value)
	t.eq([st.inspect("slot:1").value["summary"]["name"], calls], ["GX", ["GX"]], "outro arquivo íntegro, do mesmo tamanho, é validado")
	SF.wipe(root)


## O arquivo muda entre a varredura e a releitura da candidata.
func test_change_between_scan_and_reread(t) -> void:
	var root := SF.new_root()
	_three_copies(root)
	var damaged := SF.read_bytes(SF.file(root, 1, "copy_c.f1s"))
	damaged[damaged.size() - 1] ^= 1
	for case_: Array in [["conteúdo", damaged], ["outra cópia", SF.read_bytes(SF.file(root, 1, "copy_b.f1s"))]]:
		for approved: bool in [false, true]:
			var fs := LyingFs.new()
			var st = _store(root, [], {}, fs)
			if approved:
				st.inspect("slot:1")
			fs.swap = [fs.count("read") + 4, case_[1]]  # três da varredura e a releitura
			var info: Dictionary = st.inspect("slot:1").value
			t.eq([info["state"], info["reason"], info["loadGeneration"], info["summary"]], ["io_error", "changed_during_read", 0, {}],
					"%s, já aprovada %s: não aparece como válida" % [case_[0], approved])
			fs.swap = [fs.count("read") + 4, case_[1]]
			t.eq(st.load_slot("slot:1").context.get("reason"), "changed_during_read", "nem carrega")
			t.ok(st.load_slot("slot:1"), "a leitura seguinte recupera")
	SF.wipe(root)


## O que a carga preguiçosa não vê, a gravação vê: a cópia antiga que o jogo não
## entende (incompatível) impede gravar e fica intacta (DEV-008 C01). A inválida
## não é protegida: ver o teste seguinte.
func test_refused_older_copy_shows_up_when_needed(t) -> void:
	var newer := Result.failure(Result.NOT_IMPLEMENTED, {"reason": "de_outra_versao"})
	var invalid := Result.failure(Result.INVALID_STATE, {"reason": "estragada"})
	var root := SF.new_root()
	_three_copies(root)
	var st = _store(root, [], {"G1": newer})
	t.eq(st.inspect("slot:1").value["state"], "ok", "a mais antiga ainda não foi conferida")
	t.ok(st.load_slot("slot:1"), "e não impede carregar a mais recente")
	var before := SF.read_bytes(SF.file(root, 1, "copy_a.f1s"))
	t.eq(st.write_snapshot("slot:1", SF.draft_snapshot(9001, "G4")).context.get("reason"), "slot_incompatible", "gravar recusa")
	t.is_true(SF.read_bytes(SF.file(root, 1, "copy_a.f1s")) == before, "a cópia fica intacta")
	st = _store(root, [], {"G3": invalid})
	var info: Dictionary = st.inspect("slot:1").value
	t.eq([info["state"], info["reason"], info["loadGeneration"], info["summary"]["name"]], ["recoverable", "snapshot_estragada", 2, "G2"],
			"candidata recusada: a seguinte passa a candidata")
	t.eq(st.load_slot("slot:1").context.get("reason"), "requires_confirmation", "e só carrega por escolha")
	t.eq(st.load_slot("slot:1", 2).value["recovered"], true, "escolhida")
	st = _store(root, [], {"G3": newer, "G2": invalid})
	info = st.inspect("slot:1").value
	t.eq([info["state"], info["reason"], info["loadGeneration"]], ["incompatible", "snapshot_de_outra_versao", 1], "duas recusas seguidas")
	st = _store(root, [], {"G1": invalid, "G2": invalid, "G3": invalid})
	info = st.inspect("slot:1").value
	t.eq([info["state"], info["olderValid"], st.load_slot("slot:1").context.get("reason")], ["corrupt", false, "slot_corrupt"], "todas recusadas")
	SF.wipe(root)


## A cópia antiga inválida conta como corrompida: gravar é aceito, e é ela que dá
## lugar à nova, mesmo que haja uma válida mais antiga.
func test_invalid_older_copy_is_replaced(t) -> void:
	var invalid := Result.failure(Result.INVALID_STATE, {"reason": "too_many_values"})
	for case_: Array in [["G1", "copy_a.f1s"], ["G2", "copy_b.f1s"]]:
		var root := SF.new_root()
		_three_copies(root)
		var before := {}
		for f: String in Store.COPY_FILES:
			before[f] = SF.read_bytes(SF.file(root, 1, f))
		var st = _store(root, [], {case_[0]: invalid})
		t.eq(st.inspect("slot:1").value["state"], "ok", "%s inválida: listar não a vê" % case_[0])
		t.eq(st.load_slot("slot:1").value["generation"], 3, "carregar aceita a mais recente")
		t.ok(st.write_snapshot("slot:1", SF.draft_snapshot(9001, "G4")), "gravar é aceito")
		for f: String in Store.COPY_FILES:
			t.eq(SF.read_bytes(SF.file(root, 1, f)) == before[f], f != case_[1], "%s: só a inválida é substituída" % f)
		var info: Dictionary = st.inspect("slot:1").value
		t.eq([info["state"], info["loadGeneration"], info["summary"]["name"]], ["ok", 4, "G4"], "e o slot fica bom")
		SF.wipe(root)


func test_refusal_is_not_remembered(t) -> void:
	var root := SF.new_root()
	_three_copies(root)
	var refuse := {"G3": Result.failure(Result.INTERNAL_ERROR, {"reason": "catalog_unavailable"})}
	var st = _store(root, [], refuse)
	for n in 2:
		t.eq(st.inspect("slot:1").value["state"], "incompatible", "falha do aplicativo preserva a cópia, leitura %d" % (n + 1))
	refuse.clear()
	t.eq(st.inspect("slot:1").value["state"], "ok", "passada a falha, a cópia vale")
	SF.wipe(root)


func test_written_bytes_are_compared(t) -> void:
	var root := SF.new_root()
	_three_copies(root)
	var fs := LyingFs.new()
	var st = _store(root, [], {}, fs)
	var before := SF.read_bytes(SF.file(root, 1, "copy_a.f1s"))
	for at: int in [20, 60, Format.HEADER_SIZE + 9]:
		fs.flip_on_write = at
		t.eq(st.write_snapshot("slot:1", SF.draft_snapshot(9001, "G4")).context.get("reason"), "verify_mismatch", "byte %d trocado na escrita" % at)
		t.is_true(SF.read_bytes(SF.file(root, 1, "copy_a.f1s")) == before and not FileAccess.file_exists(SF.file(root, 1, "write.tmp")),
				"nada publicado")
	fs.flip_on_write = -1
	t.ok(st.write_snapshot("slot:1", SF.draft_snapshot(9001, "G4")), "mídia de volta")
	SF.wipe(root)


func test_codec_find(t) -> void:
	var snap := SF.created_snapshot(9003)
	var bytes: PackedByteArray = Codec.encode(snap).value
	t.eq(Codec.find(bytes, PATH).value, snap["payload"]["state"]["careerId"], "sem ler o resto")
	for keys: Array in [["schemaVersion"], ["payload", "confirmedSequence"], ["payload", "rng", "state"]]:
		var path: Array[String] = []
		path.assign(keys)
		var expected: Variant = snap
		for key in path:
			expected = expected[key]
		t.eq(Codec.find(bytes, path).value, expected, "%s" % [path])
	for value: Variant in [{}, 5, [], {"payload": null}, {"payload": {"state": []}}, {"payload": {"state": {"x": 1}}}]:
		t.eq([Codec.find(Codec.encode(value).value, PATH).is_ok, Codec.find(Codec.encode(value).value, PATH).value], [true, null], "%s: não existe" % [value])
	for cut in range(0, 60):
		var r := Codec.find(bytes.slice(0, cut), PATH)
		t.is_true(not r.is_ok or r.value == null, "cortado em %d: não inventa valor" % cut)


func test_validator_opens_the_app_once(t) -> void:
	var one := SF.draft_snapshot(9004, "A")
	var validator := Composition.slot_validator()
	var checked: Result = validator.call(one)
	var a := Composition.open(checked.value)
	var b := Composition.open(checked.value)
	t.is_true(a.is_ok and b.is_ok and a.value != b.value, "uma sessão nova por abertura")
	t.is_true(is_same(_catalog_slice(a.value), _catalog_slice(b.value)), "com o mesmo recorte do catálogo")
	t.is_false(is_same(_catalog_slice(a.value), _catalog_slice(Composition.restore(one).value)), "a avulsa abre o seu")
	SF.F.set_draft(a.value, {"name": "Outro"})
	t.is_true(ExactCompare.equals(b.value.capture_snapshot().value, one), "mexer numa não altera a outra")
	t.is_true(ExactCompare.equals(Composition.open(validator.call(one).value).value.capture_snapshot().value, Composition.restore(one).value.capture_snapshot().value),
			"igual à restauração avulsa")
	t.eq(validator.call({}).code, Composition.restore({}).code, "mesma recusa")


## O recorte que o `economy` da sessão recebeu ao ser montado.
func _catalog_slice(session: RefCounted) -> Dictionary:
	for d: Dictionary in session._modules["descriptors"]:
		if d["moduleId"] == "economy":
			return d["validateSection"].get_bound_arguments()[0]
	return {}
