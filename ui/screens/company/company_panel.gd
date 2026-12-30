extends VBoxContainer
## Empresa (DEV-027B): Finanças, Instalações e Contratos. Contrato dos painéis:
## ui/composition/area_panels.gd.
##
## - Uma vista por aba, viva enquanto a área existir; só a aberta é lida e mostrada.
## - A vista lê por consultas, pede comandos ao painel e apresenta. O painel é o único
##   que executa: confirma antes, se houver o que perguntar, relê e avisa a moldura.
## - Falha de leitura é da vista, com "Tentar novamente" nela: `reload()` devolve true
##   para a moldura não esconder as outras abas.
##
## Pedido de uma vista: {"type", "payload", "texts": os da confirmação ou {}, "done":
## frase do aceite, "place": onde mostrar o resultado}.

signal state_changed
signal confirm_requested(texts: Dictionary, on_confirm: Callable)
signal open_area_requested(area: String, tab: String, item_id: String)

const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const Result := preload("res://core/contracts/result.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const FinanceView := preload("res://ui/screens/company/finance_view.gd")
const FacilitiesView := preload("res://ui/screens/company/facilities_view.gd")
const ContractsView := preload("res://ui/screens/company/contracts_view.gd")
const Parts := preload("res://ui/screens/company/movements_view.gd")

const FINANCES := "finances"
const MEMORY := &"company_view"  # seção e mês de Finanças; ver setup()
const SETTLE_FRAMES := 3  # o layout assenta antes de rolar até o aviso

var session: RefCounted = null  # CareerSession (fachada)
var version_of: Callable = func(_area: String, _tab: String) -> String: return ""
var finance := FinanceView.new()
var facilities := FacilitiesView.new()
var contracts := ContractsView.new()
var _views: Dictionary = {FINANCES: finance, "facilities": facilities, "contracts": contracts}
var _tab := FINANCES
var _read := false


func setup(career_session: RefCounted, names: CatalogNames) -> void:
	session = career_session
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for view: Control in _views.values():
		view.setup(_ask, _act, open_area_requested.emit, names)
		add_child(view)
	# A moldura refaz o painel a cada visita, e a troca de idioma refaz a tela. O que
	# Finanças lembra vive na sessão aberta: troca com a carreira e não vai para o save.
	if not session.has_meta(MEMORY):
		session.set_meta(MEMORY, {})
	finance.remember_in(session.get_meta(MEMORY))
	facilities.version_of = func(area: String, tab: String) -> String: return version_of.call(area, tab)


func reload() -> bool:
	_read = true
	_show()
	return true


## Antes da primeira leitura, só guarda a aba.
func open_tab(id: String) -> void:
	_tab = id
	_views[id].restart()
	if _read:
		_show()


func open_item(item_id: String) -> bool:
	return _views[_tab].open_item(item_id)


func focus_first() -> void:
	Parts.focus_first(_views[_tab])


func handle_back() -> bool:
	return _views[_tab].handle_back()


func _show() -> void:
	for id: String in _views:
		_views[id].visible = id == _tab
	_views[_tab].reload()


func _ask(type: String, params: Dictionary = {}) -> Result:
	var q := Query.create(type, params)
	return session.query(q.value) if q.is_ok else q


func _act(request: Dictionary) -> void:
	if request["texts"].is_empty():
		_run(request)
	else:
		confirm_requested.emit(request["texts"], _run.bind(request))


## O comando confere tudo de novo; aceito ou recusado, a vista é relida e diz o
## resultado no lugar do pedido.
func _run(request: Dictionary) -> void:
	var command := Command.create(request["type"], request["payload"])
	var r: Result = session.execute(command.value) if command.is_ok else command
	var reason: String = "" if r.is_ok else str(r.context.get("reason"))
	_views[_tab].set_notice({"place": request["place"], "ok": r.is_ok, "reason": reason, "field": str(r.context.get("field")),
			"text": request["done"] if r.is_ok else "%s %s" % [Reason.text(reason), Text.t("company.nothing_changed")]})
	_views[_tab].reload()
	if r.is_ok:
		state_changed.emit()
	_focus_note()


func _focus_note() -> void:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var note: Control = _views[_tab].find_child(Parts.NOTE, true, false)
	var scroll := Parts.scroll_of(self)
	Parts.focus_first(_views[_tab])
	if note != null and scroll != null:
		scroll.ensure_control_visible(note)
