extends Logger
## Captura de erros do motor/GDScript para o runner de testes (DEV-002-C04).
## Um erro de execução em GDScript (ex.: acesso a chave inexistente) aborta só a
## função corrente e o runner continuaria; esta captura atribui cada erro ao
## escopo mais interno aberto, e o runner reprova o teste correspondente.
## Avisos (ERROR_TYPE_WARNING) são contados à parte e não reprovam.
## Escopos aninhados permitem que um teste execute outra suíte (autoteste do runner)
## sem que os erros esperados da suíte interna contaminem o teste externo.

static var active: Logger = null

var _mutex := Mutex.new()
var _scopes: Array = []          # pilha de Arrays de erros
var _global_errors: Array = []   # erros fora de qualquer escopo
var warnings: int = 0


static func install():
	var c := new()
	OS.add_logger(c)
	active = c
	return c


func uninstall() -> void:
	OS.remove_logger(self)
	if active == self:
		active = null


func begin_scope() -> int:
	_mutex.lock()
	_scopes.append([])
	var depth := _scopes.size()
	_mutex.unlock()
	return depth


## Fecha o escopo aberto por `begin_scope` e devolve seus erros.
func end_scope(depth: int) -> Array:
	_mutex.lock()
	var errors: Array = []
	if _scopes.size() == depth:
		errors = _scopes.pop_back()
	else:
		_global_errors.append("escopo de captura desbalanceado (esperado %d, atual %d)" % [depth, _scopes.size()])
	_mutex.unlock()
	return errors


func global_errors() -> Array:
	_mutex.lock()
	var e := _global_errors.duplicate()
	_mutex.unlock()
	return e


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		_mutex.lock()
		warnings += 1
		_mutex.unlock()
		return
	var text := "%s %s (%s:%d em %s)" % [code, rationale, file, line, function]
	_mutex.lock()
	if _scopes.is_empty():
		_global_errors.append(text)
	else:
		(_scopes[_scopes.size() - 1] as Array).append(text)
	_mutex.unlock()


func _log_message(_message: String, _error: bool) -> void:
	pass
