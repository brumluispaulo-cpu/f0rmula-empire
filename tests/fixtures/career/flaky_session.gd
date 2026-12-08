extends RefCounted
## Sessão de teste para a tela (C03, auditoria DEV-006): delega à
## CareerSession real, mas pode falhar consultas escolhidas ou devolver um
## estado antigo, simulando falha de ATUALIZAÇÃO depois de um comando aceito.
## Conta os comandos repassados por tipo. Só para tests/.

const Result := preload("res://core/contracts/result.gd")

var inner: RefCounted
## Tipos de consulta que falham enquanto presentes.
var failing_queries: Array[String] = []
## Se não nulo, get_state devolve este valor (leitura desatualizada).
var stale_state: Variant = null
## Depois de um comando deste tipo ser aceito, passa a falhar todas as consultas.
var fail_queries_after: String = ""
## DEV-007 C04: >= 0 permite essa quantidade de leituras de get_state e
## depois falha as seguintes (leitura boa seguida de leitura falha).
var state_reads_before_failure := -1
var executed: Dictionary = {}
var _fail_all := false


func _init(session: RefCounted) -> void:
	inner = session


func heal() -> void:
	failing_queries.clear()
	state_reads_before_failure = -1
	stale_state = null
	fail_queries_after = ""
	_fail_all = false


func execute(command) -> Result:
	var r: Result = inner.execute(command)
	if r.is_ok:
		executed[command.type] = int(executed.get(command.type, 0)) + 1
		if command.type == fail_queries_after:
			_fail_all = true
	return r


func query(q) -> Result:
	if q.type == "career:get_state" and state_reads_before_failure >= 0:
		if state_reads_before_failure == 0:
			return Result.failure(Result.INTERNAL_ERROR, {"reason": "probe_query_failure"})
		state_reads_before_failure -= 1
	if _fail_all or failing_queries.has(q.type):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "probe_query_failure"})
	if q.type == "career:get_state" and stale_state != null:
		return Result.success((stale_state as Dictionary).duplicate(true))
	return inner.query(q)
