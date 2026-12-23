extends "res://core/contracts/ports/time_port.gd"
## Porta de tempo sobre a data do estado-base (DEV-011 §5.7). Guarda uma cópia
## da data no momento da criação: não segura o estado nem o altera.

const SimDate := preload("res://core/domain/time/sim_date.gd")

var _date: Result = null


static func from_state(career: Dictionary) -> RefCounted:
	var source := new()
	source._date = SimDate.of(career)
	return source


func now() -> Result:
	if not _date.is_ok:
		return _date
	return Result.success((_date.value as Dictionary).duplicate())
