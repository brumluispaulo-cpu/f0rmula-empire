extends VBoxContainer
## Equipes rivais em Mercado (DEV-028A §4.7 e DEV-028B §4.7): a lista da categoria, o
## perfil curto e o piloto, só para leitura. Só o que `rivals:teams` e `rivals:team`
## trazem: nenhum valor em dinheiro, e do piloto só idade, papel e estimativas.

signal team_opened(team_id: String)
## `index`: posição na lista de pilotos. `rivals:team` não dá o código da pessoa.
signal driver_opened(index: String)
signal back_requested

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiContentState := preload("res://ui/components/ui_content_state.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const Preview := preload("res://ui/screens/team_creation/identity_preview.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")
const DriverDetail := preload("res://ui/screens/people/driver_detail.gd")

const STATUS := {"healthy": UiBadge.Status.POSITIVE, "attention": UiBadge.Status.WARNING, "crisis": UiBadge.Status.CRITICAL}
const SYMBOL_SIZE := Vector2(72, 72)

var list: UiTouchList = null
var _names: CatalogNames


func _init(names: CatalogNames) -> void:
	_names = names
	add_theme_constant_override(&"separation", Tokens.SPACE_L)


static func title_of(category_id: String, names: CatalogNames) -> String:
	return Text.t("market.rival_teams") % names.name_of(category_id)


func show_teams(category_id: String, teams: Array) -> void:
	add_child(_heading(title_of(category_id, _names)))
	if teams.is_empty():
		var state := UiContentState.new()
		state.message = Text.t("market.rivals_not_born")
		add_child(state)
		return
	_add_list(self, teams.map(func(r: Dictionary) -> Dictionary:
		return {"id": r["teamId"], "title": r["name"], "details": [_names.name_of(r["countryId"]), Text.t("market.rival_reputation") % Text.tenths(r["reputationTenths"])]}), team_opened.emit)


func show_team(team: Dictionary) -> void:
	add_child(_heading(team["name"]))
	var status := View.card_of("StatusCard", Text.t("market.rival_status"), [])
	if team["financialStatus"] == null:
		status.content.add_child(View.label_of(CatalogNames.NO_NAME, ThemeFactory.LABEL_BODY))
	else:
		var id: String = team["financialStatus"]
		status.content.add_child(Common.badge("Status", STATUS[id], Text.t("market.rival_" + id)))
		status.content.add_child(View.label_of(Text.t("market.rival_%s_note" % id), ThemeFactory.LABEL_BODY))
	add_child(status)
	add_child(_profile_card(team))
	var drivers := View.card_of("RivalDrivers", Text.t("market.drivers"), [])
	var rows: Array = team["drivers"]
	_add_list(drivers.content, range(rows.size()).map(func(i: int) -> Dictionary:
		return {"id": str(i), "title": View.person_name(rows[i]["name"]), "details": [Text.t("people.age") % rows[i]["age"], Common.role_text(rows[i]["role"])]}), driver_opened.emit)
	add_child(drivers)


func show_driver(driver: Dictionary, now: Dictionary) -> void:
	var detail := DriverDetail.new(driver, now, _names)
	detail.back_requested.connect(back_requested.emit)
	add_child(detail)


func _heading(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	var label := View.label_of(title, ThemeFactory.LABEL_SECTION)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(Common.button("Back", Text.t("people.back"), back_requested.emit))
	return row


func _profile_card(team: Dictionary) -> UiCard:
	var card := View.card_of("ProfileCard", Text.t("market.rival_profile"), [Text.catalog_name(team, "history"),
			Text.t("people.country") % _names.name_of(team["countryId"]), Text.t("market.rival_management") % _names.name_of(team["managementProfileId"]),
			Text.t("market.rival_reputation") % Text.tenths(team["reputationTenths"]), Text.t("home.symbol") % _names.name_of(team["symbolId"]),
			Text.t("home.colors") % [team["primaryColor"], team["secondaryColor"]]])
	var symbol := Preview.new(Preview.Mode.SYMBOL, SYMBOL_SIZE)
	symbol.name = "Symbol"
	# A consulta traz só o código; no catálogo, a geometria é o fim dele.
	symbol.key = str(team["symbolId"]).get_slice(":", 1)
	symbol.primary = Preview.color_or(team["primaryColor"], Tokens.MUTED_TEXT)
	symbol.secondary = Preview.color_or(team["secondaryColor"], Tokens.SURFACE_ELEVATED)
	symbol.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.content.add_child(symbol)
	return card


func _add_list(parent: Control, items: Array, open: Callable) -> void:
	list = UiTouchList.new()
	list.set_items(items)
	list.item_activated.connect(open)
	parent.add_child(list)
