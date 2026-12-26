extends RefCounted
## DEV-026A T03 — codificador do formato 2 (§4.4): só os tipos do save, uma só
## forma de escrita, e bytes hostis recusados.

const Format := preload("res://persistence/saves/save_file_format.gd")
const NativeCodec := preload("res://persistence/saves/native_codec.gd")
const PL := preload("res://tests/fixtures/saves/pers_lab.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")


func test_round_trip(t) -> void:
	for value: Dictionary in [{}, {"a": null, "b": true, "c": [1, -9223372036854775807 - 1, "ção 東京", {}], "d": {"e": [[], [false]]}}, SF.created_snapshot(2611)]:
		var bytes := NativeCodec.encode(value)
		t.ok(bytes, "codifica")
		t.eq([NativeCodec.decode(bytes.value).value, var_to_bytes(NativeCodec.decode(bytes.value).value) == bytes.value], [value, true], "volta igual, nos mesmos bytes")


func test_foreign_types_are_refused(t) -> void:
	var ints: Array[int] = [1, 2]
	var texts: Array[String] = ["a"]
	var typed: Dictionary[String, int] = {"a": 1}
	var cases := {"float": 1.5, "NaN": NAN, "StringName": &"a", "NodePath": ^"a", "Vector2": Vector2.ONE, "PackedByteArray": PackedByteArray([1]),
			"PackedInt64Array": PackedInt64Array([1]), "Array[int]": ints, "Array[String] vazia": texts.slice(0, 0), "Dictionary tipado": typed,
			"chave inteira": {1: 1}, "chave StringName": {&"a": 1}, "chave null": {null: 1}, "Color": Color.RED}
	for name: String in cases:
		for value: Dictionary in [{"x": cases[name]}, {"x": [cases[name]]}, {"x": [{"y": cases[name]}]}]:
			t.is_false(NativeCodec.encode(value).is_ok, name + ": não grava")
			var read := NativeCodec.decode(var_to_bytes(value))
			t.is_false(read.is_ok, name + ": não lê")
			t.is_true(str(read.context.get("reason")).begins_with("type_"), "%s: %s" % [name, read.context.get("reason")])


func test_objects_never_come_back(t) -> void:
	Engine.print_error_messages = false
	var refused := [var_to_bytes_with_objects({"x": RefCounted.new()}), var_to_bytes({"x": Callable()}), var_to_bytes({"x": RID()})].map(
			func(bytes: PackedByteArray) -> bool: return NativeCodec.decode(bytes).is_ok)
	Engine.print_error_messages = true
	t.eq(refused, [false, false, false], "objeto, Callable e RID")


func test_depth(t) -> void:
	var nested := func(levels: int) -> Dictionary:
		var inner: Variant = 1
		for i in levels - 1:
			inner = [inner]
		return {"x": inner}
	t.ok(NativeCodec.decode(var_to_bytes(nested.call(64))), "64 níveis")
	t.eq(NativeCodec.decode(var_to_bytes(nested.call(66))).context.get("reason"), "type_too_deep", "além")


## Bytes que o motor aceita e o save não: sobra, repetição, outra forma de escrita.
func test_only_one_way_to_write(t) -> void:
	var good := var_to_bytes({"a": 1, "b": 2})
	t.eq(NativeCodec.decode(good + PackedByteArray([0, 0, 0, 0])).context.get("reason"), "not_canonical", "bytes a mais")
	var twice := good.duplicate()
	var at := _find(twice, "b".to_utf8_buffer())
	twice[at] = "a".to_utf8_buffer()[0]
	t.is_false(NativeCodec.decode(twice).is_ok, "chave repetida")
	var one := var_to_bytes({"a": 1})
	var wide := one.slice(0, one.size() - 8) + var_to_bytes(1 << 40)
	wide.encode_s64(wide.size() - 8, 1)
	t.is_false(NativeCodec.decode(wide).is_ok, "inteiro pequeno escrito em 64 bits")


## O motor anuncia no log cada leitura que falha; aqui elas são o esperado.
func test_damaged_bytes(t) -> void:
	Engine.print_error_messages = false
	var good := var_to_bytes({"a": [1, 2, {"b": "texto"}], "c": null})
	var accepted := range(good.size()).filter(func(size: int) -> bool: return NativeCodec.decode(good.slice(0, size)).is_ok)
	var huge := good.duplicate()
	huge.encode_u32(4, 0x7FFFFFFF)
	var impossible := NativeCodec.decode(huge)
	Engine.print_error_messages = true
	t.eq(accepted, [], "nenhum arquivo cortado é aceito")
	t.is_false(impossible.is_ok, "contagem impossível")
	for other: Variant in [null, 1, "x", [1], [{"a": 1}]]:
		t.eq(NativeCodec.decode(var_to_bytes(other)).context.get("reason"), "decode_failed", "a raiz não é um Dictionary")


## O arquivo de poucos KiB que levava o processo a 1,5 GB (LEV §3.5, C3): o teto do
## tamanho descomprimido recusa antes de decodificar.
func test_bomb_is_refused_by_the_ceiling(t) -> void:
	var empty := var_to_bytes({})
	var unit := 1 << 16
	var chunk := PackedByteArray()
	for i in unit:
		chunk.append_array(empty)
	var plain := PackedByteArray()
	for i in 122:  # 8 milhões
		plain.append_array(chunk)
	t.eq([empty.size(), plain.size() > Format.MAX_UNCOMPRESSED[2]], [8, true], "8 milhões de dicionários vazios")
	t.eq(Format.pack(2, 1, 1, 1, plain).context.get("reason"), "exceeds_uncompressed_limit", "não se grava")
	var bytes: PackedByteArray = Format.pack(1, 1, 1, 1, plain).value  # um arquivo que o declare
	bytes.encode_u16(4, 2)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes.slice(0, 80))
	bytes = bytes.slice(0, 80) + ctx.finish() + bytes.slice(112)
	t.is_true(bytes.size() < 100 * 1024, "%d bytes em disco" % bytes.size())
	t.eq(Format.decode(bytes, 1)["reason"], "exceeds_limit", "e recusado pelo tamanho declarado")


func _find(bytes: PackedByteArray, what: PackedByteArray) -> int:
	for i in bytes.size() - what.size() + 1:
		if bytes.slice(i, i + what.size()) == what:
			return i
	return -1
