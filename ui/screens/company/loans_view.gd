extends VBoxContainer
## Finanças / Empréstimos (DEV-027B §4.2): quanto a equipe pode dever, simulação e
## contratos. Limites, parcelas e motivos vêm das consultas do `economy`.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiStepper := preload("res://ui/components/ui_stepper.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const Result := preload("res://core/contracts/result.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Parts := preload("res://ui/screens/company/movements_view.gd")

const QUERIES := {"now": ["calendar:now"], "limit": ["economy:debt_limit"], "loans": ["economy:loans"], "late": ["economy:delinquency"]}
const QRY_QUOTE := "economy:loan_quote"
const TAKE := "economy:take_loan"
const REPAY := "economy:repay_loan"
const ACTIVE := "active"
const DOLLAR := 100
const MAX_DIGITS := 15  # cabe em int64 também em centavos
const NEXT_SHOWN := 3
const PLACE_TAKE := "take"
const PLACE_REPAY := "repay"

var ask: Callable
## (pedido) -> void: {"place", "type", "payload", "texts", "done"}; ver company_panel.gd.
var act: Callable
var notice: Dictionary = {}
var _data: Dictionary = {}
var _open := ""  # empréstimo no detalhe
var _position: Dictionary = {}
var _show_repaid := false
## Simulação: 0 = ainda no mínimo e no menor prazo. Fica entre uma visita e outra.
var _amount := 0
var _term := 0
var _quote: Dictionary = {}
var _amount_picker: UiStepper
var _quote_box: VBoxContainer
var _list: UiTouchList


func _init() -> void:
	add_theme_constant_override(&"separation", Tokens.SPACE_L)


func reload() -> void:
	_data = Parts.read_all(ask, QUERIES)
	_render()


func handle_back() -> bool:
	if _open.is_empty() or _data.is_empty():
		return false
	_open = ""
	notice = {}
	_render()
	if _list != null and not _position.is_empty():
		_list.restore_position(_position)
	return true


## De volta à lista, sem aviso.
func close_detail() -> void:
	_open = ""
	notice = {}


func _render() -> void:
	Parts.clear(self)
	_list = null
	if _data.is_empty():
		add_child(Parts.error_of("company.subject_loans", reload))
		return
	var found: Array = _data["loans"].filter(func(l: Dictionary) -> bool: return l["id"] == _open)
	if not found.is_empty():
		_render_detail(found[0])
		return
	_open = ""
	add_child(_limit_card())
	add_child(_simulator_card())
	_add_loans()


func _limit_card() -> UiCard:
	var limit: Dictionary = _data["limit"]
	return View.card_of("LimitCard", Text.t("company.can_owe"), [Text.t("company.limit") % Text.currency(limit["limitCents"]),
			Text.t("company.debt") % Text.currency(limit["debtCents"]), Text.t("company.available") % Text.currency(limit["availableCents"]),
			Text.t("company.limit_rule") % Parts.percent(limit["debtLimitBp"])])


# --- Simular e contratar -------------------------------------------------------

func _simulator_card() -> UiCard:
	var card := View.card_of("SimulatorCard", Text.t("company.simulate"), [])
	var limit: Dictionary = _data["limit"]
	var blocked := _blocked_reason(limit)
	if not blocked.is_empty():
		Parts.add_note(card.content, notice, PLACE_TAKE)
		card.content.add_child(Parts.button_of("TakeLoan", Text.t("company.take_loan"), func() -> void: pass, blocked))
		return card
	var least: int = limit["minimumPrincipalCents"]
	var most: int = limit["availableCents"] - limit["availableCents"] % DOLLAR
	_amount_picker = _stepper(card, "AmountPicker", "amount", Text.currency, {"min": least, "max": most, "step": least, "value": _amount, "parse": parse_amount})
	var term_picker := _stepper(card, "TermPicker", "term", func(months: int) -> String: return Text.t("company.months") % months,
			{"values": limit["termsMonths"], "value": _term})
	_quote_box = Parts.column(Tokens.SPACE_S)
	card.content.add_child(_quote_box)
	_amount = _amount_picker.value()
	_term = term_picker.value()
	_amount_picker.value_changed.connect(func(value: int) -> void:
		_amount = value
		notice = {}
		_update_quote())
	term_picker.value_changed.connect(func(value: int) -> void:
		_term = value
		notice = {}
		_update_quote())
	_update_quote()
	return card


func _blocked_reason(limit: Dictionary) -> String:
	if _data["late"]["endedAt"] != null:
		return Reason.text("career_ended")
	if limit["activeLoans"] >= limit["maxActiveLoans"]:
		return Reason.text("loan_limit_reached")
	if limit["availableCents"] < limit["minimumPrincipalCents"]:
		return Text.t("company.below_minimum") % Text.currency(limit["minimumPrincipalCents"])
	return ""


func _stepper(card: UiCard, node_name: String, key: String, format: Callable, config: Dictionary) -> UiStepper:
	card.content.add_child(View.label_of(Text.t("company." + key), ThemeFactory.LABEL_BODY))
	var picker := UiStepper.new()
	picker.name = node_name
	picker.configure({"format": format, "texts": {"name": Text.t("company." + key), "decrease": Text.t("company.%s_less" % key),
			"increase": Text.t("company.%s_more" % key), "min": Text.t("company.minimum"), "max": Text.t("company.maximum"),
			"invalid": Text.t("company.amount_invalid")}}.merged(config))
	card.content.add_child(picker)
	return picker


## Só os textos da cotação mudam: o seletor continua o mesmo, com o toque longo.
func _update_quote() -> void:
	Parts.clear(_quote_box)
	Parts.add_note(_quote_box, notice, PLACE_TAKE)
	var r: Result = ask.call(QRY_QUOTE, {"amountCents": _amount, "termMonths": _term})
	_quote = r.value if r.is_ok else {}
	if r.is_ok:
		for line: String in [Text.t("company.installment") % Text.currency(_quote["installmentCents"]),
				Text.t("company.total_interest") % Text.currency(_quote["totalInterestCents"]),
				Text.t("company.total_to_pay") % Text.currency(_quote["principalCents"] + _quote["totalInterestCents"]), _due_this_season(_quote)]:
			_quote_box.add_child(View.label_of(line, ThemeFactory.LABEL_BODY))
	_quote_box.add_child(Parts.button_of("TakeLoan", Text.t("company.take") % Text.currency(_amount), _ask_take,
			"" if r.is_ok else Reason.text(r.context.get("reason")), UiButton.Variant.PRIMARY))


## Quantas parcelas da cotação vencem nesta temporada.
func _due_this_season(quote: Dictionary) -> String:
	var season: int = _data["now"]["instant"]["season"]
	var count: int = quote["schedule"].filter(func(i: Dictionary) -> bool: return i["dueAt"]["season"] == season).size()
	match count:
		0:
			return Text.t("company.due_none")
		1:
			return Text.t("company.due_one")
	return Text.t("company.due_many") % count


func _ask_take() -> void:
	_amount_picker.commit()  # o que está digitado vale antes de abrir o diálogo
	if _quote.is_empty():
		return
	var amount := Text.currency(_quote["principalCents"])
	act.call({"place": PLACE_TAKE, "type": TAKE, "payload": {"amountCents": _quote["principalCents"], "termMonths": _quote["termMonths"]},
			"done": Text.t("company.loan_taken") % amount, "texts": {"title": Text.t("company.take_title") % amount, "confirm": Text.t("company.take") % amount,
			"message": "\n".join([Text.t("company.take_in") % amount, Text.t("company.take_cost") % [Text.currency(_quote["installmentCents"]),
					_quote["termMonths"], Text.currency(_quote["totalInterestCents"])], _due_this_season(_quote), Text.t("company.take_mandatory")]
					+ Parts.overdue_warning(_data["late"]))}})


## "100.000", "US$ 100.000" ou "100000" em centavos; null se não for um valor inteiro.
static func parse_amount(typed: String) -> Variant:
	var digits := typed.replace(Text.t("fmt.currency") % "", "").replace(Text.t("fmt.thousands"), "").replace(" ", "")
	if digits.is_empty() or digits.length() > MAX_DIGITS or not digits.is_valid_int() or digits[0] in ["-", "+"]:
		return null
	return digits.to_int() * DOLLAR


# --- Empréstimos da equipe -----------------------------------------------------

func _add_loans() -> void:
	var active: Array = _data["loans"].filter(func(l: Dictionary) -> bool: return l["status"] == ACTIVE)
	var repaid: Array = _data["loans"].filter(func(l: Dictionary) -> bool: return l["status"] != ACTIVE)
	if _data["loans"].is_empty():
		add_child(View.label_of(Text.t("company.no_loans"), ThemeFactory.LABEL_BODY))
		return
	add_child(View.label_of(Text.t("company.active_loans"), ThemeFactory.LABEL_SECTION))
	if active.is_empty():
		add_child(View.label_of(Text.t("company.no_active_loans"), ThemeFactory.LABEL_BODY))
	_list = UiTouchList.new()
	_list.name = "ActiveLoans"
	_list.set_items(active.map(func(l: Dictionary) -> Dictionary:
		return {"id": l["id"], "title": Text.t("company.balance") % Text.currency(l["balanceCents"]),
				"details": [Text.t("company.installment") % Text.currency(l["installmentCents"]), _paid(l)]}))
	_list.item_activated.connect(_open_loan)
	add_child(_list)
	if repaid.is_empty():
		return
	var lines := Parts.column(Tokens.SPACE_XS)
	lines.name = "RepaidLines"
	lines.visible = _show_repaid
	for l: Dictionary in repaid:
		lines.add_child(View.label_of(Text.t("company.repaid_line") % [Text.currency(l["principalCents"]), _date(l["takenAt"]),
				Text.currency(l["interestPaidCents"])], ThemeFactory.LABEL_AUX))
	add_child(Parts.button_of("Repaid", Text.t("company.repaid") % repaid.size(), func() -> void:
		_show_repaid = not _show_repaid
		lines.visible = _show_repaid))
	add_child(lines)


func _open_loan(id: String) -> void:
	_position = _list.position_state()
	_open = id
	notice = {}
	_render()
	Parts.enter(self)


func _render_detail(l: Dictionary) -> void:
	var card := View.card_of("LoanCard", Text.t("company.loan_of") % Text.currency(l["principalCents"]), [Text.t("company.taken_at") % [_date(l["takenAt"]), l["termMonths"]],
			Text.t("company.balance") % Text.currency(l["balanceCents"]), Text.t("company.installment") % Text.currency(l["installmentCents"]), _paid(l),
			Text.t("company.interest_paid") % Text.currency(l["interestPaidCents"]), Text.t("company.interest_ahead") % Text.currency(l["futureInterestCents"])])
	add_child(card)
	if not l["nextInstallments"].is_empty():
		card.content.add_child(View.label_of(Text.t("company.next_installments"), ThemeFactory.LABEL_BODY))
		for i: Dictionary in l["nextInstallments"].slice(0, NEXT_SHOWN):
			card.content.add_child(View.label_of(Text.t("home.amount_line") % [_date(i["dueAt"]), Text.currency(i["amountCents"])], ThemeFactory.LABEL_AUX))
	Parts.add_note(card.content, notice, PLACE_REPAY)
	if l["status"] != ACTIVE:
		card.content.add_child(View.label_of(Reason.text("loan_already_repaid"), ThemeFactory.LABEL_BODY))
		return
	card.content.add_child(View.label_of(Text.t("company.repay_saves") % Text.currency(l["futureInterestCents"]), ThemeFactory.LABEL_BODY))
	var reason: Variant = "career_ended" if _data["late"]["endedAt"] != null else l["repayReason"]
	card.content.add_child(Parts.button_of("RepayLoan", Text.t("company.repay") % Text.currency(l["balanceCents"]), func() -> void:
		act.call({"place": PLACE_REPAY, "type": REPAY, "payload": {"loanId": l["id"]}, "texts": {},
				"done": Text.t("company.loan_repaid") % Text.currency(l["balanceCents"])}), "" if reason == null else Reason.text(reason)))


func _paid(l: Dictionary) -> String:
	return Text.t("company.paid_of") % [l["paidInstallments"], l["termMonths"]]


func _date(date: Dictionary) -> String:
	return Parts.date_text(date, _data["now"]["instant"])
