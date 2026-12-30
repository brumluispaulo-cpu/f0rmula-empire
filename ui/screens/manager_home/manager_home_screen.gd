extends Control
## Moldura do menu gerencial (DEV-007 §4–5; separada dos painéis na DEV-027A §4.2):
## cabeçalho, menu lateral, estado do salvamento, rodapé e erro de leitura. O
## conteúdo é o painel da área aberta, escolhido pelo registro injetado
## (contrato em ui/composition/area_panels.gd); esta tela não conhece os painéis.
##
## - A posição fica no `area_router` do contexto e sobrevive à troca de rota.
## - Destino bloqueado fica visível e desabilitado, com motivo e subáreas
##   previstas em texto.
## - "Menu principal" é uma ação separada dos destinos.
## - Falha de leitura do painel: só "Tentar novamente" (relê), "Menu principal"
##   (preserva a sessão) e as outras áreas ficam ativos.

signal main_menu_requested
## DEV-008: pedido de salvamento manual (o controlador raiz decide e grava).
signal save_requested
## Pedidos do painel aberto; quem responde é o controlador raiz.
signal state_changed
signal confirm_requested(texts: Dictionary, on_confirm: Callable)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Shell := preload("res://ui/layout/ui_responsive_shell.gd")
const NavRail := preload("res://ui/layout/ui_nav_rail.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const Query := preload("res://core/contracts/query.gd")
const Result := preload("res://core/contracts/result.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const AreaRouter := preload("res://ui/navigation/area_router.gd")

var session: RefCounted = null  # CareerSession (fachada); só consultas
var panel: Control = null  # painel da área aberta
var shell: Shell
var rail: NavRail
var title_label: Label
var error_badge: UiBadge
var retry_button: UiButton
var menu_button: UiButton
var save_button: UiButton
var save_status_label: Label
var refresh_failed := false
var _insets: Dictionary = {}
var _areas: Array = []
var _shown := ""  # área do painel montado
var _router: AreaRouter
var _names: CatalogNames


func setup(career_session: RefCounted, areas: Array, area_router: AreaRouter, names: CatalogNames) -> void:
	session = career_session
	_areas = areas
	_router = area_router
	_names = names
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_show_place(_router.place())


func set_insets(insets: Dictionary) -> void:
	_insets = insets
	if shell != null:
		shell.set_insets(insets)


## Voltar (VISUAL-020 §5.3), depois do diálogo: do detalhe à lista, no painel;
## de outra área ao Início; da outra aba do Início à primeira.
func handle_back() -> bool:
	if not refresh_failed and panel.handle_back():
		return true
	var target := _router.back()
	if target.is_empty():
		return false
	_show_place(target)
	_router.finish(true)
	_item(target["area"]).grab_focus()
	return true


## Abre a área (e a aba, se dada). Recusada: nada muda.
func open_area(id: String, tab: String = "") -> bool:
	var r := _router.open(id, tab)
	if not r.is_ok:
		return false
	_show_place(r.value)
	_router.finish(true)
	return true


## Atalho pedido pelo painel: o foco vai para o conteúdo aberto.
func _open_from_panel(id: String, tab: String) -> void:
	if open_area(id, tab) and not refresh_failed:
		panel.focus_first()


## Mostra a posição. Na mesma área, só troca a aba; em outra, troca o painel.
func _show_place(place: Dictionary) -> void:
	var id: String = place["area"]
	if panel == null or id != _shown:
		if panel != null:
			_set_item_enabled(_shown, true)
			shell.content.remove_child(panel)
			panel.queue_free()
		panel = _row(id)["panel"].new()
		panel.setup(session, _names)
		panel.connect(&"state_changed", state_changed.emit)
		panel.connect(&"confirm_requested", confirm_requested.emit)
		panel.connect(&"open_area_requested", _open_from_panel)
		shell.content.add_child(panel)
		shell.content_scroll.scroll_vertical = 0
		_shown = id
		_item(id).button_pressed = true
		if not (place["tab"] as String).is_empty():
			panel.open_tab(place["tab"])
		reload()
		return
	panel.open_tab(place["tab"])


func _row(id: String) -> Dictionary:
	for row: Dictionary in _areas:
		if row["id"] == id:
			return row
	return {}


func _item(id: String) -> NavRail.NavItem:
	for item in rail.items():
		if item.item_id == id:
			return item
	return null


## DEV-008: {visible: bool, text: String, canSave: bool}. Só apresentação.
func set_save_status(status: Dictionary) -> void:
	if not status.get("visible", false):
		return
	save_status_label.visible = true
	save_status_label.text = status.get("text", "")
	save_button.text = Text.t("save.button") if status.get("storage", true) else Text.t("shell.save_unavailable")
	save_button.disabled = not status.get("canSave", false)
	save_button.button.accessibility_description = "" if status.get("canSave", false) else status.get("text", "")


## Falha de leitura: foco em "Tentar novamente" (Início não é ação
## disponível nesse estado); senão, no destino da área aberta.
func focus_first() -> void:
	if refresh_failed:
		retry_button.button.grab_focus()
	else:
		_item(_shown).grab_focus()


func is_destination_enabled(id: String) -> bool:
	return _row(id).get("panel") != null


## Relê o painel. Falha: ele fica vazio, e a área aberta sai do menu até voltar.
func reload() -> bool:
	_names.use(session)  # só consulta se a sessão mudou ou a última leitura falhou
	refresh_failed = not panel.reload()
	title_label.text = Text.t("app.name") if refresh_failed else _team_name()
	error_badge.visible = refresh_failed
	retry_button.visible = refresh_failed
	_set_item_enabled(_shown, not refresh_failed)
	if refresh_failed:
		error_badge.text = "%s: %s" % [Text.t("app.error"), Text.t("reason.refresh_failed")]
		if retry_button.is_inside_tree():
			retry_button.button.grab_focus()
	return not refresh_failed


func _team_name() -> String:
	var q := Query.create(H.QRY_GET_STATE)
	var r: Result = session.query(q.value) if q.is_ok else q
	if r.is_ok and typeof(r.value) == TYPE_DICTIONARY and typeof(r.value.get("team")) == TYPE_DICTIONARY:
		return r.value["team"]["name"]
	return Text.t("app.name")


## A área aberta fica desabilitada enquanto não há dado lido (C03); as
## bloqueadas seguem sempre assim.
func _set_item_enabled(id: String, enabled: bool) -> void:
	var item := _item(id)
	item.disabled = not enabled
	item.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE


func _build() -> void:
	shell = Shell.new()
	add_child(shell)
	title_label = _label(Text.t("app.name"), ThemeFactory.LABEL_TITLE)
	shell.header.add_child(title_label)
	shell.header.add_child(_label(Text.t("home.subtitle"), ThemeFactory.LABEL_AUX))
	save_status_label = _label("", ThemeFactory.LABEL_AUX)
	save_status_label.name = "SaveStatus"
	save_status_label.visible = false
	shell.header.add_child(save_status_label)
	rail = NavRail.new()
	var items: Array = []
	for row: Dictionary in _areas:
		var id: String = row["id"]
		# Marca de disponível ou X: símbolo além da cor.
		items.append({"id": id, "label": Text.t("dest." + id), "short_label": Text.t("dest.%s_short" % id),
				"icon": UiIcon.Kind.CHECK if is_destination_enabled(id) else UiIcon.Kind.CROSS})
	rail.set_items(items)
	for item in rail.items():
		if not is_destination_enabled(item.item_id):
			_set_item_enabled(item.item_id, false)
			item.accessibility_description = Text.t(_row(item.item_id)["blockedReason"]) % Text.t("dest.%s_areas" % item.item_id)
	rail.item_selected.connect(open_area)
	shell.navigation.add_child(rail)
	error_badge = UiBadge.new()
	error_badge.status = UiBadge.Status.CRITICAL
	error_badge.visible = false
	shell.content.add_child(error_badge)
	retry_button = _footer("app.retry", UiButton.Variant.PRIMARY, func() -> void: reload())
	retry_button.visible = false
	menu_button = _footer("shell.main_menu", UiButton.Variant.SECONDARY, func() -> void: main_menu_requested.emit())
	# Sem armazenamento (DEV-007 / modo degradado): rótulo e descrição
	# acessível dizem o motivo. Com armazenamento, `set_save_status` habilita.
	save_button = _footer("shell.save_unavailable", UiButton.Variant.SECONDARY, func() -> void: save_requested.emit())
	save_button.disabled = true
	save_button.button.accessibility_description = Text.t("shell.save_blocked")
	if not _insets.is_empty():
		set_insets(_insets)


func _footer(key: String, variant: UiButton.Variant, action: Callable) -> UiButton:
	var b := UiButton.new()
	b.text = Text.t(key)
	b.variant = variant
	b.activated.connect(action)
	shell.footer.add_child(b)
	return b


func _label(text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
