extends Control
## FIXTURE DE TESTE — vitrine dos componentes da DEV-027A (§4.5) e da DEV-028B, montados como a
## VISUAL-020 §5.2 desenha uma área: cabeçalho em duas linhas, menu com os oito
## ícones, abas fixas, conteúdo que rola e rodapé. Fora do runtime e dos APKs.
## Todo texto e valor é de demonstração.
##
##   godot --path . --resolution 1280x720 res://tests/fixtures/ui_preview/base_preview.tscn
##   argumentos opcionais após "--":
##     --profile=normal|large   --lang=pt|en   --base=LxA   --insets=E,T,D,B
##     --show=controls|blocked|loading|attributes|comparison   --capture=/caminho.png

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const Shell := preload("res://ui/layout/ui_responsive_shell.gd")
const NavRail := preload("res://ui/layout/ui_nav_rail.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiTabs := preload("res://ui/components/ui_tabs.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const UiSectionPicker := preload("res://ui/components/ui_section_picker.gd")
const UiStepper := preload("res://ui/components/ui_stepper.gd")
const UiLoading := preload("res://ui/components/ui_loading.gd")
const UiAttributes := preload("res://ui/components/ui_attributes.gd")
const UiComparison := preload("res://ui/components/ui_comparison.gd")

const TERMS: Array[int] = [6, 12, 24, 36]
const MENU_ICONS: Array[UiIcon.Kind] = [UiIcon.Kind.HOME, UiIcon.Kind.COMPANY, UiIcon.Kind.PEOPLE, UiIcon.Kind.MARKET,
		UiIcon.Kind.ENGINEERING, UiIcon.Kind.GARAGE, UiIcon.Kind.COMPETITION, UiIcon.Kind.ANALYSIS]
const TEXT := {
	"pt": {
		"team": "Equipe de demonstração", "category": "Empire Bronze",
		"line": "13 jan · Temporada 1   Caixa US$ 13.250.000   Salvo 10 jan",
		"menus": ["Início", "Empresa", "Pessoas", "Mercado", "Engenharia", "Garagem", "Competição", "Análises"],
		"short": ["Início", "Empr.", "Pess.", "Merc.", "Eng.", "Gar.", "Comp.", "Anál."],
		"tabs": ["Contratações", "Materiais", "Componentes"],
		"blocked": ["", "Materiais chegam na versão 0.3.0.", "Componentes chegam na versão 0.3.0."],
		"sections": ["Funcionários", "Pilotos", "Só quem cabe no caixa livre", "Contrato até 31 de dezembro"],
		"person": "Pessoa de demonstração %d", "details": ["Engenheiro de aerodinâmica", "US$ 12.500 por mês"],
		"status": ["Livre", "Proposta enviada", "Indisponível"],
		"footer": ["Menu principal", "Salvar", "Até o fim do mês", "Avançar 3 dias"],
		"amount": "Valor do empréstimo", "term": "Prazo", "months": "%d meses",
		"money": "US$ %s", "thousands": ".",
		"stepper": {"decrease": "Diminuir", "increase": "Aumentar", "min": "Mínimo %s", "max": "Máximo %s",
				"invalid": "Digite só o valor em dólares."},
		"loading": "Avançando… 13 jan", "stop": "Parar",
		"attributes": ["Velocidade", "Classificação", "Consistência", "Ultrapassagem", "Defesa", "Frenagem", "Reflexos", "Controle de pneus",
				"Gestão de combustível", "Gestão de energia", "Chuva", "Resistência física", "Concentração", "Feedback técnico", "Adaptabilidade", "Aprendizado"],
		"potential": "potencial %d", "gain": "+%d nesta temporada", "mark": "Prioritário", "versus": ["Piloto de demonstração A", "Piloto de demonstração B"],
	},
	"en": {
		"team": "Demonstration racing team", "category": "Empire Bronze",
		"line": "Jan 13 · Season 1   Cash US$ 13,250,000   Saved on Jan 10",
		"menus": ["Home", "Company", "People", "Market", "Engineering", "Garage", "Competition", "Analysis"],
		"short": ["Home", "Comp.", "Ppl.", "Mkt.", "Eng.", "Gar.", "Race", "Anl."],
		"tabs": ["Recruitment", "Materials", "Components"],
		"blocked": ["", "Materials arrive in version 0.3.0.", "Components arrive in version 0.3.0."],
		"sections": ["Staff members", "Drivers", "Only those who fit within free cash", "Contract until December 31"],
		"person": "Demonstration person %d", "details": ["Aerodynamics engineer", "US$ 12,500 per month"],
		"status": ["Available", "Offer already sent", "Unavailable"],
		"footer": ["Main menu", "Save", "To the end of the month", "Advance 3 days"],
		"amount": "Loan amount", "term": "Term", "months": "%d months",
		"money": "US$ %s", "thousands": ",",
		"stepper": {"decrease": "Decrease", "increase": "Increase", "min": "Minimum %s", "max": "Maximum %s",
				"invalid": "Type only the amount in dollars."},
		"loading": "Advancing… Jan 13", "stop": "Stop",
		"attributes": ["Speed", "Qualifying", "Consistency", "Overtaking", "Defending", "Braking", "Reflexes", "Tire management",
				"Fuel management", "Energy management", "Wet weather", "Stamina", "Concentration", "Technical feedback", "Adaptability", "Learning"],
		"potential": "potential %d", "gain": "+%d this season", "mark": "Priority", "versus": ["Demonstration driver A", "Demonstration driver B"],
	},
}

var lang := "pt"
var profile := Tokens.Profile.NORMAL
var insets := SafeArea.zero()
var people := 105
var shell: Shell
var rail: NavRail
var tabs: UiTabs
var content_scroll: ScrollContainer
var picker: UiSectionPicker
var amount: UiStepper
var term: UiStepper
var list: UiTouchList
var loading: UiLoading
var attributes: UiAttributes
var comparison: UiComparison


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var args := _parse_args(OS.get_cmdline_user_args())
	if args.has("lang"):
		lang = args["lang"]
	if args.get("profile", "") == "large":
		profile = Tokens.Profile.LARGE
	if args.has("insets"):
		var p := str(args["insets"]).split(",")
		insets = SafeArea.from_logical(p[0].to_float(), p[1].to_float(), p[2].to_float(), p[3].to_float())
	if args.has("base"):
		var wh := str(args["base"]).split("x")
		get_window().content_scale_size = Vector2i(wh[0].to_int(), wh[1].to_int())
	ThemeFactory.apply_profile(self, profile)
	_build()
	if args.has("capture"):
		_capture(args["capture"], args.get("show", ""))


func t(key: String) -> Variant:
	return TEXT[lang][key]


func money(cents: int) -> String:
	var digits := str(cents / 100)
	var grouped := ""
	while digits.length() > 3:
		grouped = t("thousands") + digits.right(3) + grouped
		digits = digits.left(digits.length() - 3)
	return t("money") % (digits + grouped)


## Dólares inteiros, com ou sem símbolo e separador de milhar; o resto não serve.
func parse_money(text: String) -> Variant:
	var digits := text.replace("US$", "").replace(t("thousands"), "").strip_edges()
	return digits.to_int() * 100 if digits.is_valid_int() and digits.length() <= 15 else null


func _parse_args(raw: PackedStringArray) -> Dictionary:
	var out := {}
	for a in raw:
		var kv := a.trim_prefix("--").split("=", true, 1)
		out[kv[0]] = kv[1] if kv.size() > 1 else "true"
	return out


func _build() -> void:
	shell = Shell.new()
	add_child(shell)
	shell.set_insets(insets)
	_build_header()
	rail = NavRail.new()
	var items: Array = []
	for i in MENU_ICONS.size():
		items.append({"id": str(i), "label": t("menus")[i], "short_label": t("short")[i], "icon": MENU_ICONS[i]})
	rail.set_items(items)
	rail.items()[3].button_pressed = true
	shell.navigation.add_child(rail)
	_build_area()
	for i in 4:
		var b := UiButton.new()
		b.text = t("footer")[i]
		b.variant = UiButton.Variant.PRIMARY if i == 3 else UiButton.Variant.SECONDARY
		shell.footer.add_child(b)
	loading = UiLoading.new()
	add_child(loading)
	loading.set_insets(insets)


func _build_header() -> void:
	shell.header.add_theme_constant_override(&"separation", 0)
	var first := HBoxContainer.new()
	first.add_theme_constant_override(&"separation", Tokens.SPACE_M)
	shell.header.add_child(first)
	var team := Label.new()
	team.theme_type_variation = ThemeFactory.LABEL_SECTION
	team.text = t("team")
	first.add_child(team)
	var category := UiBadge.new()
	category.text = t("category")
	first.add_child(category)
	var line := Label.new()
	line.theme_type_variation = ThemeFactory.LABEL_AUX
	line.text = t("line")
	shell.header.add_child(line)


## Abas fixas e conteúdo que rola. O shell rola o conteúdo inteiro; aqui ele fica
## parado, e quem rola é o ScrollContainer abaixo das abas.
func _build_area() -> void:
	shell.content_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shell.content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.content.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	tabs = UiTabs.new()
	var items: Array = []
	for i in 3:
		items.append({"id": "tab_%d" % i, "label": t("tabs")[i], "blockedReason": t("blocked")[i]})
	tabs.set_items(items)
	shell.content.add_child(tabs)
	content_scroll = ScrollContainer.new()
	content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_scroll.get_v_scroll_bar().theme_type_variation = ThemeFactory.SCROLLBAR_TOUCH
	shell.content.add_child(content_scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", Tokens.SPACE_M)
	content_scroll.add_child(column)
	picker = UiSectionPicker.new()
	var sections: Array = []
	for i in 4:
		sections.append({"id": "section_%d" % i, "label": t("sections")[i]})
	picker.set_items(sections)
	column.add_child(picker)
	amount = _stepper(column, t("amount"), {"min": 5_000_000, "max": 1_325_000_000, "step": 5_000_000,
			"value": 100_000_000, "format": money, "parse": parse_money})
	term = _stepper(column, t("term"), {"values": TERMS, "value": 12,
			"format": func(months: int) -> String: return t("months") % months})
	list = UiTouchList.new()
	list.set_items(list_items(people))
	column.add_child(list)
	attributes = UiAttributes.new()
	comparison = UiComparison.new()
	column.add_child(attributes)
	column.add_child(comparison)
	var names: Array = t("attributes")
	attributes.set_items(range(names.size()).map(func(i: int) -> Dictionary:
		return {"name": names[i], "value": str(40 + i), "potential": t("potential") % (70 + i), "gain": t("gain") % 2 if i % 5 == 1 else "",
				"mark": t("mark") if i in [0, 1] else ""}))
	comparison.set_data(t("versus"), range(names.size()).map(func(i: int) -> Dictionary:
		return {"name": names[i], "values": ["%d · %s" % [40 + i, t("potential") % (70 + i)], "%d · %s" % [60 - i, t("potential") % (90 - i)]]}), [0, 8])


func _stepper(parent: Control, title: String, config: Dictionary) -> UiStepper:
	var label := Label.new()
	label.theme_type_variation = ThemeFactory.LABEL_BODY
	label.text = title
	parent.add_child(label)
	var stepper := UiStepper.new()
	config["texts"] = (t("stepper") as Dictionary).merged({"name": title})
	stepper.configure(config)
	parent.add_child(stepper)
	return stepper


func list_items(count: int) -> Array:
	var kinds := [UiBadge.Status.POSITIVE, UiBadge.Status.WARNING, UiBadge.Status.UNAVAILABLE]
	var out: Array = []
	for i in count:
		out.append({"id": "person_%d" % i, "title": t("person") % (i + 1), "details": t("details"),
				"status": {"kind": kinds[i % 3], "text": t("status")[i % 3]}, "icon": UiIcon.Kind.PEOPLE})
	return out


func _capture(path: String, show: String) -> void:
	for i in 8:
		await get_tree().process_frame
	match show:
		"blocked":
			tabs.tabs()[1].pressed.emit()
			list.rows()[0].grab_focus()
		"controls":
			content_scroll.scroll_vertical = int(amount.position.y) - Tokens.TOUCH_TARGET_SECONDARY
			term.more_button.grab_focus()
		"attributes":
			content_scroll.scroll_vertical = int(attributes.position.y)
		"comparison":
			content_scroll.scroll_vertical = int(comparison.position.y)
		"loading":
			loading.open(t("loading"), t("stop"))
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var err := get_viewport().get_texture().get_image().save_png(path)
	print("[preview] ", path.get_file(), " conteúdo=", content_scroll.size, " err=", err)
	get_tree().quit(0 if err == OK else 1)
