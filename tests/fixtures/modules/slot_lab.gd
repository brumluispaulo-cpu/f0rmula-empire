extends RefCounted
## FIXTURE DE TESTE (DEV-011) — slots reais num diretório isolado, com um
## registro de módulos injetado na restauração, para medir se uma cópia é
## preservada ou substituída.

const Store := preload("res://tests/fixtures/saves/envelope_store.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const FormatV1 := preload("res://tests/fixtures/saves/format_v1.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")

var root := ""
var store: Store = null


static func open(registry: RefCounted = null, validator: Callable = Callable()) -> RefCounted:
	var lab := new()
	lab.root = SF.new_root()
	var restore: Callable = validator if validator.is_valid() else Composition.slot_validator(registry)
	lab.store = Store.new(Faulty.new(), lab.root, restore, Composition.slot_index(registry))
	return lab


func close() -> void:
	SF.wipe(root)


func path(slot: int, copy: String = "a") -> String:
	return SF.file(root, slot, "copy_%s.f1s" % copy)


## Põe um envelope como arquivo de save, sem validar. No formato 1: sem índice, é a
## validação do conteúdo que classifica a cópia, o que estes testes medem.
func plant(slot: int, copy: String, generation: int, envelope: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute("%s/slot_%d" % [root, slot])
	SF.write_bytes(path(slot, copy), FormatV1.encode(slot, generation, generation, envelope).value)


## Grava `good` nas três cópias, troca a mais recente por `suspect` e tenta uma nova
## gravação. {state, reason, older, write: motivo da recusa ou "", preserved,
## files_same}.
func probe(good: Dictionary, suspect: Dictionary) -> Dictionary:
	for i in 3:
		store.write_snapshot("slot:1", good)
	plant(1, "a", 9, suspect)
	var before := _files()
	var info: Dictionary = store.inspect("slot:1").value
	var written: RefCounted = store.write_snapshot("slot:1", good)
	return {"state": info["state"], "reason": info["reason"], "older": info["olderValid"],
			"write": "" if written.is_ok else written.context.get("reason"),
			"preserved": SF.read_bytes(path(1)) == before["copy_a.f1s"], "files_same": _files() == before}


func _files() -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at("%s/slot_1" % root):
		out[f] = SF.read_bytes("%s/slot_1/%s" % [root, f])
	return out
