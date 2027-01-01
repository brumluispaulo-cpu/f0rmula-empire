extends VBoxContainer
## Empresa / Instalações (DEV-027B §4.3): as 14 em dois grupos e o detalhe, com obra,
## próximo nível e venda. Custos, prazos, valores e motivos vêm de `facilities:overview`.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const SeasonNotice := preload("res://core/application/time/season_notice.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Parts := preload("res://ui/screens/company/movements_view.gd")

const QUERIES := {"now": ["calendar:now"], "rows": ["facilities:overview"], "staff": ["people:capacity"], "academy": ["academy:capacity"],
		"late": ["economy:delinquency"]}
const BUILD := "facilities:order_build"
const UPGRADE := "facilities:order_upgrade"
const SELL := "facilities:sell_level"
const CANCEL := "facilities:cancel_work"
## Sem efeito nesta versão (O-04): só preparam a 0.3.0.
const NO_EFFECT: Array[String] = ["facility:warehouse", "facility:wind_tunnel", "facility:supercomputer"]
## Os centros de pesquisa dividem as vagas de engenheiro num grupo só.
const RESEARCH := "facility:research_"
const RESEARCH_GROUP := "research_centers"
const OCCUPIED := "capacity_occupied"
## Quem recusou a venda por vaga ocupada -> onde liberar (§4.3).
const RELEASE := {"people": ["people", "staff", ""], "academy": ["people", "academy", "funded"]}
const PLACES: Array[String] = ["staff", "engineers", "fundedYouths"]
const PLACE_WORK := "work"
const PLACE_SALE := "sale"
const PLACE_LIST := "list"

var ask: Callable
var act: Callable
## (área, aba, item) -> void.
var go: Callable
## (área, aba) -> versão em que abre, "" se já está aberta.
var version_of: Callable
var _notice: Dictionary = {}
var _names: CatalogNames
var _data: Dictionary = {}
var _open := ""  # facilityId no detalhe
var _wanted := ""  # item pedido enquanto a leitura falhava
var _position: Array = []
var _lists: Array[UiTouchList] = []


func setup(ask_query: Callable, act_on: Callable, shortcut: Callable, names: CatalogNames) -> void:
	ask = ask_query
	act = act_on
	go = shortcut
	_names = names
	add_theme_constant_override(&"separation", Tokens.SPACE_M)


func reload() -> void:
	_data = Parts.read_all(ask, QUERIES)
	if not _data.is_empty() and not _wanted.is_empty():
		open_item(_wanted)
	else:
		_render()


func restart() -> void:
	_open = ""
	_wanted = ""
	_notice = {}


func set_notice(result: Dictionary) -> void:
	_notice = result


## `facilityId` abre o detalhe, com ou sem obra; "" é o começo da lista.
func open_item(item_id: String) -> bool:
	restart()
	_position = []
	if _data.is_empty():
		_wanted = item_id
		return true
	var known: bool = item_id.is_empty() or _data["rows"].any(func(r: Dictionary) -> bool: return r["facilityId"] == item_id)
	if known:
		_open = item_id
	else:
		_notice = {"place": PLACE_LIST, "ok": false, "text": Text.t("company.item_gone")}
	_render()
	return known


func handle_back() -> bool:
	if _open.is_empty() or _data.is_empty():
		return false
	restart()
	_render()
	for i in mini(_lists.size(), _position.size()):
		if _position[i]["focus"] != "":
			_lists[i].restore_position(_position[i])
			return true
	Parts.enter(self)
	return true


func _render() -> void:
	Parts.clear(self)
	_lists.clear()
	if _data.is_empty():
		add_child(Parts.error_of("company.subject_facilities", reload))
		return
	for row: Dictionary in _data["rows"]:
		if row["facilityId"] == _open:
			_render_detail(row)
			return
	Parts.add_note(self, _notice, PLACE_LIST)
	for owned in [true, false]:
		var rows: Array = _data["rows"].filter(func(r: Dictionary) -> bool: return (r["level"] > 0) == owned)
		if rows.is_empty():
			continue
		add_child(View.label_of(Text.t("company.group_owned" if owned else "company.group_to_build"), ThemeFactory.LABEL_SECTION))
		var list := UiTouchList.new()
		list.name = "Owned" if owned else "ToBuild"
		list.set_items(rows.map(_list_item))
		list.item_activated.connect(_open_facility)
		add_child(list)
		_lists.append(list)


func _open_facility(id: String) -> void:
	_position = _lists.map(func(list: UiTouchList) -> Dictionary: return list.position_state())
	_open = id
	_notice = {}
	_render()
	Parts.enter(self)


func _list_item(row: Dictionary) -> Dictionary:
	var line := ""
	if row["level"] > 0:
		line = Text.t("company.level_and_upkeep") % [row["level"], row["maxLevel"], Text.currency(row["monthlyMaintenanceCents"])]
	elif row["next"] != null:
		line = Text.t("company.cost_and_days") % [Text.currency(row["next"]["costCents"]), row["next"]["buildDays"]]
	else:
		line = Text.t("company.being_built")
	var item := {"id": row["facilityId"], "title": _names.name_of(row["facilityId"]), "details": [line] + _version_note(row)}
	if row["work"] != null:
		item["status"] = {"kind": UiBadge.Status.NEUTRAL, "text": Text.t("company.work_until") % _date(row["work"]["completesAt"])}
	elif row["level"] == row["maxLevel"]:
		item["status"] = {"kind": UiBadge.Status.POSITIVE, "text": Text.t("company.max_level")}
	return item


## O que a instalação ainda não faz nesta versão (O-04).
static func _version_note(row: Dictionary) -> Array:
	if NO_EFFECT.has(row["facilityId"]):
		return [Text.t("company.no_effect_yet")]
	return [Text.t("company.research_yet")] if _is_research(row) else []


static func _is_research(row: Dictionary) -> bool:
	return (row["facilityId"] as String).begins_with(RESEARCH)


# --- Detalhe -------------------------------------------------------------------

func _render_detail(row: Dictionary) -> void:
	add_child(_situation_card(row))
	if row["work"] != null:
		add_child(_work_card(row))
	else:
		add_child(_next_card(row))
	if row["instanceId"] != null:
		add_child(_sale_card(row))
	else:
		Parts.add_note(self, _notice, PLACE_SALE)  # vendeu o último nível


func _situation_card(row: Dictionary) -> UiCard:
	var lines: Array = [Text.t("company.not_owned")]
	if row["level"] > 0:
		lines = [Text.t("company.level_of") % [row["level"], row["maxLevel"]], Text.t("company.upkeep") % Text.currency(row["monthlyMaintenanceCents"])]
	for place in PLACES:
		if row["capacity"][place] > 0:
			lines.append(Text.t("company.places_" + place) % row["capacity"][place])
	return View.card_of("SituationCard", _names.name_of(row["facilityId"]), lines + _usage(row))


## Vagas em uso: `people:capacity` por instalação, ou pelo grupo dos centros de
## pesquisa, e os jovens financiados no centro de treinamento.
func _usage(row: Dictionary) -> Array:
	var lines: Array = []
	var group: String = RESEARCH_GROUP if _is_research(row) else row["facilityId"]
	for g: Dictionary in _data["staff"]:
		if g["groupId"] == group and g["capacity"] > 0:
			lines.append(Text.t("company.used_research" if group == RESEARCH_GROUP else "company.used_staff") % [g["occupied"], g["capacity"]])
	if row["capacity"]["fundedYouths"] > 0:
		lines.append(Text.t("company.used_youths") % [_data["academy"]["occupied"], _data["academy"]["capacity"]])
	return lines


func _work_card(row: Dictionary) -> UiCard:
	var work: Dictionary = row["work"]
	var card := View.card_of("WorkCard", Text.t("company.work"), [Text.t("company.work_target") % work["targetLevel"],
			Text.t("company.ends_on") % _date(work["completesAt"])])
	if row["level"] > 0:
		_line(card, Text.t("company.work_keeps"))
	_line(card, Text.t("company.cancel_returns") % Text.currency(work["cancelRefundCents"]))
	Parts.add_note(card.content, _notice, PLACE_WORK)
	card.content.add_child(Parts.button_of("CancelWork", Text.t("company.cancel_work"), _ask_cancel.bind(row), _ended_reason(), UiButton.Variant.CRITICAL))
	return card


func _next_card(row: Dictionary) -> UiCard:
	var building: bool = row["level"] == 0
	var next: Variant = row["next"]
	var card := View.card_of("NextCard", Text.t("company.build" if building else "company.next_level"), [])
	if next == null:
		_line(card, Reason.text(row["nextReason"]))
		Parts.add_note(card.content, _notice, PLACE_WORK)
		return card
	for text: String in [Text.t("company.cost") % Text.currency(next["costCents"]), Text.t("company.takes") % [View.days_text(next["buildDays"]), _date(next["completesAt"])],
			Text.t("company.upkeep_after_work") % Text.currency(next["monthlyMaintenanceCents"])] + _changes(row["capacity"], next["capacity"]) + _version_note(row):
		_line(card, text)
	Parts.add_note(card.content, _notice, PLACE_WORK)
	var reason := _ended_reason()
	if reason.is_empty() and row["nextReason"] != null:
		reason = Reason.text(row["nextReason"])
		if row["missingCents"] > 0:
			reason += " " + Text.t("company.missing") % Text.currency(row["missingCents"])
	card.content.add_child(Parts.button_of("OrderWork", _order_text(row), _ask_order.bind(row), reason, UiButton.Variant.PRIMARY))
	return card


func _sale_card(row: Dictionary) -> UiCard:
	var last: bool = row["level"] == 1
	var card := View.card_of("SaleCard", Text.t("company.sell_facility" if last else "company.sell_level"), [])
	var sale: Variant = row["sale"]
	if sale != null:
		for text: String in [Text.t("company.sale_value") % Text.currency(sale["valueCents"]), Text.t("company.sale_removes") if last else Text.t("company.sale_level") % sale["levelAfter"],
				Text.t("company.upkeep_after_sale") % Text.currency(sale["monthlyMaintenanceCents"])] + _changes(row["capacity"], sale["capacity"]):
			_line(card, text)
	if Parts.add_note(card.content, _notice, PLACE_SALE) and _notice.get("reason") == OCCUPIED:
		_add_release(card, _notice["field"])  # a recusa fica no lugar do botão
		return card
	var reason := _ended_reason()
	if reason.is_empty() and sale == null:
		reason = Reason.text(row["saleReason"])
	card.content.add_child(Parts.button_of("SellLevel", Text.t("company.sell_for") % Text.currency(sale["valueCents"]) if sale != null else card.title,
			_ask_sell.bind(row), reason))
	return card


## Funcionários e academia recusam com o mesmo motivo; o campo diz quem foi.
func _add_release(card: UiCard, field: String) -> void:
	if not RELEASE.has(field):
		return
	var target: Array = RELEASE[field]
	var version: String = version_of.call(target[0], target[1])
	var list := UiTouchList.new()
	list.name = "Release"
	list.set_items([{"id": field, "title": Text.t("company.release_" + field), "details": [] if version.is_empty() else [Text.t("home.available_in") % version]}])
	list.rows()[0].disabled = not version.is_empty()
	list.rows()[0].focus_mode = Control.FOCUS_ALL if version.is_empty() else Control.FOCUS_NONE
	list.item_activated.connect(func(_id: String) -> void: go.call(target[0], target[1], target[2]))
	card.content.add_child(list)


# --- Pedidos -------------------------------------------------------------------

## Só pergunta se a obra passa do fim da temporada (T-08).
func _ask_order(row: Dictionary) -> void:
	var building: bool = row["level"] == 0
	var ends := _date(row["next"]["completesAt"])
	var texts := {}
	if SeasonNotice.passes_end(row["next"]["completesAt"], _data["now"]["instant"]):
		texts = {"title": Text.t("company.build_title" if building else "company.upgrade_title") % _names.name_of(row["facilityId"]),
				"message": Text.t("calendar.passes_end") % ends, "confirm": _order_text(row)}
	act.call({"place": PLACE_WORK, "type": BUILD if building else UPGRADE, "texts": texts, "done": Text.t("company.work_started") % ends,
			"payload": {"facilityId": row["facilityId"]} if building else {"instanceId": row["instanceId"]}})


func _ask_cancel(row: Dictionary) -> void:
	var work: Dictionary = row["work"]
	var refund := Text.currency(work["cancelRefundCents"])
	act.call({"place": PLACE_WORK, "type": CANCEL, "payload": {"workId": work["id"]}, "done": Text.t("company.work_cancelled") % refund,
			"texts": {"title": Text.t("company.cancel_title") % _names.name_of(row["facilityId"]), "confirm": Text.t("company.cancel_confirm") % refund,
			"message": "\n".join([Text.t("company.cancel_values") % [refund, Text.currency(work["costCents"] - work["cancelRefundCents"])],
					Text.t("company.level_stays" if row["level"] > 0 else "company.not_built_stays")] + Parts.overdue_warning(_data["late"]))}})


func _ask_sell(row: Dictionary) -> void:
	var sale: Dictionary = row["sale"]
	var value := Text.currency(sale["valueCents"])
	var last: bool = row["level"] == 1
	act.call({"place": PLACE_SALE, "type": SELL, "payload": {"instanceId": row["instanceId"]}, "done": Text.t("company.sold") % value,
			"texts": {"title": Text.t("company.sell_facility_title" if last else "company.sell_title") % _names.name_of(row["facilityId"]), "confirm": Text.t("company.sell_for") % value,
			"message": "\n".join([Text.t("company.sale_value") % value, Text.t("company.sale_removes") if last else Text.t("company.sale_level") % sale["levelAfter"]]
					+ _changes(row["capacity"], sale["capacity"]) + [Text.t("company.sale_final")] + Parts.overdue_warning(_data["late"]))}})


# --- Textos --------------------------------------------------------------------

func _order_text(row: Dictionary) -> String:
	return Text.t("company.build_for" if row["level"] == 0 else "company.upgrade_for") % Text.currency(row["next"]["costCents"])


## Só as vagas que mudam entre um nível e outro.
static func _changes(from: Dictionary, to: Dictionary) -> Array:
	return PLACES.filter(func(place: String) -> bool: return from[place] != to[place]).map(func(place: String) -> String:
		return Text.t("company.change_" + place) % [from[place], to[place]])


func _ended_reason() -> String:
	return "" if _data["late"]["endedAt"] == null else Reason.text("career_ended")


func _line(card: UiCard, text: String) -> void:
	card.content.add_child(View.label_of(text, ThemeFactory.LABEL_BODY))


func _date(date: Dictionary) -> String:
	return Parts.date_text(date, _data["now"]["instant"])
