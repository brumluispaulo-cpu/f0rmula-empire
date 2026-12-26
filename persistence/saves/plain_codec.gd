extends RefCounted
## Codec binário de dados simples para saves (DEV-008 §3). Sem perda de
## int64 (inclusive negativos e limites), float64 bit a bit, tipos exatos e
## Unicode. Não instancia objetos, recursos nem executa conteúdo: só os sete
## tipos abaixo existem no formato.
##
## Tags (1 byte) e corpo, little-endian:
##   0x00 null | 0x01 false | 0x02 true
##   0x03 int    : 8 bytes, int64 com sinal
##   0x04 float  : 8 bytes, IEEE-754 binary64 (só finitos)
##   0x05 String : u32 n + n bytes UTF-8 (validado: reencode idêntico)
##   0x06 Array  : u32 n + n valores
##   0x07 Dict   : u32 n + n pares (chave String sem tag + valor); chaves
##                 duplicadas são recusadas; a ordem gravada é a de inserção
##
## Fora do formato, recusados na codificação: StringName (seria convertido
## em String), chaves não String, Object/Callable/recursos, NaN e infinitos.
## Limites SIMÉTRICOS (C04): a codificação aplica os mesmos limites de nós,
## profundidade e tamanho de string da decodificação, e o total de bytes
## (MAX_ENCODED) é conferido antes de cada crescimento do buffer; a
## contagem de cada contêiner é conferida contra o orçamento de nós
## restante antes de percorrê-lo.
## Decodificação: cada comprimento é conferido contra os bytes restantes
## ANTES de alocar; limites de profundidade, de nós e de bytes de string;
## bytes sobrando ao fim são erro. Falhas: INVALID_STATE com `reason`.

const Result := preload("res://core/contracts/result.gd")

const T_NULL := 0
const T_FALSE := 1
const T_TRUE := 2
const T_INT := 3
const T_FLOAT := 4
const T_STRING := 5
const T_ARRAY := 6
const T_DICT := 7

const MAX_DEPTH := 64
## Limites iniciais (medidos no relatório): bem acima do snapshot atual.
const MAX_NODES := 4_000_000
const MAX_STRING_BYTES := 1_048_576
## Igual ao limite descomprimido do formato físico (64 MiB).
const MAX_ENCODED := 64 * 1024 * 1024


static func encode(value: Variant) -> Result:
	var out := PackedByteArray()
	var budget := {"nodes": 0}
	var err := _enc(value, out, 0, budget)
	if not err.is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": err})
	return Result.success(out)


static func _enc(v: Variant, out: PackedByteArray, depth: int, budget: Dictionary) -> String:
	if depth > MAX_DEPTH:
		return "too_deep"
	budget["nodes"] += 1
	if budget["nodes"] > MAX_NODES:
		return "too_many_nodes"
	if out.size() + 9 > MAX_ENCODED:
		return "too_large"
	match typeof(v):
		TYPE_NIL:
			out.append(T_NULL)
		TYPE_BOOL:
			out.append(T_TRUE if v else T_FALSE)
		TYPE_INT:
			out.append(T_INT)
			_put_i64(out, v)
		TYPE_FLOAT:
			if is_nan(v) or is_inf(v):
				return "non_finite_float"
			out.append(T_FLOAT)
			var b := PackedByteArray()
			b.resize(8)
			b.encode_double(0, v)
			out.append_array(b)
		TYPE_STRING:
			out.append(T_STRING)
			return _put_str(out, v)
		TYPE_ARRAY:
			if (v as Array).size() > MAX_NODES - budget["nodes"]:
				return "too_many_nodes"
			out.append(T_ARRAY)
			_put_u32(out, (v as Array).size())
			for item in v:
				var e := _enc(item, out, depth + 1, budget)
				if not e.is_empty():
					return e
		TYPE_DICTIONARY:
			if (v as Dictionary).size() > MAX_NODES - budget["nodes"]:
				return "too_many_nodes"
			out.append(T_DICT)
			_put_u32(out, (v as Dictionary).size())
			for k in v:
				if typeof(k) != TYPE_STRING:
					return "non_string_key"
				var ek := _put_str(out, k)
				if not ek.is_empty():
					return ek
				var e := _enc(v[k], out, depth + 1, budget)
				if not e.is_empty():
					return e
		_:
			return "unsupported_type"
	return ""


static func decode(bytes: PackedByteArray) -> Result:
	var r := _Reader.new(bytes)
	var v: Variant = r.value(0)
	if not r.error.is_empty():
		return Result.failure(Result.INVALID_STATE, {"reason": r.error})
	if r.pos != bytes.size():
		return Result.failure(Result.INVALID_STATE, {"reason": "trailing_bytes"})
	return Result.success(v)


## O valor em `path` (chaves de dicionários aninhados), lendo só até ele; null se
## não existe. Não prova que o resto dos bytes é válido: isso é de `decode`.
static func find(bytes: PackedByteArray, path: Array[String]) -> Result:
	var r := _Reader.new(bytes)
	var v: Variant = r.find(path)
	return Result.success(v) if r.error.is_empty() else Result.failure(Result.INVALID_STATE, {"reason": r.error})


static func _put_u32(out: PackedByteArray, n: int) -> void:
	var b := PackedByteArray()
	b.resize(4)
	b.encode_u32(0, n)
	out.append_array(b)


static func _put_i64(out: PackedByteArray, n: int) -> void:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_s64(0, n)
	out.append_array(b)


static func _put_str(out: PackedByteArray, s: String) -> String:
	var b := s.to_utf8_buffer()
	if b.size() > MAX_STRING_BYTES:
		return "string_too_long"
	if out.size() + 4 + b.size() > MAX_ENCODED:
		return "too_large"
	_put_u32(out, b.size())
	out.append_array(b)
	return ""


## Leitor com cursor; para no primeiro erro (sem exceções).
class _Reader:
	var bytes: PackedByteArray
	var pos := 0
	var nodes := 0
	var error := ""

	func _init(b: PackedByteArray) -> void:
		bytes = b

	func _need(n: int) -> bool:
		if n < 0 or pos + n > bytes.size():
			error = "truncated"
			return false
		return true

	func _u32() -> int:
		if not _need(4):
			return -1
		var n := bytes.decode_u32(pos)
		pos += 4
		return n

	func _str() -> String:
		var n := _u32()
		if not error.is_empty():
			return ""
		if n > MAX_STRING_BYTES:
			error = "string_too_long"
			return ""
		if not _need(n):
			return ""
		var raw := bytes.slice(pos, pos + n)
		pos += n
		# UTF-8 estrito: o motor decodifica de forma tolerante (troca sequências
		# inválidas por U+FFFD); a recodificação idêntica recusa formas longas,
		# surrogates, truncamentos e U+0000 (verificado por mutação: um
		# validador próprio adicional não mudava nenhum resultado).
		var s := raw.get_string_from_utf8()
		if s.to_utf8_buffer() != raw:
			error = "invalid_utf8"
			return ""
		return s

	func find(path: Array[String]) -> Variant:
		for depth in path.size():
			if not _need(1) or bytes[pos] != T_DICT:
				return null
			pos += 1
			var left := _u32()
			var found := false
			while left > 0 and error.is_empty() and not found:
				left -= 1
				found = _str() == path[depth]
				if error.is_empty() and not found:
					value(depth + 1)  # pula o valor
			if not error.is_empty() or not found:
				return null
		return value(path.size())

	func value(depth: int) -> Variant:
		if depth > MAX_DEPTH:
			error = "too_deep"
			return null
		nodes += 1
		if nodes > MAX_NODES:
			error = "too_many_nodes"
			return null
		if not _need(1):
			return null
		var tag := bytes[pos]
		pos += 1
		match tag:
			T_NULL:
				return null
			T_FALSE:
				return false
			T_TRUE:
				return true
			T_INT:
				if not _need(8):
					return null
				var i := bytes.decode_s64(pos)
				pos += 8
				return i
			T_FLOAT:
				if not _need(8):
					return null
				var f := bytes.decode_double(pos)
				pos += 8
				if is_nan(f) or is_inf(f):
					error = "non_finite_float"
					return null
				return f
			T_STRING:
				return _str()
			T_ARRAY:
				return _array(depth)
			T_DICT:
				return _dict(depth)
		error = "unknown_tag"
		return null

	func _array(depth: int) -> Variant:
		var n := _u32()
		if not error.is_empty():
			return null
		if n > bytes.size() - pos:  # cada item ocupa ao menos 1 byte
			error = "truncated"
			return null
		var a: Array = []
		for i in n:
			var item: Variant = value(depth + 1)
			if not error.is_empty():
				return null
			a.append(item)
		return a

	func _dict(depth: int) -> Variant:
		var n := _u32()
		if not error.is_empty():
			return null
		if n > (bytes.size() - pos) / 5:  # chave (4+) + tag (1)
			error = "truncated"
			return null
		var d := {}
		for i in n:
			var k := _str()
			if not error.is_empty():
				return null
			if d.has(k):
				error = "duplicate_key"
				return null
			var v: Variant = value(depth + 1)
			if not error.is_empty():
				return null
			d[k] = v
		return d
