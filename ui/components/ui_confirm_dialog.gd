extends Control
## UI08 — Diálogo de confirmação (028.25). Sobreposição modal em tela cheia:
##  - título, mensagem e rótulos das ações fornecidos pelo chamador;
##  - foco inicial em Cancelar (opção segura); Escape (ui_cancel) cancela;
##  - toque/clique fora do painel NÃO confirma nem fecha;
##  - confirmação explícita, emitida uma única vez; depois o diálogo fecha;
##  - foco preso no diálogo enquanto aberto (Tab/Shift+Tab/setas circulam entre
##    Cancelar e Confirmar; nada atrás da sobreposição recebe foco);
##  - foco restaurado para o controle que estava focado antes de abrir.
## Não executa venda, demissão ou exclusão real: só emite a decisão.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiButton := preload("res://ui/components/ui_button.gd")

signal confirmed
signal cancelled

var dim: ColorRect
var panel: PanelContainer
var title_label: Label
var message_label: Label
var cancel_button: UiButton
var confirm_button: UiButton

## Altura máxima da área de mensagem (fração da altura visível); acima disso, rola.
const MESSAGE_MAX_HEIGHT_RATIO := 0.4

var message_scroll: ScrollContainer
var _resolved: bool = true
var _return_focus: Control = null


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	dim = ColorRect.new()
	dim.color = Tokens.OVERLAY_DIM
	dim.mouse_filter = Control.MOUSE_FILTER_STOP  # absorve toques fora sem ação
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	panel = PanelContainer.new()
	panel.theme_type_variation = ThemeFactory.PANEL_DIALOG
	panel.custom_minimum_size = Vector2(480, 0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	panel.add_child(column)
	title_label = Label.new()
	title_label.theme_type_variation = ThemeFactory.LABEL_SECTION
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title_label)
	message_scroll = ScrollContainer.new()
	message_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(message_scroll)
	message_label = Label.new()
	message_label.theme_type_variation = ThemeFactory.LABEL_BODY
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_label.resized.connect(_fit_message)
	message_scroll.add_child(message_label)
	var actions := HFlowContainer.new()
	actions.alignment = FlowContainer.ALIGNMENT_END
	actions.add_theme_constant_override(&"h_separation", Tokens.SPACE_M)
	actions.add_theme_constant_override(&"v_separation", Tokens.SPACE_M)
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
	_fit_message.call_deferred()
	cancel_button.button.grab_focus.call_deferred()


## A área de mensagem acompanha a altura do texto (até MESSAGE_MAX_HEIGHT_RATIO
## da altura visível); acima disso a mensagem rola dentro do diálogo.
func _fit_message() -> void:
	if message_label == null or not is_inside_tree():
		return
	var limit := get_viewport_rect().size.y * MESSAGE_MAX_HEIGHT_RATIO
	var needed := message_label.get_minimum_size().y
	message_scroll.custom_minimum_size.y = minf(needed, limit)


func is_open() -> bool:
	return visible and not _resolved


func cancel() -> void:
	if _resolved:
		return
	_resolved = true
	_close()
	cancelled.emit()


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
