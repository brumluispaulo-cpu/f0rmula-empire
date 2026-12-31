extends RefCounted
## Registro das áreas do menu gerencial (DEV-027A §4.2): uma linha por área, na
## ordem de exibição. Ligar uma área é dar a ela o painel; a moldura e o controlador
## não mudam. `preload` explícito: o verificador proíbe carga dinâmica (R05).
##
## Linha: {"id", "panel": script ou null, "blockedReason": chave do texto,
## "version": versão prevista, "tabs": [{"id", "label": chave do texto,
## "blockedReason", "version"}]}. Área sem painel e aba com `blockedReason` ficam
## bloqueadas e, ao toque, dizem o motivo: um texto com o nome e a versão.
##
## Áreas abertas primeiro (V-03); a ordem do GDD volta quando as quatro últimas abrirem.
##
## Contrato do painel (Control que se desenha sozinho; só consulta e envia comandos,
## não importa a composição nem abre diálogo próprio):
##   setup(session, names)     recebe a sessão e os nomes do catálogo
##   reload() -> bool          relê; se falhar, não deixa dado antigo à vista
##   open_tab(id)              aba pedida pela moldura
##   open_item(item_id) -> bool  só por atalho, e sempre, depois de open_tab: leva ao
##       item ou a um destino reservado do painel; "" é o começo da aba e devolve true.
##       false = o item não existe mais, e o painel já avisa; falha de leitura não é isso
##   focus_first()             foco próprio
##   handle_back() -> bool     voltar próprio (do detalhe para a lista)
##   sinal state_changed       um comando foi aceito
##   sinal confirm_requested(texts, on_confirm)
##       texts: {"title", "message", "confirm"}, já traduzidos
##   sinal open_area_requested(area, tab, item_id)   atalho; item_id pode ser ""
## Opcionais: tab_counts() -> {aba: quantidade}, mostrada no nome da aba; e as variáveis
## last_advance (AdvanceRun.result() ou {}) e version_of (Callable (área, aba) -> versão
## em que abre, "" se já está aberta), entregues antes de reload().

const StartPanel := preload("res://ui/screens/manager_home/start_panel.gd")
const CompanyPanel := preload("res://ui/screens/company/company_panel.gd")
const PeoplePanel := preload("res://ui/screens/people/people_panel.gd")
const MarketPanel := preload("res://ui/screens/market/market_panel.gd")

const AREAS: Array[Dictionary] = [
	{"id": "start", "panel": StartPanel, "blockedReason": "", "version": "", "tabs": [
		{"id": "panel", "label": "home.tab_panel"},
		{"id": "notifications", "label": "home.tab_notifications"},
		{"id": "calendar", "label": "home.tab_calendar", "blockedReason": "shell.blocked", "version": "0.4.0"}]},
	{"id": "company", "panel": CompanyPanel, "blockedReason": "", "version": "", "tabs": [
		{"id": "finances", "label": "company.tab_finances"},
		{"id": "facilities", "label": "company.tab_facilities"},
		{"id": "contracts", "label": "company.tab_contracts"}]},
	{"id": "people", "panel": PeoplePanel, "blockedReason": "", "version": "", "tabs": [
		{"id": "staff", "label": "people.tab_staff"},
		{"id": "drivers", "label": "people.tab_drivers", "blockedReason": "shell.blocked", "version": "0.2.0"},
		{"id": "academy", "label": "people.tab_academy", "blockedReason": "shell.blocked", "version": "0.2.0"}]},
	{"id": "market", "panel": MarketPanel, "blockedReason": "", "version": "", "tabs": [
		{"id": "hiring", "label": "market.tab_hiring"},
		{"id": "materials", "label": "market.tab_materials", "blockedReason": "shell.blocked", "version": "0.3.0"},
		{"id": "components", "label": "market.tab_components", "blockedReason": "shell.blocked", "version": "0.3.0"}]},
	{"id": "engineering", "panel": null, "blockedReason": "shell.blocked", "version": "0.3.0", "tabs": []},
	{"id": "garage", "panel": null, "blockedReason": "shell.blocked", "version": "0.3.0", "tabs": []},
	{"id": "competition", "panel": null, "blockedReason": "shell.blocked", "version": "0.4.0", "tabs": []},
	{"id": "analysis", "panel": null, "blockedReason": "shell.blocked", "version": "0.4.0", "tabs": []},
]


## Forma que o `area_router.gd` recebe: só ids, ordem e o que está habilitado.
static func routes(areas: Array) -> Array:
	return areas.map(func(row: Dictionary) -> Dictionary:
		return {"id": row["id"], "enabled": row["panel"] != null, "tabs": (row["tabs"] as Array).map(
				func(tab: Dictionary) -> Dictionary:
					return {"id": tab["id"], "enabled": str(tab.get("blockedReason", "")).is_empty()})})
