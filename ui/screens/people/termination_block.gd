extends "res://ui/components/ui_card.gd"
## Bloco de rescisão, o mesmo para funcionário e piloto (DEV-028A §4.6, DEV-028B §4.3):
## quanto custa, por que não pode e o botão. A cotação vem pronta de
## `people:terminate_quote`; quem confirma e executa é o painel.

signal terminate_requested

const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")

var button: UiButton


## `refused`: motivo da última recusa, ou ""; `ended`: a carreira terminou, o que a
## cotação não diz.
func _init(quote: Dictionary, now: Dictionary, refused: String, ended: bool) -> void:
	super()
	name = "TerminationCard"
	title = Text.t("people.termination")
	for line: String in quote_lines(quote, now):
		content.add_child(View.label_of(line, ThemeFactory.LABEL_BODY))
	if not refused.is_empty():
		content.add_child(Common.badge("Refused", UiBadge.Status.CRITICAL, "%s %s" % [refused, Text.t("people.nothing_charged")]))
	button = Common.button("Terminate", Text.t("people.terminate"), terminate_requested.emit, UiButton.Variant.CRITICAL)
	if ended or quote["blockedBy"] != null:
		button.disabled_reason = Text.t("people.career_ended") if ended else Reason.text(quote["blockedBy"])
		button.disabled = true
	content.add_child(button)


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


## Textos da confirmação (contrato `confirm_requested`). `notes`: avisos próprios de quem
## sai, antes do aviso comum.
static func confirmation(person: Dictionary, quote: Dictionary, now: Dictionary, notes: Array = []) -> Dictionary:
	return {"title": Text.t("people.terminate_title") % View.person_name(person["name"]),
			"message": "\n".join(quote_lines(quote, now) + notes + [Text.t("people.terminate_warning")]),
			"confirm": Text.t("people.terminate_confirm") % Text.currency(quote["penaltyCents"])}
