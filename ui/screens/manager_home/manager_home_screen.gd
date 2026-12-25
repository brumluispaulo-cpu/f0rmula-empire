extends Control
## Shell gerencial com o painel Início (DEV-007 §4–5).
##
## - Oito destinos na ordem do GDD. Só "Início" funciona; os outros sete
##   ficam visíveis e desabilitados, com motivo e subáreas previstas em texto
##   (sem telas ou dados fictícios, sem ações).
## - "Menu principal" é uma ação separada dos oito destinos; "Salvar" fica
##   indisponível até o DEV-008.
## - Todo dado exibido vem da consulta somente leitura `career:get_overview`
##   (nomes do catálogo, valores reais). Campeonato, próximo evento e
##   notificações aparecem como "Ainda indisponível" — nunca zero, data ou
##   alerta inventado. A tela não envia comandos.
## - Falha de leitura: nenhum dado antigo é mostrado como atual; só "Tentar
##   novamente" (relê) e "Menu principal" (preserva a sessão) ficam ativos.

signal main_menu_requested
## DEV-008: pedido de salvamento manual (o controlador raiz decide e grava).
signal save_requested

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Shell := preload("res://ui/layout/ui_responsive_shell.gd")
const NavRail := preload("res://ui/layout/ui_nav_rail.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const Query := preload("res://core/contracts/query.gd")
const Result := preload("res://core/contracts/result.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Preview := preload("res://ui/screens/team_creation/identity_preview.gd")

const DESTINATIONS := ["start", "company", "people", "engineering", "garage", "market", "competition", "analysis"]
## Início com marca de disponível; destinos bloqueados com X (símbolo além da
## cor), e o motivo em texto no cartão "Áreas em desenvolvimento".
const ICONS := [UiIcon.Kind.CHECK, UiIcon.Kind.CROSS, UiIcon.Kind.CROSS, UiIcon.Kind.CROSS, UiIcon.Kind.CROSS,
		UiIcon.Kind.CROSS, UiIcon.Kind.CROSS, UiIcon.Kind.CROSS]
const FUTURE_SECTIONS := ["home.championship", "home.next_event", "home.notifications"]

var session = null  # CareerSession (fachada); só consultas
var overview: Dictionary = {}
var shell: Shell
var rail: NavRail
var title_label: Label
var body: VBoxContainer
var error_badge: UiBadge
var retry_button: UiButton
var menu_button: UiButton
var save_button: UiButton
var save_status_label: Label
var refresh_failed := false
var _insets: Dictionary = {}


func setup(career_session) -> void:
	session = career_session
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	reload()


func set_insets(insets: Dictionary) -> void:
	_insets = insets
	if shell != null:
		shell.set_insets(insets)


func handle_back() -> bool:
	return false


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
## disponível nesse estado); senão, no destino Início.
func focus_first() -> void:
	if refresh_failed:
		retry_button.button.grab_focus()
	else:
		rail.items()[0].grab_focus()


func is_destination_enabled(id: String) -> bool:
	return id == "start"


## Relê a visão geral. Falha: limpa o painel (nada antigo como atual).
func reload() -> bool:
	var q := Query.create(H.QRY_GET_OVERVIEW)
	var r: Result = session.query(q.value) if q.is_ok else q
	if not r.is_ok or typeof(r.value) != TYPE_DICTIONARY:
		overview = {}
		refresh_failed = true
		_clear_body()
		title_label.text = Text.t("app.name")
		error_badge.text = "%s: %s" % [Text.t("app.error"), Text.t("reason.refresh_failed")]
		error_badge.visible = true
		retry_button.visible = true
		_set_start_enabled(false)
		if retry_button.is_inside_tree():
			retry_button.button.grab_focus()
		return false
	overview = r.value
	refresh_failed = false
	error_badge.visible = false
	retry_button.visible = false
	_set_start_enabled(true)
	_render()
	return true


## Início desabilitado enquanto não há dado lido (C03); destinos futuros
## seguem sempre bloqueados.
func _set_start_enabled(enabled: bool) -> void:
	var start = rail.items()[0]
	start.disabled = not enabled
	start.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE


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
	for i in DESTINATIONS.size():
		var id: String = DESTINATIONS[i]
		items.append({"id": id, "label": Text.t("dest." + id), "short_label": Text.t("dest.%s_short" % id), "icon": ICONS[i]})
	rail.set_items(items)
	for item in rail.items():
		if not is_destination_enabled(item.item_id):
			item.disabled = true
			item.focus_mode = Control.FOCUS_NONE
			item.accessibility_description = Text.t("shell.blocked") % Text.t("dest.%s_areas" % item.item_id)
	rail.items()[0].button_pressed = true
	shell.navigation.add_child(rail)
	error_badge = UiBadge.new()
	error_badge.status = UiBadge.Status.CRITICAL
	error_badge.visible = false
	shell.content.add_child(error_badge)
	body = VBoxContainer.new()
	body.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	shell.content.add_child(body)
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


func _clear_body() -> void:
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()


func _render() -> void:
	_clear_body()
	var o := overview
	title_label.text = o["team"]["name"]
	var notice := UiBadge.new()
	notice.status = UiBadge.Status.NEUTRAL
	notice.text = Text.t("home.foundation")
	body.add_child(notice)
	body.add_child(_identity_card(o["team"]))
	body.add_child(_card("home.category", "CategoryCard", [Text.catalog_name(o["category"]),
			Text.t("home.date") % [o["date"]["season"], o["date"]["day"], o["date"]["month"]],
			Text.t("home.reputation") % [Text.tenths(o["reputation"]), Text.catalog_name(o["reputationBand"])]]))
	var inv: Dictionary = o["investor"]
	body.add_child(_card("home.investor", "InvestorCard", [Text.catalog_name(inv), Text.t("home.profile") % Text.catalog_name(inv, "profileName"),
			Text.t("home.capital") % Text.currency(inv["capitalCents"]),
			Text.t("home.target") % inv["targetConstructorsPosition"]]))
	var fin: Dictionary = o["finance"]
	var cash := _card("home.finance", "FinanceCard", [Text.t("home.capital_received") % Text.currency(fin["capitalReceivedCents"]),
			Text.t("home.infrastructure") % Text.currency(fin["infrastructureCostCents"])])
	cash.value_text = Text.t("home.cash") % Text.currency(fin["cashCents"])
	body.add_child(cash)
	var fac_lines: Array = []
	for f: Dictionary in o["facilities"]:
		fac_lines.append("%s — %s" % [Text.catalog_name(f), Text.t("home.level") % [f["level"], f["maxLevel"]]])
	body.add_child(_card("", "FacilitiesCard", fac_lines, Text.t("home.facilities") % fac_lines.size()))
	var ledger: Array = []
	for e: Dictionary in fin["ledger"]:
		var label := Text.catalog_name(e, "referenceName")
		if label.is_empty():  # equipe, contrato ou obrigação: vale o tipo do lançamento
			label = Text.t("home.ledger_" + e["kind"])
		ledger.append("%d. %s — %s" % [e["entry"], label, Text.currency(e["amountCents"])])
	body.add_child(_card("home.ledger", "LedgerCard", ledger))
	for key: String in FUTURE_SECTIONS:
		var c := _card(key, "Future_" + key.get_slice(".", 1), [Text.t("home.unavailable")])
		body.add_child(c)
	var future: Array = []
	for id: String in DESTINATIONS.slice(1):
		future.append(Text.t("shell.future_line") % [Text.t("dest." + id), Text.t("dest.%s_areas" % id)])
	body.add_child(_card("shell.future_title", "FutureAreasCard", future))


func _identity_card(team: Dictionary) -> UiCard:
	var c := _card("home.identity", "IdentityCard", [Text.t("home.headquarters") % Text.catalog_name(team["country"]),
			Text.t("home.symbol") % Text.catalog_name(team["symbol"]), Text.t("home.livery") % Text.catalog_name(team["livery"]),
			Text.t("home.colors") % [team["primaryColor"], team["secondaryColor"]]])
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	for spec in [[Preview.Mode.SYMBOL, team["symbol"]["geometryKey"], Vector2(72, 72)],
			[Preview.Mode.LIVERY, team["livery"]["patternKey"], Vector2(144, 72)]]:
		var p := Preview.new(spec[0], spec[2])
		p.key = spec[1]
		p.primary = Preview.color_or(team["primaryColor"], Tokens.MUTED_TEXT)
		p.secondary = Preview.color_or(team["secondaryColor"], Tokens.SURFACE_ELEVATED)
		row.add_child(p)
	c.content.add_child(row)
	return c


func _card(title_key: String, node_name: String, lines: Array, title_text: String = "") -> UiCard:
	var c := UiCard.new()
	c.name = node_name
	c.title = title_text if not title_text.is_empty() else Text.t(title_key)
	for line: String in lines:
		c.content.add_child(_label(line, ThemeFactory.LABEL_BODY))
	return c


func _label(text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
