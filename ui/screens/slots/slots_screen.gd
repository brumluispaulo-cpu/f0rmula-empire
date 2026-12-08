extends Control
## Tela dos cinco slots (DEV-008 §1): "Nova carreira" (escolher slot vazio)
## e "Carregar partida" (carregar, recuperar cópia, excluir). Não abre
## arquivos nem conhece a persistência: recebe cartões prontos do
## controlador raiz e emite `action_requested(action, slot_id)`.
##
## Cartão: {slot, number, stateText, stateStatus ("success"|"warning"|
## "critical"|"neutral"), lines: [String], actions: [{id, label, critical}]}
## Estado sempre em texto com ícone (badge), nunca só cor.

signal action_requested(action: String, slot_id: String)
signal main_menu_requested

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Shell := preload("res://ui/layout/ui_responsive_shell.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const Text := preload("res://ui/screens/app_text.gd")

const STATUS := {"success": UiBadge.Status.POSITIVE, "warning": UiBadge.Status.WARNING,
		"critical": UiBadge.Status.CRITICAL, "neutral": UiBadge.Status.NEUTRAL}

var mode := "load"
var shell: Shell
var message_badge: UiBadge
var error_badge: UiBadge
var back_button: UiButton
var cards: Dictionary = {}
var buttons: Dictionary = {}  # "<ação>|<slot>" -> UiButton
var _insets: Dictionary = {}


## mode: "new" | "load". message: aviso geral (ex.: todos ocupados).
func setup(screen_mode: String, slot_cards: Array, message: String = "") -> void:
	mode = screen_mode
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c in get_children():
		remove_child(c)
		c.queue_free()
	cards.clear()
	buttons.clear()
	shell = Shell.new()
	add_child(shell)
	shell.nav_scroll.visible = false
	shell.header.add_child(_label(Text.t("slots.title_" + mode), ThemeFactory.LABEL_TITLE))
	shell.header.add_child(_label(Text.t("slots.subtitle_" + mode), ThemeFactory.LABEL_AUX))
	message_badge = _badge(UiBadge.Status.WARNING, message)
	error_badge = _badge(UiBadge.Status.CRITICAL, "")
	for card: Dictionary in slot_cards:
		shell.content.add_child(_card(card))
	back_button = UiButton.new()
	back_button.text = Text.t("shell.main_menu")
	back_button.variant = UiButton.Variant.SECONDARY
	back_button.activated.connect(func() -> void: main_menu_requested.emit())
	shell.footer.add_child(back_button)
	if not _insets.is_empty():
		set_insets(_insets)


func set_insets(insets: Dictionary) -> void:
	_insets = insets
	if shell != null:
		shell.set_insets(insets)


func show_error(text: String) -> void:
	error_badge.text = text
	error_badge.visible = not text.is_empty()


func focus_first() -> void:
	for key: String in buttons:
		var b: UiButton = buttons[key]
		if not b.disabled:
			b.button.grab_focus()
			return
	back_button.button.grab_focus()


func handle_back() -> bool:
	return false


func _card(card: Dictionary) -> UiCard:
	var c := UiCard.new()
	c.name = "Slot%d" % card["number"]
	c.title = Text.t("slots.slot") % card["number"]
	var badge := UiBadge.new()
	badge.status = STATUS.get(card["stateStatus"], UiBadge.Status.NEUTRAL)
	badge.text = card["stateText"]
	c.content.add_child(badge)
	for line: String in card["lines"]:
		c.content.add_child(_label(line, ThemeFactory.LABEL_BODY))
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", Tokens.SPACE_M)
	row.add_theme_constant_override(&"v_separation", Tokens.SPACE_S)
	for a: Dictionary in card["actions"]:
		var b := UiButton.new()
		b.text = a["label"]
		b.variant = UiButton.Variant.CRITICAL if a.get("critical", false) else UiButton.Variant.PRIMARY
		b.activated.connect(func() -> void: action_requested.emit(a["id"], card["slot"]))
		row.add_child(b)
		buttons["%s|%s" % [a["id"], card["slot"]]] = b
	c.content.add_child(row)
	cards[card["slot"]] = c
	return c


func _badge(status: UiBadge.Status, text: String) -> UiBadge:
	var b := UiBadge.new()
	b.status = status
	b.text = text
	b.visible = not text.is_empty()
	shell.content.add_child(b)
	return b


func _label(text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
