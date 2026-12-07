extends Control
## UI08 — Diálogo de confirmação (028.25). Sobreposição modal em tela cheia:
##  - título, mensagem e rótulos das ações fornecidos pelo chamador;
##  - foco inicial em Cancelar (opção segura); Escape (ui_cancel) cancela;
##  - toque/clique fora do painel NÃO confirma nem fecha;
##  - confirmação explícita, emitida uma única vez; depois o diálogo fecha;
##  - foco preso no diálogo enquanto aberto (Tab/Shift+Tab/setas circulam entre
##    Cancelar e Confirmar; nada atrás da sobreposição recebe foco);
##  - foco restaurado para o controle que estava focado antes de abrir.
## Área segura (DEV-003-C03): o painel fica dentro da área útil (tela menos
## margens seguras e margem externa). Título e mensagem ficam numa área rolável
## cuja altura é limitada ao espaço disponível, de modo que as AÇÕES permanecem
## sempre visíveis, inclusive com textos extensos, perfil grande, margens
## assimétricas e redimensionamento com o diálogo aberto.
## Não executa venda, demissão ou exclusão real: só emite a decisão.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")

signal confirmed
signal cancelled

## Largura máxima do painel (unidades lógicas); menor se a área útil for menor.
const PANEL_MAX_WIDTH := 640
## Altura máxima da área de texto como fração da altura visível (acima disso, rola).
const MESSAGE_MAX_HEIGHT_RATIO := 0.4

var dim: ColorRect
var safe_margin: MarginContainer
var panel: PanelContainer
var column: VBoxContainer
## Área rolável com título e mensagem (nome mantido do DEV-003 original).
var message_scroll: ScrollContainer
var text_box: VBoxContainer
var title_label: Label
var message_label: Label
var actions: HFlowContainer
var cancel_button: UiButton
var confirm_button: UiButton

var _insets: Dictionary = SafeArea.zero()
var _resolved: bool = true
var _return_focus: Control = null
var _fit_pending: bool = false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	dim = ColorRect.new()
	dim.color = Tokens.OVERLAY_DIM
	dim.mouse_filter = Control.MOUSE_FILTER_STOP  # absorve toques fora sem ação
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	safe_margin = MarginContainer.new()
	safe_margin.name = "SafeMargin"
	safe_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(safe_margin)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_margin.add_child(center)
	panel = PanelContainer.new()
	panel.theme_type_variation = ThemeFactory.PANEL_DIALOG
	center.add_child(panel)
	column = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	panel.add_child(column)
	message_scroll = ScrollContainer.new()
	message_scroll.name = "TextScroll"
	message_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(message_scroll)
	text_box = VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override(&"separation", Tokens.SPACE_M)
	text_box.resized.connect(_queue_fit)
	message_scroll.add_child(text_box)
	title_label = Label.new()
	title_label.theme_type_variation = ThemeFactory.LABEL_SECTION
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(title_label)
	message_label = Label.new()
	message_label.theme_type_variation = ThemeFactory.LABEL_BODY
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_child(message_label)
	actions = HFlowContainer.new()
	actions.alignment = FlowContainer.ALIGNMENT_END
	actions.add_theme_constant_override(&"h_separation", Tokens.SPACE_M)
	actions.add_theme_constant_override(&"v_separation", Tokens.SPACE_M)
	actions.resized.connect(_queue_fit)
	column.add_child(actions)
	cancel_button = UiButton.new()
	cancel_button.variant = UiButton.Variant.SECONDARY
	cancel_button.activated.connect(cancel)
	actions.add_child(cancel_button)
	confirm_button = UiButton.new()
	confirm_button.variant = UiButton.Variant.CRITICAL
	confirm_button.activated.connect(_on_confirm)
	actions.add_child(confirm_button)
	_trap_focus()
	resized.connect(_queue_fit)
	_apply_insets()


## Margens seguras em unidades lógicas (dicionário de SafeArea).
func set_insets(insets: Dictionary) -> void:
	_insets = insets.duplicate()
	_apply_insets()


## Abre o diálogo. `destructive` usa a variante crítica no botão de confirmar.
func open(title: String, message: String, confirm_text: String, cancel_text: String, destructive: bool = true) -> void:
	title_label.text = title
	message_label.text = message
	confirm_button.text = confirm_text
	cancel_button.text = cancel_text
	confirm_button.variant = UiButton.Variant.CRITICAL if destructive else UiButton.Variant.PRIMARY
	var vp := get_viewport()
	_return_focus = vp.gui_get_focus_owner() if vp != null else null
	_resolved = false
	visible = true
	panel.accessibility_name = title
	message_scroll.scroll_vertical = 0
	_queue_fit()
	cancel_button.button.grab_focus.call_deferred()


func is_open() -> bool:
	return visible and not _resolved


func cancel() -> void:
	if _resolved:
		return
	_resolved = true
	_close()
	cancelled.emit()


## Área útil (unidades lógicas) disponível para o painel.
func usable_rect() -> Rect2:
	var outer := float(Tokens.SPACE_L)
	var pos := Vector2(_insets["left"] + outer, _insets["top"] + outer)
	var end := size - Vector2(_insets["right"] + outer, _insets["bottom"] + outer)
	return Rect2(pos, (end - pos).max(Vector2.ZERO))


## Prende o foco de teclado nos dois botões do diálogo (ciclo fechado).
func _trap_focus() -> void:
	var a := cancel_button.button
	var b := confirm_button.button
	for pair in [[a, b], [b, a]]:
		var from: Button = pair[0]
		var to: Button = pair[1]
		from.focus_next = from.get_path_to(to)
		from.focus_previous = from.get_path_to(to)
		from.focus_neighbor_left = from.get_path_to(to)
		from.focus_neighbor_right = from.get_path_to(to)
		from.focus_neighbor_top = from.get_path_to(from)
		from.focus_neighbor_bottom = from.get_path_to(from)


func _apply_insets() -> void:
	var outer := Tokens.SPACE_L
	safe_margin.add_theme_constant_override(&"margin_left", int(_insets["left"]) + outer)
	safe_margin.add_theme_constant_override(&"margin_top", int(_insets["top"]) + outer)
	safe_margin.add_theme_constant_override(&"margin_right", int(_insets["right"]) + outer)
	safe_margin.add_theme_constant_override(&"margin_bottom", int(_insets["bottom"]) + outer)
	_queue_fit()


## Recalcula largura do painel e altura da área de texto quando tamanho,
## margens ou conteúdo mudam (adiado e agrupado; nunca por frame).
func _queue_fit() -> void:
	if _fit_pending:
		return
	_fit_pending = true
	_fit.call_deferred()


func _fit() -> void:
	_fit_pending = false
	if not is_inside_tree():
		return
	var area := usable_rect()
	panel.custom_minimum_size.x = minf(PANEL_MAX_WIDTH, area.size.x)
	var box := panel.get_theme_stylebox(&"panel")
	var chrome := (box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM)) if box != null else 0.0
	var gap := float(column.get_theme_constant(&"separation"))
	var actions_h := maxf(actions.get_combined_minimum_size().y, actions.size.y)
	var room := area.size.y - chrome - gap - actions_h
	var cap := minf(room, get_viewport_rect().size.y * MESSAGE_MAX_HEIGHT_RATIO)
	var needed := text_box.get_combined_minimum_size().y
	message_scroll.custom_minimum_size.y = maxf(minf(needed, cap), 0.0)


func _on_confirm() -> void:
	if _resolved:
		return
	_resolved = true
	_close()
	confirmed.emit()


func _close() -> void:
	visible = false
	if _return_focus != null and is_instance_valid(_return_focus) and _return_focus.is_inside_tree():
		_return_focus.grab_focus()
	_return_focus = null


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		cancel()


func _gui_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed(&"ui_cancel"):
		accept_event()
		cancel()
