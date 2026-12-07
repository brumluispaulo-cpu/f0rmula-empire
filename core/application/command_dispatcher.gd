extends RefCounted
## Roteamento mínimo de comandos e consultas por tipo (sem barramento universal).
##
## Manipulador de comando: Callable(context: Dictionary, command) -> Result
##   context = {"state": Dictionary (cópia de trabalho), "random": RandomSourcePort}
##   Sucesso: value = novo estado (Dictionary de dados simples).
##   Deve ser determinístico: depende só do contexto e do comando.
## Manipulador de consulta: Callable(state: Dictionary (cópia), query) -> Result
##   Sucesso: value = DTO de dados simples. Não recebe RNG.

const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")

var _command_handlers: Dictionary = {}
var _query_handlers: Dictionary = {}


func register_command(command_type: String, handler: Callable) -> Result:
	return _register(_command_handlers, command_type, handler)


func register_query(query_type: String, handler: Callable) -> Result:
	return _register(_query_handlers, query_type, handler)


func command_handler(command_type: String) -> Result:
	if not _command_handlers.has(command_type):
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "unknown_command", "type": command_type})
	return Result.success(_command_handlers[command_type])


func query_handler(query_type: String) -> Result:
	if not _query_handlers.has(query_type):
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "unknown_query", "type": query_type})
	return Result.success(_query_handlers[query_type])


func _register(table: Dictionary, type_id: String, handler: Callable) -> Result:
	if not StableId.is_valid(type_id):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_type", "type": type_id})
	if not handler.is_valid():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_handler", "type": type_id})
	if table.has(type_id):
		return Result.failure(Result.CONFLICT, {"reason": "already_registered", "type": type_id})
	table[type_id] = handler
	return Result.success(type_id)
