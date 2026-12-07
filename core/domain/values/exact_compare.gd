extends RefCounted
## Igualdade estrutural EXATA de dados simples (DEV-006, R-DEV005-03).
##
## O `==` do GDScript considera 1 == 1.0 e &"a" == "a" verdadeiros e compara
## Dictionary sem olhar o tipo das chaves. Aqui dois valores só são iguais se
## tiverem o mesmo tipo em todos os níveis (int ≠ float, String ≠ StringName,
## Array ≠ Packed*), as mesmas chaves (com o mesmo tipo) e os mesmos valores.
## A ordem das chaves de Dictionary não importa; a de Array importa.
## Puro: sem IO. Profundidade limitada (dados cíclicos não terminam iguais).

const MAX_DEPTH := 64


static func equals(a: Variant, b: Variant) -> bool:
	return first_difference(a, b).is_empty()


## Caminho da primeira diferença ("" se iguais). Ex.: "$.team.name".
static func first_difference(a: Variant, b: Variant, path: String = "$", depth: int = 0) -> String:
	if depth > MAX_DEPTH:
		return path
	if typeof(a) != typeof(b):
		return path
	match typeof(a):
		TYPE_DICTIONARY:
			var da: Dictionary = a
			var db: Dictionary = b
			if da.size() != db.size():
				return path
			for k in da.keys():
				if not _has_exact_key(db, k):
					return "%s.%s" % [path, str(k)]
				var diff := first_difference(da[k], db[k], "%s.%s" % [path, str(k)], depth + 1)
				if not diff.is_empty():
					return diff
			return ""
		TYPE_ARRAY:
			var aa: Array = a
			var ab: Array = b
			if aa.size() != ab.size():
				return path
			for i in aa.size():
				var diff := first_difference(aa[i], ab[i], "%s[%d]" % [path, i], depth + 1)
				if not diff.is_empty():
					return diff
			return ""
		TYPE_FLOAT:
			# NaN nunca é igual; -0.0 e 0.0 são iguais (mesmo valor numérico).
			return "" if a == b else path
		_:
			return "" if a == b else path


static func _has_exact_key(d: Dictionary, k: Variant) -> bool:
	for key in d.keys():
		if typeof(key) == typeof(k) and key == k:
			return true
	return false
