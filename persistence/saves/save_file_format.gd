extends RefCounted
## Formato físico de uma cópia de save (DEV-008 §3, DEV-026A §4.3). Lê as versões
## físicas 1 e 2; grava só a 2. A versão física é independente da `schemaVersion`
## lógica do snapshot, do `catalogVersion` e da versão do RNG.
##
## Cabeçalho fixo de 112 bytes, little-endian, igual nas duas versões:
##   0   magic "F1KS" (4)
##   4   formatVersion u16 = 1 ou 2 6   headerSize u16 = 112
##   8   slot u8 (1..5)             9   compression u8 = 1 (DEFLATE)
##   10  reservado u16 = 0          12  reservado u32 = 0
##   16  generation s64 >= 1 (contador da cópia dentro do slot)
##   24  commit s64 >= 1 (ordem global de gravações entre slots)
##   32  uncompressedSize s64       40  compressedSize s64
##   48  SHA-256 do payload comprimido (32)
##   80  SHA-256 dos bytes 0..79 do cabeçalho (32)
## Payload, comprimido com DEFLATE. Versão 1: o snapshot lógico em PlainCodec.
## Versão 2: tamanho do índice (u32, até 4 KiB), o índice e o snapshot, os dois em
## NativeCodec. Índice, exatamente INDEX_KEYS: de que jogo e de que carreira é o
## arquivo, sem decodificar o snapshot.
##
## Ordem na versão 2 (§4.4): cabeçalho e hashes; índice legível; codec conhecido;
## nada no índice que este jogo não conheça; só então o snapshot, que tem de
## coincidir com o índice. O que é de outra versão é incompatível, preservado;
## o que está errado é corrompido.
##
## O hash do cabeçalho permite confiar em geração/ordem mesmo com o payload
## danificado; o hash do payload é conferido ANTES de descomprimir. SHA-256
## detecta corrupção acidental; não é assinatura contra adulteração
## deliberada e coerente (R-DEV006-02).
##
## decode() devolve sempre um Dictionary:
##   {kind: "ok"|"corrupt"|"incompatible", reason: String,
##    headerTrusted: bool, generation, commit, slot, format, envelope (só "ok")}

const Result := preload("res://core/contracts/result.gd")
const PlainCodec := preload("res://persistence/saves/plain_codec.gd")
const NativeCodec := preload("res://persistence/saves/native_codec.gd")
const CareerSnapshot := preload("res://core/domain/career/career_snapshot.gd")
const CatalogContentRules := preload("res://core/domain/catalogs/catalog_content_rules.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")

const MAGIC := "F1KS"
const FORMAT_VERSION := 2
const PLAIN_FORMAT := 1  # DEV-008: só leitura
const HEADER_SIZE := 112
const COMPRESSION_DEFLATE := 1
const MAX_COMPRESSED := 16 * 1024 * 1024
## Por versão física. O decodificador do motor aloca antes de se poder contar os
## itens: o teto do formato 2 é o que limita a memória de um arquivo adulterado.
const MAX_UNCOMPRESSED := {PLAIN_FORMAT: 64 * 1024 * 1024, FORMAT_VERSION: 32 * 1024 * 1024}
const MAX_INDEX := 4 * 1024
const CODEC := "codec"
const CAREER_ID := "careerId"
const INDEX_KEYS := {CODEC: TYPE_STRING, "schemaVersion": TYPE_INT, "catalogVersion": TYPE_STRING, "rngVersion": TYPE_STRING,
		"modality": TYPE_STRING, "sectionVersions": TYPE_DICTIONARY, CAREER_ID: TYPE_STRING}
const MAX_FILE := HEADER_SIZE + MAX_COMPRESSED
const SLOT_MIN := 1
const SLOT_MAX := 5
const _CAREER_PATH: Array[String] = ["payload", "state", "careerId"]
const _SCHEMA_PATH: Array[String] = ["schemaVersion"]
const _CATALOG_PATH: Array[String] = ["payload", "state", "catalogVersion"]


static func encode(slot: int, generation: int, commit: int, envelope: Dictionary) -> Result:
	var index := NativeCodec.encode(index_for(envelope))
	if not index.is_ok:
		return index
	var body := NativeCodec.encode(envelope)
	if not body.is_ok:
		return body
	if index.value.size() > MAX_INDEX:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "index_too_large"})
	var plain := PackedByteArray()
	plain.resize(4)
	plain.encode_u32(0, index.value.size())
	plain.append_array(index.value)
	plain.append_array(body.value)
	return pack(FORMAT_VERSION, slot, generation, commit, plain)


## Cabeçalho e compressão sobre um payload já codificado.
static func pack(version: int, slot: int, generation: int, commit: int, plain: PackedByteArray) -> Result:
	if slot < SLOT_MIN or slot > SLOT_MAX or generation < 1 or commit < 1:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_header_values"})
	if plain.size() > MAX_UNCOMPRESSED[version]:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "exceeds_uncompressed_limit"})
	var packed := plain.compress(FileAccess.COMPRESSION_DEFLATE)
	if packed.size() > MAX_COMPRESSED:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "exceeds_compressed_limit"})
	var h := PackedByteArray()
	h.resize(HEADER_SIZE)
	h.fill(0)
	var magic := MAGIC.to_ascii_buffer()
	for i in 4:
		h[i] = magic[i]
	h.encode_u16(4, version)
	h.encode_u16(6, HEADER_SIZE)
	h[8] = slot
	h[9] = COMPRESSION_DEFLATE
	h.encode_s64(16, generation)
	h.encode_s64(24, commit)
	h.encode_s64(32, plain.size())
	h.encode_s64(40, packed.size())
	_put(h, 48, _sha(packed))
	_put(h, 80, _sha(h.slice(0, 80)))
	return Result.success(h + packed)


## O índice do arquivo que guarda `envelope`.
static func index_for(envelope: Variant) -> Dictionary:
	return {CODEC: NativeCodec.CODEC}.merged(CareerSnapshot.index_of(envelope))


## `known`: CareerSnapshot.current_index do jogo em uso; {} = sem conferir módulos.
static func decode(bytes: PackedByteArray, expected_slot: int, known: Dictionary = {}) -> Dictionary:
	var out := _open(bytes, expected_slot)
	if not out.has("plain"):
		return out
	var decoded: Result
	if out["format"] == PLAIN_FORMAT:
		decoded = PlainCodec.decode(out["plain"])
	else:
		if not _read_index(out, known):
			return out
		decoded = NativeCodec.decode((out["plain"] as PackedByteArray).slice(4 + (out["plain"] as PackedByteArray).decode_u32(0)))
	out.erase("plain")
	if not decoded.is_ok:
		return _with(out, "corrupt", "payload_" + str(decoded.context.get("reason")))
	if typeof(decoded.value) != TYPE_DICTIONARY:
		return _with(out, "corrupt", "payload_not_envelope")
	if out["format"] != PLAIN_FORMAT and not ExactCompare.equals(index_for(decoded.value), out["index"]):
		return _with(out, "corrupt", "index_mismatch")
	out["envelope"] = decoded.value
	return _with(out, "ok", "")


## Como `decode`, mas "ok" só garante cabeçalho, tamanhos, SHA-256 e índice
## (PERF-025, DEV-026A §4.7): do conteúdo entrega `careerId` e nada além dele. Na
## versão 1, sem índice, lê também o esquema e o catálogo, para o aviso de cópia de
## outra versão; o que só a validação mostraria fica para a gravação
## (PEND-026A-03).
static func peek(bytes: PackedByteArray, expected_slot: int, known: Dictionary = {}) -> Dictionary:
	var out := _open(bytes, expected_slot)
	if not out.has("plain"):
		return out
	if out["format"] != PLAIN_FORMAT:
		if not _read_index(out, known):
			return out
		out.erase("plain")
		out[CAREER_ID] = out["index"][CAREER_ID]
		return _with(out, "ok", "")
	var plain: PackedByteArray = out["plain"]
	out.erase("plain")
	var found := {}
	for path: Array[String] in [_CAREER_PATH, _SCHEMA_PATH, _CATALOG_PATH]:
		var value := PlainCodec.find(plain, path)
		if not value.is_ok:
			return _with(out, "corrupt", "payload_" + str(value.context.get("reason")))
		found[path[-1]] = value.value
	out[CAREER_ID] = found[CAREER_ID]  # também na incompatível: é o ID de uma carreira que existe
	if typeof(found["schemaVersion"]) == TYPE_INT and found["schemaVersion"] > CareerSnapshot.SCHEMA_VERSION:
		return _with(out, "incompatible", "snapshot_unsupported_schema_version")
	if _is_unknown_catalog(found["catalogVersion"], known):
		return _with(out, "incompatible", "snapshot_catalog_version_mismatch")
	return _with(out, "ok", "")


## O arquivo foi gravado por um jogo igual a este? Compara tudo, menos a carreira.
static func is_current(index: Dictionary, known: Dictionary) -> bool:
	if known.is_empty() or index.is_empty():
		return false
	var other := index.duplicate()
	other.erase(CAREER_ID)
	return ExactCompare.equals(other, {CODEC: NativeCodec.CODEC}.merged(known))


## Põe em `out` o índice conferido. false: kind e reason dizem o motivo.
static func _read_index(out: Dictionary, known: Dictionary) -> bool:
	var plain: PackedByteArray = out["plain"]
	var size := plain.decode_u32(0) if plain.size() >= 4 else 0
	var read := NativeCodec.decode(plain.slice(4, 4 + size)) if size > 0 and size <= MAX_INDEX and 4 + size <= plain.size() \
			else Result.failure(Result.INVALID_ARGUMENT, {})
	var problem := ["corrupt", "index_invalid"] if not read.is_ok else _index_problem(read.value, known)
	if problem.is_empty():
		out["index"] = read.value
		return true
	out.erase("plain")
	if problem[0] == "incompatible" and typeof(read.value.get(CAREER_ID)) == TYPE_STRING:
		out[CAREER_ID] = read.value[CAREER_ID]
	_with(out, problem[0], problem[1])
	return false


## [kind, reason] ou []. Primeiro o codec, mesmo que falte campo; depois o que este
## jogo não conhece; por último o que falta ou tem outro tipo. O nome de um campo
## a mais vem do arquivo e não vai para o motivo.
static func _index_problem(index: Dictionary, known: Dictionary) -> Array:
	if typeof(index.get(CODEC)) == TYPE_STRING and index[CODEC] != NativeCodec.CODEC:
		return ["incompatible", "index_unknown_codec"]
	for key: String in index:
		if not INDEX_KEYS.has(key):
			return ["incompatible", "index_unknown_field"]
	var expected := {"schemaVersion": CareerSnapshot.SUPPORTED_SCHEMA_VERSIONS,
			"rngVersion": [CareerSnapshot.current_index("", [])["rngVersion"]], "modality": [CareerSnapshot.current_index("", [])["modality"]]}
	for key: String in expected:
		if index.has(key) and typeof(index[key]) == INDEX_KEYS[key] and not expected[key].has(index[key]):
			return ["incompatible", "index_unknown_" + key]
	if _is_unknown_catalog(index.get("catalogVersion"), known):
		return ["incompatible", "index_unknown_catalogVersion"]
	if not known.is_empty() and typeof(index.get("sectionVersions")) == TYPE_DICTIONARY:
		for id: String in index["sectionVersions"]:
			var version: Variant = index["sectionVersions"][id]
			if not known["sectionVersions"].has(id) or (typeof(version) == TYPE_INT and version > known["sectionVersions"][id]):
				return ["incompatible", "index_unknown_sectionVersions"]
	for key: String in INDEX_KEYS:
		if typeof(index.get(key)) != INDEX_KEYS[key]:
			return ["corrupt", "index_invalid"]
	return []


## Catálogo que este jogo não usa nem sabe converter. A mesma regra nos dois formatos.
static func _is_unknown_catalog(version: Variant, known: Dictionary) -> bool:
	return not known.is_empty() and typeof(version) == TYPE_STRING and version != known["catalogVersion"] \
			and not CatalogContentRules.compatible_from(known["catalogVersion"]).has(version)


## Os bytes do cabeçalho, que levam o SHA-256 do conteúdo: iguais em dois arquivos
## que `peek` ou `decode` aceitou, os arquivos são iguais.
static func fingerprint(bytes: PackedByteArray) -> String:
	return bytes.slice(0, HEADER_SIZE).hex_encode()


## Cabeçalho, tamanhos, SHA-256 e descompressão. Se tudo confere, `plain` tem os
## bytes do snapshot; senão, kind e reason dizem o motivo.
static func _open(bytes: PackedByteArray, expected_slot: int) -> Dictionary:
	var out := {"kind": "corrupt", "reason": "", "headerTrusted": false, "generation": 0, "commit": 0, "slot": 0, "format": 0}
	if bytes.size() < HEADER_SIZE:
		return _with(out, "corrupt", "truncated_header")
	if bytes.slice(0, 4).get_string_from_ascii() != MAGIC:
		return _with(out, "corrupt", "not_a_save")
	if _sha(bytes.slice(0, 80)) != bytes.slice(80, 112):
		return _with(out, "corrupt", "header_corrupt")
	out["headerTrusted"] = true
	out["slot"] = bytes[8]
	out["generation"] = bytes.decode_s64(16)
	out["commit"] = bytes.decode_s64(24)
	out["format"] = bytes.decode_u16(4)
	if not MAX_UNCOMPRESSED.has(out["format"]):
		return _with(out, "incompatible", "unsupported_format_version")
	var header_error := _header_error(bytes, expected_slot)
	if not header_error.is_empty():
		out["headerTrusted"] = header_error != "wrong_slot" and header_error != "invalid_order"
		return _with(out, "corrupt", header_error)
	var plain_size := bytes.decode_s64(32)
	var packed_size := bytes.decode_s64(40)
	if plain_size > MAX_UNCOMPRESSED[out["format"]] or packed_size > MAX_COMPRESSED:
		return _with(out, "incompatible", "exceeds_limit")
	if packed_size != bytes.size() - HEADER_SIZE or plain_size < 1:
		return _with(out, "corrupt", "size_mismatch")
	var packed := bytes.slice(HEADER_SIZE)
	if _sha(packed) != bytes.slice(48, 80):
		return _with(out, "corrupt", "payload_corrupt")
	# `decompress` com o tamanho declarado: saída maior que o declarado falha e
	# menor é recusada abaixo. NÃO usar `decompress_dynamic`: no 4.7.2 ele
	# entra em laço infinito com bytes após o fim do fluxo DEFLATE
	# (reproduzido). Limitação: bytes inertes após o fim do fluxo não são
	# detectáveis por esta API; só existem com hash recalculado de propósito
	# e não alteram os dados decodificados (C04).
	var plain := packed.decompress(plain_size, FileAccess.COMPRESSION_DEFLATE)
	if plain.size() != plain_size:
		return _with(out, "corrupt", "decompress_failed")
	out["plain"] = plain
	return out


static func _header_error(b: PackedByteArray, expected_slot: int) -> String:
	if b.decode_u16(6) != HEADER_SIZE or b[9] != COMPRESSION_DEFLATE or b.decode_u16(10) != 0 or b.decode_u32(12) != 0:
		return "header_invalid"
	if b[8] != expected_slot:
		return "wrong_slot"
	if b.decode_s64(16) < 1 or b.decode_s64(24) < 1:
		return "invalid_order"
	return ""


static func _with(out: Dictionary, kind: String, reason: String) -> Dictionary:
	out["kind"] = kind
	out["reason"] = reason
	return out


static func _sha(b: PackedByteArray) -> PackedByteArray:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(b)
	return ctx.finish()


static func _put(dst: PackedByteArray, at: int, src: PackedByteArray) -> void:
	for i in src.size():
		dst[at + i] = src[i]
