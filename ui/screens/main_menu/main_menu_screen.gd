extends Control
## Menu inicial (DEV-007 §2): seis opções na ordem do GDD. Não conhece a
## sessão nem cria carreira: recebe a disponibilidade do controlador raiz e
## emite `action_requested(id)` só para opções habilitadas. Opções bloqueadas
## mostram motivo com texto e ícone (nunca só cor) e não emitem nada.
## Ordem de foco explícita entre as opções habilitadas (R-DEV003-02).

signal action_requested(id: String)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Shell := preload("res://ui/layout/ui_responsive_shell.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const Text := preload("res://ui/screens/app_text.gd")

## Coluna central de largura fixa (cabe na menor área do DEV-003, 960x540).
const COLUMN_WIDTH := 520.0
const OPTIONS := ["continue", "new", "load", "settings", "tutorial", "credits"]
## Bloqueadas nesta versão, independentemente da sessão. "Carregar partida"
## depende do armazenamento local (DEV-008): `availability.load`.
## "Configurações" ativa desde o DEV-009 (inclusive com carreira em memória).
const ALWAYS_BLOCKED := {"tutorial": "menu.tutorial_blocked"}

var shell: Shell
var buttons: Dictionary = {}
var error_badge: UiBadge
## C03: visível só quando a leitura da carreira falhou; relê sem recriar.
var retry_button: UiButton
var notice: UiBadge
var _availability: Dictionary = {}
var _insets: Dictionary = {}


## availability: {"continue": bool, "load": bool, "notice": String (aviso
## permanente sobre salvamento), "continueReason": String (texto exibido
## sob "Continuar": motivo do bloqueio ou o que será retomado),
## "readFailed": bool (a leitura da carreira falhou: mostra o erro e a ação
## "Tentar ler novamente", que emite `action_requested("retry_read")`)}.
func setup(availability: Dictionary) -> void:
	_availability = availability.duplicate(true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func set_insets(insets: Dictionary) -> void:
	_insets = insets
	if shell != null:
		shell.set_insets(insets)


func is_enabled(id: String) -> bool:
	if ALWAYS_BLOCKED.has(id):
		return false
	if id == "continue":
		return _availability.get("continue", false) == true
	if id == "load":
		return _availability.get("load", false) == true
	if id == "retry_read":
		return _availability.get("readFailed", false) == true
	return OPTIONS.has(id)


func show_error(message: String) -> void:
	error_badge.text = message
	error_badge.visible = not message.is_empty()


func focus_first() -> void:
	if retry_button != null:
		retry_button.button.grab_focus()
		return
	for id: String in OPTIONS:
		if is_enabled(id):
			(buttons[id] as UiButton).button.grab_focus()
			return


func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	buttons.clear()
	retry_button = null
	shell = Shell.new()
	add_child(shell)
	shell.header.add_child(_label(Text.t("app.name"), ThemeFactory.LABEL_TITLE))
	shell.header.add_child(_label(Text.t("menu.subtitle"), ThemeFactory.LABEL_AUX))
	shell.nav_scroll.visible = false  # sem destinos: o menu usa a largura toda
	notice = UiBadge.new()
	notice.status = UiBadge.Status.WARNING
	notice.text = _availability.get("notice", Text.t("app.not_saved"))
	shell.content.add_child(notice)
	error_badge = UiBadge.new()
	error_badge.status = UiBadge.Status.CRITICAL
	error_badge.visible = false
	shell.content.add_child(error_badge)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", Tokens.SPACE_M)
	column.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
	shell.content.add_child(column)
	for id: String in OPTIONS:
		var b := UiButton.new()
		b.name = "Option_" + id
		b.text = Text.t("menu." + id)
		b.variant = UiButton.Variant.PRIMARY if id in ["continue", "new"] else UiButton.Variant.SECONDARY
		b.disabled = not is_enabled(id)
		b.disabled_reason = _reason(id)
		b.activated.connect(_on_activated.bind(id))
		column.add_child(b)
		buttons[id] = b
		if id == "continue" and is_enabled(id):
			column.add_child(_label(_availability.get("continueReason", ""), ThemeFactory.LABEL_AUX))
		if id == "continue" and is_enabled("retry_read"):
			retry_button = UiButton.new()
			retry_button.name = "RetryRead"
			retry_button.text = Text.t("menu.retry_read")
			retry_button.variant = UiButton.Variant.SECONDARY
			retry_button.activated.connect(_on_activated.bind("retry_read"))
			column.add_child(retry_button)
			show_error("%s: %s" % [Text.t("app.error"), Text.t("reason.state_unreadable")])
	_link_focus()
	if not _insets.is_empty():
		set_insets(_insets)


func _reason(id: String) -> String:
	if ALWAYS_BLOCKED.has(id):
		return Text.t(ALWAYS_BLOCKED[id])
	if id == "continue" and not is_enabled(id):
		return _availability.get("continueReason", Text.t("menu.continue_none"))
	if id == "load" and not is_enabled(id):
		return Text.t("menu.load_blocked")
	return ""


## Cadeia de foco explícita, em ordem, só entre opções habilitadas (com volta).
func _link_focus() -> void:
	var enabled: Array[Button] = []
	for id: String in OPTIONS:
		if is_enabled(id):
			enabled.append((buttons[id] as UiButton).button)
		if id == "continue" and retry_button != null:
			enabled.append(retry_button.button)
	for i in enabled.size():
		var b := enabled[i]
		var next := enabled[(i + 1) % enabled.size()]
		var prev := enabled[(i - 1 + enabled.size()) % enabled.size()]
		b.focus_neighbor_bottom = b.get_path_to(next)
		b.focus_next = b.get_path_to(next)
		b.focus_neighbor_top = b.get_path_to(prev)
		b.focus_previous = b.get_path_to(prev)


func _on_activated(id: String) -> void:
	if is_enabled(id):
		action_requested.emit(id)


func _label(text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
