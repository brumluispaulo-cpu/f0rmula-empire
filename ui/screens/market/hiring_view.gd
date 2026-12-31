extends VBoxContainer
## Contratações: as sete funções e, dentro de uma, os funcionários livres (DEV-028A §4.3);
## e os pilotos livres, com vagas e filtro por faixa salarial (DEV-028B §4.4). Só
## apresenta: conta linhas e toma o menor pedido; não soma dinheiro.

signal function_opened(function_id: String)
signal person_opened(person_id: String)
signal back_requested
signal rivals_requested
## "" = todas as faixas.
signal band_selected(band: String)
signal shortcut(area: String, tab: String, item_id: String)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiContentState := preload("res://ui/components/ui_content_state.gd")
const SectionPicker := preload("res://ui/components/ui_section_picker.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")
const DriversView := preload("res://ui/screens/people/drivers_view.gd")
const RivalView := preload("res://ui/screens/market/rival_view.gd")

const COMPANY := "company"
const FACILITIES := "facilities"
const RIVALS := "rivals"

var list: UiTouchList = null
## Linha das equipes da categoria, no fim das funções.
var rivals_link: UiTouchList = null
## Filtro de faixa dos pilotos.
var bands: SectionPicker = null
var _names: CatalogNames


func _init(names: CatalogNames) -> void:
	_names = names
	add_theme_constant_override(&"separation", Tokens.SPACE_L)


## `capacity`: grupos de `people:capacity`; `free`: `market:list`; `category_id`: a da equipe.
func show_functions(capacity: Array, free: Array, category_id: String) -> void:
	var items: Array = []
	for group: Dictionary in capacity:
		for id: String in group["functionIds"]:
			var asking: Array = people_of(free, id).map(func(p: Dictionary) -> int: return p["askingMonthlyCents"])
			var details: Array = [Text.t("market.free_none")]
			if not asking.is_empty():
				details = [Text.t("market.free_one") if asking.size() == 1 else Text.t("market.free_many") % asking.size(),
						Text.t("market.from") % Text.currency(asking.min())]
			var places: int = group["free"]
			items.append({"id": id, "title": _names.name_of(id), "details": details, "status": {"kind": UiBadge.Status.NEUTRAL if places > 0
					else UiBadge.Status.UNAVAILABLE, "text": places_text(places)}})
	list = UiTouchList.new()
	list.set_items(items)
	list.item_activated.connect(function_opened.emit)
	add_child(list)
	rivals_link = UiTouchList.new()
	rivals_link.name = "RivalsLink"
	rivals_link.set_items([{"id": RIVALS, "title": RivalView.title_of(category_id, _names), "details": [Text.t("market.rivals_see")]}])
	rivals_link.item_activated.connect(func(_id: String) -> void: rivals_requested.emit())
	add_child(rivals_link)


## `roster`: `people:roster`; `all_bands`: `people:driver_bands`; `band`: a do filtro.
func show_drivers(roster: Array, free: Array, all_bands: Array, band: String) -> void:
	add_theme_constant_override(&"separation", Tokens.SPACE_S)
	var seats := {}
	var hired := 0
	for r: Dictionary in roster:
		seats[r["role"]] = r["free"]
		hired += r["occupied"]
	add_child(View.label_of(Text.t("market.driver_places") % [seats["titular"], seats["reserve"]], ThemeFactory.LABEL_BODY))
	bands = SectionPicker.new()
	bands.name = "Bands"
	bands.accessibility_name = Text.t("market.band_filter")
	bands.set_items([{"id": "", "label": Text.t("market.band_all")}] + all_bands.map(func(b: Dictionary) -> Dictionary:
		return {"id": b["bandId"], "label": _names.name_of(b["bandId"])}))
	bands.select(band)
	bands.section_selected.connect(band_selected.emit)
	add_child(bands)
	var shown := DriversView.by_band(free, all_bands, band)
	if shown.is_empty():
		var state := UiContentState.new()
		state.message = Text.t("market.drivers_not_born" if free.is_empty() and hired == 0 else "market.nobody_in_band")
		add_child(state)
		return
	list = UiTouchList.new()
	list.set_items(shown.map(func(p: Dictionary) -> Dictionary:
		return _with_offer({"id": p["personId"], "title": View.person_name(p["name"]), "details": [Text.t("people.age") % p["age"],
				Text.t("market.asks_as_titular") % Text.currency(p["titularMonthlyCents"])]}, p)))
	list.item_activated.connect(person_opened.emit)
	add_child(list)


## `version_of`: (área, aba) -> versão em que o destino abre, "" se já está aberto.
func show_people(function_id: String, capacity: Array, free: Array, version_of: Callable) -> void:
	var group := group_of(capacity, function_id)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	var title := View.label_of(_names.name_of(function_id), ThemeFactory.LABEL_SECTION)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	heading.add_child(Common.button("Back", Text.t("people.back"), back_requested.emit))
	add_child(heading)
	add_child(View.label_of(_vacancies_text(group, function_id), ThemeFactory.LABEL_BODY))
	if group["free"] == 0:
		add_child(_facility_link(group["groupId"], version_of.call(COMPANY, FACILITIES)))
	var people := people_of(free, function_id)
	if people.is_empty():
		var state := UiContentState.new()
		state.message = Text.t("market.nobody")
		add_child(state)
		return
	list = UiTouchList.new()
	list.set_items(people.map(_person_item))
	list.item_activated.connect(person_opened.emit)
	add_child(list)


## Os livres da função, por faixa e depois na ordem recebida, que é a do código.
static func people_of(free: Array, function_id: String) -> Array:
	var out: Array = []
	var mine := free.filter(func(p: Dictionary) -> bool: return p["functionId"] == function_id)
	var bands := {}
	for p: Dictionary in mine:
		bands[p["band"]] = true
	var order := bands.keys()
	order.sort()
	for band: int in order:
		out.append_array(mine.filter(func(p: Dictionary) -> bool: return p["band"] == band))
	return out


static func group_of(capacity: Array, function_id: String) -> Dictionary:
	return capacity.filter(func(g: Dictionary) -> bool: return g["functionIds"].has(function_id))[0]


static func places_text(count: int) -> String:
	if count == 0:
		return Text.t("market.places_none")
	return Text.t("market.places_one") if count == 1 else Text.t("market.places_many") % count


func _vacancies_text(group: Dictionary, function_id: String) -> String:
	if group["capacity"] == 0:
		return "%s. %s" % [Text.t("people.vacancies_none"), Text.t("people.vacancies_why")]
	var text := Text.t("market.places_of") % [group["free"], group["capacity"]]
	var others: Array = group["functionIds"].filter(func(id: String) -> bool: return id != function_id)
	return text if others.is_empty() else "%s, %s" % [text, Text.t("market.places_shared") % ", ".join(others.map(_names.name_of))]


## Quem oferece a vaga. Os centros de pesquisa são vários: o atalho leva ao começo da aba.
func _facility_link(group_id: String, version: String) -> UiTouchList:
	var link := UiTouchList.new()
	link.name = "FacilityLink"
	link.set_items([{"id": "" if group_id == Common.RESEARCH else group_id, "title": Text.t("market.offered_by") % Common.group_name(group_id, _names),
			"details": [Text.t("market.see_facilities") if version.is_empty() else Text.t("home.available_in") % version]}])
	link.item_activated.connect(func(id: String) -> void: shortcut.emit(COMPANY, FACILITIES, id))
	link.rows()[0].disabled = not version.is_empty()
	link.rows()[0].focus_mode = Control.FOCUS_ALL if version.is_empty() else Control.FOCUS_NONE
	return link


func _person_item(p: Dictionary) -> Dictionary:
	return _with_offer({"id": p["personId"], "title": View.person_name(p["name"]), "details": [Text.t("people.band_%d" % p["band"]),
			Text.t("market.asks") % Text.currency(p["askingMonthlyCents"])]}, p)


static func _with_offer(item: Dictionary, p: Dictionary) -> Dictionary:
	if p["offerPending"]:
		item["status"] = {"kind": UiBadge.Status.NEUTRAL, "text": Text.t("market.offer_sent")}
	return item
