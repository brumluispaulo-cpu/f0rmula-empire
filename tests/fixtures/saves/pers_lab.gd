extends RefCounted
## FIXTURE DE TESTE (DEV-026A) — amostras de bytes gravadas pelo jogo, arquivos
## refeitos byte a byte e saves editados com o razão conciliado.
##
## Amostras, nunca regravadas:
##   d22_team.f1s   formato 1, snapshot v5, gravada pela main da DEV-021+022
##                  (deb60c9): titular contratado, reserva rescindido, mecânico,
##                  empréstimo e uma proposta
##   d26a_team.f1s  formato 2, snapshot v6: a mesma carreira, gravada pela DEV-026A

const Format := preload("res://persistence/saves/save_file_format.gd")
const NativeCodec := preload("res://persistence/saves/native_codec.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")

const SAMPLES := {"d22_team": "af7094c530f9761f91c9579b808dea370358825b49d5bf05aac5823de02dcc83",
		"d26a_team": "fde96347b185f8646a30688f9fcb08462f706813166081613f157ed921ff7097"}


static func sample(name: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes("res://tests/fixtures/saves/%s.f1s" % name)


static func sha(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()


## Arquivo do formato 2 com estes bytes de índice e de snapshot e o hash certo.
static func raw_file(index: PackedByteArray, body: PackedByteArray, slot: int = 1, order: int = 1) -> PackedByteArray:
	var plain := PackedByteArray()
	plain.resize(4)
	plain.encode_u32(0, index.size())
	return Format.pack(Format.FORMAT_VERSION, slot, order, order, plain + index + body).value


## Idem, com o índice de `envelope` trocado por `edit`.
static func with_index(envelope: Dictionary, edit: Callable, slot: int = 1, order: int = 1) -> PackedByteArray:
	var index := Format.index_for(envelope)
	edit.call(index)
	return raw_file(var_to_bytes(index), var_to_bytes(envelope), slot, order)


static func plant(root: String, slot: int, copy: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute("%s/slot_%d" % [root, slot])
	SF.write_bytes(SF.file(root, slot, "copy_%s.f1s" % copy), bytes)


## O arquivo como outro, de versão física futura: trava o slot.
static func from_the_future(bytes: PackedByteArray) -> PackedByteArray:
	var out := bytes.duplicate()
	out.encode_u16(4, 9)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(out.slice(0, 80))
	var hash_bytes := ctx.finish()
	for i in 32:
		out[80 + i] = hash_bytes[i]
	return out


## Um arquivo bom do formato 2 em que só a versão do catálogo é futura (B2).
static func from_a_future_catalog(bytes: PackedByteArray) -> PackedByteArray:
	var read := Format.decode(bytes, bytes[8])
	var e: Dictionary = read["envelope"].duplicate(true)
	T.state(e)["catalogVersion"] = "99.0.0"
	return Format.encode(bytes[8], read["generation"], read["commit"], e).value


## Todos os bytes sob `root`: {caminho: conteúdo}.
static func files(root: String) -> Dictionary:
	var out := {}
	for dir in DirAccess.get_directories_at(root):
		for f in DirAccess.get_files_at("%s/%s" % [root, dir]):
			out[dir + "/" + f] = SF.read_bytes("%s/%s/%s" % [root, dir, f])
	return out


## Tira do razão os lançamentos que `gone` escolhe e refaz números e saldo.
static func drop(e: Dictionary, gone: Callable) -> void:
	var finance: Dictionary = T.state(e)["finance"]
	finance["ledger"] = finance["ledger"].filter(func(entry: Dictionary) -> bool: return not gone.call(entry))
	finance["cashCents"] = 0
	for i in finance["ledger"].size():
		finance["ledger"][i]["entry"] = i + 1
		finance["cashCents"] += finance["ledger"][i]["amountCents"]
