extends VBoxContainer
## UI02 — Botão reutilizável (principal, secundário, crítico).
## Composição: Button nativo (estados normal/hover/pressed/focus/disabled vindos
## do Theme) + linha de motivo exibida quando desabilitado, sempre legível (não
## depende de hover nem de tooltip). Emite `activated` uma única vez por ativação
## (mouse, toque emulado ou Enter/Espaço com foco); desabilitado nunca emite.
## Textos vêm do chamador. Não executa regra de negócio.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const TextFit := preload("res://ui/components/ui_text_fit.gd")

## Teto de largura do rótulo: textos maiores quebram linha (não são cortados).
const MAX_TEXT_WIDTH := 400.0
## UX-UI-01: motivo de até esta largura fica em uma linha; acima, quebra só
## entre palavras (nunca deixa pedaço de palavra ou pontuação solta).
const REASON_ONE_LINE_MAX := 200.0

signal activated

enum Variant { PRIMARY, SECONDARY, CRITICAL }

var button: Button
var _reason_row: HBoxContainer
var _reason_label: Label
var _last_activation_frame: int = -1
var _fit_pending: bool = false

var variant: Variant = Variant.SECONDARY:
	set(value):
		variant = value
		_refresh()

var text: String = "":
	set(value):
		text = value
		_refresh()

## Nome acessível (leitor de tela); por padrão igual ao texto visível.
var accessible_name: String = "":
	set(value):
		accessible_name = value
		_refresh()

var disabled: bool = false:
	set(value):
		disabled = value
		_refresh()

## Motivo exibido quando desabilitado (obrigatório para ação indisponível).
var disabled_reason: String = "":
	set(value):
		disabled_reason = value
		_refresh()

var icon: Texture2D = null:
	set(value):
		icon = value
		_refresh()

var primary_target: bool = true:
	set(value):
		primary_target = value
		_refresh()


func _init() -> void:
	add_theme_constant_override(&"separation", Tokens.SPACE_XS)
	button = Button.new()
	button.name = "Button"
	button.focus_mode = Control.FOCUS_ALL
	button.clip_text = false
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_on_pressed)
	button.theme_changed.connect(_queue_fit)  # mede com a fonte efetiva do próprio botão
	add_child(button)
	_reason_row = HBoxContainer.new()
	_reason_row.name = "ReasonRow"
	_reason_row.add_theme_constant_override(&"separation", Tokens.SPACE_XS)
	_reason_row.add_child(UiIcon.new(UiIcon.Kind.INFO, Tokens.MUTED_TEXT, 16))
	_reason_label = Label.new()
	_reason_label.name = "Reason"
	_reason_label.theme_type_variation = ThemeFactory.LABEL_AUX
	_reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reason_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reason_label.theme_changed.connect(_queue_fit)
	_reason_row.add_child(_reason_label)
	add_child(_reason_row)
	_refresh()


func reason_text() -> String:
	return _reason_label.text


func is_reason_visible() -> bool:
	return _reason_row.visible


## O Theme efetivo só está disponível depois da entrada na árvore: a medição é
## adiada e agrupada (uma por mudança, nunca por frame).
func _queue_fit() -> void:
	if _fit_pending:
		return
	_fit_pending = true
	_fit.call_deferred()


## Largura mínima = texto natural (até o teto) + margens do estilo + ícone;
## altura mínima = alvo de toque. Recalculado quando texto/variante/tema mudam.
func _fit() -> void:
	_fit_pending = false
	if button == null:
		return
	var target := Tokens.TOUCH_TARGET_PRIMARY if primary_target else Tokens.TOUCH_TARGET_SECONDARY
	var style := button.get_theme_stylebox(&"normal")
	var margins := style.get_margin(SIDE_LEFT) + style.get_margin(SIDE_RIGHT) if style != null else 0.0
	var icon_w := float(icon.get_width()) + Tokens.SPACE_S if icon != null else 0.0
	var width := TextFit.fitted_width(button, text, MAX_TEXT_WIDTH) + margins + icon_w
	button.custom_minimum_size = Vector2(maxf(width, target), target)
	# UX-UI-01: o motivo (ex.: "Sem alterações.") herdava só a largura do botão
	# e quebrava em três linhas com o ponto solto.
	_reason_label.custom_minimum_size = Vector2(_reason_min_width(), 0)


## Motivo curto: largura natural (uma linha). Longo: a palavra mais larga, para
## a quebra cair só entre palavras sem alargar o rodapé.
func _reason_min_width() -> float:
	var natural := TextFit.natural_width(_reason_label, disabled_reason)
	if natural <= REASON_ONE_LINE_MAX:
		return natural
	var widest := 0.0
	for word in disabled_reason.split(" ", false):
		widest = maxf(widest, TextFit.natural_width(_reason_label, word))
	return minf(widest, MAX_TEXT_WIDTH)


func _on_pressed() -> void:
	if disabled or button.disabled:
		return
	var frame := Engine.get_process_frames()
	if frame == _last_activation_frame:
		return  # protege contra duplo disparo no mesmo frame (ex.: toque emulado + clique)
	_last_activation_frame = frame
	activated.emit()


func _refresh() -> void:
	if button == null:
		return
	button.text = text
	button.icon = icon
	button.disabled = disabled
	button.focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	match variant:
		Variant.PRIMARY:
			button.theme_type_variation = ThemeFactory.BUTTON_PRIMARY
		Variant.CRITICAL:
			button.theme_type_variation = ThemeFactory.BUTTON_CRITICAL
		_:
			button.theme_type_variation = ThemeFactory.BUTTON_SECONDARY
	_fit()
	_queue_fit()
	var full_name := accessible_name if not accessible_name.is_empty() else text
	var show_reason := disabled and not disabled_reason.is_empty()
	_reason_label.text = disabled_reason
	_reason_row.visible = show_reason
	button.accessibility_name = full_name
	button.accessibility_description = disabled_reason if show_reason else ""
