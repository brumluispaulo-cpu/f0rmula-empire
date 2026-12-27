extends Control
## Painel de carregamento (VISUAL-020 §§4.2 e 6, DEV-027A §4.5): diz o que está
## sendo feito, sem porcentagem, enquanto uma operação real acontece.
##
## Uso: `open(...)`, esperar `shown`, fazer a operação e `close()`. `shown` só sai
## depois de o painel ter sido desenhado: uma operação que trava o quadro, iniciada
## antes disso, deixaria a tela antiga congelada, sem aviso.
##
## - Cobre a tela inteira: nada atrás dele recebe toque ou foco.
## - Voltar (`handle_back`) e Escape nunca saem da tela. Com o botão de parar, pedem
##   a parada, como o toque nele; sem o botão, não fazem nada.
## - `stop_requested` sai uma vez por abertura. Quem abriu decide quando parar.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")

const PANEL_WIDTH := 480

signal shown
signal stop_requested

var panel: PanelContainer
var message_label: Label
var stop_button: UiButton
var _safe_margin: MarginContainer
var _serial: int = 0
var _stoppable: bool = false
var _return_focus: Control = null


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Tokens.OVERLAY_DIM
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE  # quem segura o toque é a raiz
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_safe_margin = MarginContainer.new()
	_safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_safe_margin)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_margin.add_child(center)
	panel = PanelContainer.new()
	panel.theme_type_variation = ThemeFactory.PANEL_DIALOG
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	panel.add_child(column)
	message_label = Label.new()
	message_label.theme_type_variation = ThemeFactory.LABEL_SECTION
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(message_label)
	stop_button = UiButton.new()
	stop_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stop_button.activated.connect(_request_stop)
	column.add_child(stop_button)
	# O foco fica num só lugar: no botão de parar ou, sem ele, no próprio painel.
	for holder: Control in [self, stop_button.button]:
		var here := NodePath(".")
		holder.focus_next = here
		holder.focus_previous = here
		holder.focus_neighbor_left = here
		holder.focus_neighbor_right = here
		holder.focus_neighbor_top = here
		holder.focus_neighbor_bottom = here
	set_insets(SafeArea.zero())


## Margens seguras em unidades lógicas (dicionário de SafeArea).
func set_insets(insets: Dictionary) -> void:
	for side: String in ["left", "top", "right", "bottom"]:
		_safe_margin.add_theme_constant_override(StringName("margin_" + side), int(insets[side]) + Tokens.SPACE_L)


## Abre o painel, já na árvore. `stop_text` vazio = operação que não se interrompe.
func open(message: String, stop_text: String = "") -> void:
	if not visible:
		_return_focus = get_viewport().gui_get_focus_owner()
	_serial += 1
	_stoppable = not stop_text.is_empty()
	message_label.text = message
	panel.accessibility_name = message
	stop_button.text = stop_text
	stop_button.visible = _stoppable
	stop_button.disabled = false
	visible = true
	focus_mode = Control.FOCUS_NONE if _stoppable else Control.FOCUS_ALL
	if _stoppable:
		stop_button.button.grab_focus()
	else:
		grab_focus()
	_announce_when_drawn(_serial)


## Troca o texto durante a operação ("Avançando… 13 jan").
func set_message(message: String) -> void:
	message_label.text = message
	panel.accessibility_name = message


func is_open() -> bool:
	return visible


func close() -> void:
	if not visible:
		return
	_serial += 1
	visible = false
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()
	_return_focus = null


## Voltar do aparelho: enquanto está aberto, o painel sempre trata.
func handle_back() -> bool:
	if not visible:
		return false
	_request_stop()
	return true


func _request_stop() -> void:
	if not visible or not _stoppable or stop_button.disabled:
		return
	stop_button.disabled = true
	focus_mode = Control.FOCUS_ALL
	grab_focus()
	stop_requested.emit()


## O sinal `draw` diz que os comandos do painel foram gravados neste quadro; o
## quadro seguinte só começa depois de aquele ir para a tela. O segundo quadro
## cobre o ajuste de altura do texto que quebra.
func _announce_when_drawn(serial: int) -> void:
	panel.queue_redraw()
	await panel.draw
	for i in 2:
		await get_tree().process_frame
		if serial != _serial or not is_inside_tree():
			return
	shown.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_request_stop()
