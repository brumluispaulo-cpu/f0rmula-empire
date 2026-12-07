extends PanelContainer
## UI04 — Indicador de estado (badge). Cor + símbolo + texto, nunca só cor
## (027.26). Estados visuais: neutro, positivo, atenção, crítico, indisponível.
## O componente não infere status de jogo: o chamador escolhe o estado e o texto.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const TextFit := preload("res://ui/components/ui_text_fit.gd")

## Teto de largura do texto do badge (acima disso, quebra linha).
const MAX_TEXT_WIDTH := 520.0

enum Status { NEUTRAL, POSITIVE, WARNING, CRITICAL, UNAVAILABLE }

## Estado -> [variação do painel, ícone, cor do ícone, variação do texto].
const STYLE := {
	Status.NEUTRAL: ["Neutral", UiIcon.Kind.DOT, Tokens.TEXT, &"BodyLabel"],
	Status.POSITIVE: ["Positive", UiIcon.Kind.CHECK, Tokens.POSITIVE_TEXT, &"PositiveLabel"],
	Status.WARNING: ["Warning", UiIcon.Kind.WARNING, Tokens.WARNING, &"WarningLabel"],
	Status.CRITICAL: ["Critical", UiIcon.Kind.CROSS, Tokens.CRITICAL_TEXT, &"CriticalLabel"],
	Status.UNAVAILABLE: ["Unavailable", UiIcon.Kind.DASH, Tokens.MUTED_TEXT, &"AuxLabel"],
}

var icon: UiIcon
var label: Label
var _fit_pending: bool = false

var status: Status = Status.NEUTRAL:
	set(value):
		status = value
		_refresh()

var text: String = "":
	set(value):
		text = value
		_refresh()


func _init() -> void:
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	add_child(row)
	icon = UiIcon.new(UiIcon.Kind.DOT, Tokens.TEXT, 18)
	row.add_child(icon)
	label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.theme_changed.connect(_queue_fit)  # mede com a fonte efetiva do próprio rótulo
	row.add_child(label)
	_refresh()


func _refresh() -> void:
	if label == null:
		return
	var s: Array = STYLE.get(status, STYLE[Status.NEUTRAL])
	theme_type_variation = ThemeFactory.badge_variation(s[0])
	icon.kind = s[1]
	icon.color = s[2]
	label.theme_type_variation = s[3]
	label.text = text
	accessibility_name = text
	_fit()
	_queue_fit()


## Medição adiada e agrupada: o Theme efetivo só existe após a entrada na árvore.
func _queue_fit() -> void:
	if _fit_pending:
		return
	_fit_pending = true
	_fit.call_deferred()


func _fit() -> void:
	_fit_pending = false
	if label != null:
		label.custom_minimum_size.x = TextFit.fitted_width(label, text, MAX_TEXT_WIDTH)
