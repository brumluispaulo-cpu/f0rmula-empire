extends RefCounted
## Fábrica única do Theme do Fórmula 1000 (DEV-003 / UI01).
## Gera um Theme por perfil de texto a partir de ui_tokens.gd e o mantém em
## cache: cada perfil é construído uma vez por execução (sem criar Theme ou
## StyleBox por frame, por instância ou por célula). Os Themes devolvidos são
## COMPARTILHADOS e somente leitura por contrato: componentes nunca os alteram.
## A troca de perfil é local: `apply_profile(root, perfil)` troca apenas o
## Theme do root indicado; os filhos herdam e as outras telas não mudam.
## Fonte única: a fonte padrão embutida do Godot (sem arquivos externos).

const Tokens := preload("res://ui/theme/ui_tokens.gd")

## Variações de tipo (theme_type_variation) usadas pelos componentes.
const LABEL_TITLE := &"TitleLabel"
const LABEL_SECTION := &"SectionLabel"
const LABEL_BODY := &"BodyLabel"
const LABEL_AUX := &"AuxLabel"
const LABEL_VALUE := &"ValueLabel"
const LABEL_POSITIVE := &"PositiveLabel"
const LABEL_CRITICAL := &"CriticalLabel"
const LABEL_WARNING := &"WarningLabel"
const BUTTON_PRIMARY := &"PrimaryButton"
const BUTTON_SECONDARY := &"SecondaryButton"
const BUTTON_CRITICAL := &"CriticalButton"
const BUTTON_NAV := &"NavButton"
const BUTTON_TABLE_HEADER := &"TableHeaderButton"        # coluna à esquerda: ícone à direita
const BUTTON_TABLE_HEADER_END := &"TableHeaderButtonEnd"  # coluna à direita: ícone à esquerda
const PANEL_CARD := &"CardPanel"
const PANEL_DIALOG := &"DialogPanel"
const PANEL_SCREEN := &"ScreenPanel"
const PANEL_TABLE := &"TablePanel"
const PANEL_TABLE_HEADER := &"TableHeaderPanel"
const PANEL_STATE := &"StatePanel"
const BADGE_PREFIX := "Badge"
const LINE_EDIT_ERROR := &"ErrorLineEdit"
const LABEL_TABLE_CELL := &"TableCellLabel"
## UX-UI-04: barra vertical de toque (rolagem de conteúdo das telas).
const SCROLLBAR_TOUCH := &"TouchVScrollBar"

static var _cache: Dictionary = {}
## UX-UI-04: StyleBoxes da barra de toque por largura (unidades locais),
## compartilhados e somente leitura; criados uma vez por largura distinta.
static var _touch_bar_cache: Dictionary = {}


## Theme compartilhado do perfil (construído uma única vez). Somente leitura.
static func get_theme(profile: Tokens.Profile = Tokens.DEFAULT_PROFILE) -> Theme:
	if not Tokens.is_valid_profile(profile):
		profile = Tokens.DEFAULT_PROFILE
	if not _cache.has(profile):
		_cache[profile] = _build(profile)
	return _cache[profile]


## Aplica o perfil a um root de tela (herança). Retorna o perfil efetivo.
static func apply_profile(root: Control, profile: Tokens.Profile) -> int:
	var effective: int = profile if Tokens.is_valid_profile(profile) else Tokens.DEFAULT_PROFILE
	root.theme = get_theme(effective)
	root.set_meta(&"f1000_text_profile", effective)
	return effective


## Perfil efetivo de um Control (procura o root com perfil aplicado).
static func profile_of(node: Node) -> int:
	var n := node
	while n != null:
		if n.has_meta(&"f1000_text_profile"):
			return n.get_meta(&"f1000_text_profile")
		n = n.get_parent()
	return Tokens.DEFAULT_PROFILE


static func badge_variation(status_name: String) -> StringName:
	return StringName(BADGE_PREFIX + status_name)


static func _build(p: Tokens.Profile) -> Theme:
	var t := Theme.new()
	t.default_font_size = Tokens.font_size(Tokens.Role.BODY, p)
	var pad := Tokens.spacing(Tokens.SPACE_L, p)
	var pad_s := Tokens.spacing(Tokens.SPACE_S, p)
	var pad_m := Tokens.spacing(Tokens.SPACE_M, p)

	# Labels
	t.set_color(&"font_color", &"Label", Tokens.TEXT)
	_label(t, LABEL_TITLE, Tokens.TEXT, Tokens.font_size(Tokens.Role.TITLE, p))
	_label(t, LABEL_SECTION, Tokens.TEXT, Tokens.font_size(Tokens.Role.SECTION, p))
	_label(t, LABEL_BODY, Tokens.TEXT, Tokens.font_size(Tokens.Role.BODY, p))
	_label(t, LABEL_AUX, Tokens.MUTED_TEXT, Tokens.font_size(Tokens.Role.AUX, p))
	_label(t, LABEL_VALUE, Tokens.TEXT, Tokens.font_size(Tokens.Role.VALUE, p))
	_label(t, LABEL_POSITIVE, Tokens.POSITIVE_TEXT, Tokens.font_size(Tokens.Role.BODY, p))
	_label(t, LABEL_CRITICAL, Tokens.CRITICAL_TEXT, Tokens.font_size(Tokens.Role.BODY, p))
	_label(t, LABEL_WARNING, Tokens.WARNING, Tokens.font_size(Tokens.Role.BODY, p))
	_label(t, LABEL_TABLE_CELL, Tokens.TEXT, Tokens.font_size(Tokens.Role.BODY, p))
	var cell := StyleBoxEmpty.new()
	cell.content_margin_left = pad_m
	cell.content_margin_right = pad_m
	cell.content_margin_top = pad_s
	cell.content_margin_bottom = pad_s
	t.set_stylebox(&"normal", LABEL_TABLE_CELL, cell)

	# Painéis
	t.set_stylebox(&"panel", &"PanelContainer", _box(Tokens.SURFACE, Tokens.BORDER, pad))
	_panel(t, PANEL_CARD, _box(Tokens.SURFACE, Tokens.BORDER, pad))
	# Diálogo sobre SURFACE: a borda dos botões secundários (BORDER) mantém >= 3:1.
	_panel(t, PANEL_DIALOG, _box(Tokens.SURFACE, Tokens.BORDER, Tokens.spacing(Tokens.SPACE_XL, p), Tokens.RADIUS, Tokens.FOCUS_WIDTH))
	_panel(t, PANEL_SCREEN, _box(Tokens.BACKGROUND, Color(0, 0, 0, 0), 0, 0, 0))
	_panel(t, PANEL_TABLE, _box(Tokens.SURFACE, Tokens.BORDER, 0))
	_panel(t, PANEL_TABLE_HEADER, _box(Tokens.SURFACE_ELEVATED, Color(0, 0, 0, 0), 0, 0, 0))
	_panel(t, PANEL_STATE, _box(Tokens.BACKGROUND, Tokens.BORDER, pad))
	for status in [["Neutral", Tokens.BORDER], ["Positive", Tokens.POSITIVE], ["Warning", Tokens.WARNING],
			["Critical", Tokens.CRITICAL], ["Unavailable", Tokens.MUTED_TEXT]]:
		_panel(t, badge_variation(status[0]), _box(Tokens.BACKGROUND, status[1], pad_s, Tokens.RADIUS, Tokens.FOCUS_WIDTH))

	# Botões (base = secundário)
	_button_styles(t, &"Button", Tokens.SURFACE_ELEVATED, Tokens.SURFACE_HOVER, Tokens.BACKGROUND, Tokens.TEXT, pad, pad_m)
	_button_variation(t, BUTTON_SECONDARY)
	_button_variation(t, BUTTON_PRIMARY)
	_button_styles(t, BUTTON_PRIMARY, Tokens.ACCENT, Tokens.ACCENT_HOVER, Tokens.ACCENT_PRESSED, Tokens.ON_ACCENT, pad, pad_m)
	_button_variation(t, BUTTON_CRITICAL)
	_button_styles(t, BUTTON_CRITICAL, Tokens.CRITICAL, Tokens.CRITICAL_HOVER, Tokens.CRITICAL_PRESSED, Tokens.ON_ACCENT, pad, pad_m)
	_button_variation(t, BUTTON_NAV)
	_button_styles(t, BUTTON_NAV, Tokens.SURFACE, Tokens.SURFACE_HOVER, Tokens.BACKGROUND, Tokens.TEXT, pad_s, pad_s)
	t.set_stylebox(&"pressed", BUTTON_NAV, _box(Tokens.SURFACE_ELEVATED, Tokens.ACCENT, pad_s, Tokens.RADIUS, Tokens.FOCUS_WIDTH))
	_button_variation(t, BUTTON_TABLE_HEADER)
	_button_styles(t, BUTTON_TABLE_HEADER, Tokens.SURFACE_ELEVATED, Tokens.SURFACE_HOVER, Tokens.BACKGROUND, Tokens.TEXT, pad_s, pad_s, 0)
	# Cabeçalho ordenável: sem borda interna (não essencial); ordenação indicada por
	# ícone e foco por anel. O lado do ícone recebe margem própria
	# (ícone + espaço) para que o título nunca o sobreponha (DEV-003-C02).
	var icon_room := pad_s + Tokens.TABLE_SORT_ICON + Tokens.SPACE_XS
	_button_variation(t, BUTTON_TABLE_HEADER_END)
	for state in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
		var hb := (t.get_stylebox(state, BUTTON_TABLE_HEADER) as StyleBoxFlat)
		hb.set_border_width_all(0)
		var end_box := hb.duplicate() as StyleBoxFlat
		hb.content_margin_right = icon_room
		end_box.content_margin_left = icon_room
		t.set_stylebox(state, BUTTON_TABLE_HEADER_END, end_box)
	t.set_stylebox(&"focus", BUTTON_TABLE_HEADER_END, _focus_box(0))
	for color_name in t.get_color_list(BUTTON_TABLE_HEADER):
		t.set_color(color_name, BUTTON_TABLE_HEADER_END, t.get_color(color_name, BUTTON_TABLE_HEADER))

	# Campos
	t.set_stylebox(&"normal", &"LineEdit", _box(Tokens.BACKGROUND, Tokens.BORDER, pad_m))
	t.set_stylebox(&"focus", &"LineEdit", _focus_box())
	t.set_stylebox(&"read_only", &"LineEdit", _box(Tokens.DISABLED_BG, Tokens.BORDER, pad_m))
	t.set_color(&"font_color", &"LineEdit", Tokens.TEXT)
	t.set_color(&"font_placeholder_color", &"LineEdit", Tokens.MUTED_TEXT)
	t.set_color(&"font_uneditable_color", &"LineEdit", Tokens.DISABLED_TEXT)
	t.set_color(&"caret_color", &"LineEdit", Tokens.FOCUS)
	t.set_type_variation(LINE_EDIT_ERROR, &"LineEdit")
	t.set_stylebox(&"normal", LINE_EDIT_ERROR, _box(Tokens.BACKGROUND, Tokens.CRITICAL_TEXT, pad_m, Tokens.RADIUS, Tokens.FOCUS_WIDTH))

	# Progresso
	t.set_stylebox(&"background", &"ProgressBar", _box(Tokens.BACKGROUND, Tokens.BORDER, 0))
	t.set_stylebox(&"fill", &"ProgressBar", _box(Tokens.ACCENT, Color(0, 0, 0, 0), 0, Tokens.RADIUS, 0))

	# Rolagem
	# A espessura da barra vem das margens de conteúdo: sem elas a barra teria
	# largura zero e a rolagem ficaria sem indicação visual.
	var bar_pad := Tokens.SCROLLBAR_THICKNESS / 2
	for bar in [&"VScrollBar", &"HScrollBar"]:
		t.set_stylebox(&"scroll", bar, _box(Tokens.BACKGROUND, Color(0, 0, 0, 0), bar_pad, Tokens.RADIUS, 0))
		t.set_stylebox(&"grabber", bar, _box(Tokens.BORDER, Color(0, 0, 0, 0), bar_pad, Tokens.RADIUS, 0))
		t.set_stylebox(&"grabber_highlight", bar, _box(Tokens.MUTED_TEXT, Color(0, 0, 0, 0), bar_pad, Tokens.RADIUS, 0))
		t.set_stylebox(&"grabber_pressed", bar, _box(Tokens.TEXT, Color(0, 0, 0, 0), bar_pad, Tokens.RADIUS, 0))
	# UX-UI-04: barra de toque. A largura (área de toque, que é também a área
	# de clique do ScrollBar) vem das margens de conteúdo laterais; a margem de
	# expansão negativa desenha só a faixa central visível. O puxador tem
	# comprimento mínimo de 48 (margens verticais), também tocável.
	t.set_type_variation(SCROLLBAR_TOUCH, &"VScrollBar")
	t.set_stylebox(&"scroll", SCROLLBAR_TOUCH, _touch_bar_box(Tokens.BACKGROUND, false))
	t.set_stylebox(&"scroll_focus", SCROLLBAR_TOUCH, _touch_bar_box(Tokens.BACKGROUND, false))
	t.set_stylebox(&"grabber", SCROLLBAR_TOUCH, _touch_bar_box(Tokens.BORDER, true))
	t.set_stylebox(&"grabber_highlight", SCROLLBAR_TOUCH, _touch_bar_box(Tokens.MUTED_TEXT, true))
	t.set_stylebox(&"grabber_pressed", SCROLLBAR_TOUCH, _touch_bar_box(Tokens.TEXT, true))
	return t


## StyleBoxes da barra de toque com a largura dada (piso SCROLLBAR_TOUCH_WIDTH):
## {"scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"}.
## Compartilhados por largura (cache): o chamador só os aplica como override.
static func touch_bar_styles(width: int) -> Dictionary:
	width = maxi(width, Tokens.SCROLLBAR_TOUCH_WIDTH)
	if not _touch_bar_cache.has(width):
		_touch_bar_cache[width] = {
			&"scroll": _touch_bar_box(Tokens.BACKGROUND, false, width),
			&"scroll_focus": _touch_bar_box(Tokens.BACKGROUND, false, width),
			&"grabber": _touch_bar_box(Tokens.BORDER, true, width),
			&"grabber_highlight": _touch_bar_box(Tokens.MUTED_TEXT, true, width),
			&"grabber_pressed": _touch_bar_box(Tokens.TEXT, true, width),
		}
	return _touch_bar_cache[width]


## Caixa da barra de toque: largura total `width` (área de toque e de clique),
## visual SCROLLBAR_TOUCH_VISUAL centrado e independente da largura.
## `grabber`: comprimento mínimo igual à largura de toque.
static func _touch_bar_box(bg: Color, grabber: bool, width: int = Tokens.SCROLLBAR_TOUCH_WIDTH) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.set_corner_radius_all(Tokens.SCROLLBAR_TOUCH_VISUAL / 2)
	var half := width / 2.0
	var inset := (width - Tokens.SCROLLBAR_TOUCH_VISUAL) / 2.0
	b.content_margin_left = half
	b.content_margin_right = half
	b.content_margin_top = half if grabber else 0.0
	b.content_margin_bottom = half if grabber else 0.0
	b.expand_margin_left = -inset
	b.expand_margin_right = -inset
	return b


static func _label(t: Theme, variation: StringName, color: Color, size: int) -> void:
	t.set_type_variation(variation, &"Label")
	t.set_color(&"font_color", variation, color)
	t.set_font_size(&"font_size", variation, size)


static func _panel(t: Theme, variation: StringName, box: StyleBoxFlat) -> void:
	t.set_type_variation(variation, &"PanelContainer")
	t.set_stylebox(&"panel", variation, box)


static func _button_variation(t: Theme, variation: StringName) -> void:
	t.set_type_variation(variation, &"Button")


static func _button_styles(t: Theme, type: StringName, bg: Color, hover: Color, pressed: Color,
		font: Color, pad_h: int, pad_v: int, radius: int = Tokens.RADIUS) -> void:
	t.set_stylebox(&"normal", type, _box(bg, Tokens.BORDER, pad_h, radius, Tokens.BORDER_WIDTH, pad_v))
	t.set_stylebox(&"hover", type, _box(hover, Tokens.BORDER, pad_h, radius, Tokens.BORDER_WIDTH, pad_v))
	t.set_stylebox(&"pressed", type, _box(pressed, Tokens.FOCUS, pad_h, radius, Tokens.BORDER_WIDTH, pad_v))
	t.set_stylebox(&"hover_pressed", type, _box(pressed, Tokens.FOCUS, pad_h, radius, Tokens.BORDER_WIDTH, pad_v))
	t.set_stylebox(&"disabled", type, _box(Tokens.DISABLED_BG, Tokens.BORDER, pad_h, radius, Tokens.BORDER_WIDTH, pad_v))
	t.set_stylebox(&"focus", type, _focus_box(radius))
	t.set_color(&"font_color", type, font)
	t.set_color(&"font_hover_color", type, font)
	t.set_color(&"font_pressed_color", type, font)
	t.set_color(&"font_hover_pressed_color", type, font)
	t.set_color(&"font_focus_color", type, font)
	t.set_color(&"font_disabled_color", type, Tokens.DISABLED_TEXT)
	t.set_color(&"icon_normal_color", type, font)
	t.set_color(&"icon_disabled_color", type, Tokens.DISABLED_TEXT)


## Anel de foco desenhado sobre o controle (sem preenchimento).
static func _focus_box(radius: int = Tokens.RADIUS) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.draw_center = false
	b.border_color = Tokens.FOCUS
	b.set_border_width_all(Tokens.FOCUS_WIDTH)
	b.set_corner_radius_all(radius)
	b.set_expand_margin_all(Tokens.FOCUS_WIDTH)
	return b


static func _box(bg: Color, border: Color, pad: int, radius: int = Tokens.RADIUS,
		border_width: int = Tokens.BORDER_WIDTH, pad_v: int = -1) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(border_width if border.a > 0.0 else 0)
	b.set_corner_radius_all(radius)
	var v := pad if pad_v < 0 else pad_v
	b.content_margin_left = pad
	b.content_margin_right = pad
	b.content_margin_top = v
	b.content_margin_bottom = v
	return b
