extends RefCounted
## Relógio lógico de simulação: contador inteiro de ticks, 1 tick = 500 ms
## simulados (029E.2.03, 029F.18). Avança somente por chamada explícita com
## quantidade inteira de ticks; não lê delta gráfico, FPS nem relógio de parede.
## Velocidade (1/2/4/8x) e delegação são responsabilidade externa futura: elas
## decidem QUANTOS ticks pedir, nunca o tamanho do tick.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")

const TICK_MS := 500
const STATE_SCHEMA_VERSION := 1
## Limite para que ticks * TICK_MS caiba em int64.
const MAX_TICKS := Int64.MAX / TICK_MS

var _ticks: int = 0
var _paused: bool = false


func ticks() -> int:
	return _ticks


## Tempo simulado em milissegundos (sempre representável, ver MAX_TICKS).
func simulated_ms() -> int:
	return _ticks * TICK_MS


func is_paused() -> bool:
	return _paused


func set_paused(paused: bool) -> void:
	_paused = paused


## Avança `count` ticks (0 é permitido e não altera nada). Em erro, nada muda.
func advance(count: Variant) -> Result:
	if typeof(count) != TYPE_INT:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "count_not_int"})
	if count < 0:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "negative_count", "count": count})
	if _paused:
		return Result.failure(Result.INVALID_STATE, {"reason": "paused"})
	var next := Int64.add(_ticks, count)
	if not next.is_ok or next.value > MAX_TICKS:
		return Result.failure(Result.OVERFLOW, {"ticks": _ticks, "count": count, "max": MAX_TICKS})
	_ticks = next.value
	return Result.success(_ticks)


func capture_state() -> Dictionary:
	return {"schemaVersion": STATE_SCHEMA_VERSION, "ticks": _ticks, "paused": _paused}


func restore_state(snapshot: Dictionary) -> Result:
	if snapshot.size() != 3 or not snapshot.has("schemaVersion") or not snapshot.has("ticks") or not snapshot.has("paused"):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_snapshot_shape"})
	if typeof(snapshot["schemaVersion"]) != TYPE_INT or snapshot["schemaVersion"] != STATE_SCHEMA_VERSION:
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "unsupported_schema_version"})
	var t: Variant = snapshot["ticks"]
	if typeof(t) != TYPE_INT or t < 0 or t > MAX_TICKS:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_ticks"})
	if typeof(snapshot["paused"]) != TYPE_BOOL:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_paused"})
	_ticks = t
	_paused = snapshot["paused"]
	return Result.success(capture_state())
