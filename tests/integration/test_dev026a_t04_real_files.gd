extends RefCounted
## DEV-026A T04 — arquivos gravados de fato por cada versão do jogo: todos abrem,
## viram formato 2 e snapshot v6 ao salvar, e um slot mistura os dois formatos até a
## terceira gravação (§4.5, A03).

const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const Format := preload("res://persistence/saves/save_file_format.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_saves.gd")
const NativeCodec := preload("res://persistence/saves/native_codec.gd")
const PL := preload("res://tests/fixtures/saves/pers_lab.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")

## A da DEV-014 com vencida foi gravada com um cliente fictício: o app a recusa.
const SYNTHETIC := ["V4_OVERDUE"]


func _all() -> Dictionary:
	var out := {}
	for name: String in Legacy.ALL.keys() + Legacy.LATER.keys():
		if not SYNTHETIC.has(name):
			out[name] = Legacy.bytes(name)
	for name: String in PL.SAMPLES:
		out[name] = PL.sample(name)
	return out


func test_samples_are_the_originals(t) -> void:
	for name: String in PL.SAMPLES:
		t.eq(PL.sha(PL.sample(name)), PL.SAMPLES[name], name + ": amostra nunca regravada")


func test_every_real_file_opens_and_becomes_format_2(t) -> void:
	for name: String in _all():
		var root := SF.new_root()
		var bytes: PackedByteArray = _all()[name]
		PL.plant(root, 1, "a", bytes)
		var st = SF.store(root)
		var loaded = st.load_slot("slot:1")
		t.ok(loaded, name)
		t.eq(SF.read_bytes(SF.file(root, 1, "copy_a.f1s")), bytes, name + ": carregar não grava")
		var s: RefCounted = Composition.open(loaded.value["validated"]).value
		var co := Coordinator.new(st)
		co.bind_loaded("slot:1", loaded.value["envelope"], loaded.value["generation"], loaded.value["validated"], s)
		t.eq(co.migrated, not Format.is_current(Format.peek(bytes, 1).get("index", {}), Composition.slot_index().call()), name + ": avisa que será convertido")
		t.eq([s.capture_snapshot().value["schemaVersion"], s.capture_snapshot().value["payload"]["state"]["modality"]], [6, "formula"], name)
		if s.capture_snapshot().value["payload"]["creation"] != null:
			t.ok(D.turn(s), name + ": joga")
		t.ok(co.save(s), name + ": salva")
		var written := SF.read_bytes(SF.file(root, 1, "copy_b.f1s"))
		t.eq([written.decode_u16(4), co.migrated], [2, false], name + ": formato 2")
		t.eq(SF.store(root).load_slot("slot:1").value["envelope"], s.capture_snapshot().value, name + ": reabre igual")
		SF.wipe(root)


func test_mixed_slot_rotates(t) -> void:
	var root := SF.new_root()
	PL.plant(root, 1, "a", PL.sample("d22_team"))
	var st = SF.store(root)
	var s: RefCounted = Composition.open(st.load_slot("slot:1").value["validated"]).value
	var formats: Array = []
	for i in 3:
		C.go_to(s, D.at(3, 4 + i))
		t.ok(st.write_snapshot("slot:1", s.capture_validated().value), "grava")
		formats.append(["a", "b", "c"].map(func(c: String) -> int:
			var b := SF.read_bytes(SF.file(root, 1, "copy_%s.f1s" % c))
			return b.decode_u16(4) if not b.is_empty() else 0))
	t.eq(formats, [[1, 2, 0], [1, 2, 2], [2, 2, 2]], "a do formato 1 sai na terceira gravação")
	t.eq(st.inspect("slot:1").value["state"], "ok", "slot em ordem o tempo todo")
	SF.wipe(root)


## Os bytes do formato 2 não mudam sozinhos: se mudarem com o Godot, muda o codec.
func test_format_2_sample_is_reproduced(t) -> void:
	var bytes := PL.sample("d26a_team")
	var d := Format.decode(bytes, 1, Composition.slot_index().call())
	t.eq([d["kind"], d["index"]["codec"], NativeCodec.CODEC], ["ok", "native-1", "native-1"], "lida pelo codec atual")
	var again: PackedByteArray = Format.encode(1, d["generation"], d["commit"], d["envelope"]).value
	var plain := func(b: PackedByteArray) -> PackedByteArray: return b.slice(112).decompress(b.decode_s64(32), FileAccess.COMPRESSION_DEFLATE)
	t.is_true(plain.call(again) == plain.call(bytes), "recodificada, os mesmos bytes")
