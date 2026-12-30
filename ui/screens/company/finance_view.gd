extends VBoxContainer
## Empresa / Finanças (DEV-027B §4.2): o seletor de seção e o Resumo. Movimentações e
## Empréstimos têm vista própria e guardam a escolha do jogador enquanto a área existir.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const CardGrid := preload("res://ui/layout/ui_card_grid.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiSectionPicker := preload("res://ui/components/ui_section_picker.gd")
const UiSimpleChart := preload("res://ui/components/ui_simple_chart.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const PendingItems := preload("res://core/application/notices/pending_items.gd")
const Result := preload("res://core/contracts/result.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const LoansView := preload("res://ui/screens/company/loans_view.gd")
const Parts := preload("res://ui/screens/company/movements_view.gd")

const SUMMARY := "summary"
const MOVEMENTS := "movements"
const LOANS := "loans"
const SECTIONS: Array[String] = [SUMMARY, MOVEMENTS, LOANS]
const QUERIES := {"now": ["calendar:now"], "late": ["economy:delinquency"], "balance": ["economy:balance"], "cap": ["economy:cap"],
		"obligations": ["economy:obligations"]}
## Só com conta vencida: o que pode trazer dinheiro agora.
const HELP_QUERIES := {"offers": ["commercial:offers"], "limit": ["economy:debt_limit"], "facilities": ["facilities:overview"]}
const MAX_DUE_DATES := 3

var ask: Callable
## (área, aba, item) -> void.
var go: Callable
var section: String:
	get:
		return _memory.get("section", SUMMARY)
	set(value):
		_memory["section"] = value
var movements := Parts.new()
var loans := LoansView.new()
var notice: Dictionary = {}
var _names: CatalogNames
var _data: Dictionary = {}
var _memory: Dictionary = {}  # seção e mês, de uma visita à outra
var _all_due := false
var _picker := UiSectionPicker.new()
var _summary := Parts.column()


func setup(ask_query: Callable, act: Callable, shortcut: Callable, names: CatalogNames) -> void:
	ask = ask_query
	go = shortcut
	_names = names
	movements.ask = ask_query
	loans.ask = ask_query
	loans.act = act
	add_theme_constant_override(&"separation", Tokens.SPACE_M)
	_picker.name = "SectionPicker"
	_picker.section_selected.connect(open_section)
	add_child(_picker)
	for view: Control in [_summary, movements, loans]:
		add_child(view)


func remember_in(memory: Dictionary) -> void:
	_memory = memory
	movements.memory = memory


func reload() -> void:
	_picker.set_items(SECTIONS.map(func(id: String) -> Dictionary: return {"id": id, "label": Text.t("company.section_" + id)}))
	_picker.select(section)
	_show()


func open_section(id: String) -> void:
	section = id
	restart()
	_picker.select(id)
	_show()


## Sem detalhe nem aviso, na seção em que está.
func restart() -> void:
	_all_due = false
	notice = {}
	loans.close_detail()


## Finanças não tem itens: o atalho leva sempre ao Resumo.
func open_item(item_id: String) -> bool:
	section = SUMMARY
	restart()
	if not item_id.is_empty():
		notice = {"place": SUMMARY, "ok": false, "text": Text.t("company.item_gone")}
	_picker.select(section)
	_show()
	return item_id.is_empty()


func handle_back() -> bool:
	if section == LOANS:
		return loans.handle_back()
	var was := _all_due and not _data.is_empty()
	if was:
		_all_due = false
		_render_summary()
		Parts.enter(_summary)
	return was


## O aviso do comando é da seção de empréstimos.
func set_notice(result: Dictionary) -> void:
	loans.notice = result


func _show() -> void:
	_summary.visible = section == SUMMARY
	movements.visible = section == MOVEMENTS
	loans.visible = section == LOANS
	match section:
		MOVEMENTS:
			movements.reload()
		LOANS:
			loans.reload()
		_:
			_read_summary()


# --- Resumo --------------------------------------------------------------------

func _read_summary() -> void:
	_data = Parts.read_all(ask, QUERIES)
	if not _data.is_empty():
		var late: Dictionary = _data["late"]
		var more := {"projection": ["economy:projection", {"until": {"season": _data["now"]["instant"]["season"], "month": 12, "day": 31}}]}
		if late["stage"] != null and late["endedAt"] == null:
			more.merge(HELP_QUERIES)
		var read := Parts.read_all(ask, more)
		_data = {} if read.is_empty() else _data.merged(read)
	_render_summary()


func _render_summary() -> void:
	Parts.clear(_summary)
	if _data.is_empty():
		_summary.add_child(Parts.error_of("company.subject_summary", _read_summary))
		return
	if _all_due:
		_render_all_due()
		return
	Parts.add_note(_summary, notice, SUMMARY)
	if _data["late"]["stage"] != null:
		_summary.add_child(_late_card())
	var grid := CardGrid.new()
	grid.add_child(_cash_card())
	grid.add_child(_cap_card())
	if not _data["late"]["overdue"].is_empty():
		grid.add_child(View.card_of("OverdueCard", Text.t("company.overdue_bills"), _data["late"]["overdue"].map(
				func(bill: Dictionary) -> String: return View.dated_line(bill))))
	grid.add_child(_due_card())
	_summary.add_child(grid)
	_summary.add_child(_projection_card())


## Estágio, dias, próximo marco, total e o que traz dinheiro (§4.6).
func _late_card() -> UiCard:
	var late: Dictionary = _data["late"]
	var ended: bool = late["endedAt"] != null
	var card := View.card_of("LateCard", "", [])
	var badge := UiBadge.new()
	badge.status = UiBadge.Status.WARNING if late["stage"] == "alert" else UiBadge.Status.CRITICAL
	badge.text = Text.t("economy.career_ended") if ended else Text.t("economy.stage." + late["stage"])
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge.label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.content.add_child(badge)
	var lines: Array = []
	if not ended and late["nextStage"] != null:
		var left: int = late["daysToNextStage"]
		var stage: String = Text.t("company.stage_" + late["nextStage"])
		lines.append(Text.t("company.late_one") % [late["days"], stage] if left == 1 else Text.t("company.late_many") % [late["days"], left, stage])
		lines.append(Text.t("company.next_milestone") % _date(late["nextMilestoneAt"]))
		if late["nextEndsCareer"]:
			lines.append(Text.t("company.career_ends_in") % View.days_text(left))
	lines.append(Text.t("company.overdue_total") % Text.currency(late["overdueCents"]))
	for line: String in lines:
		card.content.add_child(View.label_of(line, ThemeFactory.LABEL_BODY))
	if not ended:
		_add_help(card)
	return card


## Só o que existe agora, e cada linha leva ao lugar sem executar nada.
func _add_help(card: UiCard) -> void:
	var items: Array = []
	var targets := {}
	var offers: Array = []
	for slot: Dictionary in _data["offers"]["slots"]:
		offers.append_array(slot["offers"].map(func(o: Dictionary) -> String: return o["slotId"]))
	if not offers.is_empty():
		items.append({"id": "offers", "title": Text.t("company.help_offers"), "details": [Text.t("company.help_count") % offers.size()]})
		targets["offers"] = ["contracts", _only(offers)]
	var limit: Dictionary = _data["limit"]
	if limit["activeLoans"] < limit["maxActiveLoans"] and limit["availableCents"] >= limit["minimumPrincipalCents"]:
		items.append({"id": LOANS, "title": Text.t("company.help_loan"), "details": [Text.t("company.available") % Text.currency(limit["availableCents"])]})
	for kind: String in ["sale", "work"]:
		var rows: Array = _data["facilities"].filter(func(r: Dictionary) -> bool: return r[kind] != null)
		if not rows.is_empty():
			var ids: Array = rows.map(func(r: Dictionary) -> String: return r["facilityId"])
			items.append({"id": kind, "title": Text.t("company.help_" + kind),
					"details": [_names.name_of(ids[0]) if ids.size() == 1 else Text.t("company.help_count") % ids.size()]})
			targets[kind] = ["facilities", _only(ids)]
	card.content.add_child(View.label_of(Text.t("company.help" if not items.is_empty() else "company.help_none"), ThemeFactory.LABEL_BODY))
	var list := UiTouchList.new()
	list.name = "HelpList"
	list.set_items(items)
	list.item_activated.connect(func(id: String) -> void:
		if id == LOANS:
			open_section(LOANS)
		else:
			go.call("company", targets[id][0], targets[id][1]))
	card.content.add_child(list)


static func _only(ids: Array) -> String:
	return ids[0] if ids.all(func(id: String) -> bool: return id == ids[0]) else ""


func _cash_card() -> UiCard:
	var b: Dictionary = _data["balance"]
	var free: int = b["freeCashCents"]
	var lines: Array = [Text.t("company.free_cash") % Text.currency(free)]
	if free < 0:
		lines.append(Text.t("company.free_negative") % Text.currency(-free))
	lines.append(Text.t("company.pending") % Text.currency(b["pendingCents"]))
	if b["overdueCents"] > 0:
		lines.append(Text.t("company.overdue_total") % Text.currency(b["overdueCents"]))
	var card := View.card_of("CashCard", Text.t("company.cash"), lines)
	card.value_text = Text.currency(b["cashCents"])
	return card


## O estado é o mesmo da pendência do Início (DEV-030A §4.5).
func _cap_card() -> UiCard:
	var cap: Dictionary = _data["cap"]
	var margin: int = cap["marginCents"]
	var card := View.card_of("CapCard", Text.t("company.cap"), [Text.t("company.cap_spent") % Text.currency(cap["spentCents"]),
			Text.t("company.cap_reserved") % Text.currency(cap["reservedCents"]), Text.t("company.cap_margin") % Text.currency(margin),
			Text.t("company.limit") % Text.currency(cap["capCents"])])
	if margin * 100 <= cap["capCents"] * PendingItems.CAP_NEAR_PERCENT:
		card.content.add_child(View.label_of(Text.t("company.cap_over" if margin < 0 else "company.cap_near"),
				ThemeFactory.LABEL_CRITICAL if margin < 0 else ThemeFactory.LABEL_WARNING))
	return card


func _due_card() -> UiCard:
	var dates := due_dates(_data["obligations"])
	var card := View.card_of("DueCard", Text.t("company.next_due"), [Text.t("company.no_due")] if dates.is_empty() else [])
	_add_dates(card, dates.slice(0, MAX_DUE_DATES))
	if dates.size() > MAX_DUE_DATES:
		card.content.add_child(Parts.button_of("AllDue", Text.t("company.see_all_due"), func() -> void:
			_all_due = true
			_render_summary()
			Parts.enter(self)))
	return card


## [{date, totals: tipo -> centavos}], por data, sem as vencidas.
static func due_dates(obligations: Array) -> Array:
	var dates: Array = []
	for o: Dictionary in obligations:
		if o["status"] != "pending":
			continue
		var at: Dictionary = o["dueAt"]
		if dates.is_empty() or [dates[-1]["date"]["season"], dates[-1]["date"]["month"], dates[-1]["date"]["day"]] != [at["season"], at["month"], at["day"]]:
			dates.append({"date": at, "totals": {}})
		var totals: Dictionary = dates[-1]["totals"]
		totals[o["kind"]] = totals.get(o["kind"], 0) + o["amountCents"]
	return dates


func _add_dates(card: UiCard, dates: Array) -> void:
	for due: Dictionary in dates:
		card.content.add_child(View.label_of(_date(due["date"]), ThemeFactory.LABEL_BODY))
		for kind: String in due["totals"]:
			card.content.add_child(View.label_of(View.amount_line({"kind": kind, "amountCents": due["totals"][kind]}), ThemeFactory.LABEL_AUX))


## Um cartão por mês, até 31/12.
func _render_all_due() -> void:
	_summary.add_child(View.label_of(Text.t("company.all_due"), ThemeFactory.LABEL_SECTION))
	var months := {}
	for due: Dictionary in due_dates(_data["obligations"]):
		var index := Parts.month_index(due["date"]["season"], due["date"]["month"])
		months[index] = months.get(index, []) + [due]
	for index: int in months:
		var card := View.card_of("DueMonth_%d" % index, Parts.month_text(index), [])
		_add_dates(card, months[index])
		_summary.add_child(card)


## O gráfico vem depois do texto e mostra o fim de cada mês e o dia do menor saldo.
func _projection_card() -> UiCard:
	var days: Array = _data["projection"]["days"]
	var lowest: Dictionary = days[0]
	var negative := {}
	for day: Dictionary in days:
		if day["balanceCents"] < lowest["balanceCents"]:
			lowest = day
		if day["balanceCents"] < 0 and negative.is_empty():
			negative = day
	var lines: Array = [Text.t("company.lowest") % [Text.currency(lowest["balanceCents"]), _date(lowest["date"])],
			Text.t("company.year_end") % Text.currency(days[-1]["balanceCents"])]
	if not negative.is_empty():
		lines.append(Text.t("company.cash_short") % _date(negative["date"]))
	lines.append(Text.t("company.projection_note"))
	var card := View.card_of("ProjectionCard", Text.t("company.projection"), lines)
	var points: Array = []
	for i in days.size():
		if i == days.size() - 1 or is_same(days[i], lowest) or days[i + 1]["date"]["day"] == 1:
			points.append(days[i])
	var chart := UiSimpleChart.new()
	chart.name = "ProjectionChart"
	chart.title = Text.t("company.chart")
	chart.legend = Text.t("company.chart_legend")
	chart.set_series(points.map(func(p: Dictionary) -> int: return p["balanceCents"]), points.map(func(p: Dictionary) -> String: return Text.date_short(p["date"])))
	# O componente escreveria os centavos crus.
	chart.text_alternative.text = View.SEPARATOR.join(points.map(func(p: Dictionary) -> String:
		return Text.t("home.amount_line") % [Text.date_short(p["date"]), Text.currency(p["balanceCents"])]))
	card.content.add_child(chart)
	return card


func _date(date: Dictionary) -> String:
	return Parts.date_text(date, _data["now"]["instant"])
