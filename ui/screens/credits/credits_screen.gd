extends Control
## Créditos mínimos verificáveis (DEV-007 §2). Tudo o que aparece vem do
## próprio projeto (nome Motorsport Empire, declaração de conteúdo próprio) ou do
## motor em execução (`Engine.get_version_info`, `get_license_text`,
## `get_copyright_info`): nenhum participante, patrocinador ou licença é
## inventado, e nada usa rede. "Voltar ao menu" emite `main_menu_requested`;
## a sessão não é tocada.

signal main_menu_requested

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Shell := preload("res://ui/layout/ui_responsive_shell.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const Text := preload("res://ui/screens/app_text.gd")

var shell: Shell
var back_button: UiButton
var third_party_count := 0
var _insets: Dictionary = {}


func setup() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell = Shell.new()
	add_child(shell)
	shell.nav_scroll.visible = false  # sem destinos: o menu usa a largura toda
	shell.header.add_child(_label(Text.t("credits.title"), ThemeFactory.LABEL_TITLE))
	var info := Engine.get_version_info()
	var version := "%d.%d.%d-%s" % [info["major"], info["minor"], info["patch"], info["status"]]
	_card("", [Text.t("credits.project"), Text.t("credits.engine") % version, Text.t("credits.content")])
	_card(Text.t("credits.engine_license"), [Engine.get_license_text()])
	var lines: Array = []
	for c: Dictionary in Engine.get_copyright_info():
		var licenses: Array = []
		for part: Dictionary in c["parts"]:
			if not licenses.has(part["license"]):
				licenses.append(part["license"])
		lines.append("%s — %s" % [c["name"], ", ".join(licenses)])
	third_party_count = lines.size()
	_card(Text.t("credits.third_party") % third_party_count, ["\n".join(lines)])
	back_button = UiButton.new()
	back_button.text = Text.t("credits.back")
	back_button.variant = UiButton.Variant.PRIMARY
	back_button.activated.connect(func() -> void: main_menu_requested.emit())
	shell.footer.add_child(back_button)
	if not _insets.is_empty():
		set_insets(_insets)


func set_insets(insets: Dictionary) -> void:
	_insets = insets
	if shell != null:
		shell.set_insets(insets)


func focus_first() -> void:
	back_button.button.grab_focus()


func handle_back() -> bool:
	return false


func _card(title: String, paragraphs: Array) -> void:
	var c := UiCard.new()
	c.title = title
	for p: String in paragraphs:
		c.content.add_child(_label(p, ThemeFactory.LABEL_BODY))
	shell.content.add_child(c)


func _label(text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
