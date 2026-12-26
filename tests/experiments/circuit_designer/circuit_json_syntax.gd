extends RefCounted
## Valida a sintaxe antes de entregar os valores ao decodificador do Godot.
## O léxico preserva frações e expoentes e compara chaves após decodificar escapes.

const MAX_DEPTH := 32
const TOKEN := r'\G[ \t\r\n]*("(?:[^"\\\x00-\x1f]|\\(?:["\\/bfnrt]|u[0-9a-fA-F]{4}))*"|-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?|true|false|null|[{}\[\]:,]|\z)'

var _source: String
var _lexer := RegEx.new()
var _offset := 0
var _token: String
var _reason := "sintaxe inválida"


static func validate(source: String) -> String:
	var parser := new()
	parser._source = source
	if parser._lexer.compile(TOKEN) != OK:
		return "falha no léxico JSON"
	parser._next()
	if parser._token == "{" and parser._value(0) and parser._token.is_empty():
		return ""
	return "JSON: %s (offset %d)" % [parser._reason, parser._offset]


func _next() -> void:
	var found := _lexer.search(_source, _offset)
	if found == null:
		_token = "?"
	else:
		_token = found.get_string(1)
		_offset = found.get_end()


func _value(depth: int) -> bool:
	if depth >= MAX_DEPTH:
		_reason = "limite de aninhamento excedido"
		return false
	match _token:
		"{":
			return _collection("}", true, depth)
		"[":
			return _collection("]", false, depth)
		"", "?", "}", "]", ":", ",":
			return false
		_:
			_next()
			return true


func _collection(end: String, object: bool, depth: int) -> bool:
	_next()
	if _token == end:
		_next()
		return true
	var keys: Dictionary = {}
	while true:
		if object and not _member(keys):
			return false
		if not _value(depth + 1):
			return false
		if _token == end:
			_next()
			return true
		if _token != ",":
			return false
		_next()
	return false


func _member(keys: Dictionary) -> bool:
	if not _token.begins_with('"'):
		return false
	var key: Variant = JSON.parse_string(_token)
	if typeof(key) != TYPE_STRING:
		return false
	if keys.has(key):
		_reason = "chave repetida"
		return false
	keys[key] = true
	_next()
	if _token != ":":
		return false
	_next()
	return true


## Valida os bytes antes de chamar o decodificador, que registra erro em UTF-8
## malformado. Os limites excluem overlong, surrogates e valores acima de U+10FFFF.
static func valid_utf8(bytes: PackedByteArray) -> bool:
	var i := 0
	while i < bytes.size():
		var lead := bytes[i]
		i += 1
		if lead <= 0x7f:
			continue
		if lead < 0xc2 or lead > 0xf4:
			return false
		var count := 1 if lead < 0xe0 else (2 if lead < 0xf0 else 3)
		if i + count > bytes.size():
			return false
		var first := bytes[i]
		if (lead == 0xe0 and first < 0xa0) or (lead == 0xed and first >= 0xa0) \
				or (lead == 0xf0 and first < 0x90) or (lead == 0xf4 and first >= 0x90):
			return false
		for j in range(i, i + count):
			if bytes[j] < 0x80 or bytes[j] > 0xbf:
				return false
		i += count
	return true
