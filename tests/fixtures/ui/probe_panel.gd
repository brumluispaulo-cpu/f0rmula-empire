extends VBoxContainer
## FIXTURE DE TESTE (DEV-027A T05) — painel de área que segue o contrato de
## ui/composition/area_panels.gd: duas abas, lista e detalhe, uma consulta, um comando
## de verdade (recusar uma oferta de patrocínio) e um pedido de confirmação.

signal state_changed
signal confirm_requested(texts: Dictionary, on_confirm: Callable)
signal open_area_requested(area: String, tab: String, item_id: String)

const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const Text := preload("res://ui/screens/app_text.gd")

const QUERY := "commercial:offers"

var session: RefCounted
var names: RefCounted
var tab := ""
var detail := false
## Itens pedidos por atalho, na ordem; `missing`: o item não existe mais.
var opened: Array = []
var missing := false
var offers: Array = []
var label := Label.new()
var button := Button.new()


func setup(career_session: RefCounted, catalog_names: RefCounted) -> void:
	session = career_session
	names = catalog_names
	add_child(label)
	button.text = Text.t("app.retry")
	add_child(button)


func reload() -> bool:
	offers = []
	label.text = ""
	var r = session.query(Query.create(QUERY).value)
	if not r.is_ok:
		return false
	for slot: Dictionary in r.value["slots"]:
		offers.append_array(slot["offers"])
	label.text = Text.t("app.name")
	return true


func open_tab(id: String) -> void:
	tab = id
	detail = false


func open_item(item_id: String) -> bool:
	opened.append(item_id)
	return item_id.is_empty() or not missing


func focus_first() -> void:
	button.grab_focus()


func handle_back() -> bool:
	var was := detail
	detail = false
	return was


func decline() -> bool:
	var r = session.execute(Command.create("commercial:decline_offer", {"offerId": offers[0]["id"]}).value)
	if r.is_ok:
		reload()
		state_changed.emit()
	return r.is_ok


func ask_decline() -> void:
	confirm_requested.emit({"title": "Recusar", "message": "Recusar a oferta?", "confirm": "Recusar"}, decline)
