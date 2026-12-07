extends Control
## Tela funcional de criação da equipe (DEV-006 §4). Reutiliza tema, layout e
## componentes do DEV-003. Não contém regra de domínio: toda escolha vira
## comando `career:set_draft`, todo valor exibido (custos, capital, caixa,
## pendências, avisos) vem das consultas `career:get_creation_options` e
## `career:get_creation_quote`, e a criação é o comando
## `career:confirm_creation` — a tela nunca envia dinheiro, custo ou ID.
##
## Uso: `setup(session)` com uma sessão de carreira pronta (injetada pela
## composição ou pelo teste). Não é cena de boot nem menu; não salva, não
## navega para telas futuras e não acessa persistência nem RNG.
## Fluxo: Identidade -> Investidor -> Infraestrutura -> Resumo -> criada.

signal team_created(state: Dictionary)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Shell := preload("res://ui/layout/ui_responsive_shell.gd")
const NavRail := preload("res://ui/layout/ui_nav_rail.gd")
const CardGrid := preload("res://ui/layout/ui_card_grid.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiField := preload("res://ui/components/ui_field.gd")
const UiDialog := preload("res://ui/components/ui_confirm_dialog.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const Result := preload("res://core/contracts/result.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Text := preload("res://ui/screens/team_creation/team_creation_text.gd")
const Preview := preload("res://ui/screens/team_creation/identity_preview.gd")

enum Step { IDENTITY, INVESTOR, INFRASTRUCTURE, SUMMARY }
const STEP_IDS := ["identity", "investor", "infrastructure", "summary"]
const STEP_ICONS := [UiIcon.Kind.SLOT, UiIcon.Kind.DOT, UiIcon.Kind.DASH, UiIcon.Kind.CHECK]

var session = null  # CareerSession (fachada); nunca a fonte RNG nem o estado interno
var shell: Shell
var rail: NavRail
var dialog: UiDialog
var error_badge: UiBadge
var step_box: VBoxContainer
var back_button: UiButton
var next_button: UiButton
var clear_button: UiButton
var confirm_button: UiButton = null
var name_field: UiField = null
var color_fields: Dictionary = {}
var identity_preview: Array = []
var step: Step = Step.IDENTITY
var options: Dictionary = {}
var quote: Dictionary = {}
var state: Dictionary = {}
var confirm_requests: int = 0
var _confirming := false
var _dialog_action := ""
var _insets: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func setup(career_session) -> void:
	session = career_session
	_build()
	_reload()


func set_insets(insets: Dictionary) -> void:
	_insets = insets
	if shell != null:
		shell.set_insets(insets)
		dialog.set_insets(insets)


func is_created() -> bool:
	return state.get("phase") == "team_created"


func go_to_step(s: Step) -> void:
	step = s
	_render()


# --- comunicação com a sessão ------------------------------------------------

func _query(type: String) -> Result:
	return session.query(Query.create(type).value)


func _execute(type: String, payload: Dictionary = {}) -> Result:
	return session.execute(Command.create(type, payload).value)


func _reload() -> void:
	var st := _query(H.QRY_GET_STATE)
	if not st.is_ok:
		_show_error(st)
		return
	state = st.value
	if is_created():
		_render()
		return
	if options.is_empty():
		var o := _query(H.QRY_GET_CREATION_OPTIONS)
		if not o.is_ok:
			_show_error(o)
			return
		options = o.value
	var q := _query(H.QRY_GET_CREATION_QUOTE)
	if not q.is_ok:
		_show_error(q)
		return
	quote = q.value
	_render()


## Aplica um patch ao rascunho; `rerender` reconstrói o passo (desligado para
## campos de texto, que não podem perder o foco a cada tecla).
func _apply(patch: Dictionary, rerender: bool = true) -> Result:
	var r := _execute(H.CMD_SET_DRAFT, patch)
	if r.is_ok:
		_clear_error()
		state = _query(H.QRY_GET_STATE).value
		quote = _query(H.QRY_GET_CREATION_QUOTE).value
		if rerender:
			_render()
		else:
			_refresh_live()
	return r


func draft() -> Dictionary:
	return state.get("draft", {}) if state.get("draft") != null else {}


# --- estrutura -----------------------------------------------------------------

func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	shell = Shell.new()
	add_child(shell)
	var title := Label.new()
	title.theme_type_variation = ThemeFactory.LABEL_TITLE
	title.text = Text.t("team_creation.title")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shell.header.add_child(title)
	var sub := Label.new()
	sub.theme_type_variation = ThemeFactory.LABEL_AUX
	sub.text = Text.t("team_creation.subtitle")
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shell.header.add_child(sub)
	rail = NavRail.new()
	var items: Array = []
	for i in STEP_IDS.size():
		items.append({"id": STEP_IDS[i], "label": Text.t("team_creation.step." + STEP_IDS[i]),
				"short_label": Text.t("team_creation.step.%s_short" % STEP_IDS[i]), "icon": STEP_ICONS[i]})
	rail.set_items(items)
	rail.item_selected.connect(func(id: String) -> void: go_to_step(STEP_IDS.find(id)))
	shell.navigation.add_child(rail)
	error_badge = UiBadge.new()
	error_badge.status = UiBadge.Status.CRITICAL
	error_badge.visible = false
	shell.content.add_child(error_badge)
	step_box = VBoxContainer.new()
	step_box.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	shell.content.add_child(step_box)
	back_button = _footer_button("team_creation.back", UiButton.Variant.SECONDARY, func() -> void: go_to_step(maxi(0, step - 1)))
	next_button = _footer_button("team_creation.next", UiButton.Variant.PRIMARY, func() -> void: go_to_step(mini(Step.SUMMARY, step + 1)))
	clear_button = _footer_button("team_creation.clear", UiButton.Variant.CRITICAL, _on_clear)
	dialog = UiDialog.new()
	add_child(dialog)
	dialog.confirmed.connect(_on_dialog_confirmed)
	if not _insets.is_empty():
		set_insets(_insets)


func _footer_button(key: String, variant: UiButton.Variant, action: Callable) -> UiButton:
	var b := UiButton.new()
	b.text = Text.t(key)
	b.variant = variant
	b.activated.connect(action)
	shell.footer.add_child(b)
	return b


func _render() -> void:
	for c in step_box.get_children():
		step_box.remove_child(c)
		c.queue_free()
	name_field = null
	confirm_button = null
	color_fields.clear()
	identity_preview.clear()
	if is_created():
		_render_created()
		return
	for i in rail.items().size():
		rail.items()[i].button_pressed = i == step
	back_button.disabled = step == Step.IDENTITY
	next_button.visible = step != Step.SUMMARY
	match step:
		Step.IDENTITY:
			_render_identity()
		Step.INVESTOR:
			_render_investor()
		Step.INFRASTRUCTURE:
			_render_infrastructure()
		Step.SUMMARY:
			_render_summary()


func _section(key: String, help_key: String = "") -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	box.add_child(_label(Text.t(key), ThemeFactory.LABEL_SECTION))
	if not help_key.is_empty():
		box.add_child(_label(Text.t(help_key), ThemeFactory.LABEL_AUX))
	step_box.add_child(box)
	return box


static func _label(text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func _flow() -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override(&"h_separation", Tokens.SPACE_S)
	f.add_theme_constant_override(&"v_separation", Tokens.SPACE_S)
	return f


func _choice(text: String, selected: bool, action: Callable) -> UiButton:
	var b := UiButton.new()
	b.primary_target = false
	# ux-review: a seleção não é indicada só pela cor (marca textual "✓").
	b.text = ("✓ " + text) if selected else text
	b.variant = UiButton.Variant.PRIMARY if selected else UiButton.Variant.SECONDARY
	b.accessible_name = text + (" (" + Text.t("team_creation.chosen") + ")" if selected else "")
	b.activated.connect(action)
	return b


# --- passos ----------------------------------------------------------------------

func _render_identity() -> void:
	var d := draft()
	var s := _section("team_creation.identity_section")
	name_field = UiField.new()
	name_field.label_text = Text.t("team_creation.name")
	name_field.help_text = Text.t("team_creation.name_help")
	name_field.placeholder = Text.t("team_creation.name_placeholder")
	name_field.set_text(d.get("name") if d.get("name") != null else "")
	name_field.edited.connect(_on_name_edited)
	s.add_child(name_field)
	s = _section("team_creation.country", "team_creation.country_help")
	var flow := _flow()
	for c: Dictionary in options["countries"]:
		var id: String = c["id"]
		flow.add_child(_choice(c["namePtBr"], d.get("countryId") == id, func() -> void: _apply({"countryId": id})))
	s.add_child(flow)
	s = _section("team_creation.primary_color", "team_creation.color_help")
	var colors := _flow()
	for key in ["primaryColor", "secondaryColor"]:
		var f := UiField.new()
		f.label_text = Text.t("team_creation.primary_color" if key == "primaryColor" else "team_creation.secondary_color")
		f.placeholder = "#1A2B3C"
		f.max_length = 7
		f.set_text(d.get(key) if d.get(key) != null else "")
		f.custom_minimum_size = Vector2(Tokens.CARD_MIN_WIDTH, 0)
		f.edited.connect(_on_color_edited.bind(key))
		color_fields[key] = f
		colors.add_child(f)
	s.add_child(colors)
	s = _section("team_creation.symbol")
	s.add_child(_identity_choices(options["symbols"], "symbolId", "geometryKey", Preview.Mode.SYMBOL))
	s = _section("team_creation.livery")
	s.add_child(_identity_choices(options["liveries"], "liveryId", "patternKey", Preview.Mode.LIVERY))
	s = _section("team_creation.preview")
	s.add_child(_identity_preview_row(Vector2(96, 96)))
	_refresh_live()


func _identity_choices(items: Array, field: String, key_field: String, mode: Preview.Mode) -> HFlowContainer:
	var d := draft()
	var flow := _flow()
	for item: Dictionary in items:
		var id: String = item["id"]
		var box := VBoxContainer.new()
		var p := Preview.new(mode, Vector2(88, 64))
		p.key = item[key_field]
		p.primary = Preview.color_or(d.get("primaryColor"), Tokens.MUTED_TEXT)
		p.secondary = Preview.color_or(d.get("secondaryColor"), Tokens.SURFACE_ELEVATED)
		identity_preview.append(p)
		box.add_child(p)
		box.add_child(_choice(item["namePtBr"], d.get(field) == id, func() -> void: _apply({field: id})))
		flow.add_child(box)
	return flow


func _identity_preview_row(size_px: Vector2) -> HBoxContainer:
	var d := draft()
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	var sym := Preview.new(Preview.Mode.SYMBOL, size_px)
	sym.key = _key_of("symbols", d.get("symbolId"), "geometryKey")
	var liv := Preview.new(Preview.Mode.LIVERY, Vector2(size_px.x * 2.0, size_px.y))
	liv.key = _key_of("liveries", d.get("liveryId"), "patternKey")
	for p in [sym, liv]:
		p.primary = Preview.color_or(d.get("primaryColor"), Tokens.MUTED_TEXT)
		p.secondary = Preview.color_or(d.get("secondaryColor"), Tokens.SURFACE_ELEVATED)
		identity_preview.append(p)
		row.add_child(p)
	return row


func _key_of(list: String, id: Variant, key_field: String) -> String:
	for item: Dictionary in options.get(list, []):
		if item["id"] == id:
			return item[key_field]
	return ""


## Nome PT-BR do item; sem opções carregadas (ex.: sessão já criada ao abrir
## a tela), mostra o próprio ID estável em vez de inventar um nome.
func _name_of(list: String, id: Variant) -> String:
	for item: Dictionary in options.get(list, []):
		if item["id"] == id:
			return item["namePtBr"]
	return str(id) if id != null else "—"


func _render_investor() -> void:
	var s := _section("team_creation.step.investor", "team_creation.investor_intro")
	var grid := CardGrid.new()
	var chosen: Variant = draft().get("investorId")
	for o: Dictionary in options["initialInvestors"]:
		var id: String = o["id"]
		var card := UiCard.new()
		card.title = o["namePtBr"]
		card.body = "%s\n%s\n%s" % [Text.t("team_creation.capital"), Text.t("team_creation.profile") % o["profileNamePtBr"],
				Text.t("team_creation.target") % o["targetConstructorsPosition"]]
		card.value_text = Text.currency(o["capitalCents"])
		card.content.add_child(_choice(Text.t("team_creation.chosen") if chosen == id else Text.t("team_creation.choose"),
				chosen == id, func() -> void: _apply({"investorId": id})))
		grid.add_child(card)
	s.add_child(grid)


func _render_infrastructure() -> void:
	var s := _section("team_creation.mandatory")
	for line: Dictionary in quote["mandatoryFacilities"]:
		s.add_child(_facility_row(line, UiBadge.Status.POSITIVE, Text.t("team_creation.mandatory_badge"), null))
	s = _section("team_creation.optional")
	var selected: Array = draft().get("researchCenterIds", [])
	var lines: Array = (quote["selectedFacilities"] as Array) + (quote["availableFacilities"] as Array)
	lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	for line: Dictionary in lines:
		var id: String = line["facilityId"]
		var on := selected.has(id)
		var b := _choice(Text.t("team_creation.remove") if on else Text.t("team_creation.add"), on,
				func() -> void: _toggle_center(id))
		b.accessible_name = "%s: %s" % [b.text, line["namePtBr"]]
		s.add_child(_facility_row(line, UiBadge.Status.POSITIVE if on else UiBadge.Status.NEUTRAL,
				Text.t("team_creation.chosen") if on else "", b))
	s = _section("team_creation.unavailable")
	for line: Dictionary in quote["unavailableFacilities"]:
		s.add_child(_facility_row(line, UiBadge.Status.UNAVAILABLE, Text.t("team_creation.unavailable_badge"), null))
	step_box.add_child(_totals_card())


func _facility_row(line: Dictionary, status: UiBadge.Status, badge_text: String, action: Variant) -> HFlowContainer:
	var row := _flow()
	var name_label := _label(line["namePtBr"], ThemeFactory.LABEL_BODY)
	name_label.custom_minimum_size = Vector2(240, 0)
	row.add_child(name_label)
	var cost := _label(Text.t("team_creation.cost") % Text.currency(line["costCents"]), ThemeFactory.LABEL_BODY)
	cost.autowrap_mode = TextServer.AUTOWRAP_OFF  # valor curto: nunca quebra dentro do fluxo
	row.add_child(cost)
	if not badge_text.is_empty():
		var badge := UiBadge.new()
		badge.status = status
		badge.text = badge_text
		row.add_child(badge)
	if action != null:
		row.add_child(action)
	return row


func _toggle_center(id: String) -> void:
	var selected: Array = draft().get("researchCenterIds", [])
	var next: Array = []
	for f: Dictionary in options["facilities"]:
		var fid: String = f["id"]
		if f["availability"] == "selectable" and (selected.has(fid) != (fid == id)):
			next.append(fid)
	_apply({"researchCenterIds": next})


func _totals_card() -> UiCard:
	var card := UiCard.new()
	card.title = Text.t("team_creation.total")
	card.value_text = Text.currency(quote["totalCostCents"]) if quote["totalCostCents"] != null else "—"
	var lines := [
		[Text.t("team_creation.total_mandatory"), quote["mandatoryTotalCents"]],
		[Text.t("team_creation.total_optional"), quote["optionalTotalCents"]],
	]
	if quote["investor"] != null:
		lines.append([Text.t("team_creation.capital"), quote["investor"]["capitalCents"]])
	for l in lines:
		card.content.add_child(_label("%s: %s" % [l[0], Text.currency(l[1]) if l[1] != null else "—"], ThemeFactory.LABEL_BODY))
	var cash_text := Text.currency(quote["projectedCashCents"]) if quote["projectedCashCents"] != null else Text.t("team_creation.no_investor")
	var cash := _label("%s: %s" % [Text.t("team_creation.projected_cash"), cash_text], ThemeFactory.LABEL_VALUE)
	cash.name = "ProjectedCash"
	card.content.add_child(cash)
	for p: Dictionary in quote["problems"]:
		var badge := UiBadge.new()
		badge.status = UiBadge.Status.CRITICAL
		badge.text = Text.reason(p["reason"])
		card.content.add_child(badge)
	return card


func _render_summary() -> void:
	var d := draft()
	var s := _section("team_creation.step.summary", "team_creation.summary_intro")
	s.add_child(_identity_preview_row(Vector2(80, 80)))
	for pair in [["team_creation.name", d.get("name")], ["team_creation.country", _name_of("countries", d.get("countryId"))],
			["team_creation.primary_color", d.get("primaryColor")], ["team_creation.secondary_color", d.get("secondaryColor")],
			["team_creation.symbol", _name_of("symbols", d.get("symbolId"))], ["team_creation.livery", _name_of("liveries", d.get("liveryId"))],
			["team_creation.step.investor", _name_of("initialInvestors", d.get("investorId"))]]:
		s.add_child(_label("%s: %s" % [Text.t(pair[0]), pair[1] if pair[1] != null else "—"], ThemeFactory.LABEL_BODY))
	step_box.add_child(_totals_card())
	for w: Dictionary in quote["warnings"]:
		var badge := UiBadge.new()
		badge.status = UiBadge.Status.WARNING
		badge.text = Text.reason(w["reason"])
		step_box.add_child(badge)
	confirm_button = UiButton.new()
	confirm_button.name = "ConfirmButton"
	confirm_button.variant = UiButton.Variant.PRIMARY
	confirm_button.text = Text.t("team_creation.confirm")
	confirm_button.disabled = not quote["canConfirm"] or _confirming
	confirm_button.disabled_reason = _blocking_reason()
	confirm_button.activated.connect(_on_confirm_pressed)
	step_box.add_child(confirm_button)


## Motivo textual de bloqueio: pendências primeiro, depois problemas.
func _blocking_reason() -> String:
	if quote.get("canConfirm", false):
		return ""
	var pending: Array = quote.get("pending", [])
	if not pending.is_empty():
		return Text.t("team_creation.pending") % ", ".join(PackedStringArray(pending.map(func(k): return Text.t("field." + k))))
	var problems: Array = quote.get("problems", [])
	return Text.reason(problems[0]["reason"]) if not problems.is_empty() else ""


func _render_created() -> void:
	rail.visible = false
	for b in [back_button, next_button, clear_button]:
		b.visible = false
	var team: Dictionary = state["team"]
	var s := _section("team_creation.created")
	s.add_child(_label(team["name"], ThemeFactory.LABEL_TITLE))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	for spec in [[Preview.Mode.SYMBOL, "symbols", team["symbolId"], "geometryKey", Vector2(96, 96)],
			[Preview.Mode.LIVERY, "liveries", team["liveryId"], "patternKey", Vector2(192, 96)]]:
		var p := Preview.new(spec[0], spec[4])
		p.key = _key_of(spec[1], spec[2], spec[3])
		p.primary = Preview.color_or(team["primaryColor"], Tokens.MUTED_TEXT)
		p.secondary = Preview.color_or(team["secondaryColor"], Tokens.SURFACE_ELEVATED)
		row.add_child(p)
	s.add_child(row)
	s.add_child(_label(Text.t("team_creation.hq") % _name_of("countries", team["countryId"]), ThemeFactory.LABEL_BODY))
	var inv: Dictionary = team["initialInvestor"]
	s.add_child(_label(Text.t("team_creation.investor") % "%s — %s" % [_name_of("initialInvestors", inv["investorId"]),
			Text.currency(inv["capitalCents"])], ThemeFactory.LABEL_BODY))
	var card := UiCard.new()
	card.title = Text.t("team_creation.cash")
	card.value_text = Text.currency(state["finance"]["cashCents"])
	card.name = "CashCard"
	s.add_child(card)
	s = _section("team_creation.facilities")
	for f: Dictionary in state["facilities"]:
		s.add_child(_label("%s — %s" % [_name_of("facilities", f["facilityId"]), Text.currency(f["costCents"])], ThemeFactory.LABEL_BODY))
	var notice := UiBadge.new()
	notice.status = UiBadge.Status.WARNING
	notice.text = Text.t("team_creation.created_notice")
	step_box.add_child(notice)


# --- eventos -----------------------------------------------------------------------

func _on_name_edited(text: String) -> void:
	var r := _apply({"name": text if not text.is_empty() else null}, false)
	if r.is_ok:
		name_field.set_error("")
	else:
		name_field.set_error(Text.reason(r.context.get("reason", "")))
		_apply({"name": null}, false)  # nome inválido não fica no rascunho


func _on_color_edited(text: String, key: String) -> void:
	var f: UiField = color_fields[key]
	var r := _apply({key: text if not text.is_empty() else null}, false)
	if r.is_ok:
		f.set_error("")
	else:
		f.set_error(Text.reason(r.context.get("reason", "")))
		_apply({key: null}, false)


## Atualiza prévias sem reconstruir o passo (mantém o foco do campo).
func _refresh_live() -> void:
	var d := draft()
	for p in identity_preview:
		p.primary = Preview.color_or(d.get("primaryColor"), Tokens.MUTED_TEXT)
		p.secondary = Preview.color_or(d.get("secondaryColor"), Tokens.SURFACE_ELEVATED)


func _has_choices() -> bool:
	for k in draft():
		var v: Variant = draft()[k]
		if v != null and not (typeof(v) == TYPE_ARRAY and (v as Array).is_empty()):
			return true
	return false


func _on_clear() -> void:
	if not _has_choices():
		return
	_dialog_action = "clear"
	dialog.open(Text.t("team_creation.clear_title"), Text.t("team_creation.clear_message"),
			Text.t("team_creation.clear_confirm"), Text.t("team_creation.cancel"), true)


func _on_confirm_pressed() -> void:
	if _confirming or not quote.get("canConfirm", false):
		return
	_dialog_action = "confirm"
	dialog.open(Text.t("team_creation.confirm_title"), Text.t("team_creation.confirm_message"),
			Text.t("team_creation.confirm_go"), Text.t("team_creation.cancel"), false)


func _on_dialog_confirmed() -> void:
	var action := _dialog_action
	_dialog_action = ""
	if action == "clear":
		var r := _execute(H.CMD_CLEAR_DRAFT)
		if not r.is_ok:
			_show_error(r)
		_reload()
	elif action == "confirm":
		_confirm_once()


## Uma única confirmação: a trava é armada antes do comando e só é solta se
## ele falhar (a tela mostra o motivo e permite corrigir).
func _confirm_once() -> void:
	if _confirming:
		return
	_confirming = true
	confirm_requests += 1
	if confirm_button != null:
		confirm_button.disabled = true
	var r := _execute(H.CMD_CONFIRM_CREATION)
	if not r.is_ok:
		_confirming = false
		_show_error(r)
		_reload()
		return
	_reload()
	team_created.emit(state.duplicate(true))


func _show_error(r: Result) -> void:
	error_badge.text = "%s: %s" % [Text.t("team_creation.error"), Text.reason(r.context.get("reason", r.code))]
	error_badge.visible = true


func _clear_error() -> void:
	error_badge.visible = false
