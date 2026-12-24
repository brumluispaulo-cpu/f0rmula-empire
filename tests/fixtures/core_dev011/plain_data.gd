extends RefCounted
## FIXTURE DE TESTE (PERF-011): cópia congelada do núcleo em 78ebf9d, referência
## do teste de equivalência. Não corrigir nem evoluir.
##
## Dados simples ("plain data") que podem cruzar fronteiras: null, bool, int,
## float finito, String, StringName e Array/Dictionary compostos desses tipos
## (chaves de Dictionary: String, StringName ou int). Proíbe Object/Node/Resource,
## Callable, NaN e Inf. Garante que estados e DTOs possam ser copiados por
## `duplicate(true)` sem compartilhar referências mutáveis.

const Result := preload("res://core/contracts/result.gd")

const MAX_DEPTH := 64


static func validate(v: Variant) -> Result:
	var problem := _find_problem(v, "$", 0)
	if problem.is_empty():
		return Result.success(v)
	return Result.failure(Result.INVALID_ARGUMENT, problem)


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
