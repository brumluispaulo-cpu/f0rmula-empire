extends RefCounted
## DEV-026A T02 — formato 2: cabeçalho, índice, limites e a ordem em que um arquivo
## é classificado (§4.3 e §4.4). O que é de outra versão é incompatível; o que está
## errado, corrompido.

const CareerSnapshot := preload("res://core/domain/career/career_snapshot.gd")
const CatalogContentRules := preload("res://core/domain/catalogs/catalog_content_rules.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const Format := preload("res://persistence/saves/save_file_format.gd")
const FormatV1 := preload("res://tests/fixtures/saves/format_v1.gd")
const NativeCodec := preload("res://persistence/saves/native_codec.gd")
const PL := preload("res://tests/fixtures/saves/pers_lab.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")


func test_layout(t) -> void:
	var e := SF.created_snapshot(2601)
	var bytes: PackedByteArray = Format.encode(3, 7, 9, e).value
	t.eq([bytes.slice(0, 4).get_string_from_ascii(), bytes.decode_u16(4), bytes.decode_u16(6), bytes[8]], ["F1KS", 2, 112, 3], "cabeçalho de 112 bytes, versão 2")
	var plain := bytes.slice(112).decompress(bytes.decode_s64(32), FileAccess.COMPRESSION_DEFLATE)
	var size := plain.decode_u32(0)
	var index: Dictionary = bytes_to_var(plain.slice(4, 4 + size))
	var keys: Array = index.keys()
	keys.sort()
	t.eq(keys, ["careerId", "catalogVersion", "codec", "modality", "rngVersion", "schemaVersion", "sectionVersions"], "os campos do índice")
	t.eq([index["codec"], index["schemaVersion"], index["modality"], index["careerId"]], ["native-1", 6, "formula", e["payload"]["state"]["careerId"]], "valores")
	t.is_true(size <= Format.MAX_INDEX and plain.slice(4 + size) == var_to_bytes(e), "e o snapshot em seguida")
	t.is_true(Format.is_current(index, Composition.slot_index().call()), "índice igual ao do jogo")
	t.eq(Format.decode(bytes, 3)["envelope"], e, "volta igual")


func test_order_of_classification(t) -> void:
	var e := SF.created_snapshot(2602)
	var known: Dictionary = Composition.slot_index().call()
	var garbage := PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8])
	var edited := func(edit: Callable, body: PackedByteArray) -> PackedByteArray:
		var index := Format.index_for(e)
		edit.call(index)
		return PL.raw_file(var_to_bytes(index), body)
	# O snapshot é lixo: se fosse lido antes do índice, seriam todas corrompidas.
	var cases := {
		"codec futuro": [func(i: Dictionary) -> void: i["codec"] = "native-2", "incompatible", "index_unknown_codec"],
		"codec futuro com campo a menos": [func(i: Dictionary) -> void: i["codec"] = "native-2"; i.erase("modality"), "incompatible", "index_unknown_codec"],
		"campo a mais": [func(i: Dictionary) -> void: i["segredo"] = 1, "incompatible", "index_unknown_field"],
		"esquema futuro": [func(i: Dictionary) -> void: i["schemaVersion"] = 7, "incompatible", "index_unknown_schemaVersion"],
		"RNG futuro": [func(i: Dictionary) -> void: i["rngVersion"] = "2/novo", "incompatible", "index_unknown_rngVersion"],
		"modalidade desconhecida": [func(i: Dictionary) -> void: i["modality"] = "stock", "incompatible", "index_unknown_modality"],
		"catálogo futuro": [func(i: Dictionary) -> void: i["catalogVersion"] = "99.0.0", "incompatible", "index_unknown_catalogVersion"],
		"catálogo que não é texto": [func(i: Dictionary) -> void: i["catalogVersion"] = 99, "corrupt", "index_invalid"],
		"módulo desconhecido": [func(i: Dictionary) -> void: i["sectionVersions"]["stranger"] = 1, "incompatible", "index_unknown_sectionVersions"],
		"seção futura": [func(i: Dictionary) -> void: i["sectionVersions"]["market"] = 99, "incompatible", "index_unknown_sectionVersions"],
		"campo a menos": [func(i: Dictionary) -> void: i.erase("modality"), "corrupt", "index_invalid"],
		"tipo errado": [func(i: Dictionary) -> void: i["schemaVersion"] = "6", "corrupt", "index_invalid"],
		"float no índice": [func(i: Dictionary) -> void: i["schemaVersion"] = 6.0, "corrupt", "index_invalid"],
		"codec que não é texto": [func(i: Dictionary) -> void: i["codec"] = 2, "corrupt", "index_invalid"],
		"índice certo": [func(_i: Dictionary) -> void: pass, "corrupt", "payload_decode_failed"],
	}
	for name: String in cases:
		var bytes: PackedByteArray = edited.call(cases[name][0], garbage)
		var d := Format.decode(bytes, 1, known)
		t.eq([d["kind"], d["reason"], d.has("envelope")], [cases[name][1], cases[name][2], false], name)
		if name != "índice certo":
			var p := Format.peek(bytes, 1, known)
			t.eq([p["kind"], p["reason"]], [cases[name][1], cases[name][2]], name + ", na listagem")


## Catálogo anterior que este jogo converte continua valendo nos outros slots.
func test_convertible_catalog_is_known(t) -> void:
	var known: Dictionary = Composition.slot_index().call()
	var e := SF.created_snapshot(2606)
	var older := CatalogContentRules.compatible_from(known["catalogVersion"])
	t.is_true(older.size() > 0, "há versões conversíveis")
	for version: String in older:
		t.eq(Format.peek(PL.with_index(e, func(i: Dictionary) -> void: i["catalogVersion"] = version), 1, known)["kind"], "ok", version)


func test_index_must_match_the_snapshot(t) -> void:
	var e := SF.created_snapshot(2603)
	for edit: Callable in [func(i: Dictionary) -> void: i["careerId"] = "career:outra", func(i: Dictionary) -> void: i["catalogVersion"] = "2.4.0",
			func(i: Dictionary) -> void: i["schemaVersion"] = 5, func(i: Dictionary) -> void: i["sectionVersions"].erase("market")]:
		var d := Format.decode(PL.with_index(e, edit), 1, Composition.slot_index().call())
		t.eq([d["kind"], d["reason"]], ["corrupt", "index_mismatch"], "índice que mente")


func test_index_bounds(t) -> void:
	var body := var_to_bytes(SF.draft_snapshot(2604))
	for size: int in [0, 5000, 0x7FFFFFFF, 0xFFFFFFFF]:
		var plain := PackedByteArray()
		plain.resize(4)
		plain.encode_u32(0, size)
		var d := Format.decode(Format.pack(2, 1, 1, 1, plain + body).value, 1)
		t.eq([d["kind"], d["reason"]], ["corrupt", "index_invalid"], "tamanho %d" % size)
	for short: PackedByteArray in [PackedByteArray([1]), PackedByteArray([1, 0, 0, 0])]:
		t.eq(Format.decode(Format.pack(2, 1, 1, 1, short).value, 1)["reason"], "index_invalid", "%d bytes" % short.size())
	var long := Format.index_for(SF.draft_snapshot(2604)).merged({"sobra": "x".repeat(5000)})
	t.eq(Format.decode(PL.raw_file(var_to_bytes(long), body), 1)["reason"], "index_invalid", "acima de 4 KiB nem é lido")


## 32 MiB no formato 2 (C3); o formato 1 fica com 64 MiB.
func test_uncompressed_ceiling(t) -> void:
	t.eq([Format.MAX_UNCOMPRESSED[2], Format.MAX_UNCOMPRESSED[1]], [32 * 1024 * 1024, 64 * 1024 * 1024], "tetos")
	var plain := PackedByteArray()
	plain.resize(32 * 1024 * 1024 + 1)
	t.fails(Format.pack(2, 1, 1, 1, plain), "INVALID_ARGUMENT", "gravar")
	t.ok(Format.pack(1, 1, 1, 1, plain), "o formato 1 aceita")
	var as_two: PackedByteArray = Format.pack(1, 1, 1, 1, plain).value
	as_two.encode_u16(4, 2)
	var b := PL.from_the_future(as_two)
	b.encode_u16(4, 2)
	t.eq(Format.decode(_rehashed(b), 1)["reason"], "exceeds_limit", "ler: recusado antes de descomprimir")


func test_physical_versions(t) -> void:
	var e := SF.draft_snapshot(2605)
	t.eq(Format.decode(FormatV1.encode(1, 1, 1, e).value, 1)["format"], 1, "formato 1 ainda lido")
	var d := Format.decode(PL.from_the_future(Format.encode(1, 1, 1, e).value), 1)
	t.eq([d["kind"], d["reason"]], ["incompatible", "unsupported_format_version"], "outra versão física")
	t.eq(CareerSnapshot.SCHEMA_VERSION, 6, "snapshot atual")


func _rehashed(b: PackedByteArray) -> PackedByteArray:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(b.slice(0, 80))
	return b.slice(0, 80) + ctx.finish() + b.slice(112)
