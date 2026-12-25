extends RefCounted
## Junta a seção que um módulo devolveu à atual (PERF-025). O módulo recebe a
## seção rasa: os campos são os mesmos objetos da sessão, travados. O que volta
## sendo o MESMO objeto, no mesmo lugar, já foi conferido e passa direto; o
## resto é conferido, copiado e travado numa passagem só.
##
## Estar travado não basta: um `const` ou uma lista travada pelo próprio módulo
## nunca foi conferida. Só vale o objeto achado na seção atual.

const PlainData := preload("res://core/domain/values/plain_data.gd")

var _failed := false


## A seção a guardar no lugar de `known`, travada; a própria `known` se nada
## mudou; null se o save não gravaria (CareerSnapshot.is_storable_section).
## `known` precisa estar travada (PlainData.seal).
static func merge(section: Dictionary, known: Dictionary) -> Variant:
	var data := {}
	var changed := section.keys() != known.keys()
	var work := new()
	for key: Variant in section:
		if typeof(key) != TYPE_STRING:
			return null
		var value: Variant = section[key]
		if known.has(key) and _is_kept(value, known[key]):
			data[key] = known[key]
			continue
		data[key] = work._adopt(value, known.get(key), 1)
		if work._failed:
			return null
		changed = true
	if not changed:
		return known
	data.make_read_only()
	return data


## O zero negativo é igual ao positivo para o motor, mas não no save.
static func _is_kept(value: Variant, current: Variant) -> bool:
	return is_same(value, current) and (typeof(value) != TYPE_FLOAT or var_to_bytes(value) == var_to_bytes(current))


## `current` é o que está hoje no lugar de `value`, ou null.
func _adopt(value: Variant, current: Variant, depth: int) -> Variant:
	if depth > PlainData.MAX_DEPTH:
		_failed = true
		return null
	match typeof(value):
		TYPE_INT, TYPE_STRING, TYPE_BOOL, TYPE_NIL:
			return value
		TYPE_DICTIONARY:
			return value if is_same(value, current) else _adopt_dictionary(value, current if current is Dictionary else {}, depth)
		TYPE_ARRAY:
			return value if is_same(value, current) else _adopt_list(value, current if current is Array else [], depth)
	_failed = _failed or not PlainData.is_storable(value)
	return value


func _adopt_dictionary(value: Dictionary, current: Dictionary, depth: int) -> Dictionary:
	var out := {}
	for key: Variant in value:
		if typeof(key) != TYPE_STRING:
			_failed = true
		if _failed:
			return {}
		out[key] = _adopt(value[key], current.get(key), depth + 1)
	out.make_read_only()
	return out


## Itens mantidos costumam estar na mesma ordem: com o mesmo tamanho, na mesma
## posição; se saiu ou entrou algum, um cursor anda pela lista atual.
func _adopt_list(value: Array, current: Array, depth: int) -> Array:
	var out: Array = []
	out.resize(value.size())
	var aligned := value.size() == current.size()
	var budget := [2 * current.size()]  # limita a procura numa lista reordenada
	var at := 0
	for i in value.size():
		var item: Variant = value[i]
		if aligned:
			at = i
		var found := _find(current, at, item, budget)
		if found >= 0:
			out[i] = item
			at = found + 1
			continue
		out[i] = _adopt(item, current[at] if at < current.size() else null, depth + 1)
		if _failed:
			return []
	out.make_read_only()
	return out


## Posição do próprio `item` em `list` a partir de `from`; -1 se não achou. O que
## está solto não veio da seção atual, que é toda travada.
static func _find(list: Array, from: int, item: Variant, budget: Array) -> int:
	if not (item is Dictionary or item is Array) or not item.is_read_only():
		return -1
	if from < list.size() and is_same(list[from], item):
		return from
	for i in range(from + 1, mini(list.size(), from + 1 + budget[0])):
		budget[0] -= 1
		if is_same(list[i], item):
			return i
	return -1
