extends RefCounted
## Decodificador JSON estrito dos catálogos (DEV-004 §3). Fronteira do adaptador:
## não é usado pelo núcleo nem pela simulação.
##
## Por que não `JSON.parse`: no Godot 4.7.2 ele aceita chaves duplicadas, vírgula
## final, `-0`, zeros à esquerda e caracteres de controle crus, e converte todo
## número em float (2^53 + 1 vira 2^53). Ver DEV-004-RELATORIO §3.
##
## Contrato:
## - Entrada em bytes UTF-8 estrito: sequência inválida, sobrelonga, surrogate
##   codificado ou BOM inicial são rejeitados (nada é substituído em silêncio).
## - Gramática RFC 8259, sem extensões: nada de comentários, vírgula final,
##   aspas simples, NaN/Infinity, nem conteúdo depois do valor raiz.
## - Números: apenas inteiros canônicos (`-?(0|[1-9][0-9]*)`), sem fração,
##   expoente nem `-0`, com -(2^53 - 1) <= n <= 2^53 - 1 (comparação direta,
##   sem módulo). Sinal `+` não é aceito. Resultado TYPE_INT exato.
##   Valores monetários usam string decimal (validada pelo esquema), não número.
## - Strings: escapes padrão; `\u0000` e surrogates desemparelhados rejeitados;
##   caracteres de controle crus (< 0x20) rejeitados. Limite `max_string_bytes`
##   em bytes BRUTOS do documento entre as aspas (as aspas delimitadoras não
##   contam): cada escape conta os bytes que ocupa no arquivo (2, 6 ou 12).
##   Vale para chaves e valores.
## - Objetos: chaves String; duplicata (comparada depois de desfazer os escapes)
##   rejeitada. A ordem do documento é preservada.
## - Limites técnicos verificados antes de alocar ou recursar.
## Erros: Result INVALID_STATE com {"reason", "offset"} (offset em bytes); o
## conteúdo do documento nunca é copiado para o diagnóstico.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")

const MAX_SAFE_INTEGER := 9007199254740991  # 2^53 - 1

const DEFAULT_LIMITS: Dictionary = {
	"max_bytes": 1048576,         # 1 MiB por arquivo
	"max_depth": 32,              # níveis de aninhamento
	"max_array_items": 10000,     # elementos por array (registros por catálogo)
	"max_object_members": 256,    # membros por objeto
	"max_string_bytes": 4096,     # bytes brutos de uma string, sem as aspas
}

const _QUOTE := 0x22
const _BACKSLASH := 0x5C

var _bytes: PackedByteArray
var _pos: int = 0
var _limits: Dictionary
var _error: Dictionary = {}


## Decodifica `bytes`. Sucesso: value = Dictionary/Array/String/int/bool/null.
static func parse(bytes: PackedByteArray, limits: Dictionary = DEFAULT_LIMITS) -> Result:
	var merged := DEFAULT_LIMITS.duplicate()
	merged.merge(limits, true)
	if bytes.size() > int(merged["max_bytes"]):
		return Result.failure(Result.INVALID_STATE, {"reason": "file_too_large", "size": bytes.size(), "limit": merged["max_bytes"]})
	if bytes.size() >= 3 and bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF:
		return Result.failure(Result.INVALID_STATE, {"reason": "bom_not_allowed", "offset": 0})
	var p := new()
	p._bytes = bytes
	p._limits = merged
	p._skip_ws()
	if p._at_end():
		return Result.failure(Result.INVALID_STATE, {"reason": "empty_document", "offset": p._pos})
	var value: Variant = p._value(0)
	if not p._error.is_empty():
		return Result.failure(Result.INVALID_STATE, p._error)
	p._skip_ws()
	if not p._at_end():
		return Result.failure(Result.INVALID_STATE, {"reason": "trailing_content", "offset": p._pos})
	return Result.success(value)


func _fail(reason: String) -> Variant:
	if _error.is_empty():
		_error = {"reason": reason, "offset": _pos}
	return null


func _at_end() -> bool:
	return _pos >= _bytes.size()


func _peek() -> int:
	return -1 if _at_end() else _bytes[_pos]


func _skip_ws() -> void:
	while not _at_end():
		var c := _bytes[_pos]
		if c == 0x20 or c == 0x09 or c == 0x0A or c == 0x0D:
			_pos += 1
		else:
			return


func _value(depth: int) -> Variant:
	_skip_ws()
	if _at_end():
		return _fail("unexpected_end")
	var c := _peek()
	if c == 0x7B:  # {
		return _object(depth + 1)
	if c == 0x5B:  # [
		return _array(depth + 1)
	if c == _QUOTE:
		return _string()
	if c == 0x2D or (c >= 0x30 and c <= 0x39):
		return _number()
	if c == 0x74:
		return _literal("true", true)
	if c == 0x66:
		return _literal("false", false)
	if c == 0x6E:
		return _literal("null", null)
	return _fail("unexpected_character")


func _literal(word: String, result: Variant) -> Variant:
	for i in word.length():
		if _at_end():
			return _fail("unexpected_end")
		if _bytes[_pos] != word.unicode_at(i):
			return _fail("invalid_literal")
		_pos += 1
	return result


func _object(depth: int) -> Variant:
	if depth > int(_limits["max_depth"]):
		return _fail("too_deep")
	_pos += 1  # {
	var out: Dictionary = {}
	_skip_ws()
	if _peek() == 0x7D:
		_pos += 1
		return out
	while true:
		_skip_ws()
		if _at_end():
			return _fail("unexpected_end")
		if _peek() != _QUOTE:
			return _fail("expected_key")
		var key_offset := _pos
		var key: Variant = _string()
		if not _error.is_empty():
			return null
		if out.has(key):
			_pos = key_offset
			return _fail("duplicate_key")
		if out.size() >= int(_limits["max_object_members"]):
			return _fail("too_many_members")
		_skip_ws()
		if _peek() != 0x3A:  # :
			return _fail("unexpected_end" if _at_end() else "expected_colon")
		_pos += 1
		var v: Variant = _value(depth)
		if not _error.is_empty():
			return null
		out[key] = v
		_skip_ws()
		var c := _peek()
		if c == 0x2C:  # ,
			_pos += 1
			_skip_ws()
			if _peek() == 0x7D:
				return _fail("trailing_comma")
			continue
		if c == 0x7D:
			_pos += 1
			return out
		return _fail("unexpected_end" if c == -1 else "expected_comma_or_end")
	return null


func _array(depth: int) -> Variant:
	if depth > int(_limits["max_depth"]):
		return _fail("too_deep")
	_pos += 1  # [
	var out: Array = []
	_skip_ws()
	if _peek() == 0x5D:
		_pos += 1
		return out
	while true:
		if out.size() >= int(_limits["max_array_items"]):
			return _fail("too_many_items")
		var v: Variant = _value(depth)
		if not _error.is_empty():
			return null
		out.append(v)
		_skip_ws()
		var c := _peek()
		if c == 0x2C:
			_pos += 1
			_skip_ws()
			if _peek() == 0x5D:
				return _fail("trailing_comma")
			continue
		if c == 0x5D:
			_pos += 1
			return out
		return _fail("unexpected_end" if c == -1 else "expected_comma_or_end")
	return null


func _number() -> Variant:
	var start := _pos
	if _peek() == 0x2D:
		_pos += 1
	if _at_end():
		return _fail("unexpected_end")
	var first := _peek()
	if first == 0x30:
		_pos += 1
		var after := _peek()
		if after >= 0x30 and after <= 0x39:
			_pos = start
			return _fail("leading_zero")
	elif first >= 0x31 and first <= 0x39:
		while not _at_end() and _peek() >= 0x30 and _peek() <= 0x39:
			_pos += 1
			if _pos - start > 20:
				_pos = start
				return _fail("integer_out_of_safe_range")
	else:
		return _fail("invalid_number")
	var c := _peek()
	if c == 0x2E or c == 0x65 or c == 0x45:  # . e E
		_pos = start
		return _fail("non_integer_number")
	var text := _bytes.slice(start, _pos).get_string_from_ascii()
	if text == "-0":
		_pos = start
		return _fail("negative_zero")
	var parsed := Int64.parse_canonical_string(text)
	# Comparação direta nos dois sinais (DEV-004-C01): absi(INT64_MIN) transborda
	# e continuaria negativo, escapando de um teste por módulo.
	if not parsed.is_ok or parsed.value < -MAX_SAFE_INTEGER or parsed.value > MAX_SAFE_INTEGER:
		_pos = start
		return _fail("integer_out_of_safe_range")
	return parsed.value


func _string() -> Variant:
	_pos += 1  # aspas de abertura
	var out := ""
	var chunk_start := _pos
	var total_bytes := 0
	while true:
		if _at_end():
			return _fail("unexpected_end")
		var c := _bytes[_pos]
		if c == _QUOTE:
			out += _bytes.slice(chunk_start, _pos).get_string_from_utf8()
			_pos += 1
			return out
		if c < 0x20:
			return _fail("control_character")
		if c == _BACKSLASH:
			out += _bytes.slice(chunk_start, _pos).get_string_from_utf8()
			var escape_start := _pos
			var escaped: Variant = _escape()
			if not _error.is_empty():
				return null
			# Bytes brutos realmente consumidos (DEV-004-C02): 2 para escapes
			# simples, 6 para \uXXXX e 12 para um par surrogate.
			total_bytes += _pos - escape_start
			if total_bytes > int(_limits["max_string_bytes"]):
				_pos = escape_start
				return _fail("string_too_long")
			out += escaped
			chunk_start = _pos
		elif c < 0x80:
			_pos += 1
			total_bytes += 1
		else:
			var n := _utf8_sequence_length()
			if n == 0:
				return _fail("invalid_utf8")
			_pos += n
			total_bytes += n
		if total_bytes > int(_limits["max_string_bytes"]):
			return _fail("string_too_long")
	return null


## Valida a sequência UTF-8 em _pos; devolve seu tamanho ou 0 se inválida
## (sobrelonga, surrogate, acima de U+10FFFF, continuação ausente).
func _utf8_sequence_length() -> int:
	var b0 := _bytes[_pos]
	var n := 0
	var lo := 0x80
	var hi := 0xBF
	if b0 >= 0xC2 and b0 <= 0xDF:
		n = 2
	elif b0 >= 0xE0 and b0 <= 0xEF:
		n = 3
		if b0 == 0xE0:
			lo = 0xA0
		elif b0 == 0xED:
			hi = 0x9F
	elif b0 >= 0xF0 and b0 <= 0xF4:
		n = 4
		if b0 == 0xF0:
			lo = 0x90
		elif b0 == 0xF4:
			hi = 0x8F
	else:
		return 0
	if _pos + n > _bytes.size():
		return 0
	for i in range(1, n):
		var b := _bytes[_pos + i]
		var min_b := lo if i == 1 else 0x80
		var max_b := hi if i == 1 else 0xBF
		if b < min_b or b > max_b:
			return 0
	return n


func _escape() -> Variant:
	_pos += 1  # barra invertida
	if _at_end():
		return _fail("unexpected_end")
	var c := _bytes[_pos]
	_pos += 1
	match c:
		_QUOTE:
			return "\""
		_BACKSLASH:
			return "\\"
		0x2F:
			return "/"
		0x62:
			return "\b"
		0x66:
			return "\f"
		0x6E:
			return "\n"
		0x72:
			return "\r"
		0x74:
			return "\t"
		0x75:
			return _unicode_escape()
	_pos -= 2
	return _fail("invalid_escape")


func _unicode_escape() -> Variant:
	var cp: int = _hex4()
	if cp < 0:
		return null
	if cp == 0:
		return _fail("nul_character")
	if cp >= 0xDC00 and cp <= 0xDFFF:
		return _fail("unpaired_surrogate")
	if cp >= 0xD800 and cp <= 0xDBFF:
		if _pos + 1 >= _bytes.size() or _bytes[_pos] != _BACKSLASH or _bytes[_pos + 1] != 0x75:
			return _fail("unpaired_surrogate")
		_pos += 2
		var low: int = _hex4()
		if low < 0:
			return null
		if low < 0xDC00 or low > 0xDFFF:
			return _fail("unpaired_surrogate")
		cp = 0x10000 + ((cp - 0xD800) << 10) + (low - 0xDC00)
	return String.chr(cp)


func _hex4() -> int:
	if _pos + 4 > _bytes.size():
		_fail("unexpected_end")
		return -1
	var v := 0
	for i in 4:
		var c := _bytes[_pos]
		var d := -1
		if c >= 0x30 and c <= 0x39:
			d = c - 0x30
		elif c >= 0x41 and c <= 0x46:
			d = c - 0x41 + 10
		elif c >= 0x61 and c <= 0x66:
			d = c - 0x61 + 10
		if d < 0:
			_fail("invalid_escape")
			return -1
		v = v * 16 + d
		_pos += 1
	return v
