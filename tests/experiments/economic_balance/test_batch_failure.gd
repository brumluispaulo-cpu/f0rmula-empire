extends "res://tests/experiments/economic_balance/run_lab.gd"
## Injetor de teste para conferir saída não zero e ausência de CSV publicado.

func _scenario(_name: String, assumptions: Dictionary, _horizons: Array) -> int:
	var broken := assumptions.duplicate()
	broken["project_year_month"] = 0
	var result := Trajectory.new().configure(_data, 0, 0, H.STRATEGIES[0], broken, 1)
	if result.is_ok:
		return 150
	printerr("Configuração inválida detectada: ", result.code)
	return -1
