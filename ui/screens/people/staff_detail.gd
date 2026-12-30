extends VBoxContainer
## Detalhe de um funcionário contratado (DEV-028A §4.2 e §4.6): quem é, contrato, faixa
## salarial, histórico e rescisão. A cotação vem pronta de `people:terminate_quote`;
## quem confirma e executa é o painel. `identity` e `extra_cards` servem também à pessoa
## livre, em Mercado.

signal back_requested
signal terminate_requested

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const PendingItems := preload("res://core/application/notices/pending_items.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")

var terminate_button: UiButton


## `person`: linha de `people:staff`; `refused`: motivo da última recusa, ou "";
## `ended`: a carreira terminou, o que a cotação não diz.
func _init(person: Dictionary, quote: Dictionary, history: Array, now: Dictionary, refused: String, ended: bool, names: CatalogNames) -> void:
	add_theme_constant_override(&"separation", Tokens.SPACE_L)
	add_child(identity(person, names, back_requested.emit))
	add_child(_contract_card(person, now))
	add_child(_termination_card(quote, now, refused, ended))
	for card: UiCard in extra_cards(person, history, names):
		add_child(card)


## Nome, função e faixa salarial, com o botão de voltar ao lado.
static func identity(person: Dictionary, names: CatalogNames, back: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Identity"
	row.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override(&"separation", 0)
	texts.add_child(View.label_of(View.person_name(person["name"]), ThemeFactory.LABEL_SECTION))
	texts.add_child(View.label_of(View.SEPARATOR.join([names.name_of(person["functionId"]), Text.t("people.staff.band_%d" % person["band"])]), ThemeFactory.LABEL_BODY))
	row.add_child(texts)
	row.add_child(Common.button("Back", Text.t("people.back"), back))
	return row


## O que vem depois do contrato ou da proposta: pessoa, faixa, atributos e histórico.
static func extra_cards(person: Dictionary, history: Array, names: CatalogNames) -> Array:
	return [View.card_of("PersonCard", Text.t("people.person"), [Text.t("people.age") % person["age"], Text.t("people.country") % names.name_of(person["countryId"]),
			Text.t("people.department") % names.name_of(person["departmentId"])]),
			View.card_of("BandCard", Text.t("people.staff.band_%d" % person["band"]), [Text.t("people.band_note"), Text.t("people.staff.attributes_blocked")]),
			Common.history_card(history, Text.t("people.history_here"), names, false)]


static func _contract_card(person: Dictionary, now: Dictionary) -> UiCard:
	var card := View.card_of("ContractCard", Text.t("people.contract"), [Text.t("people.contract_dates") % [Text.date_long(person["startDate"]), person["endSeason"]]])
	card.value_text = Text.t("people.per_month") % Text.currency(person["monthlyCents"])
	var notice := PendingItems.contract_notice(now, person["endSeason"])
	if notice["level"] != "":
		card.content.add_child(Common.badge("Ending", Common.notice_status(notice["level"]), Text.t("people.ends_in") % View.days_text(notice["days"])))
		card.content.add_child(View.label_of(Text.t("people.renewal"), ThemeFactory.LABEL_AUX))
	return card


func _termination_card(quote: Dictionary, now: Dictionary, refused: String, ended: bool) -> UiCard:
	var card := View.card_of("TerminationCard", Text.t("people.termination"), quote_lines(quote, now))
	if not refused.is_empty():
		card.content.add_child(Common.badge("Refused", UiBadge.Status.CRITICAL, "%s %s" % [refused, Text.t("people.nothing_charged")]))
	terminate_button = Common.button("Terminate", Text.t("people.terminate"), terminate_requested.emit, UiButton.Variant.CRITICAL)
	if ended or quote["blockedBy"] != null:
		terminate_button.disabled_reason = Text.t("people.career_ended") if ended else Reason.text(quote["blockedBy"])
		terminate_button.disabled = true
	card.content.add_child(terminate_button)
	return card


## Multa e vencimento, folha, vencido e caixa livre: os mesmos no detalhe e no diálogo.
## Sem `dueAt`, a multa é à vista.
static func quote_lines(quote: Dictionary, now: Dictionary) -> Array:
	var penalty := Text.currency(quote["penaltyCents"])
	var due: Variant = quote.get("dueAt")
	var lines: Array = []
	if due == null:
		lines.append(Text.t("people.penalty_now") % penalty)
	else:
		lines.append(Text.t("people.penalty_later") % [penalty, Text.date_long(due)])
		if due["season"] > now["season"]:
			lines.append(Text.t("people.penalty_next_season") % due["season"])
	lines.append(Text.t("people.payroll_freed") % Text.currency(quote["cancelledPayrollCents"]))
	if quote["overdueCents"] > 0:
		lines.append(Text.t("people.salary_overdue") % Text.currency(quote["overdueCents"]))
	lines.append(Text.t("people.free_cash_after") % Text.currency(quote["freeCashAfterCents"]))
	return lines


## Textos da confirmação (contrato `confirm_requested`).
static func confirmation(person: Dictionary, quote: Dictionary, now: Dictionary) -> Dictionary:
	return {"title": Text.t("people.terminate_title") % View.person_name(person["name"]),
			"message": "\n".join(quote_lines(quote, now) + [Text.t("people.terminate_warning")]),
			"confirm": Text.t("people.terminate_confirm") % Text.currency(quote["penaltyCents"])}
