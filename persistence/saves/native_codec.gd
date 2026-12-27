extends RefCounted
## Codificador do formato 2 (DEV-026A §4.4): a serialização binária do motor,
## `var_to_bytes`, sem objetos. O nome (CODEC) vai no índice do arquivo: se uma
## versão do Godot mudar os bytes da amostra, muda o nome, e o jogo antigo trata o
## arquivo como de outra versão, não como estragado.
##
## `bytes_to_var` aceita mais do que o save usa. Por isso `decode` só devolve um
## valor depois de conferir os tipos e de recodificar para os mesmos bytes: o que
## sobra, falta ou tem outra forma de escrita é recusado.

const Result := preload("res://core/contracts/result.gd")

const CODEC := "native-1"
const MAX_DEPTH := 64


static func encode(value: Variant) -> Result:
	var problem := type_problem(value)
	return Result.success(var_to_bytes(value)) if problem.is_empty() else _bad("type_" + problem)


static func decode(bytes: PackedByteArray) -> Result:
	if not _starts_as_dictionary(bytes):
		return _bad("decode_failed")
	var value: Variant = bytes_to_var(bytes)
	if typeof(value) != TYPE_DICTIONARY:
		return _bad("decode_failed")
	var problem := type_problem(value)
	if not problem.is_empty():
		return _bad("type_" + problem)
	return Result.success(value) if var_to_bytes(value) == bytes else _bad("not_canonical")


## Todo save é um Dictionary: outra coisa nem chega ao motor.
static func _starts_as_dictionary(bytes: PackedByteArray) -> bool:
	return bytes.size() >= 8 and bytes.decode_u32(0) & 0xFFFF == TYPE_DICTIONARY


## "" se só há null, bool, int, String, Array sem tipo declarado e Dictionary sem
## tipo declarado com chaves String, até MAX_DEPTH níveis; senão, o motivo. Com
## pilha própria, um nível por vez: a profundidade não depende da do motor.
static func type_problem(value: Variant) -> String:
	var level: Array = [value]
	var depth := 0
	while not level.is_empty():
		var next: Array = []
		for item: Variant in level:
			match typeof(item):
				TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
					pass
				TYPE_ARRAY:
					var list: Array = item
					if list.is_typed():
						return "typed_array"
					if depth == MAX_DEPTH:
						return "too_deep"
					for child: Variant in list:
						var type := typeof(child)  # os escalares, quase todos, não entram na pilha
						if type != TYPE_INT and type != TYPE_STRING and type != TYPE_BOOL and type != TYPE_NIL:
							next.append(child)
				TYPE_DICTIONARY:
					var dict: Dictionary = item
					if dict.is_typed():
						return "typed_dictionary"
					if depth == MAX_DEPTH:
						return "too_deep"
					for key: Variant in dict:
						if typeof(key) != TYPE_STRING:
							return "key_not_string"
						var child: Variant = dict[key]
						var type := typeof(child)
						if type != TYPE_INT and type != TYPE_STRING and type != TYPE_BOOL and type != TYPE_NIL:
							next.append(child)
				_:
					return type_string(typeof(item)).to_snake_case()
		level = next
		depth += 1
	return ""


static func _bad(reason: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason})
