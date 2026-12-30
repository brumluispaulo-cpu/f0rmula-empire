extends VBoxContainer
## Cabeçalho da moldura gerencial (DEV-030A §4.7, V-02): nome da equipe e selo da
## categoria; embaixo, data, caixa e situação do save. Só mostra o que recebe.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const Text := preload("res://ui/screens/app_text.gd")

const ICON_SIDE := 16
## Situação do save que pede atenção: símbolo e cor, além da frase.
const SAVE_MARKS := {
	"failed": [UiIcon.Kind.CROSS, Tokens.CRITICAL_TEXT],
	"uncertain": [UiIcon.Kind.WARNING, Tokens.WARNING],
	"blocked": [UiIcon.Kind.DASH, Tokens.MUTED_TEXT],
	"unavailable": [UiIcon.Kind.DASH, Tokens.MUTED_TEXT],
}

var title_label: Label
var category_label: Label
var date_label: Label
var cash_label: Label
var save_label: Label
var _category_box: HBoxContainer
var _category_icon: UiIcon
var _save_icon: UiIcon


func _init() -> void:
	add_theme_constant_override(&"separation", 0)
	var first := HBoxContainer.new()
	first.add_theme_constant_override(&"separation", Tokens.SPACE_M)
	add_child(first)
	title_label = _label(first, ThemeFactory.LABEL_SECTION)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_category_box = _box(first)
	_category_icon = UiIcon.new(UiIcon.Kind.DOT, Tokens.TEXT, ICON_SIDE)
	_category_box.add_child(_category_icon)
	category_label = _label(_category_box, ThemeFactory.LABEL_BODY)
	var second := HFlowContainer.new()
	second.add_theme_constant_override(&"h_separation", Tokens.SPACE_XL)
	second.add_theme_constant_override(&"v_separation", 0)
	add_child(second)
	date_label = _label(second, ThemeFactory.LABEL_AUX)
	cash_label = _label(second, ThemeFactory.LABEL_AUX)
	var save := _box(second)
	_save_icon = UiIcon.new(UiIcon.Kind.NONE, Tokens.TEXT, ICON_SIDE)
	save.add_child(_save_icon)
	save_label = _label(save, ThemeFactory.LABEL_AUX)
	save_label.name = "SaveStatus"
	clear()


## career: resposta de `career:get_state`; category: nome no idioma atual.
func show_career(career: Dictionary, category: String) -> void:
	title_label.text = career["team"]["name"]
	category_label.text = category
	var color: Color = Tokens.CATEGORY_COLORS.get(career["categoryId"], Tokens.TEXT)
	category_label.add_theme_color_override(&"font_color", color)
	_category_icon.color = color
	date_label.text = Text.date_long(career)
	cash_label.text = Text.t("home.cash") % Text.currency(career["finance"]["cashCents"])
	_set_known(true)


## Sem leitura: nada antigo à vista.
func clear() -> void:
	title_label.text = Text.t("app.name")
	for label: Label in [category_label, date_label, cash_label]:
		label.text = ""
	_set_known(false)


## status: SaveCoordinator.status().
func show_save(status: Dictionary) -> void:
	var state: String = status["state"]
	var text := Text.t("save.short_" + state)
	save_label.text = text % Text.date_short(status["savedOn"]) if state in ["clean", "dirty"] else text
	var mark: Array = SAVE_MARKS.get(state, [UiIcon.Kind.NONE, Tokens.TEXT])
	_save_icon.kind = mark[0]
	_save_icon.color = mark[1]
	_save_icon.visible = mark[0] != UiIcon.Kind.NONE


func _set_known(known: bool) -> void:
	_category_box.visible = known
	date_label.visible = known
	cash_label.visible = known


func _box(parent: Control) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override(&"separation", Tokens.SPACE_XS)
	parent.add_child(box)
	return box


func _label(parent: Control, variation: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(l)
	return l
