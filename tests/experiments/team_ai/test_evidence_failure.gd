extends "res://tests/experiments/team_ai/run_lab.gd"
## Injeta falha de escrita após a primeira linha, na fronteira do runner.

func _simulate(_data: Dictionary) -> bool:
	_write(_channel, ["linha_parcial"])
	_error = true
	return true
