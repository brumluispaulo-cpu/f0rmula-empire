extends RefCounted
## Dados simples ("plain data") que podem cruzar fronteiras: null, bool, int,
## float finito, String, StringName e Array/Dictionary compostos desses tipos
## (chaves de Dictionary: String, StringName ou int). Proíbe Object/Node/Resource,
## Callable, NaN e Inf. Garante que estados e DTOs possam ser copiados por
## `duplicate(true)` sem compartilhar referências mutáveis.

const Result := preload("res://core/contracts/result.gd")

const MAX_DEPTH := 64


static func validate(v: Variant) -> Result:
	if is_storable(v):
		return Result.success(v)
	var problem := _find_problem(v, "$", 0)
	if problem.is_empty():
		return Result.success(v)
	return Result.failure(Result.INVALID_ARGUMENT, problem)


## Dados simples só com chaves e textos String (o que o save grava). Uma
## passagem, sem montar caminhos de diagnóstico.
static func is_storable(v: Variant) -> bool:
	return _scan(v, 0, false)


## `is_storable`, e ainda trava contra escrita cada contêiner aprovado
## (PERF-011). Um contêiner só é travado depois de todo o seu conteúdo: por
## isso o que já está travado não é percorrido de novo. Usar só em estado
## próprio, onde nada mais trava contêineres. false: parte pode ter sido travada.
static func seal(v: Variant) -> bool:
	return _scan(v, 0, true)


static func _scan(v: Variant, depth: int, lock: bool) -> bool:
	if depth > MAX_DEPTH:
		return false
	match typeof(v):
		TYPE_ARRAY:
			var list: Array = v
			if lock and list.is_read_only():
				return true
			for item: Variant in list:
				if not _scan(item, depth + 1, lock):
					return false
			if lock:
				list.make_read_only()
			return true
		TYPE_DICTIONARY:
			var dict: Dictionary = v
			if lock and dict.is_read_only():
				return true
			for key: Variant in dict:
				# Os escalares ficam aqui dentro: são quase todos os valores, e uma
				# chamada para cada um dominaria o tempo.
				var value: Variant = dict[key]
				var type := typeof(value)
				if typeof(key) != TYPE_STRING:
					return false
				if type == TYPE_INT or type == TYPE_STRING or type == TYPE_BOOL:
					if depth >= MAX_DEPTH:
						return false
				elif not _scan(value, depth + 1, lock):
					return false
			if lock:
				dict.make_read_only()
			return true
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return true
		TYPE_FLOAT:
			return is_finite(v)
	return false


## Cópia profunda defensiva, apenas para dados já validados.
static func deep_copy(v: Variant) -> Variant:
	match typeof(v):
		TYPE_ARRAY:
			return (v as Array).duplicate(true)
		TYPE_DICTIONARY:
			return (v as Dictionary).duplicate(true)
		_:
			return v


static func _find_problem(v: Variant, path: String, depth: int) -> Dictionary:
	if depth > MAX_DEPTH:
		return {"reason": "too_deep", "path": path}
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_STRING_NAME:
			return {}
		TYPE_FLOAT:
			if is_nan(v) or is_inf(v):
				return {"reason": "non_finite_float", "path": path}
			return {}
		TYPE_ARRAY:
			var arr: Array = v
			for i in arr.size():
				var p := _find_problem(arr[i], "%s[%d]" % [path, i], depth + 1)
				if not p.is_empty():
					return p
			return {}
		TYPE_DICTIONARY:
			var dict: Dictionary = v
			for k in dict.keys():
				var kt := typeof(k)
				if kt != TYPE_STRING and kt != TYPE_STRING_NAME and kt != TYPE_INT:
					return {"reason": "invalid_key_type", "path": path, "type": type_string(kt)}
				var p := _find_problem(dict[k], "%s.%s" % [path, k], depth + 1)
				if not p.is_empty():
					return p
			return {}
		_:
			return {"reason": "forbidden_type", "path": path, "type": type_string(typeof(v))}
