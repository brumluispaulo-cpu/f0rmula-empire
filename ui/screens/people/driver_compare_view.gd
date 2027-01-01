extends VBoxContainer
## Comparação de dois pilotos (DEV-028B §4.6): a escolha do outro, os dois lado a lado e
## o detalhe de um deles, só para leitura. A mesma tela serve a Pessoas e a Mercado.
##
## Não diz quem é melhor (T-12): sem diferença, soma, média, contagem, cor ou conclusão.
## O painel guarda o `Flow`, relê a cada `moved` e monta esta vista de novo.

## O lugar mudou. `keep_position`: é uma volta, na posição de antes.
signal moved(keep_position: bool)
signal back_requested

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiComparison := preload("res://ui/components/ui_comparison.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")
const DriversView := preload("res://ui/screens/people/drivers_view.gd")
const DriverDetail := preload("res://ui/screens/people/driver_detail.gd")

const CHOOSE := "choose"
const COMPARE := "compare"
const VIEW := "view"
## Linhas de atributo entre uma repetição dos nomes e outra.
const ROWS_PER_TITLE := 8
## O que a comparação lê, além do que o painel já tem.
const QUERIES := {"drivers": ["people:drivers", {}], "free_drivers": ["market:list", {"kind": "driver"}], "bands": ["people:driver_bands", {}]}


## Onde a comparação está. Só códigos: os dados são relidos a cada passo.
class Flow extends RefCounted:
	var place := CHOOSE
	## Os dois lados, na ordem em que foram escolhidos; "" = falta escolher.
	var ids: Array[String] = ["", ""]
	## Lado que a escolha preenche, e se ela troca um dos dois já comparados.
	var side := 1
	var swapping := false
	var viewed := ""
	var message := ""
	var positions := {}

	func _init(first: String) -> void:
		ids[0] = first

	## Passo anterior; false se já é o primeiro.
	func back() -> bool:
		message = ""
		if place == CHOOSE and not swapping:
			return false
		if place == COMPARE:
			place = CHOOSE
			side = 1
		else:
			place = COMPARE
		swapping = false
		viewed = ""
		return true

	## Depois de reler: quem saiu do elenco e dos livres deixa a comparação, e ela volta à
	## escolha com o aviso. false = não ficou ninguém para comparar.
	func settle(everyone: Array) -> bool:
		var here := {"": true}
		for p: Dictionary in everyone:
			here[p["personId"]] = true
		if here.has(ids[0]) and here.has(ids[1]):
			return true
		if not here.has(ids[0]):
			ids[0] = ids[1] if here.has(ids[1]) else ""
		ids[1] = ""
		place = CHOOSE
		side = 1
		swapping = false
		viewed = ""
		message = Text.t("people.unavailable")
		return not ids[0].is_empty()


var lists: Array[UiTouchList] = []
var comparisons: Array[UiComparison] = []
var detail: DriverDetail = null
var _flow: Flow
var _names: CatalogNames
var _data: Dictionary


## `data`: QUERIES, `now` e, no detalhe, `viewed_history`.
func _init(flow: Flow, data: Dictionary, names: CatalogNames) -> void:
	_flow = flow
	_data = data
	_names = names
	add_theme_constant_override(&"separation", Tokens.SPACE_L)
	match flow.place:
		COMPARE:
			_show_comparison()
		VIEW:
			detail = DriverDetail.new(_find(flow.viewed), data["now"], names, {"history": data["viewed_history"]})
			detail.back_requested.connect(back_requested.emit)
			add_child(detail)
		_:
			_show_choice()


## Motivo de não poder comparar, ou "": é preciso haver dois pilotos à vista.
static func blocked_reason(data: Dictionary) -> String:
	return "" if data["drivers"].size() + data["free_drivers"].size() >= 2 else Text.t("people.compare_nobody")


## Depois de montada no painel: a posição de antes ou o começo, com o foco dentro.
func settle_position(keep: bool) -> void:
	var position: Dictionary = _flow.positions.get(_flow.place, {}) if keep else {}
	if position.is_empty():
		Common.scroll_to_top(self)
		Common.focus_first(self)
	elif _flow.place == COMPARE:
		(find_child(position["button"], true, false) as Variant).button.grab_focus()
		Common.restore_scroll(self, position["scroll"])
	elif not Common.restore_position(lists, position):
		Common.focus_first(self)


func _find(id: String) -> Dictionary:
	for p: Dictionary in _data["drivers"] + _data["free_drivers"]:
		if p["personId"] == id:
			return p
	return {}


# --- Escolha --------------------------------------------------------------------

func _show_choice() -> void:
	var fixed := _find(_flow.ids[1 - _flow.side])
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	var title := View.label_of(Text.t("people.compare_with") % View.person_name(fixed["name"]), ThemeFactory.LABEL_SECTION)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	heading.add_child(Common.button("Back", Text.t("people.back"), back_requested.emit))
	add_child(heading)
	if not _flow.message.is_empty():
		add_child(Common.badge("Message", UiBadge.Status.NEUTRAL, _flow.message))
	var id: String = fixed["personId"]
	var others := func(p: Dictionary) -> bool: return p["personId"] != id
	_add_choices("InTeam", Text.t("people.in_team"), _data["drivers"].filter(others).map(func(p: Dictionary) -> Dictionary:
		return {"id": p["personId"], "title": View.person_name(p["name"]), "details": [Common.role_text(p["role"]), Text.t("people.age") % p["age"]]}))
	_add_choices("Free", Text.t("people.free_drivers"), DriversView.by_band(_data["free_drivers"], _data["bands"]).filter(others).map(func(p: Dictionary) -> Dictionary:
		return {"id": p["personId"], "title": View.person_name(p["name"]), "details": [DriverDetail.band_text(p["band"], _names), Text.t("people.age") % p["age"]]}))


func _add_choices(node_name: String, title: String, items: Array) -> void:
	var card := View.card_of(node_name, title, [Text.t("people.compare_none")] if items.is_empty() else [])
	if not items.is_empty():
		var list := UiTouchList.new()
		list.set_items(items)
		list.item_activated.connect(_on_chosen)
		lists.append(list)
		card.content.add_child(list)
	add_child(card)


func _on_chosen(id: String) -> void:
	_flow.positions[CHOOSE] = Common.position_of(lists, id)
	_flow.ids[_flow.side] = id
	_flow.message = ""
	_flow.swapping = false
	_flow.place = COMPARE
	moved.emit(false)


# --- Comparação -----------------------------------------------------------------

func _show_comparison() -> void:
	var pair: Array = _flow.ids.map(_find)
	var titles: Array = pair.map(func(p: Dictionary) -> String: return View.person_name(p["name"]))
	var heading := View.card_of("Pair", Text.t("people.comparison"), [Text.t("people.compare_note"), Text.t("people.estimate_note")])
	heading.header_actions.add_child(Common.button("Back", Text.t("people.back"), back_requested.emit))
	add_child(heading)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	for side in pair.size():
		top.add_child(_side_box(side, titles[side]))
	heading.content.add_child(top)
	_add_table("Situation", Text.t("people.situation"), titles, [
			_row(Text.t("people.row_age"), pair, func(p: Dictionary) -> String: return Text.t("people.age") % p["age"]),
			_row(Text.t("people.row_role"), pair, func(p: Dictionary) -> String: return Common.role_text(p["role"]) if _is_hired(p) else Text.t("people.is_free")),
			_row(Text.t("people.row_band"), pair, func(p: Dictionary) -> String: return _names.name_of(p["band"])),
			_row(Text.t("people.row_end"), pair, func(p: Dictionary) -> String: return Common.end_text(p["endSeason"]) if _is_hired(p) else Text.t("people.no_contract"))])
	var money: Array = []
	for line: Array in [["people.row_salary", "monthlyCents"], ["people.row_titular", "titularMonthlyCents"], ["people.row_reserve", "reserveMonthlyCents"]]:
		if pair.any(func(p: Dictionary) -> bool: return p.has(line[1])):
			money.append(_row(Text.t(line[0]), pair, func(p: Dictionary) -> String: return Text.currency(p[line[1]]) if p.has(line[1]) else CatalogNames.NO_NAME))
	_add_table("Salaries", Text.t("people.money"), titles, money)
	var rows: Array = []
	for i in pair[0]["attributes"].size():
		rows.append(_row(_names.name_of(pair[0]["attributes"][i]["attributeId"]), pair, func(p: Dictionary) -> String:
			return Text.t("people.compare_value") % [p["attributes"][i]["value"], p["attributes"][i]["potential"]]))
	_add_table("Attributes", Text.t("people.driver_attributes"), titles, rows)


static func _is_hired(p: Dictionary) -> bool:
	return p.has("contractId")


static func _row(title: String, pair: Array, cell: Callable) -> Dictionary:
	return {"name": title, "values": pair.map(cell)}


## Os dois nomes antes da primeira linha e a cada oito: nenhuma coluna fica sem dono.
func _add_table(node_name: String, title: String, titles: Array, rows: Array) -> void:
	var card := View.card_of(node_name, title, [])
	var table := UiComparison.new()
	table.set_data(titles, rows, range(0, rows.size(), ROWS_PER_TITLE))
	comparisons.append(table)
	card.content.add_child(table)
	add_child(card)


func _side_box(side: int, title: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	box.add_child(View.label_of(title, ThemeFactory.LABEL_BODY))
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override(&"h_separation", Tokens.SPACE_S)
	actions.add_theme_constant_override(&"v_separation", Tokens.SPACE_S)
	for action: Array in [["See%d" % side, "people.see", _on_see], ["Swap%d" % side, "people.swap", _on_swap]]:
		var b := Common.button(action[0], Text.t(action[1]), action[2].bind(side))
		b.accessible_name = "%s, %s" % [b.text, title]
		actions.add_child(b)
	box.add_child(actions)
	return box


func _on_see(side: int) -> void:
	_keep("See%d" % side)
	_flow.viewed = _flow.ids[side]
	_flow.place = VIEW
	moved.emit(false)


func _on_swap(side: int) -> void:
	_keep("Swap%d" % side)
	_flow.side = side
	_flow.swapping = true
	_flow.place = CHOOSE
	moved.emit(false)


func _keep(button_name: String) -> void:
	var scroll := Common.scroll_of(self)
	_flow.positions[COMPARE] = {"button": button_name, "scroll": 0 if scroll == null else scroll.scroll_vertical}
