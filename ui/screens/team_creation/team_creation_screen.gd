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
## DEV-007: ação "Menu principal" (preserva sessão e rascunho; a navegação é
## do controlador raiz). Sempre disponível, inclusive durante falha de leitura.
signal main_menu_requested
## DEV-007 C04: "Tentar novamente" depois de uma transição recusada pelo
## controlador raiz (equipe já criada e lida). Só pede nova navegação; nenhum
## comando é repetido.
signal home_requested
## DEV-008: "Salvar rascunho" (o controlador raiz decide e grava) e aviso de
## que um comando foi aceito (para recalcular o estado de salvamento).
signal save_requested
signal changed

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
const Swatch := preload("res://ui/components/ui_color_swatch.gd")
const Swatches := preload("res://ui/screens/team_creation/color_swatches.gd")

enum Step { IDENTITY, INVESTOR, INFRASTRUCTURE, SUMMARY }
const STEP_IDS := ["identity", "investor", "infrastructure", "summary"]
const STEP_ICONS := [UiIcon.Kind.SLOT, UiIcon.Kind.DOT, UiIcon.Kind.DASH, UiIcon.Kind.CHECK]
## Limite bruto do campo de cor: nenhum (0). BUG-COR-02 B1 (AUD-BUG-COR-02):
## com o limite de 9 da BUG-COR-01, o LineEdit descartava o resto da entrada
## antes de remover os espaços, e um prefixo cortado podia ser aceito
## ("#ff 00 00a" virava #FF0000). A entrada completa é normalizada e só então
## medida (COLOR_LENGTH); o valor gravado continua com 7.
const COLOR_INPUT_MAX := 0
## BUG-COR-02: tamanho do valor depois de normalizar (#RRGGBB). Acima disso,
## ou abaixo com só dígitos válidos, o campo mostra o erro de tamanho.
const COLOR_LENGTH := 7
const COLOR_KEYS := ["primaryColor", "secondaryColor"]

static var _spaces := RegEx.create_from_string("\\s")
static var _hex_prefix := RegEx.create_from_string("^#[0-9A-F]*$")

var session = null  # CareerSession (fachada); nunca a fonte RNG nem o estado interno
var shell: Shell
var rail: NavRail
var dialog: UiDialog
var error_badge: UiBadge
var step_box: VBoxContainer
var back_button: UiButton
var next_button: UiButton
var clear_button: UiButton
var menu_button: UiButton
var save_button: UiButton
var save_status_label: Label
## Visível só quando a atualização da tela falhou (C03): relê da sessão sem
## repetir nenhum comando.
var retry_button: UiButton
var confirm_button: UiButton = null
var name_field: UiField = null
var color_fields: Dictionary = {}
## Forma canônica do último texto de cada campo de cor já levado ao rascunho
## (ou mostrado a partir dele). A gravação ao sair/confirmar só age quando o
## texto do campo mudou desde então: não sobrescreve o rascunho com texto antigo.
var _color_synced: Dictionary = {}
## UX-COR-01 / BUG-COR-02: amostras tocáveis por campo de cor (chave -> lista)
## e o campo #RRGGBB como opção avançada, recolhida por padrão.
var color_swatches: Dictionary = {}
var color_advanced_button: UiButton = null
var color_advanced_box: VBoxContainer = null
var _color_advanced: bool = false
var identity_preview: Array = []
var step: Step = Step.IDENTITY
var options: Dictionary = {}
var quote: Dictionary = {}
var state: Dictionary = {}
var confirm_requests: int = 0
var _confirming := false
## C03: a confirmação foi aceita pela sessão. A trava nunca é solta depois
## disso — nenhum retry pode constituir a equipe de novo.
var _created_confirmed := false
var _created_notified := false
## C04: a navegação ao Início falhou depois da criação confirmada e lida.
var transition_failed := false
## C03: a última leitura da sessão falhou; os dados exibidos podem estar
## desatualizados e a confirmação fica bloqueada até reler com sucesso.
var refresh_failed := false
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


## Voltar do sistema/Escape (DEV-007 §3): fecha o diálogo aberto ou volta um
## passo, conservando o rascunho. Devolve false quando não há o que voltar
## aqui (primeiro passo, tela criada ou bloqueada) — o controlador raiz então
## leva ao menu principal, também sem perder a sessão.
func handle_back() -> bool:
	if dialog != null and dialog.is_open():
		_dialog_action = ""
		dialog.cancel()
		return true
	if not data_ready() or is_created() or step == Step.IDENTITY:
		return false
	go_to_step(step - 1)
	return true


func focus_first() -> void:
	if name_field != null:
		name_field.input.grab_focus()
	elif menu_button != null:
		menu_button.button.grab_focus()


func is_created() -> bool:
	return state.get("phase") == "team_created"


func go_to_step(s: Step) -> void:
	if not data_ready():
		return  # C03: sem navegação sobre dados ausentes ou desatualizados
	_commit_text_fields()
	if not data_ready():
		return  # a gravação pendente falhou (C03)
	step = s
	_render()


## C03: a tela só aceita navegação, edição, limpeza e confirmação quando a
## última releitura foi completa (estado, opções e cotação, ou o estado
## criado). Caso contrário, só "Tentar novamente" fica ativo.
func data_ready() -> bool:
	if refresh_failed or state.is_empty():
		return false
	return is_created() or (not options.is_empty() and not quote.is_empty())


func _set_interaction_blocked(blocked: bool) -> void:
	for b: UiButton in [back_button, next_button, clear_button]:
		b.disabled = blocked
	for item in rail.items():
		item.disabled = blocked


# --- comunicação com a sessão ------------------------------------------------

func _query(type: String) -> Result:
	return session.query(Query.create(type).value)


func _execute(type: String, payload: Dictionary = {}) -> Result:
	var r: Result = session.execute(Command.create(type, payload).value)
	if r.is_ok:
		changed.emit()
	return r


## DEV-008: estado de salvamento vindo do controlador raiz:
## {visible: bool, text: String, canSave: bool}. Só apresentação.
func set_save_status(status: Dictionary) -> void:
	var shown: bool = status.get("visible", false)
	save_status_label.visible = shown
	save_status_label.text = status.get("text", "")
	save_button.visible = shown
	save_button.disabled = not status.get("canSave", false)


## Relê estado (e, antes da criação, opções e cotação) da sessão. Qualquer
## consulta que falhe marca `refresh_failed` e mostra "Tentar novamente";
## nenhum dado parcial é aplicado. Devolve true se a tela ficou atualizada.
func _reload() -> bool:
	var st := _query(H.QRY_GET_STATE)
	if not st.is_ok:
		return _refresh_failed()
	if _created_confirmed and st.value.get("phase") != "team_created":
		return _refresh_failed()  # comando aceito, mas a leitura não o reflete
	var new_options := options
	var new_quote := {}
	if st.value.get("phase") != "team_created":
		if new_options.is_empty():
			var o := _query(H.QRY_GET_CREATION_OPTIONS)
			if not o.is_ok:
				return _refresh_failed()
			new_options = o.value
		var q := _query(H.QRY_GET_CREATION_QUOTE)
		if not q.is_ok:
			return _refresh_failed()
		new_quote = q.value
	state = st.value
	options = new_options
	quote = new_quote
	if refresh_failed:
		_clear_error()  # só o aviso de atualização; erros de comando permanecem
	refresh_failed = false
	retry_button.visible = false
	_set_interaction_blocked(false)
	_render()
	if _created_confirmed and not _created_notified:
		_created_notified = true
		team_created.emit(state.duplicate(true))  # só com o estado recém-lido
	return true


func _refresh_failed() -> bool:
	refresh_failed = true
	_show_error(Result.failure(Result.INTERNAL_ERROR, {"reason": "refresh_failed"}))
	retry_button.visible = true
	if dialog.is_open():
		_dialog_action = ""
		dialog.cancel()
	_clear_step()  # nada de controles sobre dados desatualizados
	_set_interaction_blocked(true)
	return false


## Aplica um patch ao rascunho; `rerender` reconstrói o passo (desligado para
## campos de texto, que não podem perder o foco a cada tecla).
func _apply(patch: Dictionary, rerender: bool = true) -> Result:
	if not data_ready():
		return Result.failure(Result.INVALID_STATE, {"reason": "refresh_failed"})  # sem comando
	var r := _execute(H.CMD_SET_DRAFT, patch)
	if r.is_ok:
		var st := _query(H.QRY_GET_STATE)
		var q := _query(H.QRY_GET_CREATION_QUOTE) if st.is_ok else st
		if not st.is_ok or not q.is_ok:
			_refresh_failed()  # o comando valeu; só a tela ficou para trás
			return r
		state = st.value
		quote = q.value
		if refresh_failed:
			_reload()
			return r
		_clear_error()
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
	save_status_label = Label.new()
	save_status_label.name = "SaveStatus"
	save_status_label.theme_type_variation = ThemeFactory.LABEL_AUX
	save_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_status_label.visible = false
	shell.header.add_child(save_status_label)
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
	retry_button = _footer_button("team_creation.retry", UiButton.Variant.PRIMARY, _on_retry)
	menu_button = _footer_button("team_creation.main_menu", UiButton.Variant.SECONDARY,
			func() -> void: main_menu_requested.emit())
	menu_button.name = "MainMenuButton"
	save_button = _footer_button("team_creation.save_draft", UiButton.Variant.SECONDARY,
			func() -> void:
				_commit_text_fields()
				save_requested.emit())
	save_button.name = "SaveDraftButton"
	save_button.visible = false
	retry_button.name = "RetryButton"
	retry_button.visible = false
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


func _clear_step() -> void:
	# Referências limpas antes de remover os nós: tirar da árvore um campo de cor
	# com foco emite `focus_exited`, e o `committed` não pode regravar no
	# rascunho (por exemplo, logo depois de "Limpar") um valor da tela antiga.
	name_field = null
	confirm_button = null
	color_fields.clear()
	_color_synced.clear()
	color_swatches.clear()
	color_advanced_button = null
	color_advanced_box = null
	identity_preview.clear()
	for c in step_box.get_children():
		step_box.remove_child(c)
		c.queue_free()


func _render() -> void:
	_clear_step()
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
		flow.add_child(_choice(Text.catalog_name(c), d.get("countryId") == id, func() -> void: _apply({"countryId": id})))
	s.add_child(flow)
	s = _section("team_creation.colors", "team_creation.colors_help")
	for key: String in COLOR_KEYS:
		s.add_child(_label(Text.t("team_creation.primary_color" if key == "primaryColor" else "team_creation.secondary_color"),
				ThemeFactory.LABEL_BODY))
		var grid := _flow()
		grid.name = "Swatches_" + key
		var list: Array = []
		for item: Dictionary in Swatches.PALETTE:
			var sw := Swatch.new(item["hex"])
			sw.name = "Swatch_%s_%s" % [key, item["id"]]
			sw.pressed.connect(_on_swatch_pressed.bind(key, item["hex"]))
			list.append(sw)
			grid.add_child(sw)
		color_swatches[key] = list
		s.add_child(grid)
	# Cor fora da paleta (digitada antes) abre a opção avançada para mostrá-la.
	for key: String in COLOR_KEYS:
		if d.get(key) != null and Swatches.id_of(d.get(key)).is_empty():
			_color_advanced = true
	color_advanced_button = UiButton.new()
	color_advanced_button.name = "ColorAdvancedToggle"
	color_advanced_button.primary_target = false
	color_advanced_button.activated.connect(_toggle_color_advanced)
	s.add_child(color_advanced_button)
	color_advanced_box = VBoxContainer.new()
	color_advanced_box.name = "ColorAdvanced"
	color_advanced_box.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	color_advanced_box.add_child(_label(Text.t("team_creation.color_help"), ThemeFactory.LABEL_AUX))
	var colors := _flow()
	for key: String in COLOR_KEYS:
		var f := UiField.new()
		f.label_text = Text.t("team_creation.primary_color" if key == "primaryColor" else "team_creation.secondary_color")
		f.placeholder = Text.t("team_creation.color_placeholder")
		f.max_length = COLOR_INPUT_MAX
		f.suggestions_off = true
		f.set_text(d.get(key) if d.get(key) != null else "")
		_color_synced[key] = normalize_color(f.text())
		f.custom_minimum_size = Vector2(Tokens.CARD_MIN_WIDTH, 0)
		f.edited.connect(_on_color_edited.bind(key))
		f.committed.connect(_on_color_committed.bind(key))
		color_fields[key] = f
		colors.add_child(f)
	color_advanced_box.add_child(colors)
	s.add_child(color_advanced_box)
	_refresh_color_advanced()
	_refresh_swatches()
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
		box.add_child(_choice(Text.catalog_name(item), d.get(field) == id, func() -> void: _apply({field: id})))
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
			return Text.catalog_name(item)
	return str(id) if id != null else "—"


func _render_investor() -> void:
	var s := _section("team_creation.step.investor", "team_creation.investor_intro")
	var grid := CardGrid.new()
	var chosen: Variant = draft().get("investorId")
	# UX-INV-01: a exigência e o bloqueio vêm da cotação (regra no domínio).
	var needs: Dictionary = quote.get("investorRequirements", {})
	var locked: Array = quote.get("lockedInvestorIds", [])
	for o: Dictionary in options["initialInvestors"]:
		var id: String = o["id"]
		var card := UiCard.new()
		card.name = "Investor_" + id.get_slice(":", 1)
		card.title = Text.catalog_name(o)
		card.body = "%s\n%s\n%s" % [Text.t("team_creation.capital"), Text.t("team_creation.profile") % Text.catalog_name(o, "profileName"),
				Text.t("team_creation.target") % o["targetConstructorsPosition"]]
		card.value_text = Text.currency(o["capitalCents"])
		if needs.has(id):
			var req := UiBadge.new()
			req.name = "Requirement"
			req.status = UiBadge.Status.UNAVAILABLE if locked.has(id) else UiBadge.Status.POSITIVE
			req.text = Text.t("team_creation.investor_requirement") % Text.reputation(needs[id])
			card.content.add_child(req)
		var b := _choice(Text.t("team_creation.chosen") if chosen == id else Text.t("team_creation.choose"),
				chosen == id, func() -> void: _apply({"investorId": id}))
		if locked.has(id):
			b.disabled = true
			b.disabled_reason = Text.t("team_creation.investor_locked") % [Text.reputation(needs[id]),
					Text.reputation(quote.get("reputation", 0))]
		card.content.add_child(b)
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
		# UX-UI-02: "Remover" é uma ação, não um estado: sem a marca de seleção
		# "✓" e no estilo secundário. O estado escolhido segue no selo da linha.
		var b := _choice(Text.t("team_creation.remove") if on else Text.t("team_creation.add"), false,
				func() -> void: _toggle_center(id))
		b.accessible_name = "%s: %s" % [b.text, Text.catalog_name(line)]
		s.add_child(_facility_row(line, UiBadge.Status.POSITIVE if on else UiBadge.Status.NEUTRAL,
				Text.t("team_creation.chosen") if on else "", b))
	s = _section("team_creation.unavailable")
	for line: Dictionary in quote["unavailableFacilities"]:
		s.add_child(_facility_row(line, UiBadge.Status.UNAVAILABLE, Text.t("team_creation.unavailable_badge"), null))
	step_box.add_child(_totals_card())


func _facility_row(line: Dictionary, status: UiBadge.Status, badge_text: String, action: Variant) -> HFlowContainer:
	var row := _flow()
	var name_label := _label(Text.catalog_name(line), ThemeFactory.LABEL_BODY)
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
	if not data_ready():
		return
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
	confirm_button.disabled = not quote["canConfirm"] or _confirming or refresh_failed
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
	if name_field == null:
		return  # bloqueada por falha de atualização (C03)
	if r.is_ok:
		name_field.set_error("")
	else:
		name_field.set_error(Text.reason(r.context.get("reason", "")))
		_apply({"name": null}, false)  # nome inválido não fica no rascunho


func _on_color_edited(text: String, key: String) -> void:
	var f: UiField = color_fields[key]
	var value := normalize_color(text)
	_color_synced[key] = value
	var length_error := color_length_error(value)
	if not length_error.is_empty():
		# BUG-COR-02: tamanho errado não chega ao domínio; o rascunho fica vazio.
		_apply({key: null}, false)
		if color_fields.has(key):
			f.set_error(length_error)
			_refresh_swatches()
		return
	var r := _apply({key: value if not value.is_empty() else null}, false)
	if not color_fields.has(key):
		return  # bloqueada por falha de atualização (C03)
	if r.is_ok:
		f.set_error("")
	else:
		f.set_error(Text.reason(r.context.get("reason", "")))
		_apply({key: null}, false)
	_refresh_swatches()


## BUG-COR-02: erro de tamanho do valor normalizado, ou "" se não há. Mais de
## 7 caracteres é sempre erro de tamanho; menos de 7 só quando o que foi
## digitado é um começo válido de #RRGGBB (caracteres inválidos seguem com o
## erro de formato do domínio). Vazio não é erro: a cor só fica pendente.
static func color_length_error(value: String) -> String:
	if value.is_empty() or value.length() == COLOR_LENGTH:
		return ""
	if value.length() < COLOR_LENGTH and _hex_prefix.search(value) == null:
		return ""
	return Text.t("reason.color_length") % value.length()


## Toque numa amostra: grava a cor no rascunho e mostra o mesmo valor no
## campo avançado, sem reconstruir o passo (o foco fica na amostra).
func _on_swatch_pressed(key: String, hex: String) -> void:
	if not data_ready():
		return
	var r := _apply({key: hex}, false)
	if not r.is_ok:
		_show_error(r)
		return
	if color_fields.has(key):
		var f: UiField = color_fields[key]
		_color_synced[key] = hex
		if f.text() != hex:
			f.set_text(hex)
		f.set_error("")
	_refresh_swatches()


## Marca a amostra igual ao valor do rascunho (nenhuma, se a cor é avançada).
func _refresh_swatches() -> void:
	var d := draft()
	for key: String in color_swatches:
		for sw: Swatch in color_swatches[key]:
			sw.selected = d.get(key) == sw.hex
			var id := Swatches.id_of(sw.hex)
			var name_text := "%s %s" % [Text.t("team_creation.swatch." + id), sw.hex]
			sw.accessibility_name = name_text + (" (" + Text.t("team_creation.chosen") + ")" if sw.selected else "")
			sw.tooltip_text = name_text


func _toggle_color_advanced() -> void:
	_color_advanced = not _color_advanced
	_refresh_color_advanced()


func _refresh_color_advanced() -> void:
	if color_advanced_box == null:
		return
	color_advanced_box.visible = _color_advanced
	color_advanced_button.text = Text.t("team_creation.color_advanced_hide" if _color_advanced else "team_creation.color_advanced_show")


## BUG-COR-01: grava o texto do campo ao sair dele, no Enter/Concluir e antes
## de navegar ou confirmar (no Android, a composição do teclado pode deixar
## texto sem `text_changed`). Depois de gravar, o campo mostra a forma
## normalizada; durante a digitação o texto nunca é reescrito (TEC-002-P05).
func _on_color_committed(text: String, key: String) -> void:
	if not color_fields.has(key) or not data_ready():
		return
	var value := normalize_color(text)
	if value != _color_synced.get(key, ""):
		_on_color_edited(text, key)
	if color_fields.has(key):
		var f: UiField = color_fields[key]
		if f.text() != value:
			f.set_text(value)


## Leva ao rascunho o que estiver nos campos de cor do passo atual.
func _commit_text_fields() -> void:
	for key in color_fields.keys():
		if color_fields.has(key):
			(color_fields[key] as UiField).commit()


## UX-COR-01: forma canônica antes de validar. Remove espaços, converte para
## maiúsculas e acrescenta # se faltar. Não valida: o domínio continua aceitando
## só #RRGGBB (save inalterado); o que não virar #RRGGBB segue recusado com erro.
static func normalize_color(text: String) -> String:
	var compact := _spaces.sub(text, "", true).to_upper()
	if compact.is_empty() or compact.begins_with("#"):
		return compact
	return "#" + compact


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
	if not data_ready() or not _has_choices():
		return
	_dialog_action = "clear"
	dialog.open(Text.t("team_creation.clear_title"), Text.t("team_creation.clear_message"),
			Text.t("team_creation.clear_confirm"), Text.t("team_creation.cancel"), true)


func _on_confirm_pressed() -> void:
	_commit_text_fields()
	if _confirming or _created_confirmed or refresh_failed or not quote.get("canConfirm", false):
		return
	_dialog_action = "confirm"
	dialog.open(Text.t("team_creation.confirm_title"), Text.t("team_creation.confirm_message"),
			Text.t("team_creation.confirm_go"), Text.t("team_creation.cancel"), false)


func _on_dialog_confirmed() -> void:
	var action := _dialog_action
	_dialog_action = ""
	if not data_ready():
		return  # diálogo aberto antes da falha: nada é executado
	if action == "clear":
		var r := _execute(H.CMD_CLEAR_DRAFT)
		if not r.is_ok:
			_show_error(r)
		_reload()
	elif action == "confirm":
		_confirm_once()


## Uma única confirmação: a trava é armada antes do comando e só é solta se
## o COMANDO falhar (a tela mostra o motivo e permite corrigir). Se o comando
## foi aceito, a trava fica armada para sempre; `team_created` só é emitido
## quando uma leitura da sessão confirma a fase team_created (C03). Se essa
## leitura falhar, a tela oferece "Tentar novamente", que só relê.
func _confirm_once() -> void:
	if _confirming or _created_confirmed or not data_ready():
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
	_created_confirmed = true
	_reload()


## C04: o controlador raiz não conseguiu abrir o Início (a leitura da guarda
## falhou). A equipe continua criada; a tela mostra o motivo e "Tentar
## novamente", que só pede a navegação de novo.
func show_transition_failed() -> void:
	transition_failed = true
	_show_error(Result.failure(Result.INTERNAL_ERROR, {"reason": "transition_failed"}))
	retry_button.visible = true
	if retry_button.is_inside_tree():
		retry_button.button.grab_focus()


func _on_retry() -> void:
	if transition_failed and is_created() and not refresh_failed:
		home_requested.emit()
		return
	_reload()


func _show_error(r: Result) -> void:
	error_badge.text = "%s: %s" % [Text.t("team_creation.error"), Text.reason(r.context.get("reason", r.code))]
	error_badge.visible = true


func _clear_error() -> void:
	error_badge.visible = false
