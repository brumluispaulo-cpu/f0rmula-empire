extends HFlowContainer
## Seletor de seção ou filtro (VISUAL-020 §4.2, DEV-027A §4.5): fica dentro do
## conteúdo e rola com ele. Não é aba: as opções têm a largura do próprio texto,
## passam para a linha de baixo quando não cabem, e a escolhida leva um "visto".
## `section_selected` só sai de ação do jogador; `select()` só ajusta a exibição.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const ChoiceButton := preload("res://ui/components/ui_tabs.gd").ChoiceButton

## Teto de largura de uma opção: acima dele, o texto quebra.
const MAX_WIDTH := 400.0

signal section_selected(id: String)

var _options: Array[ChoiceButton] = []
var _selected: String = ""
var _fit_pending: bool = false


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"h_separation", Tokens.SPACE_S)
	add_theme_constant_override(&"v_separation", Tokens.SPACE_S)
	theme_changed.connect(_queue_fit)


## items: Array de {"id", "label"}. A escolha continua, se ainda existir; senão, a
## primeira opção.
func set_items(items: Array) -> void:
	for option in _options:
		remove_child(option)
		option.queue_free()
	_options.clear()
	for item: Dictionary in items:
		var option := ChoiceButton.new(item["id"], item["label"])
		option.theme_type_variation = ThemeFactory.BUTTON_SECONDARY
		option.pressed.connect(_on_pressed.bind(option.item_id))
		_options.append(option)
		add_child(option)
	if not _has(_selected):
		_selected = "" if _options.is_empty() else _options[0].item_id
	_refresh()
	_queue_fit()


## Mostra a opção como escolhida, sem emitir. Recusa a desconhecida.
func select(id: String) -> bool:
	if not _has(id):
		return false
	_selected = id
	_refresh()
	return true


func selected() -> String:
	return _selected


func options() -> Array[ChoiceButton]:
	return _options


func _has(id: String) -> bool:
	return _options.any(func(option: ChoiceButton) -> bool: return option.item_id == id)


func _on_pressed(id: String) -> void:
	var changed := id != _selected
	_selected = id
	_refresh()
	if changed:
		section_selected.emit(id)


func _refresh() -> void:
	for option in _options:
		var active := option.item_id == _selected
		option.set_pressed_no_signal(active)
		option.icon_view.kind = UiIcon.Kind.CHECK if active else UiIcon.Kind.NONE


func _queue_fit() -> void:
	if _fit_pending:
		return
	_fit_pending = true
	_fit.call_deferred()


func _fit() -> void:
	_fit_pending = false
	for option in _options:
		option.min_width = minf(option.natural_width(), maxf(MAX_WIDTH, option.word_width()))
