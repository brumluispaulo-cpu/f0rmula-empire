extends Control
## Moldura do menu gerencial (DEV-007 §4–5; separada dos painéis na DEV-027A §4.2;
## DEV-030A §4.7): cabeçalho, menu lateral, abas, faixa de avisos e rodapé. O conteúdo
## é o painel da área aberta, escolhido pelo registro injetado (contrato em
## ui/composition/area_panels.gd); esta tela não conhece os painéis.
##
## - A posição fica no `area_router` do contexto e sobrevive à troca de rota.
## - Região fixa: as abas da área e uma faixa por vez, da mais forte para a mais fraca:
##   erro de leitura com "Tentar novamente", motivo do menu ou da aba bloqueada, e
##   situação do save que pede atenção. A mais fraca volta quando a mais forte sai.
## - Destino e aba bloqueados respondem ao toque só com o motivo.
## - Falha de leitura: nenhum dado à vista; "Menu principal" e as outras áreas seguem
##   ativos, e avançar e salvar ficam bloqueados.
## - Avançar só pede (`advance_requested`); quem avança é o controlador raiz, que devolve
##   o resultado em `finish_advance`.

signal main_menu_requested
## DEV-008: pedido de salvamento manual (o controlador raiz decide e grava).
signal save_requested
## mode: "turn" ou "month" (core/application/time/advance_run.gd).
signal advance_requested(mode: String)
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
const UiTabs := preload("res://ui/components/ui_tabs.gd")
const Query := preload("res://core/contracts/query.gd")
const Result := preload("res://core/contracts/result.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const AdvanceRun := preload("res://core/application/time/advance_run.gd")
const SeasonNotice := preload("res://core/application/time/season_notice.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const AreaRouter := preload("res://ui/navigation/area_router.gd")
const Header := preload("res://ui/screens/manager_home/manager_header.gd")

const ICONS := {"start": UiIcon.Kind.HOME, "company": UiIcon.Kind.COMPANY, "people": UiIcon.Kind.PEOPLE, "market": UiIcon.Kind.MARKET,
		"engineering": UiIcon.Kind.ENGINEERING, "garage": UiIcon.Kind.GARAGE, "competition": UiIcon.Kind.COMPETITION, "analysis": UiIcon.Kind.ANALYSIS}
const ICON_SIDE := 18

var session: RefCounted = null  # CareerSession (fachada); só consultas
var panel: Control = null  # painel da área aberta
var shell: Shell
var rail: NavRail
var tabs: UiTabs
var header: Header
var title_label: Label
var save_status_label: Label
var error_badge: UiBadge
var retry_button: UiButton
var blocked_label: Label
var save_note_label: Label
var menu_button: UiButton
var save_button: UiButton
var month_button: UiButton
var turn_button: UiButton
var refresh_failed := false
## Resultado do último avanço (AdvanceRun.result()), ou vazio. Antes de `setup`.
var last_advance: Dictionary = {}
var _insets: Dictionary = {}
var _areas: Array = []
var _shown := ""  # área do painel montado
var _shown_tabs: Array = []
var _router: AreaRouter
var _names: CatalogNames
var _can_save := false
var _save_reason := ""
## Motivo de não poder avançar (31/12 ou carreira encerrada), ou "".
var _advance_block := ""
var _bands: Array[Control] = []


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
	focus_first()
	return true


## Abre a área (e a aba, se dada). Recusada: nada muda.
func open_area(id: String, tab: String = "") -> bool:
	_set_blocked("")
	var r := _router.open(id, tab)
	if not r.is_ok:
		return false
	_show_place(r.value)
	_router.finish(true)
	return true


## Atalho pedido pelo painel: além de abrir, leva ao item, mesmo já estando na aba
## (`open_item` é o que distingue o atalho do menu). O foco vai para o conteúdo.
func _open_shortcut(id: String, tab: String, item_id: String) -> void:
	var opened := open_area(id, tab)
	var place := _router.place()
	if not opened and (place["area"] != id or not tab in ["", place["tab"]]):
		return
	panel.open_item(item_id)
	if not refresh_failed:
		_focus_panel()


## Mostra o fim do avanço: Início, primeira aba, com tudo relido uma vez.
func finish_advance(result: Dictionary) -> void:
	last_advance = result
	_set_blocked("")
	var home: Dictionary = _areas[0]
	var first: String = "" if (home["tabs"] as Array).is_empty() else home["tabs"][0]["id"]
	if _shown != home["id"]:
		open_area(home["id"], first)
	else:
		_hand_over()
		var moved := _router.open(home["id"], first)
		if moved.is_ok:
			_show_place(moved.value)
			_router.finish(true)
		reload()
	shell.content_scroll.scroll_vertical = 0


## Foco no que o avanço trouxe; sem leitura, em "Tentar novamente".
func focus_result() -> void:
	if refresh_failed:
		retry_button.button.grab_focus()
	else:
		_focus_panel()


## Painel sem nada que receba foco (só linhas bloqueadas): o foco fica na aba ou,
## sem abas, no menu. Nunca some.
func _focus_panel() -> void:
	panel.focus_first()
	if get_viewport().gui_get_focus_owner() != null:
		return
	for b in tabs.tabs():
		if b.button_pressed and b.is_visible_in_tree():
			b.grab_focus()
			return
	_item(_shown).grab_focus()


## Mostra a posição. Na mesma área, só troca a aba; em outra, troca o painel.
func _show_place(place: Dictionary) -> void:
	var id: String = place["area"]
	if panel != null and id == _shown:
		panel.open_tab(place["tab"])
		tabs.select(place["tab"])
		shell.content_scroll.scroll_vertical = 0
		return
	if panel != null:
		_set_item_enabled(_shown, true)
		shell.content.remove_child(panel)
		panel.queue_free()
	panel = _row(id)["panel"].new()
	panel.setup(session, _names)
	panel.connect(&"state_changed", _on_state_changed)
	panel.connect(&"confirm_requested", confirm_requested.emit)
	panel.connect(&"open_area_requested", _open_shortcut)
	shell.content.add_child(panel)
	shell.content_scroll.scroll_vertical = 0
	_shown = id
	_item(id).button_pressed = true
	_hand_over()
	if not (place["tab"] as String).is_empty():
		panel.open_tab(place["tab"])
	reload()
	tabs.select(place["tab"])


## O que só alguns painéis usam: quem declara a variável recebe.
func _hand_over() -> void:
	for extra: Array in [[&"last_advance", last_advance], [&"version_of", _version_of]]:
		if extra[0] in panel:
			panel.set(extra[0], extra[1])


## Versão em que o destino abre, ou "" se já está aberto.
func _version_of(area: String, tab: String) -> String:
	var row := _row(area)
	if row.get("panel") == null:
		return row.get("version", "")
	for t: Dictionary in row["tabs"]:
		if t["id"] == tab:
			return t.get("version", "") if _is_blocked(t) else ""
	return ""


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


static func _is_blocked(tab: Dictionary) -> bool:
	return not str(tab.get("blockedReason", "")).is_empty()


## DEV-008/DEV-030A: SaveCoordinator.status(). Só apresentação.
func set_save_status(status: Dictionary) -> void:
	if not status.get("visible", false):
		return
	header.show_save(status)
	_can_save = status["canSave"]
	save_note_label.text = status["text"] if status["state"] in ["migrated", "failed", "uncertain", "blocked", "unavailable"] else ""
	save_button.text = Text.t("save.button") if status.get("storage", true) else Text.t("shell.save_unavailable")
	_save_reason = "" if _can_save else str(status["text"])
	_refresh_actions()
	_refresh_bands()


## Falha de leitura: foco em "Tentar novamente"; senão, no destino da área aberta.
func focus_first() -> void:
	if refresh_failed:
		retry_button.button.grab_focus()
	else:
		_item(_shown).grab_focus()


func is_destination_enabled(id: String) -> bool:
	return _row(id).get("panel") != null


## Relê a moldura e o painel. Falha: nenhum dado à vista, e a área aberta sai do menu
## até voltar.
func reload() -> bool:
	_names.use(session)  # só consulta se a sessão mudou ou a última leitura falhou
	var read: bool = panel.reload()
	_set_failed(not _read_header() or not read)
	_refresh_tabs()
	if refresh_failed and retry_button.is_inside_tree():
		retry_button.button.grab_focus()
	return not refresh_failed


func _on_state_changed() -> void:
	if not _read_header():
		_set_failed(true)
	_refresh_tabs()
	state_changed.emit()


func _set_failed(failed: bool) -> void:
	refresh_failed = failed
	panel.visible = not failed
	if failed:
		header.clear()
		_advance_block = ""
	_set_item_enabled(_shown, not failed)
	_refresh_actions()
	_refresh_bands()


## Cabeçalho e bloqueio do avanço, sem tentar avançar.
func _read_header() -> bool:
	var career := _ask(H.QRY_GET_STATE)
	var now := _ask("calendar:now")
	if not career.is_ok or not now.is_ok or typeof(career.value) != TYPE_DICTIONARY or typeof(career.value.get("team")) != TYPE_DICTIONARY:
		return false
	header.show_career(career.value, _names.name_of(career.value["categoryId"]))
	_advance_block = ""
	if career.value["endedAt"] != null:
		_advance_block = Text.t("economy.career_ended")
	elif SeasonNotice.is_over(now.value["instant"]):
		_advance_block = Text.t("calendar.season_over")
	_refresh_actions()
	return true


func _ask(type: String) -> Result:
	var q := Query.create(type)
	return session.query(q.value) if q.is_ok else q


func _refresh_actions() -> void:
	# A descrição vem depois: mudar `disabled` a apaga.
	save_button.disabled = refresh_failed or not _can_save
	save_button.button.accessibility_description = _save_reason
	for button: UiButton in [month_button, turn_button]:
		button.disabled = refresh_failed or not _advance_block.is_empty()
		button.button.accessibility_description = _advance_block


## A área aberta fica desabilitada enquanto não há dado lido (C03).
func _set_item_enabled(id: String, enabled: bool) -> void:
	var item := _item(id)
	item.disabled = not enabled
	item.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE


# --- Região fixa ---------------------------------------------------------------

## Uma aba por linha do registro, com a quantidade que o painel informar em
## `tab_counts()`. Só remonta quando algum texto muda, e devolve o foco.
func _refresh_tabs() -> void:
	var counts: Dictionary = panel.tab_counts() if panel.has_method("tab_counts") else {}
	var items: Array = (_row(_shown)["tabs"] as Array).map(func(tab: Dictionary) -> Dictionary:
		var label := Text.t(tab.get("label", ""))
		var count: int = counts.get(tab["id"], 0)
		return {"id": tab["id"], "label": "%s (%d)" % [label, count] if count > 0 else label,
				"blockedReason": _blocked_text(tab, label, "") if _is_blocked(tab) else ""})
	if items == _shown_tabs:
		return
	_shown_tabs = items
	var focused := ""
	for b in tabs.tabs():
		if b.has_focus():
			focused = b.item_id
	tabs.set_items(items)
	tabs.select(_router.place()["tab"])
	for b in tabs.tabs():
		b.pressed.connect(_on_tab_pressed.bind(b.item_id))
		if b.item_id == focused:
			b.grab_focus()
	tabs.visible = not items.is_empty()
	_refresh_bands()


## Vem depois do tratamento do próprio componente: a aba bloqueada mostra o motivo na
## faixa, e não embaixo das abas.
func _on_tab_pressed(id: String) -> void:
	tabs.reason_row.visible = false
	for item: Dictionary in _shown_tabs:
		if item["id"] == id:
			_set_blocked(item["blockedReason"])


func _blocked_text(row: Dictionary, label: String, areas: String) -> String:
	var text := Text.t(row["blockedReason"]) % [label, row["version"]]
	return text if areas.is_empty() else "%s %s" % [text, Text.t("shell.blocked_areas") % areas]


func _on_item_blocked(id: String) -> void:
	_set_blocked(_item(id).accessibility_description)


func _set_blocked(text: String) -> void:
	blocked_label.text = text
	_refresh_bands()


func _refresh_bands() -> void:
	error_badge.visible = refresh_failed
	retry_button.visible = refresh_failed
	var wanted: Array[bool] = [refresh_failed, not blocked_label.text.is_empty(), not save_note_label.text.is_empty()]
	var first := wanted.find(true)
	for i in _bands.size():
		_bands[i].visible = i == first
	shell.fixed.visible = tabs.visible or first >= 0


# --- Montagem ------------------------------------------------------------------

func _build() -> void:
	shell = Shell.new()
	add_child(shell)
	header = Header.new()
	title_label = header.title_label
	save_status_label = header.save_label
	shell.header.add_child(header)
	rail = NavRail.new()
	rail.marks_active = true
	rail.set_items(_areas.map(func(row: Dictionary) -> Dictionary:
		var id: String = row["id"]
		return {"id": id, "label": Text.t("dest." + id), "short_label": Text.t("dest.%s_short" % id), "icon": ICONS[id],
				"blocked": not is_destination_enabled(id)}))
	for row: Dictionary in _areas:
		if row["panel"] == null:
			_item(row["id"]).accessibility_description = _blocked_text(row, Text.t("dest." + row["id"]), Text.t("dest.%s_areas" % row["id"]))
	rail.item_selected.connect(open_area)
	rail.blocked_pressed.connect(_on_item_blocked)
	shell.navigation.add_child(rail)
	_build_fixed()
	menu_button = _footer("shell.main_menu", UiButton.Variant.SECONDARY, func() -> void: main_menu_requested.emit())
	# Sem armazenamento (DEV-007 / modo degradado): rótulo e descrição
	# acessível dizem o motivo. Com armazenamento, `set_save_status` habilita.
	save_button = _footer("shell.save_unavailable", UiButton.Variant.SECONDARY, func() -> void: save_requested.emit())
	_save_reason = Text.t("shell.save_blocked")
	month_button = _footer("home.advance_month", UiButton.Variant.SECONDARY, advance_requested.emit.bind(AdvanceRun.MODE_MONTH))
	turn_button = _footer("home.advance_turn", UiButton.Variant.PRIMARY, advance_requested.emit.bind(AdvanceRun.MODE_TURN))
	if not _insets.is_empty():
		set_insets(_insets)


func _build_fixed() -> void:
	tabs = UiTabs.new()
	tabs.visible = false
	tabs.tab_selected.connect(func(id: String) -> void: open_area(_shown, id))
	shell.fixed.add_child(tabs)
	var error := _band()
	error_badge = UiBadge.new()
	error_badge.status = UiBadge.Status.CRITICAL
	error_badge.text = "%s: %s" % [Text.t("app.error"), Text.t("reason.refresh_failed")]
	error.add_child(error_badge)
	retry_button = _button("app.retry", UiButton.Variant.PRIMARY, func() -> void: reload())
	error.add_child(retry_button)
	blocked_label = _note(UiIcon.Kind.INFO, Tokens.MUTED_TEXT)
	save_note_label = _note(UiIcon.Kind.WARNING, Tokens.WARNING)


func _band() -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override(&"separation", Tokens.SPACE_M)
	box.visible = false
	_bands.append(box)
	shell.fixed.add_child(box)
	return box


## Faixa de uma frase, anunciada pelo leitor de tela quando muda.
func _note(icon: UiIcon.Kind, color: Color) -> Label:
	var box := _band()
	box.add_child(UiIcon.new(icon, color, ICON_SIDE))
	var l := Label.new()
	l.theme_type_variation = ThemeFactory.LABEL_BODY
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.accessibility_live = AccessibilityServer.LIVE_POLITE
	box.add_child(l)
	return l


func _footer(key: String, variant: UiButton.Variant, action: Callable) -> UiButton:
	var b := _button(key, variant, action)
	shell.footer.add_child(b)
	return b


func _button(key: String, variant: UiButton.Variant, action: Callable) -> UiButton:
	var b := UiButton.new()
	b.text = Text.t(key)
	b.variant = variant
	b.activated.connect(action)
	return b
