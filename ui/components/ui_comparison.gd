extends VBoxContainer
## Comparação de dois itens lado a lado (VISUAL-020 §4.3, DEV-028B §4.6): três
## colunas, o nome da linha e o dado de cada lado. Não conhece o que compara, e por
## regra (T-12) não diz quem é melhor: sem diferença, cor, símbolo ou peso, a célula
## não depende do valor. Os títulos se repetem nas posições pedidas, para nenhuma
## coluna ficar sem dono ao rolar. Textos vêm prontos de quem usa.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")

const SIDES := 2


## Uma linha: o nome à esquerda e uma célula por lado. A de títulos não tem nome.
class Row extends HBoxContainer:
	var name_label: Label
	var cells: Array[Label] = []

	func _init(title: String, values: Array, variation: StringName) -> void:
		add_theme_constant_override(&"separation", Tokens.SPACE_M)
		name_label = _label(ThemeFactory.LABEL_BODY, title)
		for value: String in values:
			cells.append(_label(variation, value))

	## As três colunas têm a mesma largura em toda linha.
	func _label(variation: StringName, value: String) -> Label:
		var l := Label.new()
		l.theme_type_variation = variation
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		l.text = value
		add_child(l)
		return l


var _rows: Array[Row] = []
var _titles: Array[Row] = []


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", Tokens.SPACE_S)


## titles: os dois nomes. rows: Array de {"name", "values": [lado A, lado B]}.
## repeat_at: índices de linha antes das quais os títulos aparecem.
func set_data(titles: Array, rows: Array, repeat_at: Array = [0]) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_rows.clear()
	_titles.clear()
	for i in rows.size():
		if repeat_at.has(i):
			var heading := Row.new("", titles, ThemeFactory.LABEL_AUX)
			add_child(heading)
			_titles.append(heading)
		var data: Dictionary = rows[i]
		var r := Row.new(data["name"], data["values"], ThemeFactory.LABEL_BODY)
		# Leitor de tela: a linha inteira, com o dono de cada dado.
		r.accessibility_name = data["name"]
		r.accessibility_description = "; ".join(range(SIDES).map(func(side: int) -> String:
			return "%s: %s" % [titles[side], data["values"][side]]))
		add_child(r)
		_rows.append(r)


func rows() -> Array[Row]:
	return _rows


## As linhas com os dois nomes, na ordem da tela.
func title_rows() -> Array[Row]:
	return _titles
