extends RefCounted
## Diretório temporário isolado de saves para testes (DEV-008 T07): cada
## teste usa user://_test_saves/<id único>/ e o remove ao fim. Nunca toca
## user://careers (produção).

const Store := preload("res://tests/fixtures/saves/envelope_store.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const BASE := "user://_test_saves"

static var _n := 0


static func new_root() -> String:
	_n += 1
	var root := "%s/%d_%d" % [BASE, Time.get_ticks_usec(), _n]
	DirAccess.make_dir_recursive_absolute(root)
	return root


static func store(root: String, fs = null) -> RefCounted:
	return Store.new(fs if fs != null else Faulty.new(), root, Composition.slot_validator(), Composition.slot_index())


## Sessão nova de produção: a que se grava em slot tem as seções dos módulos.
static func session(seed_value: int) -> RefCounted:
	return Composition.create_new("career:" + ("%032x" % seed_value), seed_value).value


## Snapshot em Dictionary -> ValidatedSnapshot, pelo caminho de produção.
static func validated(envelope: Dictionary) -> RefCounted:
	return Composition.slot_validator().call(envelope).value


static func wipe(root: String) -> void:
	if not root.begins_with(BASE + "/"):
		return
	_wipe_dir(root)
	if DirAccess.get_directories_at(BASE).is_empty() and DirAccess.get_files_at(BASE).is_empty():
		DirAccess.remove_absolute(BASE)


static func _wipe_dir(dir: String) -> void:
	for d in DirAccess.get_directories_at(dir):
		_wipe_dir(dir + "/" + d)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir)


## Snapshot de carreira real: rascunho (com nome) ou equipe criada.
static func draft_snapshot(seed_value: int = 1234, name: String = "Equipe Salva") -> Dictionary:
	var s = Composition.create_new("career:" + ("%032x" % seed_value), seed_value).value
	F.set_draft(s, {"name": name})
	return s.capture_snapshot().value


static func created_snapshot(seed_value: int = 4321) -> Dictionary:
	var s = Composition.create_new("career:" + ("%032x" % seed_value), seed_value).value
	F.set_draft(s, F.ready_patch(F.options(s), 1))
	F.confirm(s)
	return s.capture_snapshot().value


static func file(root: String, slot: int, name: String) -> String:
	return "%s/slot_%d/%s" % [root, slot, name]


static func read_bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path)


static func write_bytes(path: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()
