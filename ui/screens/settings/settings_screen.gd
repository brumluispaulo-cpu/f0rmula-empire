extends Control
## Tela de Configurações (DEV-009 §1). Edita um RASCUNHO de preferências; nada
## vale até "Aplicar". Não lê nem grava arquivos, não toca Engine nem
## AudioServer e não conhece a carreira: recebe as preferências efetivas e as
## linhas de situação do controlador raiz e emite pedidos.
##
## - Idioma (pt-BR, English), tamanho do texto (pequeno, normal, grande),
##   limite de quadros (30, 60) e três volumes (0..100, passos de 10 pelos
##   botões; valor sempre em texto, "mudo" no zero).
## - Seleção indicada por texto ("✓" e "selecionado" no nome acessível),
##   nunca só por cor.
## - "Aplicar" só fica ativo com alterações; "Restaurar padrões" pede
##   confirmação no controlador; "Voltar" com alterações pede descarte.

signal apply_requested(draft: Dictionary)
signal reset_requested
signal back_requested
## C03: aplicar só nesta sessão depois de uma falha de acesso ao armazenamento.
signal temporary_requested(draft: Dictionary)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Shell := preload("res://ui/layout/ui_responsive_shell.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const Prefs := preload("res://core/contracts/preferences.gd")
const Text := preload("res://ui/screens/app_text.gd")

const VOLUME_STEP := 10
const STATUS := {"success": UiBadge.Status.POSITIVE, "warning": UiBadge.Status.WARNING,
		"critical": UiBadge.Status.CRITICAL, "neutral": UiBadge.Status.NEUTRAL}

var shell: Shell
var draft: Dictionary = {}
var confirmed: Dictionary = {}
var buttons: Dictionary = {}  # "<chave>|<valor>" e "volume_down|<chave>", "volume_up|<chave>"
var volume_labels: Dictionary = {}
var apply_button: UiButton
var reset_button: UiButton
var back_button: UiButton
var temporary_button: UiButton = null
var edited_badge: UiBadge
var status_badges: Array = []
var _status_lines: Array = []
var _reapply := false
var _offer_temporary := false
var _insets: Dictionary = {}


## confirmed: preferências efetivas; edit: rascunho a restaurar (ou {} =
## igual às efetivas); status_lines: [{text, status}]; reapply: "Aplicar"
## ativo mesmo sem alterações (gravação anterior não confirmada ou
## preferências aplicadas só nesta sessão, A02);
## offer_temporary: mostra "Aplicar só nesta sessão" (falha de armazenamento).
func setup(confirmed_prefs: Dictionary, edit: Dictionary, status_lines: Array, reapply: bool = false,
		offer_temporary: bool = false) -> void:
	_reapply = reapply
	_offer_temporary = offer_temporary
	confirmed = confirmed_prefs.duplicate()
	draft = (edit if not edit.is_empty() else confirmed_prefs).duplicate()
	_status_lines = status_lines.duplicate(true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func set_insets(insets: Dictionary) -> void:
	_insets = insets
	if shell != null:
		shell.set_insets(insets)


func is_edited() -> bool:
	return not Prefs.equals(draft, confirmed)


func focus_first() -> void:
	(buttons["language|" + str(draft["language"])] as UiButton).button.grab_focus()


## Foco depois de reconstruir (ex.: troca de idioma): o mesmo controle.
func focus_key(key: String) -> void:
	var target: UiButton = buttons.get(key, {"apply": apply_button, "temporary": temporary_button, "reset": reset_button,
			"back": back_button}.get(key))
	if target == null:
		focus_first()
	elif target.disabled:
		back_button.button.grab_focus()
	else:
		target.button.grab_focus()


## Chave do controle com foco (para restaurar depois de reconstruir).
func focused_key() -> String:
	for k: String in buttons:
		if (buttons[k] as UiButton).button.has_focus():
			return k
	for pair in [["apply", apply_button], ["temporary", temporary_button], ["reset", reset_button], ["back", back_button]]:
		if pair[1] != null and (pair[1] as UiButton).button.has_focus():
			return pair[0]
	return ""


func handle_back() -> bool:
	return false


func set_value(key: String, value: Variant) -> void:
	draft[key] = value
	_build_keep_focus(_key_for(key, value))


func _key_for(key: String, value: Variant) -> String:
	if key in Prefs.VOLUME_KEYS:
		return ""
	return "%s|%s" % [key, str(value)]


func _build_keep_focus(key: String) -> void:
	var focused := key if not key.is_empty() else focused_key()
	var scroll := shell.content_scroll.scroll_vertical if shell != null else 0
	_build()
	if not focused.is_empty():
		focus_key(focused)
	shell.content_scroll.set_deferred(&"scroll_vertical", scroll)


func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	buttons.clear()
	volume_labels.clear()
	status_badges.clear()
	shell = Shell.new()
	add_child(shell)
	shell.nav_scroll.visible = false
	shell.header.add_child(_label(Text.t("settings.title"), ThemeFactory.LABEL_TITLE))
	shell.header.add_child(_label(Text.t("settings.subtitle"), ThemeFactory.LABEL_AUX))
	for line: Dictionary in _status_lines:
		var b := UiBadge.new()
		b.status = STATUS.get(line.get("status", "neutral"), UiBadge.Status.NEUTRAL)
		b.text = line["text"]
		shell.content.add_child(b)
		status_badges.append(b)
	edited_badge = UiBadge.new()
	edited_badge.status = UiBadge.Status.WARNING
	edited_badge.text = Text.t("settings.state_edited")
	edited_badge.visible = is_edited()
	shell.content.add_child(edited_badge)
	_choices("language", "settings.language", Prefs.LANGUAGES, func(v: Variant) -> String: return Text.t("settings.lang." + str(v)))
	_choices("textSize", "settings.text_size", Prefs.TEXT_SIZES, func(v: Variant) -> String: return Text.t("settings.size." + str(v)))
	var fps := _choices("maxFps", "settings.fps", Prefs.FPS_LIMITS, func(v: Variant) -> String: return Text.t("settings.fps.%d" % v))
	fps.content.add_child(_label(Text.t("settings.fps_help"), ThemeFactory.LABEL_AUX))
	var audio := _section("settings.audio")
	for key: String in Prefs.VOLUME_KEYS:
		audio.content.add_child(_volume_row(key))
	audio.content.add_child(_label(Text.t("settings.audio_notice"), ThemeFactory.LABEL_AUX))
	var gfx := UiCard.new()
	gfx.body = Text.t("settings.graphics")
	shell.content.add_child(gfx)
	apply_button = _footer_button("settings.apply", UiButton.Variant.PRIMARY, func() -> void: apply_requested.emit(draft.duplicate()))
	apply_button.disabled = not (is_edited() or _reapply)
	apply_button.disabled_reason = Text.t("settings.apply_none") if apply_button.disabled else ""
	temporary_button = null
	if _offer_temporary:
		temporary_button = _footer_button("settings.apply_temporary", UiButton.Variant.SECONDARY,
				func() -> void: temporary_requested.emit(draft.duplicate()))
	reset_button = _footer_button("settings.reset", UiButton.Variant.SECONDARY, func() -> void: reset_requested.emit())
	back_button = _footer_button("settings.back", UiButton.Variant.SECONDARY, func() -> void: back_requested.emit())
	if not _insets.is_empty():
		set_insets(_insets)


func _choices(key: String, title_key: String, values: Array, label_of: Callable) -> UiCard:
	var card := _section(title_key)
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", Tokens.SPACE_M)
	row.add_theme_constant_override(&"v_separation", Tokens.SPACE_S)
	for v in values:
		var selected: bool = draft[key] == v
		var text: String = label_of.call(v)
		var b := UiButton.new()
		b.primary_target = false
		b.text = ("✓ " + text) if selected else text
		b.variant = UiButton.Variant.PRIMARY if selected else UiButton.Variant.SECONDARY
		b.accessible_name = "%s: %s%s" % [Text.t(title_key), text, (" (" + Text.t("settings.selected") + ")") if selected else ""]
		b.activated.connect(func() -> void: set_value(key, v))
		row.add_child(b)
		buttons["%s|%s" % [key, str(v)]] = b
	card.content.add_child(row)
	return card


func _volume_row(key: String) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", Tokens.SPACE_M)
	var name_text := Text.t("settings.volume." + key)
	var value: int = draft[key]
	var down := _step_button("−", Text.t("settings.volume_down") % name_text, value > 0,
			func() -> void: set_value(key, maxi(0, int(draft[key]) - VOLUME_STEP)))
	buttons["volume_down|" + key] = down
	row.add_child(down)
	var l := _label(_volume_text(key, value), ThemeFactory.LABEL_BODY)
	l.custom_minimum_size = Vector2(220, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	volume_labels[key] = l
	row.add_child(l)
	var up := _step_button("+", Text.t("settings.volume_up") % name_text, value < Prefs.VOLUME_MAX,
			func() -> void: set_value(key, mini(Prefs.VOLUME_MAX, int(draft[key]) + VOLUME_STEP)))
	buttons["volume_up|" + key] = up
	row.add_child(up)
	return row


static func _volume_text(key: String, value: int) -> String:
	var name_text := Text.t("settings.volume." + key)
	if value <= 0:
		return Text.t("settings.volume_muted") % name_text
	return Text.t("settings.volume_value") % [name_text, value]


func _step_button(symbol: String, accessible: String, enabled: bool, action: Callable) -> UiButton:
	var b := UiButton.new()
	b.primary_target = false
	b.text = symbol
	b.accessible_name = accessible
	b.disabled = not enabled
	b.disabled_reason = ""
	b.activated.connect(action)
	return b


func _section(title_key: String) -> UiCard:
	var card := UiCard.new()
	card.title = Text.t(title_key)
	shell.content.add_child(card)
	return card


func _footer_button(key: String, variant: UiButton.Variant, action: Callable) -> UiButton:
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
