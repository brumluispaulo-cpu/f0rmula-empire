extends Control
## UI09 — Estrutura responsiva genérica em paisagem (027.08/09).
## Slots: `header`, `navigation`, `content` (com rolagem vertical) e `footer`
## (ações). Sem menu ou rota reais: o chamador preenche os slots.
##  - Margens seguras aplicadas antes do cálculo (área útil em unidades lógicas).
##  - Modo LARGO quando largura útil >= Tokens.WIDE_MIN_WIDTH e altura útil
##    >= Tokens.WIDE_MIN_HEIGHT; COMPACTO abaixo. Área dos itens de navegação
##    larga (232) ou compacta (80), mais a barra de rolagem sempre reservada.
##  - Recalcula apenas em mudança de tamanho, de margens ou de perfil de texto
##    (sinais/notificações), nunca por frame; não recria nós ao trocar de modo.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")

signal mode_changed(compact: bool)

enum Mode { WIDE, COMPACT }

var background: PanelContainer
var safe_margin: MarginContainer
var header: VBoxContainer
var navigation: VBoxContainer
var nav_scroll: ScrollContainer
var content_scroll: ScrollContainer
var content: VBoxContainer
var footer: HFlowContainer

var mode: Mode = Mode.COMPACT
var _insets: Dictionary = SafeArea.zero()
var _layout_count: int = 0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background = PanelContainer.new()
	background.name = "Background"
	background.theme_type_variation = ThemeFactory.PANEL_SCREEN
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	safe_margin = MarginContainer.new()
	safe_margin.name = "SafeMargin"
	background.add_child(safe_margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", Tokens.SPACE_M)
	safe_margin.add_child(column)
	header = VBoxContainer.new()
	header.name = "Header"
	column.add_child(header)
	var body := HBoxContainer.new()
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	column.add_child(body)
	nav_scroll = ScrollContainer.new()
	nav_scroll.name = "NavigationScroll"
	nav_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Espaço da barra sempre reservado (DEV-003-C04): a largura útil dos itens não
	# muda quando a navegação passa a rolar (ex.: 960x540 com texto grande).
	nav_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	body.add_child(nav_scroll)
	navigation = VBoxContainer.new()
	navigation.name = "Navigation"
	navigation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Conteúdo de navegação adicionado depois recebe o modo atual imediatamente.
	navigation.child_entered_tree.connect(_apply_nav_mode)
	nav_scroll.add_child(navigation)
	content_scroll = ScrollContainer.new()
	content_scroll.name = "ContentScroll"
	content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# UX-UI-04: barra vertical com área de toque de 48 (todas as telas que
	# usam o shell). A rolagem por arraste no conteúdo é a do ScrollContainer,
	# sem alteração.
	content_scroll.get_v_scroll_bar().theme_type_variation = ThemeFactory.SCROLLBAR_TOUCH
	body.add_child(content_scroll)
	content = VBoxContainer.new()
	content.name = "Content"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	content_scroll.add_child(content)
	footer = HFlowContainer.new()
	footer.name = "Footer"
	footer.alignment = FlowContainer.ALIGNMENT_END
	footer.add_theme_constant_override(&"h_separation", Tokens.SPACE_M)
	footer.add_theme_constant_override(&"v_separation", Tokens.SPACE_S)
	column.add_child(footer)
	resized.connect(_update_layout)
	_apply_insets()


## Define margens seguras (dicionário de SafeArea). Recalcula o layout.
func set_insets(insets: Dictionary) -> void:
	_insets = insets.duplicate()
	_apply_insets()


func insets() -> Dictionary:
	return _insets.duplicate()


## Área útil em unidades lógicas (tamanho menos margens seguras e externas).
func usable_size() -> Vector2:
	var outer := float(Tokens.SPACE_L) * 2.0
	return Vector2(
		size.x - _insets["left"] - _insets["right"] - outer,
		size.y - _insets["top"] - _insets["bottom"] - outer)


## Largura da região de navegação: área dos itens (token) + barra reservada.
static func nav_width_for(m: Mode) -> int:
	var items := Tokens.NAV_WIDTH_WIDE if m == Mode.WIDE else Tokens.NAV_WIDTH_COMPACT
	return items + Tokens.SCROLLBAR_THICKNESS


static func mode_for(usable: Vector2) -> Mode:
	if usable.x >= Tokens.WIDE_MIN_WIDTH and usable.y >= Tokens.WIDE_MIN_HEIGHT:
		return Mode.WIDE
	return Mode.COMPACT


func is_compact() -> bool:
	return mode == Mode.COMPACT


## Quantas vezes o layout foi recalculado (testes: sem trabalho por frame).
func layout_count() -> int:
	return _layout_count


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_update_layout()


func _apply_insets() -> void:
	if safe_margin == null:
		return
	safe_margin.add_theme_constant_override(&"margin_left", int(_insets["left"]) + Tokens.SPACE_L)
	safe_margin.add_theme_constant_override(&"margin_top", int(_insets["top"]) + Tokens.SPACE_L)
	safe_margin.add_theme_constant_override(&"margin_right", int(_insets["right"]) + Tokens.SPACE_L)
	safe_margin.add_theme_constant_override(&"margin_bottom", int(_insets["bottom"]) + Tokens.SPACE_L)
	_update_layout()


func _update_layout() -> void:
	if nav_scroll == null:
		return
	_layout_count += 1
	var new_mode := mode_for(usable_size())
	nav_scroll.custom_minimum_size = Vector2(nav_width_for(new_mode), 0)
	var changed := new_mode != mode
	mode = new_mode
	for child in navigation.get_children():
		_apply_nav_mode(child)
	if changed:
		mode_changed.emit(mode == Mode.COMPACT)


## Itens da região de navegação que expõem `compact` acompanham o modo.
func _apply_nav_mode(node: Node) -> void:
	if node.get_parent() == navigation and &"compact" in node:
		node.compact = mode == Mode.COMPACT
