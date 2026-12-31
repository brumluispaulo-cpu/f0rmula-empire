extends VBoxContainer
## Empresa / Contratos (DEV-027B §4.4): os sete espaços de patrocínio e o detalhe de cada
## um, o investidor e a reputação. O que entra por mês e o vencimento vêm de consultas.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const PendingItems := preload("res://core/application/notices/pending_items.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Parts := preload("res://ui/screens/company/movements_view.gd")

const QUERIES := {"now": ["calendar:now"], "offers": ["commercial:offers"], "contracts": ["commercial:contracts"],
		"investor": ["commercial:investor"], "reputation": ["commercial:reputation"], "late": ["economy:delinquency"]}
const ACCEPT := "commercial:accept_offer"
const DECLINE := "commercial:decline_offer"
const PLACE_SLOT := "slot"
const PLACE_LIST := "list"
const NOTICE_STATUS := {PendingItems.INFO: UiBadge.Status.NEUTRAL, PendingItems.IMPORTANT: UiBadge.Status.WARNING}

var ask: Callable
var act: Callable
var _notice: Dictionary = {}
var _names: CatalogNames
var _data: Dictionary = {}
var _open := ""  # slotId no detalhe
var _wanted := ""  # item pedido enquanto a leitura falhava
var _position: Dictionary = {}
var _list: UiTouchList


func setup(ask_query: Callable, act_on: Callable, _shortcut: Callable, names: CatalogNames) -> void:
	ask = ask_query
	act = act_on
	_names = names
	add_theme_constant_override(&"separation", Tokens.SPACE_M)


## Catálogo sem patrocinadores é erro de leitura, não espaço vazio.
func reload() -> void:
	_data = Parts.read_all(ask, QUERIES)
	if not _data.is_empty() and _data["offers"]["catalogMissing"]:
		_data = {}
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


## Espaço (`sponsor_slot:*`), mesmo que a oferta já tenha vencido, ou contrato, que abre
## no espaço dele; "" é o começo da lista.
func open_item(item_id: String) -> bool:
	restart()
	_position = {}
	if _data.is_empty():
		_wanted = item_id
		return true
	var slot_id := item_id
	for c: Dictionary in _data["contracts"]:
		if c["id"] == item_id:
			slot_id = c["slotId"]
	var known: bool = slot_id.is_empty() or _data["offers"]["slots"].any(func(s: Dictionary) -> bool: return s["slotId"] == slot_id)
	if known:
		_open = slot_id
	else:
		_notice = {"place": PLACE_LIST, "ok": false, "text": Text.t("company.item_gone")}
	_render()
	return known


func handle_back() -> bool:
	if _open.is_empty() or _data.is_empty():
		return false
	restart()
	_render()
	if _position.is_empty():
		Parts.enter(self)
	else:
		_list.restore_position(_position)
	return true


func _render() -> void:
	Parts.clear(self)
	if _data.is_empty():
		add_child(Parts.error_of("company.subject_contracts", reload))
		return
	for slot: Dictionary in _data["offers"]["slots"]:
		if slot["slotId"] == _open:
			_render_slot(slot)
			return
	Parts.add_note(self, _notice, PLACE_LIST)
	add_child(View.label_of(Text.t("company.slots"), ThemeFactory.LABEL_SECTION))
	_list = UiTouchList.new()
	_list.name = "Slots"
	_list.set_items(_data["offers"]["slots"].map(_list_item))
	_list.item_activated.connect(func(id: String) -> void:
		_position = _list.position_state()
		_open = id
		_notice = {}
		_render()
		Parts.enter(self))
	add_child(_list)
	add_child(_investor_card())
	add_child(_reputation_card())


func _list_item(slot: Dictionary) -> Dictionary:
	var item := {"id": slot["slotId"], "title": _names.name_of(slot["slotId"])}
	var contract := _contract_in(slot["slotId"])
	if not contract.is_empty():
		item["details"] = [_names.name_of(contract["sponsorId"]), Text.t("company.value_until") % [Text.currency(contract["season1ValueCents"]), contract["endSeason"]]]
		var ending := PendingItems.contract_notice(_today(), contract["endSeason"])
		if ending["level"] != "":
			item["status"] = {"kind": NOTICE_STATUS[ending["level"]], "text": Text.t("company.expires_at_end")}
		return item
	var offers: Array = slot["offers"]
	if offers.is_empty():
		item["details"] = [_vacant_text()]
	else:
		var until := _date(offers[0]["expiresAt"])
		item["details"] = [Text.t("company.offers_one") % until if offers.size() == 1 else Text.t("company.offers_many") % [offers.size(), until]]
	return item


## Pela data que a seção guarda, nunca pelo mês; na carreira encerrada, sem data (N2).
func _vacant_text() -> String:
	if _data["late"]["endedAt"] != null:
		return Text.t("company.no_offers")
	var next: Variant = _data["offers"]["nextOffersAt"]
	return Text.t("company.no_more_offers") if next == null else Text.t("company.no_offers_until") % _date(next)


func _contract_in(slot_id: String) -> Dictionary:
	for c: Dictionary in _data["contracts"]:
		if c["slotId"] == slot_id:
			return c
	return {}


# --- Detalhe do espaço ---------------------------------------------------------

func _render_slot(slot: Dictionary) -> void:
	add_child(View.label_of(_names.name_of(slot["slotId"]), ThemeFactory.LABEL_SECTION))
	Parts.add_note(self, _notice, PLACE_SLOT)
	var contract := _contract_in(slot["slotId"])
	if not contract.is_empty():
		add_child(_contract_card(contract))
	elif slot["offers"].is_empty():
		add_child(View.label_of(_vacant_text(), ThemeFactory.LABEL_BODY))
	else:
		add_child(View.label_of(Text.t("company.no_haggling"), ThemeFactory.LABEL_AUX))
		for offer: Dictionary in slot["offers"]:
			add_child(_offer_card(offer))


func _offer_card(offer: Dictionary) -> UiCard:
	var plan: Dictionary = offer["plan"]
	var card := View.card_of("Offer", _names.name_of(offer["sponsorId"]), [Text.t("company.this_season")])
	card.value_text = Text.currency(offer["season1ValueCents"])
	for text: String in [Text.t("company.annual_value") % Text.currency(offer["annualValueCents"]), _duration(offer), Text.t("company.on_signing") % Text.currency(plan["dueNowCents"])] \
			+ _monthly(plan) + [Text.t("company.final_share") % Text.currency(plan["finalShareCents"]), Text.t("company.valid_until") % _date(offer["expiresAt"])]:
		_line(card, text)
	if offer["durationSeasons"] > 1:
		_line(card, Text.t("company.next_seasons"))
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override(&"h_separation", Tokens.SPACE_M)
	buttons.add_theme_constant_override(&"v_separation", Tokens.SPACE_S)
	var reason := "" if _data["late"]["endedAt"] == null else Reason.text("career_ended")
	buttons.add_child(Parts.button_of("Accept", Text.t("company.sign"), _ask_accept.bind(offer), reason, UiButton.Variant.PRIMARY))
	buttons.add_child(Parts.button_of("Decline", Text.t("company.decline"), _ask_decline.bind(offer), reason))
	card.content.add_child(buttons)
	return card


## As parcelas depois da assinatura; em dezembro, não há nenhuma.
func _monthly(plan: Dictionary) -> Array:
	var amount := Text.currency(plan["installmentCents"])
	match plan["installments"]:
		0:
			return [Text.t("company.monthly_none")]
		1:
			return [Text.t("company.monthly_one") % amount]
	var lines: Array = [Text.t("company.monthly_many") % [amount, plan["installments"]]]
	if plan["lastInstallmentCents"] != plan["installmentCents"]:
		lines.append(Text.t("company.monthly_last") % Text.currency(plan["lastInstallmentCents"]))
	return lines


static func _duration(offer: Dictionary) -> String:
	if offer["durationSeasons"] == 1:
		return Text.t("company.duration_one") % offer["endSeason"]
	return Text.t("company.duration_many") % [offer["durationSeasons"], offer["endSeason"]]


func _contract_card(c: Dictionary) -> UiCard:
	var card := View.card_of("ContractCard", _names.name_of(c["sponsorId"]), [Text.t("company.this_season")])
	card.value_text = Text.currency(c["season1ValueCents"])
	var schedule: Array = c["schedule"]
	for text: String in [Text.t("company.signed_at") % _date(c["signedAt"]), _duration(c),
			Text.t("company.no_installments") if schedule.is_empty() else Text.t("company.next_installment") % [Text.currency(schedule[0]["amountCents"]), _date(schedule[0]["dueAt"])],
			Text.t("company.remaining") % Text.currency(c["remainingCents"]), Text.t("company.final_share") % Text.currency(c["finalShareCents"])]:
		_line(card, text)
	var ending := PendingItems.contract_notice(_today(), c["endSeason"])
	if ending["level"] != "":
		var badge := UiBadge.new()
		badge.name = "Ending"
		badge.status = NOTICE_STATUS[ending["level"]]
		badge.text = Text.t("company.expires_at_end")
		card.content.add_child(badge)
		_line(card, Text.t("company.renewal"))
	return card


# --- Investidor e reputação ----------------------------------------------------

func _investor_card() -> UiCard:
	var i: Dictionary = _data["investor"]
	return View.card_of("InvestorCard", Text.t("company.investor"), [_names.name_of(i["investorId"]), Text.t("company.investor_profile") % _names.name_of(i["profileId"]),
			Text.t("company.investor_capital") % Text.currency(i["capitalCents"]), Text.t("company.investor_target") % i["targetConstructorsPosition"], Text.t("company.investor_later")])


func _reputation_card() -> UiCard:
	var r: Dictionary = _data["reputation"]
	return View.card_of("ReputationCard", Text.t("company.reputation"), [Text.t("company.reputation_points") % [Text.tenths(r["tenths"]), Text.catalog_name(r["band"])],
			Text.t("company.reputation_effect") % Parts.percent(r["multiplierBp"]), Text.t("company.reputation_later")])


# --- Pedidos -------------------------------------------------------------------

func _ask_accept(offer: Dictionary) -> void:
	var brand := _names.name_of(offer["sponsorId"])
	var plan: Dictionary = offer["plan"]
	act.call({"place": PLACE_SLOT, "type": ACCEPT, "payload": {"offerId": offer["id"]}, "done": Text.t("company.signed") % brand,
			"texts": {"title": Text.t("company.sign_title") % brand, "confirm": Text.t("company.sign_with") % brand,
			"message": "\n".join([_names.name_of(offer["slotId"]) + ". " + _duration(offer), Text.t("company.on_signing") % Text.currency(plan["dueNowCents"])]
					+ _monthly(plan) + [Text.t("company.final_share") % Text.currency(plan["finalShareCents"]), Text.t("company.others_leave"),
					Text.t("company.no_rescission")] + Parts.overdue_warning(_data["late"]))}})


func _ask_decline(offer: Dictionary) -> void:
	var brand := _names.name_of(offer["sponsorId"])
	var lines: Array = [Text.t("company.decline_final")]
	if _data["offers"]["nextOffersAt"] != null:
		lines.append(Text.t("company.another_may_come") % _date(_data["offers"]["nextOffersAt"]))
	act.call({"place": PLACE_SLOT, "type": DECLINE, "payload": {"offerId": offer["id"]}, "done": Text.t("company.declined") % brand,
			"texts": {"title": Text.t("company.decline_title") % brand, "message": "\n".join(lines), "confirm": Text.t("company.decline_confirm")}})


func _line(card: UiCard, text: String) -> void:
	card.content.add_child(View.label_of(text, ThemeFactory.LABEL_BODY))


func _today() -> Dictionary:
	return _data["now"]["instant"]


func _date(date: Dictionary) -> String:
	return Parts.date_text(date, _today())
