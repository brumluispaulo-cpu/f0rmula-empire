extends "res://core/contracts/ports/random_source_port.gd"
## FAKE DE TESTE (DEV-002-C02) — fonte aleatória determinística trivial cuja
## restauração pode ser forçada a falhar. Só existe em tests/fixtures.

var fail_restore: bool = false
var _position: int = 0


func capture_state() -> Dictionary:
	return {"position": _position}


func restore_state(snapshot: Dictionary) -> Result:
	if fail_restore:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "faulty_restore_forced"})
	if typeof(snapshot.get("position")) != TYPE_INT:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_snapshot"})
	_position = snapshot["position"]
	return Result.success(capture_state())


func next_int(bound: Variant) -> Result:
	if typeof(bound) != TYPE_INT or bound < 1:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_bound"})
	_position += 1
	return Result.success(_position % bound)


func next_unit_float() -> Result:
	_position += 1
	return Result.success(0.5)
