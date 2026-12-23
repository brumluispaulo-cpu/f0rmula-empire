extends "res://core/contracts/ports/time_port.gd"
## Porta de tempo sobre a data do estado-base (DEV-011 §5.7) e a posição
## informada pelo `calendar` (DEV-013 §4.2). Guarda cópias do momento da
## criação: não segura o estado nem o altera.

const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")

var _date: Result = null
var _position: Dictionary = {}


## `current_position` já validada; {} = sem calendário: 0h da data, nenhuma fase.
static func from_state(career: Dictionary, current_position: Dictionary = {}) -> RefCounted:
	var source := new()
	source._date = SimDate.of(career)
	if not current_position.is_empty():
		source._position = current_position.duplicate(true)
	elif source._date.is_ok:
		source._position = SimInstant.position(SimInstant.at_hour(source._date.value, 0), SimInstant.NO_PHASE)
	return source


func now() -> Result:
	if not _date.is_ok:
		return _date
	return Result.success((_date.value as Dictionary).duplicate())


func now_instant() -> Result:
	if not _date.is_ok:
		return _date
	return Result.success((_position["instant"] as Dictionary).duplicate())


func position() -> Result:
	if not _date.is_ok:
		return _date
	return Result.success(_position.duplicate(true))
