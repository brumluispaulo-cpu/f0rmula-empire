extends VBoxContainer
## Escolha de atributos (DEV-028C §4.4): os do catálogo, na ordem dele, com a estimativa
## de quem será treinado. Serve aos prioritários, até o limite, e ao filtro, um só.
## Nada muda no jogo até "Usar estes"; voltar descarta.

signal back_requested
signal chosen(attribute_ids: Array)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")

var list: UiTouchList
var count_label: Label
var use_button: UiButton
var _config: Dictionary
var _names: CatalogNames
var _marked: Array


## config: "attributeIds"; "marked", os já escolhidos; "max"; "single": tocar em outro
## troca a escolha; "values", {código: estimativa}; "used", os que não podem ser escolhidos.
func _init(config: Dictionary, names: CatalogNames) -> void:
	_config = config
	_names = names
	_marked = config["marked"].duplicate()
	add_theme_constant_override(&"separation", Tokens.SPACE_S)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	var title := View.label_of(Text.t("academy.choose_one_title" if config["single"] else "academy.choose_title"), ThemeFactory.LABEL_SECTION)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	heading.add_child(Common.button("Back", Text.t("people.back"), back_requested.emit))
	add_child(heading)
	count_label = View.label_of("", ThemeFactory.LABEL_BODY)
	add_child(count_label)
	use_button = Common.button("Use", Text.t("academy.use_this" if config["single"] else "academy.use_these"), _on_use, UiButton.Variant.PRIMARY)
	add_child(use_button)
	list = UiTouchList.new()
	list.item_activated.connect(_on_tapped)
	add_child(list)
	_refresh()


func _on_tapped(id: String) -> void:
	var position := Common.position_of([list] as Array[UiTouchList], id)
	var over := false
	if _config["single"]:
		_marked = [id]
	elif _marked.has(id):
		_marked.erase(id)
	elif _marked.size() < _config["max"]:
		_marked.append(id)
	else:
		over = true
	_refresh(over)
	Common.restore_position([list] as Array[UiTouchList], position)


func _refresh(over: bool = false) -> void:
	var used: Array = _config["used"]
	list.set_items(_config["attributeIds"].map(func(id: String) -> Dictionary:
		var item := {"id": id, "title": _names.name_of(id)}
		if _config["values"].has(id):
			item["details"] = [Text.t("academy.estimate") % _config["values"][id]]
		if _marked.has(id):
			item["status"] = {"kind": UiBadge.Status.POSITIVE, "text": Text.t("academy.chosen")}
		elif used.has(id):
			item["status"] = {"kind": UiBadge.Status.NEUTRAL, "text": Text.t("academy.in_use")}
		return item))
	for row in list.rows():
		row.disabled = used.has(row.item_id)
	var count: String = Text.t("academy.chosen_count") % [_marked.size(), _config["max"]]
	count_label.text = "%s. %s" % [count, Text.t("academy.choice_limit") % _config["max"]] if over else count
	var reason := ""
	if _config["single"] and _marked.is_empty():
		reason = Text.t("academy.choose_first")
	elif _marked.size() > _config["max"]:
		reason = Text.t("academy.choice_limit") % _config["max"]
	elif _sorted(_marked) == _sorted(_config["marked"]):
		reason = Text.t("academy.unchanged")
	use_button.disabled_reason = reason
	use_button.disabled = not reason.is_empty()


## Na ordem do catálogo, e não na dos toques.
func _sorted(ids: Array) -> Array:
	return _config["attributeIds"].filter(func(id: String) -> bool: return ids.has(id))


func _on_use() -> void:
	chosen.emit(_sorted(_marked))
