extends VBoxContainer
## Seções da área Pessoas / Funcionários (DEV-028A §4.2): Quadro, com folha, vagas e as
## pessoas por departamento, e Histórico. Só apresenta o que o painel leu.
## As funções estáticas do fim são comuns às áreas Pessoas e Mercado.

signal person_opened(person_id: String)
signal market_requested

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const CardGrid := preload("res://ui/layout/ui_card_grid.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiContentState := preload("res://ui/components/ui_content_state.gd")
const SectionPicker := preload("res://ui/components/ui_section_picker.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const Query := preload("res://core/contracts/query.gd")
const Result := preload("res://core/contracts/result.gd")
const PendingItems := preload("res://core/application/notices/pending_items.gd")
const SeasonNotice := preload("res://core/application/time/season_notice.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")

## Grupo de vagas que soma vários centros: não é item de catálogo.
const RESEARCH := "research_centers"
const HIRED := "hired"

## Uma lista tocável por departamento com gente, na ordem da tela.
var lists: Array[UiTouchList] = []
var _names: CatalogNames


func _init(names: CatalogNames) -> void:
	_names = names
	add_theme_constant_override(&"separation", Tokens.SPACE_L)


## `data`: now, payroll, capacity e staff, como as consultas os devolvem.
func show_roster(data: Dictionary) -> void:
	var payroll: Dictionary = data["payroll"]
	var employed: Array = data["staff"].filter(func(d: Dictionary) -> bool: return not d["staff"].is_empty())
	if employed.is_empty():
		add_child(_empty_state())
	var grid := CardGrid.new()
	grid.add_child(_payroll_card(payroll))
	grid.add_child(_vacancies_card(data["capacity"]))
	add_child(grid)
	var monthly := {}
	for row: Dictionary in payroll["departments"]:
		monthly[row["departmentId"]] = row["monthlyCents"]
	for department: Dictionary in employed:
		var count: int = department["staff"].size()
		var card := View.card_of("Department", "%s (%d)" % [_names.name_of(department["departmentId"]), count],
				[Text.t("people.department_payroll") % Text.currency(monthly[department["departmentId"]])])
		var list := UiTouchList.new()
		list.set_items(department["staff"].map(func(p: Dictionary) -> Dictionary: return _person_item(p, data["now"])))
		list.item_activated.connect(person_opened.emit)
		lists.append(list)
		card.content.add_child(list)
		add_child(card)


func show_history(rows: Array) -> void:
	add_child(history_card(rows, Text.t("people.history"), _names, true))


func _empty_state() -> UiContentState:
	var state := UiContentState.new()
	state.name = "Empty"
	state.kind = UiContentState.Kind.EMPTY
	state.message = Text.t("people.empty")
	state.action_text = Text.t("people.go_to_market")
	state.action_requested.connect(market_requested.emit)
	return state


func _payroll_card(payroll: Dictionary) -> UiCard:
	var kinds: Dictionary = payroll["byKind"]
	var card := View.card_of("PayrollCard", Text.t("people.payroll"), [Text.t("people.payroll_capped") % Text.currency(kinds["salary_capped"]),
			Text.t("people.payroll_other") % Text.currency(kinds["salary_other"])])
	card.value_text = Text.t("people.per_month") % Text.currency(payroll["staffMonthlyCents"])
	return card


func _vacancies_card(groups: Array) -> UiCard:
	var card := View.card_of("VacanciesCard", Text.t("people.vacancies"), [])
	for group: Dictionary in groups:
		var none: bool = group["capacity"] == 0
		var used := Text.t("people.vacancies_none") if none else Text.t("people.vacancies_used") % [group["occupied"], group["capacity"]]
		card.content.add_child(View.label_of("%s: %s" % [group_name(group["groupId"], _names), used], ThemeFactory.LABEL_BODY))
		var functions := ", ".join(group["functionIds"].map(_names.name_of))
		card.content.add_child(View.label_of("%s. %s" % [functions, Text.t("people.vacancies_why")] if none else functions, ThemeFactory.LABEL_AUX))
	return card


func _person_item(p: Dictionary, now: Dictionary) -> Dictionary:
	return {"id": p["personId"], "title": View.person_name(p["name"]),
			"details": [_names.name_of(p["functionId"]), Text.t("people.per_month") % Text.currency(p["monthlyCents"])],
			"status": contract_status(p["endSeason"], now)}


# --- Comuns a Pessoas e Mercado -------------------------------------------------

## O valor da consulta, ou null se ela falhou.
static func ask(session: RefCounted, type: String, params: Dictionary = {}) -> Variant:
	var q := Query.create(type, params)
	var r: Result = session.query(q.value) if q.is_ok else q
	return r.value if r.is_ok else null


## Uma resposta por chave de `queries` ({chave: [consulta, parâmetros]}); {} se alguma falhou.
static func read(session: RefCounted, queries: Dictionary) -> Dictionary:
	var out := {}
	for key: String in queries:
		var value: Variant = ask(session, queries[key][0], queries[key][1])
		if typeof(value) == TYPE_NIL:
			return {}
		out[key] = value
	return out


static func error_state(retry: Callable) -> UiContentState:
	var state := UiContentState.new()
	state.name = "ReadError"
	state.kind = UiContentState.Kind.ERROR
	state.title = Text.t("app.error")
	state.message = Text.t("reason.refresh_failed")
	state.action_text = Text.t("app.retry")
	state.action_requested.connect(retry)
	return state


static func badge(node_name: String, status: UiBadge.Status, text: String) -> UiBadge:
	var b := UiBadge.new()
	b.name = node_name
	b.status = status
	b.text = text
	return b


## Avisos do topo de uma lista: o recado da última ação e a situação da carreira.
static func add_notices(parent: Control, message: String, now: Dictionary, ended: bool) -> void:
	if not message.is_empty():
		parent.add_child(badge("Message", UiBadge.Status.NEUTRAL, message))
	if ended:
		parent.add_child(badge("Closed", UiBadge.Status.CRITICAL, Text.t("people.career_ended")))
	elif SeasonNotice.is_over(now):
		parent.add_child(badge("Closed", UiBadge.Status.NEUTRAL, Text.t("calendar.season_over")))


static func button(node_name: String, text: String, action: Callable, variant: UiButton.Variant = UiButton.Variant.SECONDARY) -> UiButton:
	var b := UiButton.new()
	b.name = node_name
	b.text = text
	b.variant = variant
	b.primary_target = variant != UiButton.Variant.SECONDARY
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.activated.connect(action)
	return b


static func notice_status(level: String) -> UiBadge.Status:
	return {"": UiBadge.Status.NEUTRAL, PendingItems.INFO: UiBadge.Status.WARNING}.get(level, UiBadge.Status.CRITICAL)


## Estado de uma linha de contrato: até quando vai ou, perto do fim, quantos dias faltam.
static func contract_status(end_season: int, now: Dictionary) -> Dictionary:
	var notice := PendingItems.contract_notice(now, end_season)
	return {"kind": notice_status(notice["level"]), "text": end_text(end_season) if notice["level"] == ""
			else Text.t("people.ends_in") % View.days_text(notice["days"])}


static func role_text(role: String) -> String:
	return Text.t("people.driver.role_" + role)


static func end_text(season: int) -> String:
	return Text.t("people.until") % season


static func seasons_text(count: int) -> String:
	return Text.t("people.season_one") if count == 1 else Text.t("people.season_many") % count


static func group_name(group_id: String, names: CatalogNames) -> String:
	return Text.t("people.research_centers") if group_id == RESEARCH else names.name_of(group_id)


## Contratações e rescisões, na ordem recebida, com a função ou o papel do piloto. `with_name`: a lista é de várias pessoas.
static func history_card(rows: Array, title: String, names: CatalogNames, with_name: bool) -> UiCard:
	var card := View.card_of("HistoryCard", title, [Text.t("people.history_empty")] if rows.is_empty() else [])
	for row: Dictionary in rows:
		var hired: bool = row["kind"] == HIRED
		var what := Text.t("people.staff.history_" + row["kind"])
		var details: Array = [Text.date_long(row["at"]), names.name_of(row["functionId"]) if row["role"] == "" else role_text(row["role"])]
		details.append(Text.t("people.per_month") % Text.currency(row["monthlyCents"]) if hired else Text.t("people.penalty") % Text.currency(row["penaltyCents"]))
		if hired:
			details.append(end_text(row["endSeason"]))
		card.content.add_child(View.label_of("%s: %s" % [what, View.person_name(row["name"])] if with_name else what, ThemeFactory.LABEL_BODY))
		card.content.add_child(View.label_of(View.SEPARATOR.join(details), ThemeFactory.LABEL_AUX))
	return card


## A seção aberta, se há seletor; senão, o primeiro botão que responde, na ordem da
## tela. Sem nenhum, o foco fica onde está.
static func focus_first(root: Control, picker: SectionPicker = null) -> void:
	if picker != null:
		for option in picker.options():
			if option.item_id == picker.selected():
				option.grab_focus()
		return
	var queue: Array[Node] = [root]
	while not queue.is_empty():
		var node: Node = queue.pop_front()
		if node is Button and (node as Button).focus_mode == Control.FOCUS_ALL and (node as Button).is_visible_in_tree():
			(node as Button).grab_focus()
			return
		var next := node.get_children()
		next.append_array(queue)
		queue = next


static func clear(parent: Control) -> void:
	for c in parent.get_children():
		parent.remove_child(c)
		c.queue_free()


static func scroll_of(node: Control) -> ScrollContainer:
	var parent := node.get_parent()
	while parent != null and not parent is ScrollContainer:
		parent = parent.get_parent()
	return parent as ScrollContainer


static func scroll_to_top(node: Control) -> void:
	var scroll := scroll_of(node)
	if scroll != null:
		scroll.scroll_vertical = 0


## Devolve a rolagem a uma vista recém-montada, até as alturas assentarem. Outra vista no
## lugar encerra.
static func restore_scroll(view: Control, value: int) -> void:
	for i in UiTouchList.SETTLE_FRAMES:
		await view.get_tree().process_frame
		if not is_instance_valid(view) or not view.is_inside_tree():
			return
		var scroll := scroll_of(view)
		if scroll != null:
			scroll.scroll_vertical = value


## Onde a tela estava ao tocar em `item_id`: serve a `restore_position`.
static func position_of(all: Array[UiTouchList], item_id: String) -> Dictionary:
	for i in all.size():
		for k in all[i].rows().size():
			if all[i].rows()[k].item_id == item_id:
				return {"scroll": all[i].position_state()["scroll"], "focus": item_id, "index": k, "list": i}
	return {}


## Volta à linha tocada; se ela saiu, à que ficou no lugar.
static func restore_position(all: Array[UiTouchList], position: Dictionary) -> bool:
	if position.is_empty() or all.is_empty():
		return false
	var target: UiTouchList = all[mini(position["list"], all.size() - 1)]
	for list in all:
		if list.rows().any(func(r: UiTouchList.Row) -> bool: return r.item_id == position["focus"]):
			target = list
	if target.rows().is_empty():
		return false
	target.restore_position(position)
	return true
