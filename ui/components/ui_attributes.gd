extends HBoxContainer
## Lista de atributos (VISUAL-020 §4.3, DEV-028B §4.3): nome, valor e potencial,
## na ordem recebida. Sem radar, média ou destaque: todo valor tem a mesma
## aparência. Dois blocos lado a lado, lidos de cima para baixo, quando cabem com o
## nome numa linha; senão, um só. Textos vêm prontos de quem usa.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiTextFit := preload("res://ui/components/ui_text_fit.gd")

const BLOCKS := 2
const SPOKEN_SEPARATOR := ", "
const NOTE_SEPARATOR := " · "


class Row extends VBoxContainer:
	var name_label: Label
	var value_label: Label
	var potential_label: Label
	## null = quem não tem barra, ou não ganhou nem tem marca.
	var bar: ProgressBar = null
	var gain_label: Label = null

	func _init(item: Dictionary) -> void:
		add_theme_constant_override(&"separation", 0)
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", Tokens.SPACE_M)
		add_child(line)
		name_label = _label(line, ThemeFactory.LABEL_BODY, item["name"])
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value_label = _label(line, ThemeFactory.LABEL_BODY, item["value"])
		potential_label = _label(line, ThemeFactory.LABEL_AUX, item.get("potential", ""))
		for l: Label in [value_label, potential_label]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if item.has("level"):
			bar = ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size.y = Tokens.SPACE_S
			bar.max_value = item["maxLevel"]
			bar.value = item["level"]
			add_child(bar)
		var notes: Array = [item.get("mark", ""), item.get("gain", "")].filter(func(text: String) -> bool: return not text.is_empty())
		if not notes.is_empty():
			gain_label = _label(self, ThemeFactory.LABEL_AUX, NOTE_SEPARATOR.join(notes))
			gain_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		accessibility_name = item["name"]
		accessibility_description = SPOKEN_SEPARATOR.join([item["value"], item.get("potential", ""), item.get("mark", ""), item.get("gain", "")].filter(
				func(text: String) -> bool: return not text.is_empty()))

	func _label(parent: Control, variation: StringName, value: String) -> Label:
		var l := Label.new()
		l.theme_type_variation = variation
		l.text = value
		parent.add_child(l)
		return l


var _rows: Array[Row] = []
var _blocks: Array[VBoxContainer] = []


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", Tokens.SPACE_XL)
	for i in BLOCKS:
		var block := VBoxContainer.new()
		block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		block.add_theme_constant_override(&"separation", Tokens.SPACE_S)
		add_child(block)
		_blocks.append(block)
	resized.connect(_arrange)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_ENTER_TREE:
		_arrange.call_deferred()


## items: Array de {"name", "value", "potential" ("" ou ausente: o espaço fica vazio),
## "mark" e "gain" (segunda linha, nesta ordem; sem os dois, ela não existe), "level" e "maxLevel" (barra; ausentes: sem)}.
func set_items(items: Array) -> void:
	for r in _rows:
		r.get_parent().remove_child(r)
		r.queue_free()
	_rows.clear()
	for item: Dictionary in items:
		var r := Row.new(item)
		_blocks[0].add_child(r)
		_rows.append(r)
	_arrange()


func rows() -> Array[Row]:
	return _rows


## Quantos blocos estão à vista.
func block_count() -> int:
	return _blocks.filter(func(b: VBoxContainer) -> bool: return b.visible).size()


## Números alinhados entre as linhas, e um ou dois blocos conforme a largura.
func _arrange() -> void:
	if not is_inside_tree() or _rows.is_empty():
		return
	var widths := [0.0, 0.0, 0.0]
	for r in _rows:
		var labels := [r.name_label, r.value_label, r.potential_label]
		for i in labels.size():
			widths[i] = maxf(widths[i], UiTextFit.natural_width(labels[i], labels[i].text))
	for r in _rows:
		r.value_label.custom_minimum_size.x = widths[1]
		r.potential_label.custom_minimum_size.x = widths[2]
	var block_width: float = widths[0] + widths[1] + widths[2] + 2 * Tokens.SPACE_M
	var split := _rows.size() > 1 and BLOCKS * block_width + Tokens.SPACE_XL <= size.x
	var first := ceili(_rows.size() / float(BLOCKS)) if split else _rows.size()
	for i in _rows.size():
		var block := _blocks[0 if i < first else 1]
		if _rows[i].get_parent() != block:
			_rows[i].reparent(block, false)
		block.move_child(_rows[i], i if i < first else i - first)
	_blocks[1].visible = split
