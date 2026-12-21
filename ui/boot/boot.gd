extends Control
## Cena raiz mínima do DEV-001.
## Apenas exibe o estado do projeto. Não contém menus, gameplay, simulação,
## persistência nem acesso à rede. Textos traduzíveis chegam em DEV-009.

const STATUS_TEXT := "Motorsport Empire — DEV-001 / Fundação em desenvolvimento"

@onready var _status_label: Label = %StatusLabel


func _ready() -> void:
	_status_label.text = STATUS_TEXT


## Texto de estado atualmente exibido (usado pelo smoke test).
func get_status_text() -> String:
	return _status_label.text
