extends VBoxContainer
## Finanças / Movimentações (DEV-027B §4.2): o relatório e as movimentações do mês
## escolhido, do primeiro da carreira ao atual. Só apresenta o que as consultas trazem.
##
## As funções estáticas do fim são as peças comuns às vistas de Empresa: leitura,
## botão com motivo, estado de erro, aviso no lugar e formatos.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiContentState := preload("res://ui/components/ui_content_state.gd")
const UiStepper := preload("res://ui/components/ui_stepper.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const Result := preload("res://core/contracts/result.gd")
const Text := preload("res://ui/screens/app_text.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")

const MONTHS := 12
const INTEREST := "loan_interest"
const CURRENT := -1  # o mês de hoje, enquanto o jogador não escolher outro
const NOTE := "Note"

## (consulta, parâmetros) -> Result. Entregue pelo painel.
var ask: Callable
## Guarda o mês escolhido em "month": temporada × 12 + mês − 1. Entregue pelo painel.
var memory: Dictionary = {}
var _today := 0
var _body: VBoxContainer
var _open_lines := {}  # "income" e "expenses" abertos


func _init() -> void:
	add_theme_constant_override(&"separation", Tokens.SPACE_L)


func reload() -> void:
	clear(self)
	var data := read_all(ask, {"now": ["calendar:now"], "investor": ["commercial:investor"]})
	if data.is_empty():
		add_child(error_of("company.subject_movements", reload))
		return
	_today = month_index(data["now"]["instant"]["season"], data["now"]["instant"]["month"])
	# A carreira começa com o capital do investidor: é o primeiro lançamento.
	var first := month_index(data["investor"]["acceptedSeason"], data["investor"]["acceptedMonth"])
	var chosen: int = memory.get("month", CURRENT)
	var picker := UiStepper.new()
	picker.name = "MonthPicker"
	picker.configure({"min": first, "max": _today, "value": _today if chosen == CURRENT else chosen, "format": month_text, "texts": {
			"name": Text.t("company.month"), "decrease": Text.t("company.month_before"), "increase": Text.t("company.month_after"),
			"min": Text.t("company.from"), "max": Text.t("company.until")}})
	picker.value_changed.connect(func(value: int) -> void:
		memory["month"] = CURRENT if value == _today else value
		_show_month(value))
	add_child(picker)
	_body = column()
	add_child(_body)
	_show_month(picker.value())


func _show_month(index: int) -> void:
	clear(_body)
	var params := {"season": index / MONTHS, "month": index % MONTHS + 1}
	var data := read_all(ask, {"report": ["economy:monthly_report", params], "movements": ["economy:movements", params]})
	if data.is_empty():
		_body.add_child(error_of("company.subject_movements", _show_month.bind(index)))
		return
	_body.add_child(_report_card(data["report"], index))
	_body.add_child(_movements_card(data["movements"], params["month"]))


## Na ordem em que a conta fecha: começo, entradas, saídas, empréstimos, patrimônio e fim.
func _report_card(r: Dictionary, index: int) -> UiCard:
	var card := View.card_of("ReportCard", Text.t("company.report_until_today") if index == _today else month_text(index),
			[Text.t("company.cash_start") % Text.currency(r["openingCashCents"])])
	_add_lines(card, "income", r["incomeCents"], r["income"])
	_add_lines(card, "expenses", r["expensesCents"], r["expenses"])
	for line: Dictionary in r["expenses"]:
		if line["kind"] == INTEREST:
			_aux(card, Text.t("company.interest_inside") % Text.currency(line["amountCents"]))
	var f: Dictionary = r["financing"]
	_add_block(card, "company.financing", f["netCents"], [["company.loan_received", f["disbursedCents"]],
			["company.loan_principal", -f["installmentPrincipalCents"]], ["company.loan_prepaid", -f["prepaidCents"]]])
	var a: Dictionary = r["assets"]
	_add_block(card, "company.assets", a["netCents"], [["company.assets_sale", a["saleCents"]], ["company.assets_refund", a["cancelRefundCents"]]])
	card.content.add_child(View.label_of(Text.t("company.cash_end") % Text.currency(r["closingCashCents"]), ThemeFactory.LABEL_BODY))
	if index == _today:  # só existem hoje: nos outros meses, não aparecem
		for line: Array in [["company.debt", "debtCents"], ["company.pending", "pendingCents"], ["company.cap_margin", "capMarginCents"]]:
			_aux(card, Text.t(line[0]) % Text.currency(r[line[1]]))
	return card


## Total tocável, que abre e fecha as linhas por tipo.
func _add_lines(card: UiCard, part: String, total: int, rows: Array) -> void:
	var title: String = Text.t("company." + part) % Text.currency(total)
	if rows.is_empty():
		card.content.add_child(View.label_of(title, ThemeFactory.LABEL_BODY))
		return
	var lines := column(Tokens.SPACE_XS)
	lines.name = "Lines_" + part
	for row: Dictionary in rows:
		lines.add_child(View.label_of(View.amount_line(row), ThemeFactory.LABEL_AUX))
	lines.visible = _open_lines.get(part, false)
	var toggle := UiTouchList.new()
	toggle.name = "Toggle_" + part
	toggle.set_items([{"id": part, "title": title, "details": [Text.t("company.by_kind") % rows.size()]}])
	toggle.item_activated.connect(func(id: String) -> void:
		lines.visible = not lines.visible
		_open_lines[id] = lines.visible)
	card.content.add_child(toggle)
	card.content.add_child(lines)


func _add_block(card: UiCard, key: String, total: int, parts: Array) -> void:
	card.content.add_child(View.label_of(Text.t(key) % Text.currency(total), ThemeFactory.LABEL_BODY))
	for part: Array in parts:
		if part[1] != 0:
			_aux(card, Text.t(part[0]) % Text.currency(part[1]))


func _movements_card(rows: Array, of_month: int) -> UiCard:
	return View.card_of("MovementsCard", Text.t("company.movements"), [Text.t("company.no_movements")] if rows.is_empty() else rows.map(
			func(row: Dictionary) -> String:
				var what: String = Text.t("economy.ledger." + row["kind"])
				if row["count"] > 1:
					what = Text.t("company.counted") % [what, row["count"]]
				return Text.t("company.movement") % [Text.date_short({"day": row["day"], "month": of_month}), what, Text.currency(row["amountCents"])]))


func _aux(card: UiCard, text: String) -> void:
	card.content.add_child(View.label_of(text, ThemeFactory.LABEL_AUX))


static func month_index(season: int, of_month: int) -> int:
	return season * MONTHS + of_month - 1


static func month_text(index: int) -> String:
	return Text.t("fmt.date_season") % [Text.t("fmt.months").split(",")[index % MONTHS], index / MONTHS]


# --- Peças comuns às vistas de Empresa -----------------------------------------

## chave -> valor de cada consulta `[tipo, parâmetros]`; vazio se alguma falhar: nenhum
## dado antigo fica à vista.
static func read_all(ask_query: Callable, queries: Dictionary) -> Dictionary:
	var out := {}
	for key: String in queries:
		var r: Result = ask_query.callv(queries[key])
		if not r.is_ok:
			return {}
		out[key] = r.value
	return out


static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


static func column(separation: int = Tokens.SPACE_L) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", separation)
	return box


## Com `reason`, desabilitado e com o motivo embaixo, na largura toda.
static func button_of(node_name: String, text: String, run: Callable, reason: String = "", variant: UiButton.Variant = UiButton.Variant.SECONDARY) -> UiButton:
	var b := UiButton.new()
	b.name = node_name
	b.text = text
	b.variant = variant
	b.disabled_reason = reason
	b.disabled = not reason.is_empty()
	b.button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.activated.connect(run)
	return b


static func error_of(subject_key: String, retry: Callable) -> UiContentState:
	var state := UiContentState.new()
	state.name = "ReadError"
	state.kind = UiContentState.Kind.ERROR
	state.title = Text.t("company.read_failed") % Text.t(subject_key)
	state.action_text = Text.t("app.retry")
	state.action_requested.connect(retry)
	return state


## Resultado do último comando, ou item que sumiu, no lugar `place`. `notice`:
## {"place", "ok", "text"}, ou vazio. Recebe o foco, para o leitor de tela.
static func add_note(parent: Control, notice: Dictionary, place: String) -> bool:
	if notice.get("place") != place:
		return false
	var badge := UiBadge.new()
	badge.name = NOTE
	badge.status = UiBadge.Status.POSITIVE if notice["ok"] else UiBadge.Status.WARNING
	badge.text = notice["text"]
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge.label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge.label.focus_mode = Control.FOCUS_ALL
	parent.add_child(badge)
	return true


static func scroll_of(node: Node) -> ScrollContainer:
	var up := node.get_parent()
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	return up as ScrollContainer


## Vista trocada por inteiro (lista ou detalhe): começa do alto, com foco no aviso ou no
## primeiro botão, para o teclado não perder o lugar.
static func enter(view: Control) -> void:
	var scroll := scroll_of(view)
	if scroll != null:
		scroll.scroll_vertical = 0
	focus_first(view)


static func focus_first(view: Control) -> void:
	var note := view.find_child(NOTE, true, false) as UiBadge
	if note != null and note.is_visible_in_tree():
		note.label.grab_focus()
		return
	for button: Button in view.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.focus_mode == Control.FOCUS_ALL and not button.disabled:
			button.grab_focus()
			return


## A conta vencida é paga primeiro com o dinheiro que entra (§4.5).
static func overdue_warning(late: Dictionary) -> Array:
	return [Text.t("company.overdue_first") % Text.currency(late["overdueCents"])] if late["overdueCents"] > 0 else []


## Pontos-base em percentual: 3000 é "30%"; 8050, "80,5%".
static func percent(bp: int) -> String:
	return Text.t("company.percent") % (str(bp / 100) if bp % 100 == 0 else Text.tenths(bp / 10))


## A data, com a temporada só quando não é a de hoje.
static func date_text(date: Dictionary, now: Dictionary) -> String:
	return Text.date_short(date) if date["season"] == now["season"] else Text.date_long(date)
