extends VBoxContainer
## Detalhe de um jovem (DEV-028C §4.3): quem é, o botão da ação principal, financiamento,
## contrato profissional, atributos, observação e comparação. Só leitura: a comparação o
## abre assim, sem nenhuma ação nem atalho.
##
## Nenhum preço, vaga, limite ou motivo nasce aqui: tudo vem das consultas lidas pelo painel.

signal back_requested
signal shortcut(area: String, tab: String, item_id: String)
signal priorities_requested
signal fund_requested
signal end_requested
signal watch_requested(watch: bool)
signal compare_requested

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiAttributes := preload("res://ui/components/ui_attributes.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const SeasonNotice := preload("res://core/application/time/season_notice.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")
const DriverDetail := preload("res://ui/screens/people/driver_detail.gd")

const NO_VACANCY := "no_vacancy"
const TRAINING_CENTER := "facility:training_center"

var attributes: UiAttributes
## null em só leitura.
var compare_button: UiButton = null
var watch_button: UiButton = null
var _youth: Dictionary
var _data: Dictionary
var _parts: Dictionary
var _names: CatalogNames
var _read_only: bool
var _funding_card: UiCard
var _contract_card: UiCard


## `data`: `now`, `capacity`, `works`, `filter` e, sem financiamento, `quote`.
## `parts`, vazio = só leitura: "status", estado da linha; "priorities", a escolha ainda não
## enviada; "sent", a proposta pendente ou {}; "offer", o formulário ou o aviso de proposta
## enviada, null antes dos 18; "ended"; "refused", {bloco: motivo}; "compare", "" ou o motivo.
func _init(youth: Dictionary, data: Dictionary, names: CatalogNames, parts: Dictionary = {}) -> void:
	_youth = youth
	_data = data
	_names = names
	_parts = parts
	_read_only = parts.is_empty()
	add_theme_constant_override(&"separation", Tokens.SPACE_L)
	add_child(_identity())
	_funding_card = View.card_of("FundingCard", Text.t("academy.funding"), [])
	_contract_card = View.card_of("ContractCard", Text.t("academy.contract"), [])
	if not _read_only and parts["sent"].is_empty():
		add_child(_main_action())
	if youth["funding"] != null:
		_fill_funded(youth["funding"])
	elif _read_only:
		_say(_funding_card, Text.t("academy.state_not_funded"))
	else:
		_fill_not_funded(data["quote"])
	add_child(_funding_card)
	_fill_contract()
	add_child(_contract_card)
	add_child(_attributes_card())
	if not _read_only:
		_add_last_actions()


func _identity() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Identity"
	row.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override(&"separation", 0)
	texts.add_child(View.label_of(View.person_name(_youth["name"]), ThemeFactory.LABEL_SECTION))
	texts.add_child(View.label_of(View.SEPARATOR.join([Text.t("people.age") % _youth["age"], _names.name_of(_youth["countryId"])]), ThemeFactory.LABEL_BODY))
	var status: Dictionary = _parts.get("status", {})
	if not status.is_empty():
		texts.add_child(Common.badge("Status", status["kind"], status["text"]))
	row.add_child(texts)
	row.add_child(Common.button("Back", Text.t("people.back"), back_requested.emit))
	return row


## Um só, que leva ao bloco da ação; as outras continuam nos blocos delas. Com proposta
## pendente não há nenhum (conferência do PR 199, N1).
func _main_action() -> Control:
	var funded: bool = _youth["funding"] != null
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", Tokens.SPACE_M)
	if _youth["band"] == null:
		row.add_child(Common.button("GoToAction", Text.t("academy.go_priorities" if funded else "academy.go_fund"), _go_to.bind(_funding_card)))
		return row
	row.add_child(Common.button("GoToAction", Text.t("academy.go_offer"), _go_to.bind(_contract_card)))
	if funded:
		var note := View.label_of(Text.t("academy.signing_ends"), ThemeFactory.LABEL_BODY)
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(note)
	return row


func _go_to(block: Control) -> void:
	var scroll := Common.scroll_of(self)
	if scroll != null:
		scroll.scroll_vertical += roundi(block.global_position.y - scroll.global_position.y)
	Common.focus_first(block)


static func _say(card: UiCard, text: String, variation: StringName = ThemeFactory.LABEL_BODY) -> void:
	card.content.add_child(View.label_of(text, variation))


# --- Financiamento --------------------------------------------------------------

func _fill_not_funded(quote: Dictionary) -> void:
	for line: Array in [["academy.entry", "entryCents"], ["academy.monthly", "monthlyCents"], ["academy.until_end", "untilSeasonEndCents"], ["academy.free_cash", "freeCashCents"]]:
		_say(_funding_card, Text.t(line[0]) % Text.currency(quote[line[1]]))
	_add_priorities(_parts["priorities"], Text.t("academy.choose"))
	if _parts["priorities"].is_empty():
		_say(_funding_card, Text.t("academy.no_priority"))
	if not _parts["sent"].is_empty():
		_funding_card.content.add_child(Common.badge("FundWhileSent", UiBadge.Status.WARNING, Text.t("academy.fund_while_sent")))
	_add_refusal(_funding_card, "funding")
	var fund := Common.button("Fund", Text.t("academy.fund") % Text.currency(quote["entryCents"]), fund_requested.emit, UiButton.Variant.PRIMARY)
	var reason := ""
	if _parts["ended"]:
		reason = Text.t("people.career_ended")
	elif quote["blockedBy"] == NO_VACANCY:
		reason = Text.t("academy.needs_centre" if _data["capacity"]["level"] == 0 else "academy.places_taken")
	elif quote["blockedBy"] != null:
		reason = Reason.text(quote["blockedBy"])
	_block(fund, reason)
	_funding_card.content.add_child(fund)
	if quote["blockedBy"] == NO_VACANCY:
		add_centre_notice(_funding_card.content, _data, shortcut.emit)
	for key: String in ["academy.note_cash", "academy.note_training", "academy.note_priorities"]:
		_say(_funding_card, Text.t(key), ThemeFactory.LABEL_AUX)


## Nunca diz "paga" nem que treinou: quitar depois a mensalidade vencida apaga o atraso, e
## nenhuma consulta guarda que o treino daquele mês foi perdido.
func _fill_funded(funding: Dictionary) -> void:
	_say(_funding_card, Text.t("academy.since") % Text.date_short(funding["since"]))
	_say(_funding_card, Text.t("academy.paid") % Text.currency(funding["paidFeesCents"]))
	var month: String = Text.date_short({"month": _data["now"]["month"], "day": 1})
	if funding["monthPaid"]:
		_say(_funding_card, Text.t("academy.fee_clear") % month)
	else:
		_funding_card.content.add_child(Common.badge("FeeLate", UiBadge.Status.CRITICAL, Text.t("academy.fee_late") % month))
	if funding["overdueCents"] > 0:
		_say(_funding_card, Text.t("academy.overdue") % Text.currency(funding["overdueCents"]))
		if not _read_only:
			_funding_card.content.add_child(Common.button("SeeFinances", Text.t("academy.see_finances"), shortcut.emit.bind("company", "finances", "")))
	_add_priorities(funding["priorities"], Text.t("academy.swap"))
	if _read_only:
		return
	_say(_funding_card, Text.t("academy.gains_stay"), ThemeFactory.LABEL_AUX)
	_add_refusal(_funding_card, "funding")
	var end := Common.button("EndFunding", Text.t("academy.end"), end_requested.emit, UiButton.Variant.CRITICAL)
	_block(end, Text.t("people.career_ended") if _parts["ended"] else "")
	_funding_card.content.add_child(end)


func _add_priorities(ids: Array, action: String) -> void:
	var names: String = Text.t("academy.priorities_none") if ids.is_empty() else ", ".join(ids.map(_names.name_of))
	_say(_funding_card, Text.t("academy.priorities") % names)
	if _read_only:
		return
	var b := Common.button("Priorities", action, priorities_requested.emit)
	b.accessible_name = "%s, %s" % [action, Text.t("academy.go_priorities")]
	if _parts["ended"]:
		_block(b, Text.t("people.career_ended"))
		b.custom_minimum_size.x = Tokens.CARD_MIN_WIDTH  # o botão é curto, e o motivo sob ele quebraria em muitas linhas
	_funding_card.content.add_child(b)


func _add_refusal(card: UiCard, block: String) -> void:
	if _parts["refused"].has(block):
		card.content.add_child(Common.badge("Refused", UiBadge.Status.CRITICAL, "%s %s" % [_parts["refused"][block], Text.t("people.nothing_charged")]))


static func _block(b: UiButton, reason: String) -> void:
	b.disabled_reason = reason
	b.disabled = not reason.is_empty()


## O que falta ao Centro de treinamento para haver vaga, com o atalho para ele: construir,
## melhorar ou, em obra, a data. Vale também para a lista dos financiados.
static func add_centre_notice(parent: Control, data: Dictionary, open: Callable) -> void:
	var capacity: Dictionary = data["capacity"]
	if capacity["isMaximum"]:
		parent.add_child(View.label_of(Text.t("academy.places_maximum") % capacity["maxCapacity"], ThemeFactory.LABEL_BODY))
		return
	var work: Array = data["works"].filter(func(w: Dictionary) -> bool: return w["facilityId"] == TRAINING_CENTER)
	var building: bool = capacity["level"] == 0
	var text := ""
	if work.is_empty():
		text = Text.t("academy.build_centre" if building else "academy.upgrade_centre")
	else:
		var ready: Dictionary = work[0]["completesAt"]
		text = Text.t("academy.centre_ready" if building else "academy.centre_upgrade") % (
				Text.date_short(ready) if ready["season"] == data["now"]["season"] else Text.date_long(ready))
		text += Text.t("academy.stops_at_end") if SeasonNotice.passes_end(ready, data["now"]) else ""
	parent.add_child(View.label_of(text, ThemeFactory.LABEL_BODY))
	parent.add_child(Common.button("SeeCentre", Text.t("academy.see_centre"), open.bind("company", "facilities", TRAINING_CENTER)))


# --- Contrato, atributos e o resto ----------------------------------------------

func _fill_contract() -> void:
	if _youth["band"] == null:
		_say(_contract_card, Text.t("academy.from_18"))
		return
	_say(_contract_card, Text.t("people.asks_titular") % Text.currency(_youth["titularMonthlyCents"]))
	_say(_contract_card, Text.t("people.asks_reserve") % Text.currency(_youth["reserveMonthlyCents"]))
	_say(_contract_card, "%s. %s" % [DriverDetail.band_text(_youth["band"], _names), Text.t("people.band_note")])
	if not _read_only:
		_contract_card.content.add_child(_parts["offer"])


func _attributes_card() -> UiCard:
	var priorities: Array = [] if _youth["funding"] == null else _youth["funding"]["priorities"]
	var card := View.card_of("AttributesCard", Text.t("people.driver_attributes"), [])
	_say(card, Text.t("people.estimate_note"), ThemeFactory.LABEL_AUX)
	attributes = UiAttributes.new()
	attributes.set_items(_youth["attributes"].map(func(a: Dictionary) -> Dictionary:
		return {"name": _names.name_of(a["attributeId"]), "value": str(a["value"]), "potential": Text.t("people.potential") % a["potential"],
				"mark": Text.t("academy.priority_mark") if priorities.has(a["attributeId"]) else "",
				"gain": Text.t("people.gain") % a["gain"] if a["gain"] > 0 else ""}))
	card.content.add_child(attributes)
	return card


func _add_last_actions() -> void:
	var filter: Dictionary = _data["filter"]
	var watched: bool = _youth["watched"]
	watch_button = Common.button("Watch", Text.t("academy.unwatch" if watched else "academy.watch"), watch_requested.emit.bind(not watched))
	var reason := ""
	if _parts["ended"]:
		reason = Text.t("people.career_ended")
	elif not watched and filter["watched"] >= filter["maxWatched"]:
		reason = "%s %s" % [Reason.text("watchlist_full"), Text.t("academy.limit") % filter["maxWatched"]]
	_block(watch_button, reason)
	compare_button = Common.button("Compare", Text.t("people.compare"), compare_requested.emit)
	_block(compare_button, _parts["compare"])
	if _parts["refused"].has("watch"):
		add_child(Common.badge("RefusedWatch", UiBadge.Status.CRITICAL, "%s %s" % [_parts["refused"]["watch"], Text.t("people.nothing_charged")]))
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", Tokens.SPACE_S)
	row.add_theme_constant_override(&"v_separation", Tokens.SPACE_S)
	row.add_child(watch_button)
	row.add_child(compare_button)
	add_child(row)
