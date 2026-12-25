extends RefCounted
## Formato físico de uma cópia de save (DEV-008 §3), versão física 1.
## Independente da `schemaVersion` lógica do snapshot, do `catalogVersion` e
## da versão do RNG, que viajam dentro do snapshot.
##
## Cabeçalho fixo de 112 bytes, little-endian:
##   0   magic "F1KS" (4)
##   4   formatVersion u16 = 1      6   headerSize u16 = 112
##   8   slot u8 (1..5)             9   compression u8 = 1 (DEFLATE)
##   10  reservado u16 = 0          12  reservado u32 = 0
##   16  generation s64 >= 1 (contador da cópia dentro do slot)
##   24  commit s64 >= 1 (ordem global de gravações entre slots)
##   32  uncompressedSize s64       40  compressedSize s64
##   48  SHA-256 do payload comprimido (32)
##   80  SHA-256 dos bytes 0..79 do cabeçalho (32)
## Payload: o snapshot lógico (envelope) codificado por PlainCodec e
## comprimido com DEFLATE.
##
## O hash do cabeçalho permite confiar em geração/ordem mesmo com o payload
## danificado; o hash do payload é conferido ANTES de descomprimir. SHA-256
## detecta corrupção acidental; não é assinatura contra adulteração
## deliberada e coerente (R-DEV006-02).
##
## decode() devolve sempre um Dictionary:
##   {kind: "ok"|"corrupt"|"incompatible", reason: String,
##    headerTrusted: bool, generation, commit, slot, envelope (só "ok")}

const Result := preload("res://core/contracts/result.gd")
const PlainCodec := preload("res://persistence/saves/plain_codec.gd")

const MAGIC := "F1KS"
const FORMAT_VERSION := 1
const HEADER_SIZE := 112
const COMPRESSION_DEFLATE := 1
const MAX_COMPRESSED := 16 * 1024 * 1024
const MAX_UNCOMPRESSED := 64 * 1024 * 1024
const MAX_FILE := HEADER_SIZE + MAX_COMPRESSED
const SLOT_MIN := 1
const SLOT_MAX := 5


static func encode(slot: int, generation: int, commit: int, envelope: Dictionary) -> Result:
	if slot < SLOT_MIN or slot > SLOT_MAX or generation < 1 or commit < 1:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_header_values"})
	var raw := PlainCodec.encode(envelope)
	if not raw.is_ok:
		return raw
	var plain: PackedByteArray = raw.value
	if plain.size() > MAX_UNCOMPRESSED:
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
	h.encode_u16(4, FORMAT_VERSION)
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


static func decode(bytes: PackedByteArray, expected_slot: int) -> Dictionary:
	var out := _open(bytes, expected_slot)
	if not out.has("plain"):
		return out
	var decoded := PlainCodec.decode(out["plain"])
	out.erase("plain")
	if not decoded.is_ok:
		return _with(out, "corrupt", "payload_" + str(decoded.context.get("reason")))
	if typeof(decoded.value) != TYPE_DICTIONARY:
		return _with(out, "corrupt", "payload_not_envelope")
	out["envelope"] = decoded.value
	return _with(out, "ok", "")


## Como `decode`, mas "ok" só garante cabeçalho, tamanhos e SHA-256 (PERF-025): do
## conteúdo lê o valor em `path`, em `found`, e nada além dele.
static func peek(bytes: PackedByteArray, expected_slot: int, path: Array[String]) -> Dictionary:
	var out := _open(bytes, expected_slot)
	if not out.has("plain"):
		return out
	var found := PlainCodec.find(out["plain"], path)
	out.erase("plain")
	if not found.is_ok:
		return _with(out, "corrupt", "payload_" + str(found.context.get("reason")))
	out["found"] = found.value
	return _with(out, "ok", "")


## Os bytes do cabeçalho, que levam o SHA-256 do conteúdo: iguais em dois arquivos
## que `peek` ou `decode` aceitou, os arquivos são iguais.
static func fingerprint(bytes: PackedByteArray) -> String:
	return bytes.slice(0, HEADER_SIZE).hex_encode()


## Cabeçalho, tamanhos, SHA-256 e descompressão. Se tudo confere, `plain` tem os
## bytes do snapshot; senão, kind e reason dizem o motivo.
static func _open(bytes: PackedByteArray, expected_slot: int) -> Dictionary:
	var out := {"kind": "corrupt", "reason": "", "headerTrusted": false, "generation": 0, "commit": 0, "slot": 0}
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
	if bytes.decode_u16(4) != FORMAT_VERSION:
		return _with(out, "incompatible", "unsupported_format_version")
	var header_error := _header_error(bytes, expected_slot)
	if not header_error.is_empty():
		out["headerTrusted"] = header_error != "wrong_slot" and header_error != "invalid_order"
		return _with(out, "corrupt", header_error)
	var plain_size := bytes.decode_s64(32)
	var packed_size := bytes.decode_s64(40)
	if plain_size > MAX_UNCOMPRESSED or packed_size > MAX_COMPRESSED:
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
