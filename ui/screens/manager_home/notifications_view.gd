extends VBoxContainer
## Aba Notificações do Início (DEV-030A §4.6): o resumo inteiro do último avanço e,
## embaixo, todas as pendências. As funções estáticas dão ao Painel os mesmos textos,
## em versão curta. Só apresenta: os dados vêm prontos do painel do Início.

signal shortcut(area: String, tab: String, item_id: String)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const PendingItems := preload("res://core/application/notices/pending_items.gd")
const AdvanceRun := preload("res://core/application/time/advance_run.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")

const LEVEL_ICONS := {PendingItems.CRITICAL: UiIcon.Kind.CROSS, PendingItems.IMPORTANT: UiIcon.Kind.WARNING, PendingItems.INFO: UiIcon.Kind.DOT}
const LEVEL_STATUS := {PendingItems.CRITICAL: UiBadge.Status.CRITICAL, PendingItems.IMPORTANT: UiBadge.Status.WARNING, PendingItems.INFO: UiBadge.Status.NEUTRAL}
const WORKS_TARGET := {"area": PendingItems.COMPANY, "tab": "facilities"}
const SEPARATOR := " · "

var _names: CatalogNames
var _version_of: Callable


## advance: AdvanceRun.result() ou vazio; pending: PendingItems.list(); version_of:
## (área, aba) -> versão em que o destino abre, "" se já está aberto.
func _init(advance: Dictionary, pending: Array, names: CatalogNames, version_of: Callable) -> void:
	_names = names
	_version_of = version_of
	add_theme_constant_override(&"separation", Tokens.SPACE_L)
	add_child(_summary_card(advance))
	var card := card_of("PendingCard", Text.t("home.pending"), [Text.t("home.no_pending")] if pending.is_empty() else [])
	if not pending.is_empty():
		card.content.add_child(pending_list(pending, names, version_of, shortcut.emit))
	add_child(card)


func _summary_card(advance: Dictionary) -> UiCard:
	if advance.is_empty():
		return card_of("SummaryCard", Text.t("home.last_advance"), [Text.t("home.no_advance")])
	var card := card_of("SummaryCard", Text.t("home.last_advance"), advance_lines(advance))
	var summary: Variant = advance["summary"]
	if summary == null:
		return card
	var cash: Dictionary = summary["cash"]
	for side: String in ["income", "expense"]:
		var rows: Array = cash[side].map(func(row: Dictionary) -> String: return amount_line(row))
		_block(card, "" if rows.is_empty() else Text.t("home." + side) % Text.currency(cash[side + "Cents"]), rows)
	_block(card, Text.t("home.bills_due"), summary["overdue"].map(func(o: Dictionary) -> String: return dated_line(o)))
	_block(card, Text.t("home.answers"), summary["answers"].map(func(a: Dictionary) -> String:
		var who := person_name(a["name"])
		return Text.t("home.answer_yes") % who if a["accepted"] else Text.t("home.answer_no") % [who, Reason.text(a["reason"])]))
	if summary["offers"] > 0:
		_block(card, Text.t("home.new_offers") % summary["offers"], [""])
	if not summary["works"].is_empty():
		_block(card, Text.t("home.works_done"), [""])
		card.content.add_child(_works_list(summary["works"]))
	return card


## Um atalho só, para as instalações: com o código da instalação se for uma.
func _works_list(works: Array) -> UiTouchList:
	var facilities := {}
	for w: Dictionary in works:
		facilities[w["facilityId"]] = true
	var title := ", ".join(works.map(func(w: Dictionary) -> String: return facility_line(w, _names)))
	return _touch_list([{"id": "works", "title": title}], {"works": WORKS_TARGET.merged({"itemId": facilities.keys()[0] if facilities.size() == 1 else ""})},
			_version_of, shortcut.emit)


## Título do assunto e as linhas dele. Assunto sem linhas não aparece; "" é só o título.
func _block(card: UiCard, title: String, rows: Array) -> void:
	if rows.is_empty():
		return
	card.content.add_child(label_of(title, ThemeFactory.LABEL_BODY))
	for row: String in rows:
		if not row.is_empty():
			card.content.add_child(label_of(row, ThemeFactory.LABEL_AUX))


# --- Comuns ao Painel e às Notificações ----------------------------------------

## Por que parou, com todos os motivos, o mais forte antes; o período; e o caixa.
static func advance_lines(advance: Dictionary) -> Array:
	if advance["from"] == null:
		return [Text.t("home.advance_not_started")]
	var lines: Array = []
	var summary: Variant = advance["summary"]
	var from := Text.date_short(advance["from"])
	var to := Text.date_short(advance["to"])
	if advance["stoppedBy"] == AdvanceRun.TurnService.BY_ERROR:
		lines.append(Text.t("home.advance_error") % to)
	if advance["stoppedBy"] != AdvanceRun.TurnService.BY_ERROR or advance["reasons"].size() > 1:
		lines.append(Text.t("home.stopped_by") % SEPARATOR.join(_reasons(advance)))
	lines.append(Text.t("home.period") % [from, to])
	if summary == null:
		lines.append(Text.t("home.summary_missing"))
	elif is_quiet(summary):
		lines.append(Text.t("home.nothing_new") % [from, to])
	else:
		var change: int = summary["cash"]["changeCents"]
		lines.append(Text.t("home.cash_change") % (("+" if change > 0 else "") + Text.currency(change)))
	return lines


## Nada a contar: nem dinheiro, nem conta, resposta, oferta ou obra.
static func is_quiet(summary: Dictionary) -> bool:
	return summary["cash"]["income"].is_empty() and summary["cash"]["expense"].is_empty() and summary["overdue"].is_empty() \
			and summary["answers"].is_empty() and summary["offers"] == 0 and summary["works"].is_empty()


## O obrigatório vira o que de fato parou o turno, se o resumo diz.
static func _reasons(advance: Dictionary) -> Array:
	var out: Array = []
	for reason: String in advance["reasons"]:
		var what: Array = [reason]
		if reason == AdvanceRun.TurnService.BY_MANDATORY and advance["summary"] != null and not advance["summary"]["mandatory"].is_empty():
			what = advance["summary"]["mandatory"]
		out.append_array(what.map(func(w: String) -> String: return Text.t("home.stop_" + w)))
	return out


## `compact`, para a coluna estreita do Painel: símbolo, título e nível, sem o detalhe.
static func pending_list(pending: Array, names: CatalogNames, version_of: Callable, open: Callable, compact: bool = false) -> UiTouchList:
	var targets := {}
	var items: Array = []
	for p: Dictionary in pending:
		targets[p["id"]] = p["target"]
		var text := _pending_text(p["kind"], p["args"], names)
		var level := Text.t("home.level_" + p["level"])
		if compact:
			items.append({"id": p["id"], "title": text[0], "details": [level], "icon": LEVEL_ICONS[p["level"]]})
		else:
			items.append({"id": p["id"], "title": text[0], "details": [text[1]], "status": {"kind": LEVEL_STATUS[p["level"]], "text": level}})
	return _touch_list(items, targets, version_of, open)


## Linha cujo destino ainda está bloqueado diz a versão e não responde ao toque.
static func _touch_list(items: Array, targets: Dictionary, version_of: Callable, open: Callable) -> UiTouchList:
	var blocked := {}
	for item: Dictionary in items:
		var target: Dictionary = targets[item["id"]]
		var version: String = version_of.call(target["area"], target["tab"])
		if not version.is_empty():
			blocked[item["id"]] = true
			item["details"] = item.get("details", []) + [Text.t("home.available_in") % version]
	var list := UiTouchList.new()
	list.set_items(items)
	for row in list.rows():
		if blocked.has(row.item_id):
			row.disabled = true
			row.focus_mode = Control.FOCUS_NONE
	list.item_activated.connect(func(id: String) -> void: open.call(targets[id]["area"], targets[id]["tab"], targets[id]["itemId"]))
	return list


## [título, detalhe] de uma pendência.
static func _pending_text(kind: String, a: Dictionary, names: CatalogNames) -> Array:
	var on: String = Text.date_short(a["date"])
	var one: bool = a.get("count", 1) == 1
	match kind:
		"overdue", "crisis", "insolvent", "career_ended":
			var late := Text.t("home.detail_late") % [Text.currency(a["amountCents"]), days_text(a["days"])]
			var next := ""
			if a["daysLeft"] != null and kind in ["overdue", "crisis"]:
				next = "; " + Text.t("home.detail_crisis_in" if kind == "overdue" else "home.detail_insolvency_in") % days_text(a["daysLeft"])
			return [_counted(kind, a["count"], []), late + next]
		"cap_over", "cap_near":
			return [Text.t("home.pending_" + kind), Text.t("home.detail_cap") % [Text.currency(a["spentCents"]), Text.currency(a["reservedCents"]),
					Text.currency(a["marginCents"])]]
		"cash_negative":
			return [Text.t("home.pending_cash_negative") % on, Text.t("home.detail_cash") % Text.currency(a["amountCents"])]
		"sponsor_offers":
			return [_counted(kind, a["count"], []), Text.t("home.detail_expires" if one else "home.detail_first_expires") % on]
		"staff_contracts", "driver_contracts", "sponsor_contracts":
			var who := ""
			if one:
				who = names.name_of(a["sponsorId"]) if kind == "sponsor_contracts" else person_name(a["name"])
			return [_counted(kind, a["count"], [who]), Text.t("home.detail_contract") % [on, days_text(a["days"])]]
		"offers_sent":
			return [_counted(kind, a["count"], [person_name(a.get("name"))]), Text.t("home.detail_answer_on" if one else "home.detail_first_answer_on") % on]
		"offers_answered":
			var key := "home.detail_first_answered"
			if one:
				key = "home.detail_accepted" if a["accepted"] else "home.detail_refused"
			return [_counted(kind, a["count"], [person_name(a.get("name"))]), Text.t(key) % on]
		"works":
			var title := _counted(kind, a["count"], [names.name_of(a["facilityId"]), a["level"]] if one else [])
			var detail := Text.t("home.detail_work" if one else "home.detail_first_work") % on
			if a["lateDate"] != null:
				detail = Text.t("home.detail_work_late") % Text.date_short(a["lateDate"])
			return [title, detail]
		"youth_untrained":
			return [_counted(kind, a["count"], [person_name(a.get("name"))]), Text.t("home.detail_youth_untrained") % on]
		"youth_place":
			return [_counted(kind, a["count"], []), Text.t("home.detail_youth_place")]
		"youth_can_sign":
			return [_counted(kind, a["count"], [person_name(a.get("name"))]), Text.t("home.detail_youth_can_sign")]
	push_error("Pendência sem texto: %s" % kind)
	return ["", ""]


static func _counted(kind: String, count: int, one: Array) -> String:
	if count != 1:
		return Text.t("home.pending_%s_many" % kind) % count
	var text := Text.t("home.pending_%s_one" % kind)
	return text if one.is_empty() else text % one


static func days_text(days: int) -> String:
	return Text.t("home.day_one") if days == 1 else Text.t("home.day_many") % days


static func person_name(name: Variant) -> String:
	return CatalogNames.NO_NAME if name == null else "%s %s" % [name["given"], name["family"]]


static func facility_line(work: Dictionary, names: CatalogNames) -> String:
	return Text.t("home.facility_level") % [names.name_of(work["facilityId"]), work["level"]]


## Tipo e valor de uma conta ou lançamento.
static func amount_line(row: Dictionary) -> String:
	return Text.t("home.amount_line") % [Text.t("economy.ledger." + row["kind"]), Text.currency(row["amountCents"])]


static func dated_line(bill: Dictionary) -> String:
	return Text.t("home.dated_line") % [Text.t("economy.ledger." + bill["kind"]), Text.currency(bill["amountCents"]), Text.date_short(bill["dueAt"])]


static func card_of(node_name: String, title: String, lines: Array) -> UiCard:
	var c := UiCard.new()
	c.name = node_name
	c.title = title
	for line: String in lines:
		c.content.add_child(label_of(line, ThemeFactory.LABEL_BODY))
	return c


static func label_of(text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
