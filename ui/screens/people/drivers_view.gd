extends VBoxContainer
## Seções da aba Pessoas / Pilotos (DEV-028B §4.2): Elenco, com vagas, folha, titulares,
## reservas e as vagas abertas, e Histórico. Só apresenta o que o painel leu.

signal person_opened(person_id: String)
signal market_requested

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const CardGrid := preload("res://ui/layout/ui_card_grid.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiContentState := preload("res://ui/components/ui_content_state.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")

## Linha de vaga: não é pessoa, e o toque leva ao Mercado.
const VACANCY := "vacancy:"

## Uma lista por papel, titulares antes.
var lists: Array[UiTouchList] = []
var _names: CatalogNames


func _init(names: CatalogNames) -> void:
	_names = names
	add_theme_constant_override(&"separation", Tokens.SPACE_L)


## `data`: now, payroll, roster e drivers, como as consultas os devolvem.
func show_roster(data: Dictionary) -> void:
	if data["drivers"].is_empty():
		add_child(_empty_state())
	var grid := CardGrid.new()
	grid.add_child(View.card_of("SeatsCard", Text.t("people.vacancies"), data["roster"].map(func(r: Dictionary) -> String:
		return Text.t("people.seats_" + r["role"]) % [r["occupied"], r["capacity"]])))
	var payroll := View.card_of("DriverPayrollCard", Text.t("people.driver_payroll"), [Text.t("people.driver_outside_cap")])
	payroll.value_text = Text.t("people.per_month") % Text.currency(data["payroll"]["byKind"]["salary_driver"])
	grid.add_child(payroll)
	add_child(grid)
	for seats: Dictionary in data["roster"]:
		add_child(_role_card(seats, data))


func show_history(rows: Array) -> void:
	add_child(Common.history_card(rows, Text.t("people.history"), _names, true))


## Livres por faixa, da menor para a maior, e depois na ordem recebida, que é a do código
## (§4.4): quem volta ao mercado volta à faixa dele, e não ao fim. `bands`: resposta de
## `people:driver_bands`; `only`: uma faixa, ou "" para todas.
static func by_band(free: Array, bands: Array, only: String = "") -> Array:
	var out: Array = []
	for band: Dictionary in bands:
		if only in ["", band["bandId"]]:
			out.append_array(free.filter(func(p: Dictionary) -> bool: return p["band"] == band["bandId"]))
	return out


func _role_card(seats: Dictionary, data: Dictionary) -> UiCard:
	var role: String = seats["role"]
	var items: Array = data["drivers"].filter(func(p: Dictionary) -> bool: return p["role"] == role).map(func(p: Dictionary) -> Dictionary:
		return {"id": p["personId"], "title": View.person_name(p["name"]), "details": [Text.t("people.age") % p["age"],
				Text.t("people.per_month") % Text.currency(p["monthlyCents"])], "status": Common.contract_status(p["endSeason"], data["now"])})
	for i in seats["free"]:
		items.append({"id": "%s%s:%d" % [VACANCY, role, i], "title": Text.t("people.open_" + role), "details": [Text.t("people.go_to_market")]})
	var list := UiTouchList.new()
	list.set_items(items)
	list.item_activated.connect(_on_row)
	lists.append(list)
	var card := View.card_of("Role_" + role, Text.t("people.group_" + role), [])
	card.content.add_child(list)
	return card


func _on_row(id: String) -> void:
	if id.begins_with(VACANCY):
		market_requested.emit()
	else:
		person_opened.emit(id)


func _empty_state() -> UiContentState:
	var state := UiContentState.new()
	state.name = "Empty"
	state.kind = UiContentState.Kind.EMPTY
	state.message = Text.t("people.drivers_empty")
	state.action_text = Text.t("people.go_to_market")
	state.action_requested.connect(market_requested.emit)
	return state
