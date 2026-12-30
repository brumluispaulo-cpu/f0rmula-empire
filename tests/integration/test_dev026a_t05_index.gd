extends RefCounted
## DEV-026A T05 — o índice nos slots (§4.7, A05 e A06): cópia de índice igual não é
## validada ao gravar e não passa por validada; a de índice diferente, ilegível ou
## do formato 1 é conferida por inteiro; a de outra versão é preservada.

const CareerSnapshot := preload("res://core/domain/career/career_snapshot.gd")
const Format := preload("res://persistence/saves/save_file_format.gd")
const FormatV1 := preload("res://tests/fixtures/saves/format_v1.gd")
const PL := preload("res://tests/fixtures/saves/pers_lab.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")


func _copies(root: String, encode: Callable) -> void:
	for i in 3:
		PL.plant(root, 1, ["a", "b", "c"][i], encode.call(i + 1, SF.draft_snapshot(2650, "G%d" % (i + 1))))


## Validações do serviço ao gravar, fora a do próprio snapshot.
func _cost_of_first_save(root: String, st = null) -> Array:
	var store = st if st != null else SF.store(root)
	var snapshot := SF.validated(SF.draft_snapshot(2650, "Nova"))
	var before := CareerSnapshot.validations
	var r = store.write_snapshot("slot:1", snapshot)
	return [r.is_ok, CareerSnapshot.validations - before]


func test_equal_index_is_enough(t) -> void:
	var root := SF.new_root()
	_copies(root, func(n: int, e: Dictionary) -> PackedByteArray: return Format.encode(1, n, n, e).value)
	var st = SF.store(root)
	t.eq(_cost_of_first_save(root, st), [true, 0], "primeira gravação depois de abrir o jogo: nada a validar")
	t.eq([st._approved.size(), st._by_index.size()], [1, 3], "aceitas pelo índice, não aprovadas: só a gravada é aprovada")
	var before := CareerSnapshot.validations
	t.ok(st.load_slot("slot:1", 0), "carrega")
	t.eq(CareerSnapshot.validations - before, 1, "e a carga valida, mesmo a que o índice aceitou")
	SF.wipe(root)


func test_format_1_and_other_index_are_checked_in_full(t) -> void:
	var root := SF.new_root()
	_copies(root, func(n: int, e: Dictionary) -> PackedByteArray: return FormatV1.encode(1, n, n, e).value)
	t.eq(_cost_of_first_save(root), [true, 3], "formato 1: as três")
	SF.wipe(root)
	root = SF.new_root()
	_copies(root, func(n: int, e: Dictionary) -> PackedByteArray:
		var old := e.duplicate(true)
		if n == 1:  # gravada com o catálogo anterior, que este jogo converte
			old["payload"]["state"]["catalogVersion"] = "2.4.0"
		return Format.encode(1, n, n, old).value)
	t.eq(_cost_of_first_save(root), [true, 1], "catálogo anterior no índice: só essa")
	SF.wipe(root)


## Um conteúdo que o jogo recusa, sob índice de outra versão conhecida: a gravação
## o confere e o reconhece como estragado.
func test_different_index_reveals_bad_content(t) -> void:
	var root := SF.new_root()
	_copies(root, func(n: int, e: Dictionary) -> PackedByteArray: return Format.encode(1, n, n, e).value)
	var bad := SF.draft_snapshot(2650, "Ruim")
	bad["payload"]["state"]["catalogVersion"] = "2.4.0"
	bad["payload"]["confirmedSequence"] = -1
	PL.plant(root, 1, "b", Format.encode(1, 2, 2, bad).value)
	t.eq(_cost_of_first_save(root)[0], true, "grava")
	t.eq(Format.decode(SF.read_bytes(SF.file(root, 1, "copy_b.f1s")), 1)["generation"], 4, "no lugar da estragada, e não da mais antiga")
	SF.wipe(root)


func test_what_another_version_wrote_is_kept(t) -> void:
	var e := SF.draft_snapshot(2650, "Futuro")
	for case: Array in [["index_unknown_codec", func(i: Dictionary) -> void: i["codec"] = "native-2"],
			["index_unknown_field", func(i: Dictionary) -> void: i["novo"] = 1],
			["index_unknown_modality", func(i: Dictionary) -> void: i["modality"] = "stock"],
			["index_unknown_sectionVersions", func(i: Dictionary) -> void: i["sectionVersions"]["market"] = 9]]:
		var root := SF.new_root()
		_copies(root, func(n: int, one: Dictionary) -> PackedByteArray: return Format.encode(1, n, n, one).value)
		PL.plant(root, 1, "a", PL.with_index(e, case[1], 1, 9))
		var files := PL.files(root)
		var before := CareerSnapshot.validations
		var st = SF.store(root)
		var info: Dictionary = st.inspect("slot:1").value
		t.eq([info["state"], info["reason"], info["locked"], info["loadGeneration"]], ["incompatible", case[0], true, 3], case[0])
		t.eq(CareerSnapshot.validations - before, 1, "só a candidata é validada")
		t.eq(st.write_snapshot("slot:1", e).context.get("reason"), "slot_incompatible", "não se grava por cima")
		t.eq(PL.files(root), files, "bytes intactos")
		SF.wipe(root)


## Índice ilegível é estrago, não outra versão: pode ser substituída.
func test_unreadable_index_is_corruption(t) -> void:
	var root := SF.new_root()
	_copies(root, func(n: int, e: Dictionary) -> PackedByteArray: return Format.encode(1, n, n, e).value)
	PL.plant(root, 1, "c", PL.raw_file(PackedByteArray([9, 9, 9, 9, 9, 9, 9, 9]), var_to_bytes(SF.draft_snapshot(2650)), 1, 3))
	var st = SF.store(root)
	t.eq([st.inspect("slot:1").value["state"], st.inspect("slot:1").value["reason"]], ["recoverable", "index_invalid"], "recuperável")
	t.ok(st.write_snapshot("slot:1", SF.draft_snapshot(2650, "Nova")), "grava")
	t.eq(Format.decode(SF.read_bytes(SF.file(root, 1, "copy_c.f1s")), 1)["generation"], 4, "sobre ela")
	SF.wipe(root)


## Listar decodifica só a candidata de cada slot, uma vez por execução.
func test_listing_costs_one_per_slot_once(t) -> void:
	var root := SF.new_root()
	for slot in [1, 2, 3]:
		for n in 3:
			PL.plant(root, slot, ["a", "b", "c"][n], Format.encode(slot, n + 1, slot * 10 + n, SF.draft_snapshot(2660 + slot, "S%d" % slot)).value)
	var st = SF.store(root)
	var before := CareerSnapshot.validations
	t.eq(st.list_slots().slice(0, 3).map(func(i: Dictionary) -> String: return i["summary"]["name"]), ["S1", "S2", "S3"], "cartões")
	t.eq(CareerSnapshot.validations - before, 3, "uma por slot, não nove")
	st.list_slots()
	t.eq(CareerSnapshot.validations - before, 3, "e não de novo")
	SF.wipe(root)
