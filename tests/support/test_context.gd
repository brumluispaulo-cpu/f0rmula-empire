extends RefCounted
## Asserções mínimas do runner próprio (sem addons). Cada teste recebe um
## contexto novo; qualquer asserção falha marca o teste como falho.

const Result := preload("res://core/contracts/result.gd")

var assertions: int = 0
var failures: Array[String] = []


func is_true(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)


func is_false(condition: bool, message: String) -> void:
	is_true(not condition, message)


func eq(actual: Variant, expected: Variant, message: String) -> void:
	assertions += 1
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s — esperado: %s (%s), obtido: %s (%s)" % [
			message, var_to_str(expected), type_string(typeof(expected)),
			var_to_str(actual), type_string(typeof(actual))])


func ok(result: Result, message: String) -> void:
	assertions += 1
	if result == null or not result.is_ok:
		failures.append("%s — esperado OK, obtido: %s" % [message, result])


func fails(result: Result, code: String, message: String) -> void:
	assertions += 1
	if result == null or result.is_ok or result.code != code:
		failures.append("%s — esperado falha %s, obtido: %s" % [message, code, result])


func ok_value(result: Result, expected: Variant, message: String) -> void:
	ok(result, message)
	if result != null and result.is_ok:
		eq(result.value, expected, message)
