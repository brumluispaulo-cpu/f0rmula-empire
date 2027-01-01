extends VBoxContainer
## Formulário de proposta (DEV-028A §4.4): salário, situação, duração, cotação, avisos e
## envio, nesta ordem, para o salário e o motivo do bloqueio caberem na primeira dobra.
## Para piloto, o papel vem antes (DEV-028B §4.5): trocá-lo volta ao pedido do papel novo.
##
## - `configure()` dos seletores só na montagem e na troca de papel: a cotação atualiza textos, e o toque
##   longo não é interrompido.
## - Enviar lê antes o que está sendo digitado, refaz a cotação e só então pede o envio.
##   Texto que não serve ou valor bloqueado: nada sai, e o motivo fica à vista.
## - Falha de leitura é do painel (`read_failed`).

signal read_failed
## `after_season`: a resposta só chega depois de 31/12, onde esta versão para.
signal send_requested(role: String, monthly_cents: int, seasons: int, after_season: bool)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const CardGrid := preload("res://ui/layout/ui_card_grid.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const SectionPicker := preload("res://ui/components/ui_section_picker.gd")
const UiStepper := preload("res://ui/components/ui_stepper.gd")
const SeasonNotice := preload("res://core/application/time/season_notice.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")

## Passo do salário: US$ 100 por mês. Para piloto, US$ 1.000 a partir de um pedido de
## US$ 10.000.
const SALARY_STEP_CENTS := 10000
const DRIVER_STEP_CENTS := 100000
const DRIVER_STEP_FROM_CENTS := 1000000
const TITULAR := "titular"
const RESERVE := "reserve"
const CENTS := 100
## Mais algarismos que isto não é um salário: passaria do que o número guarda.
const MAX_DIGITS := 15
const PENDING_REASONS := {"insufficient_free_cash": "market.pending_cash", "cap_margin_exceeded": "market.pending_margin"}

## Papel do piloto; null para funcionário.
var roles: SectionPicker = null
var salary: UiStepper
var seasons: UiStepper
var situation: UiBadge
var send_button: UiButton
var quote: Dictionary = {}
var _quotes: Dictionary
var _role := ""
var _ask: Callable
var _now: Dictionary
var _ended := false
var _lines: Dictionary = {}
var _cards: Dictionary = {}


## `quotes`: {papel: cotação do pedido, com a menor duração}; o papel é "" para
## funcionário, e os dois vêm para piloto. `ask`: (papel, salário, temporadas) -> cotação,
## ou null se a consulta falhou. `notes`: avisos de quem recebe a proposta, junto do envio;
## o jovem da academia os tem (DEV-028C §4.7).
func _init(quotes: Dictionary, now: Dictionary, ended: bool, ask: Callable, notes: Array = []) -> void:
	_quotes = quotes
	_role = "" if quotes.has("") else first_role(quotes)
	var first: Dictionary = quotes[_role]
	_ask = ask
	_now = now
	_ended = ended
	add_theme_constant_override(&"separation", Tokens.SPACE_S)
	if _role != "":
		_build_roles()
	# Sem título: os limites do seletor já dizem o que é, e a altura é pouca.
	salary = UiStepper.new()
	salary.name = "Salary"
	add_child(salary)
	situation = Common.badge("Situation", UiBadge.Status.NEUTRAL, "")
	add_child(situation)
	add_child(View.label_of(Text.t("market.duration"), ThemeFactory.LABEL_AUX))
	seasons = UiStepper.new()
	seasons.name = "Seasons"
	add_child(seasons)
	_line(self, "end", ThemeFactory.LABEL_BODY)
	_build_quote()
	for key: String in ["market.note_criteria", "market.note_no_rival", "market.note_duration"]:
		add_child(View.label_of(Text.t(key), ThemeFactory.LABEL_AUX))
	for note: String in notes:
		add_child(View.label_of(note, ThemeFactory.LABEL_BODY))
	send_button = Common.button("Send", "", _on_send, UiButton.Variant.PRIMARY)
	add_child(send_button)
	add_child(View.label_of(Text.t("market.note_no_cancel"), ThemeFactory.LABEL_AUX))
	_configure_salary(first)
	seasons.configure({"min": first["minSeasons"], "max": first["maxSeasons"], "value": first["durationSeasons"], "format": Common.seasons_text,
			"texts": {"name": Text.t("market.duration"), "decrease": Text.t("market.duration_less"), "increase": Text.t("market.duration_more"),
			"min": Text.t("market.limit_min"), "max": Text.t("market.limit_max")}})
	salary.value_changed.connect(_on_changed)
	seasons.value_changed.connect(_on_changed)
	_show_quote(first)


## Titular, se ainda cabe um com as propostas enviadas; senão Reserva; com os dois cheios,
## Titular, que mostra o motivo.
static func first_role(quotes: Dictionary) -> String:
	return RESERVE if quotes[TITULAR]["freeVacanciesWithPending"] == 0 and quotes[RESERVE]["freeVacanciesWithPending"] > 0 else TITULAR


static func step_of(role: String, asking_cents: int) -> int:
	return DRIVER_STEP_CENTS if role != "" and asking_cents >= DRIVER_STEP_FROM_CENTS else SALARY_STEP_CENTS


## Dólares inteiros, com ou sem o símbolo e o separador de milhar do idioma -> centavos;
## null se não serve.
static func parse_dollars(text: String) -> Variant:
	var separator := Text.t("fmt.thousands")
	var clean := text.replace(Text.t("fmt.currency").replace("%s", "").strip_edges(), "").strip_edges()
	var number := RegEx.create_from_string("\\A(\\d+|\\d{1,3}(\\%s\\d{3})+)\\z" % separator)
	var digits := clean.replace(separator, "")
	if number.search(clean) == null or digits.length() > MAX_DIGITS:
		return null
	return digits.to_int() * CENTS


## O único motivo mostrado, ou "" se a proposta pode ser enviada. A vaga vem antes do
## dinheiro, porque é ela que o envio confere.
static func block_reason(q: Dictionary, ended: bool) -> String:
	if ended:
		return Text.t("people.career_ended")
	if q["freeVacancies"] == 0:
		return Reason.text("capacity_exceeded") if q["role"] == "" else Text.t("market.no_place_" + q["role"])
	if q["blockedBy"] != null:
		return Reason.text(q["blockedBy"])
	if q["freeVacanciesWithPending"] == 0:
		return Text.t("market.pending_places")
	if q["blockedWithPending"] != null:
		var key: String = PENDING_REASONS.get(q["blockedWithPending"], "")
		return Reason.text(q["blockedWithPending"]) if key.is_empty() else Text.t(key)
	return ""


## Recusa do comando: no lugar do motivo, sem mexer no que foi escolhido.
func show_refusal(reason: String) -> void:
	_show_situation(UiBadge.Status.CRITICAL, "%s %s" % [reason, Text.t("people.nothing_charged")])


func _on_changed(_value: int) -> void:
	if _role != "":
		_lines["role"].text = Text.t("market.role_fixed")
	_refresh()


func _configure_salary(q: Dictionary) -> void:
	salary.configure({"min": q["askingMonthlyCents"], "max": q["topMonthlyCents"], "step": step_of(_role, q["askingMonthlyCents"]), "value": q["monthlyCents"],
			"format": Text.currency, "parse": parse_dollars, "texts": {"name": Text.t("market.salary"), "decrease": Text.t("market.salary_less"),
			"increase": Text.t("market.salary_more"), "min": Text.t("market.salary_min"), "max": Text.t("market.salary_max"), "invalid": Text.t("market.salary_invalid")}})


# --- Papel ----------------------------------------------------------------------

## As duas opções, com as vagas e o pedido de cada uma. A sem vaga continua à vista.
func _build_roles() -> void:
	roles = SectionPicker.new()
	roles.name = "Roles"
	roles.accessibility_name = Text.t("market.role")
	roles.set_items([TITULAR, RESERVE].map(func(role: String) -> Dictionary:
		var q: Dictionary = _quotes[role]
		return {"id": role, "label": Text.t("market.role_option") % [Common.role_text(role), q["freeVacancies"], Text.currency(q["askingMonthlyCents"])]}))
	roles.select(_role)
	roles.section_selected.connect(_on_role)
	add_child(roles)
	_line(self, "role", ThemeFactory.LABEL_AUX)
	_lines["role"].text = Text.t("market.role_fixed")


func _on_role(role: String) -> void:
	_role = role
	_configure_salary(_quotes[role])
	if _refresh():
		_lines["role"].text = "%s. %s" % [Text.t("market.salary_adjusted"), Text.t("market.role_fixed")]


func _refresh() -> bool:
	var next: Variant = _ask.call(_role, salary.value(), seasons.value())
	if typeof(next) != TYPE_DICTIONARY:
		read_failed.emit()
		return false
	_show_quote(next)
	return true


func _on_send() -> void:
	salary.commit()
	seasons.commit()
	# O aviso do seletor passa para a situação: o próximo toque já envia o valor à vista.
	if salary.error_label.visible:
		_show_situation(UiBadge.Status.CRITICAL, salary.error_label.text)
		salary.error_label.text = ""
		salary.error_label.visible = false
		return
	if _refresh() and block_reason(quote, _ended).is_empty():
		send_requested.emit(_role, salary.value(), seasons.value(), SeasonNotice.passes_end(quote["startsAt"], _now))


# --- Textos da cotação ----------------------------------------------------------

func _build_quote() -> void:
	var grid := CardGrid.new()
	for row: Array in [["cost", ["immediate", "commitment"]], ["payroll", ["before", "after"]], ["cash", ["cash_note"]], ["margin", ["margin_note"]], ["places", ["with_pending"]]]:
		var card := View.card_of("Quote_" + row[0], Text.t("market.quote_" + row[0]), [])
		_cards[row[0]] = card
		for id: String in row[1]:
			_line(card.content, id, ThemeFactory.LABEL_BODY)
		grid.add_child(card)
	add_child(grid)
	if _role != "":
		add_child(View.label_of(Text.t("market.driver_outside_cap"), ThemeFactory.LABEL_BODY))


func _line(parent: Control, id: String, variation: StringName) -> void:
	_lines[id] = View.label_of("", variation)
	parent.add_child(_lines[id])


func _show_quote(q: Dictionary) -> void:
	quote = q
	var starts: Dictionary = q["startsAt"]
	var next_season: bool = starts["season"] != _now["season"]
	_lines["end"].text = Text.t("market.ends") % q["endSeason"]
	_lines["immediate"].text = Text.t("market.paid_on") % [Text.date_long(starts), Text.currency(q["immediateCents"])]
	_lines["commitment"].text = Text.t("market.commitment") % [starts["season"], Text.currency(q["untilSeasonEndCents"])]
	_lines["before"].text = Text.t("market.payroll_before") % Text.currency(q["payrollMonthlyCents"])
	_lines["after"].text = Text.t("market.payroll_after") % Text.currency(q["payrollMonthlyAfterCents"])
	_cards["cash"].title = Text.t("market.quote_cash_today" if next_season else "market.quote_cash")
	_cards["cash"].value_text = Text.currency(q["freeCashCents"])
	_lines["cash_note"].text = Text.t("market.cash_note")
	_cards["margin"].visible = q["insideCap"]
	_cards["margin"].value_text = Text.currency(q["freeMarginCents"])
	_lines["margin_note"].text = Text.t("market.margin_note")
	_cards["places"].value_text = str(q["freeVacancies"])
	_lines["with_pending"].text = Text.t("market.places_with_pending") % q["freeVacanciesWithPending"]
	_lines["with_pending"].visible = q["pendingOffers"] > 0
	send_button.text = Text.t("market.send") % Text.currency(q["monthlyCents"])
	var reason := block_reason(q, _ended)
	send_button.disabled_reason = reason
	send_button.disabled = not reason.is_empty()
	_show_situation(UiBadge.Status.POSITIVE if reason.is_empty() else UiBadge.Status.WARNING, Text.t("market.can_send") if reason.is_empty() else reason)


func _show_situation(status: UiBadge.Status, text: String) -> void:
	situation.status = status
	situation.text = text
