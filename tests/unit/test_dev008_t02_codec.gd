extends RefCounted
## DEV-008 T02 — codec e formato físico: tipos exatos, int64 extremos,
## Unicode, round-trip do snapshot e do RNG, corrupção (hash, tamanho,
## truncamento, bytes extras), limites, versões, duplicidades, tipos
## indevidos; migração v1 válida e incompatível sem alterar bytes.

const Codec := preload("res://persistence/saves/plain_codec.gd")
const FormatV1 := preload("res://tests/fixtures/saves/format_v1.gd")
const Format := preload("res://persistence/saves/save_file_format.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Result := preload("res://core/contracts/result.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_snapshots.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const INT64_MIN := -9223372036854775807 - 1
const INT64_MAX := 9223372036854775807


func _rt(t, v: Variant, label: String) -> void:
	var e := Codec.encode(v)
	t.ok(e, "%s: codifica" % label)
	if not e.is_ok:
		return
	var d := Codec.decode(e.value)
	t.ok(d, "%s: decodifica" % label)
	t.is_true(d.is_ok and ExactCompare.equals(d.value, v), "%s: igualdade exata com tipos" % label)


func test_types_extremes_and_unicode(t) -> void:
	for v in [null, true, false, 0, -1, 1, INT64_MIN, INT64_MAX, 2147483646, -2147483648, 4294967296]:
		_rt(t, v, "escalar %s" % str(v))
	for f in [0.0, -0.5, 0.1, 1e300, -1e-300, 123456789.125]:
		_rt(t, f, "float %s" % str(f))
	_rt(t, [1, 1.0, "1", true], "int, float, String e bool distintos")
	for s in ["", "Fórmula 1000", "東京 チーム", "فريق", "👨‍👩‍👧 ❤️‍🔥", "Café", "a".repeat(5000)]:
		_rt(t, s, "texto %s" % s.substr(0, 12).c_escape())
	_rt(t, {"a": [1, {"b": [INT64_MIN, {"c": "ç"}]}], "": null, "z": {}}, "aninhado")
	var deep: Variant = 1
	for i in Codec.MAX_DEPTH:
		deep = [deep]
	_rt(t, deep, "profundidade máxima")


func test_encode_rejects_out_of_format(t) -> void:
	var too_deep: Variant = 1
	for i in Codec.MAX_DEPTH + 2:
		too_deep = [too_deep]
	var cases := [[&"nome", "unsupported_type"], [{1: "x"}, "non_string_key"], [{&"k": 1}, "non_string_key"],
			[RefCounted.new(), "unsupported_type"], [NAN, "non_finite_float"], [INF, "non_finite_float"],
			[Vector2(1, 2), "unsupported_type"], [too_deep, "too_deep"], ["x".repeat(Codec.MAX_STRING_BYTES + 1), "string_too_long"]]
	for c in cases:
		var r := Codec.encode(c[0])
		t.eq([r.is_ok, r.context.get("reason")], [false, c[1]], "recusa %s" % c[1])


func test_decode_rejects_malformed(t) -> void:
	var ok: PackedByteArray = Codec.encode({"k": [1, "ab"]}).value
	var bad := 0
	for n in ok.size():
		if not Codec.decode(ok.slice(0, n)).is_ok:
			bad += 1
	t.eq(bad, ok.size(), "todo prefixo truncado é recusado")
	t.eq(Codec.decode(ok + PackedByteArray([0])).context.get("reason"), "trailing_bytes", "bytes extras")
	t.eq(Codec.decode(PackedByteArray([9])).context.get("reason"), "unknown_tag", "tag desconhecida")
	var dup := PackedByteArray([7, 2, 0, 0, 0, 1, 0, 0, 0, 97, 0, 1, 0, 0, 0, 97, 0])
	t.eq(Codec.decode(dup).context.get("reason"), "duplicate_key", "chave duplicada")
	for raw in [[0xC0, 0x80], [0xED, 0xA0, 0x80], [0xF4, 0x90, 0x80, 0x80], [0xE2, 0x82], [0x80], [0x00], [0xFF]]:
		var b := PackedByteArray([5, raw.size(), 0, 0, 0]) + PackedByteArray(raw)
		t.eq(Codec.decode(b).context.get("reason"), "invalid_utf8", "UTF-8 inválido %s" % [raw])
	var huge_str := PackedByteArray([5, 0xFF, 0xFF, 0xFF, 0x7F])
	t.eq(Codec.decode(huge_str).context.get("reason"), "string_too_long", "string gigante recusada antes de alocar")
	var huge_arr := PackedByteArray([6, 0xFF, 0xFF, 0xFF, 0x7F, 0])
	t.eq(Codec.decode(huge_arr).context.get("reason"), "truncated", "contagem gigante recusada antes de alocar")
	var nan := PackedByteArray([4]) + PackedByteArray([0, 0, 0, 0, 0, 0, 0xF8, 0x7F])
	t.eq(Codec.decode(nan).context.get("reason"), "non_finite_float", "NaN gravado recusado")


func test_snapshot_round_trip_and_format(t) -> void:
	for snap in [SF.draft_snapshot(77, "Equipe Ação 東京"), SF.created_snapshot(88)]:
		var f := Format.encode(3, 5, 9, snap)
		t.ok(f, "formato codifica")
		var d := Format.decode(f.value, 3)
		t.eq([d["kind"], d["generation"], d["commit"], d["slot"]], ["ok", 5, 9, 3], "cabeçalho lido")
		t.is_true(ExactCompare.equals(d["envelope"], snap), "snapshot (estado, sequência, RNG) idêntico")
		t.eq(d["envelope"]["payload"]["rng"], snap["payload"]["rng"], "RNG preservado")


func _rehash(b: PackedByteArray) -> PackedByteArray:
	var out := b.duplicate()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(out.slice(0, 80))
	var h := ctx.finish()
	for i in 32:
		out[80 + i] = h[i]
	return out


func test_format_corruption_versions_and_limits(t) -> void:
	var good: PackedByteArray = Format.encode(2, 4, 7, SF.draft_snapshot()).value
	var header_hits := {}
	for i in [0, 3, 4, 9, 16, 30, 47, 60, 90, 111]:
		var b := good.duplicate()
		b[i] = b[i] ^ 0x01
		header_hits[Format.decode(b, 2)["reason"]] = true
	t.is_true(header_hits.keys().all(func(k): return k in ["not_a_save", "header_corrupt"]), "cabeçalho danificado: %s" % [header_hits.keys()])
	var p := good.duplicate()
	p[Format.HEADER_SIZE + 5] = p[Format.HEADER_SIZE + 5] ^ 0xFF
	var pd := Format.decode(p, 2)
	t.eq([pd["kind"], pd["reason"], pd["headerTrusted"], pd["generation"]], ["corrupt", "payload_corrupt", true, 4], "payload danificado com geração confiável")
	t.eq(Format.decode(good.slice(0, good.size() - 1), 2)["reason"], "size_mismatch", "truncado")
	t.eq(Format.decode(good + PackedByteArray([1]), 2)["reason"], "size_mismatch", "bytes extras")
	t.eq(Format.decode(good.slice(0, 50), 2)["reason"], "truncated_header", "cabeçalho truncado")
	t.eq(Format.decode(good, 4)["reason"], "wrong_slot", "slot do cabeçalho diferente do diretório")
	var future := good.duplicate()
	future.encode_u16(4, 3)
	var dv := Format.decode(_rehash(future), 2)
	t.eq([dv["kind"], dv["reason"]], ["incompatible", "unsupported_format_version"], "versão física futura")
	var big := good.duplicate()
	big.encode_s64(32, Format.MAX_UNCOMPRESSED[2] + 1)
	t.eq(Format.decode(_rehash(big), 2)["reason"], "exceeds_limit", "tamanho declarado acima do limite, antes de descomprimir")
	var flags := good.duplicate()
	flags.encode_u32(12, 1)
	t.eq(Format.decode(_rehash(flags), 2)["reason"], "header_invalid", "campo reservado")
	t.eq(Format.encode(6, 1, 1, SF.draft_snapshot()).context.get("reason"), "invalid_header_values", "slot fora da faixa")
	t.eq(Format.encode(1, 0, 1, SF.draft_snapshot()).context.get("reason"), "invalid_header_values", "geração zero")


func test_v1_migration_without_touching_bytes(t) -> void:
	var root := SF.new_root()
	var st = SF.store(root)
	var v1 := Legacy.as_v1(SF.draft_snapshot(55, "Legado"))
	DirAccess.make_dir_recursive_absolute(root + "/slot_1")
	var bytes: PackedByteArray = FormatV1.encode(1, 1, 1, v1).value
	SF.write_bytes(SF.file(root, 1, "copy_a.f1s"), bytes)
	var l: Result = st.load_slot("slot:1")
	t.ok(l, "v1 válido carrega (convertido em memória)")
	t.eq(l.value["envelope"]["schemaVersion"], 1, "envelope lido continua v1")
	t.eq(SF.read_bytes(SF.file(root, 1, "copy_a.f1s")), bytes, "bytes intactos após carregar")
	var bad: Dictionary = v1.duplicate(true)
	bad["payload"]["state"]["draft"]["name"] = " Legado"
	DirAccess.make_dir_recursive_absolute(root + "/slot_2")
	var bad_bytes: PackedByteArray = FormatV1.encode(2, 1, 2, bad).value
	SF.write_bytes(SF.file(root, 2, "copy_a.f1s"), bad_bytes)
	var info: Dictionary = st.inspect("slot:2").value
	t.eq([info["state"], info["reason"]], ["incompatible", "snapshot_v1_name_incompatible"], "v1 incompatível explícito (R-DEV006-03)")
	var lb: Result = st.load_slot("slot:2")
	t.fails(lb, Result.NOT_IMPLEMENTED, "não carrega nem converte")
	t.eq(st.write_snapshot("slot:2", SF.draft_snapshot(56)).context.get("reason"), "slot_incompatible", "nunca sobrescrito automaticamente")
	t.eq(SF.read_bytes(SF.file(root, 2, "copy_a.f1s")), bad_bytes, "bytes preservados")
	SF.wipe(root)
