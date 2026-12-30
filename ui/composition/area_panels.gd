extends RefCounted
## Registro das áreas do menu gerencial (DEV-027A §4.2): uma linha por área, na
## ordem de exibição. Ligar uma área é dar a ela o painel; a moldura e o controlador
## não mudam. `preload` explícito: o verificador proíbe carga dinâmica (R05).
##
## Linha: {"id", "panel": script ou null, "blockedReason": chave do texto,
## "version": versão prevista, "tabs": [{"id", "blockedReason", "version"}]}. Área
## sem painel e aba com `blockedReason` ficam bloqueadas.
##
## Contrato do painel (Control que se desenha sozinho; só consulta e envia comandos,
## não importa a composição nem abre diálogo próprio):
##   setup(session, names)     recebe a sessão e os nomes do catálogo
##   reload() -> bool          relê; se falhar, não deixa dado antigo à vista
##   open_tab(id)              aba pedida pela moldura
##   focus_first()             foco próprio
##   handle_back() -> bool     voltar próprio (do detalhe para a lista)
##   sinal state_changed       um comando foi aceito
##   sinal confirm_requested(texts, on_confirm)
##       texts: {"title", "message", "confirm"}, já traduzidos
##   sinal open_area_requested(area, tab)

const StartPanel := preload("res://ui/screens/manager_home/start_panel.gd")

const AREAS: Array[Dictionary] = [
	{"id": "start", "panel": StartPanel, "blockedReason": "", "version": "", "tabs": []},
	{"id": "company", "panel": null, "blockedReason": "shell.blocked", "version": "0.2.0", "tabs": []},
	{"id": "people", "panel": null, "blockedReason": "shell.blocked", "version": "0.2.0", "tabs": []},
	{"id": "engineering", "panel": null, "blockedReason": "shell.blocked", "version": "0.3.0", "tabs": []},
	{"id": "garage", "panel": null, "blockedReason": "shell.blocked", "version": "0.3.0", "tabs": []},
	{"id": "market", "panel": null, "blockedReason": "shell.blocked", "version": "0.2.0", "tabs": []},
	{"id": "competition", "panel": null, "blockedReason": "shell.blocked", "version": "0.4.0", "tabs": []},
	{"id": "analysis", "panel": null, "blockedReason": "shell.blocked", "version": "0.4.0", "tabs": []},
]


## Forma que o `area_router.gd` recebe: só ids, ordem e o que está habilitado.
static func routes(areas: Array) -> Array:
	return areas.map(func(row: Dictionary) -> Dictionary:
		return {"id": row["id"], "enabled": row["panel"] != null, "tabs": (row["tabs"] as Array).map(
				func(tab: Dictionary) -> Dictionary:
					return {"id": tab["id"], "enabled": str(tab.get("blockedReason", "")).is_empty()})})
