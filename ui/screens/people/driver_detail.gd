extends VBoxContainer
## Detalhe de um piloto (DEV-028B §4.3), o mesmo para contratado, livre e, só leitura,
## rival: quem é, contrato ou pedidos, os 16 atributos, comparação, histórico e a ação.
## O que a linha da consulta não traz não aparece: a do rival não tem potencial, salário,
## faixa nem fim de contrato.
##
## Todo número de atributo é estimativa, na ordem do catálogo, sem média nem destaque.

signal back_requested
signal compare_requested

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiAttributes := preload("res://ui/components/ui_attributes.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const PendingItems := preload("res://core/application/notices/pending_items.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")

var attributes: UiAttributes
var compare_button: UiButton = null
var _action: Control = null
var _go_text := ""


## `person`: linha de `people:drivers`, `market:list {kind: "driver"}` ou `rivals:team`.
## `parts`, todos opcionais: "history", as linhas de `people:history`; "action", o bloco
## do fim (rescisão ou proposta), com "go_text", o botão que leva a ele; "compare": "" se
## pode comparar, senão o motivo. Sem as duas últimas, é só leitura.
func _init(person: Dictionary, now: Dictionary, names: CatalogNames, parts: Dictionary = {}) -> void:
	_action = parts.get("action")
	_go_text = parts.get("go_text", "")
	add_theme_constant_override(&"separation", Tokens.SPACE_L)
	add_child(_identity(person, names))
	if person.has("contractId"):
		add_child(_contract_card(person, now))
	elif person.has("titularMonthlyCents"):
		add_child(_asking_card(person, names))
	add_child(_attributes_card(person, names))
	if parts.has("compare"):
		compare_button = Common.button("Compare", Text.t("people.compare"), compare_requested.emit)
		compare_button.disabled_reason = parts["compare"]
		compare_button.disabled = not str(parts["compare"]).is_empty()
		add_child(compare_button)
	if not parts.get("history", []).is_empty():
		add_child(Common.history_card(parts["history"], Text.t("people.history_here"), names, false))
	add_child(View.label_of(Text.t("people.driver_future"), ThemeFactory.LABEL_AUX))
	if _action != null:
		add_child(_action)


static func band_text(band: String, names: CatalogNames) -> String:
	return Text.t("people.driver_band") % names.name_of(band)


func _identity(person: Dictionary, names: CatalogNames) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Identity"
	row.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override(&"separation", 0)
	texts.add_child(View.label_of(View.person_name(person["name"]), ThemeFactory.LABEL_SECTION))
	var about: Array = [Text.t("people.age") % person["age"]]
	about.append(names.name_of(person["countryId"]) if person.has("countryId") else Common.role_text(person["role"]))
	texts.add_child(View.label_of(View.SEPARATOR.join(about), ThemeFactory.LABEL_BODY))
	row.add_child(texts)
	row.add_child(Common.button("Back", Text.t("people.back"), back_requested.emit))
	return row


func _contract_card(person: Dictionary, now: Dictionary) -> UiCard:
	var card := View.card_of("ContractCard", Text.t("people.driver_contract") % Common.role_text(person["role"]),
			[Text.t("people.contract_dates") % [Text.date_long(person["startDate"]), person["endSeason"]]])
	card.value_text = Text.t("people.per_month") % Text.currency(person["monthlyCents"])
	_add_go_button(card)
	if PendingItems.contract_notice(now, person["endSeason"])["level"] != "":
		var ending := Common.contract_status(person["endSeason"], now)
		card.content.add_child(Common.badge("Ending", ending["kind"], ending["text"]))
		card.content.add_child(View.label_of(Text.t("people.renewal"), ThemeFactory.LABEL_AUX))
	card.content.add_child(View.label_of(Text.t("people.role_fixed"), ThemeFactory.LABEL_AUX))
	return card


func _asking_card(person: Dictionary, names: CatalogNames) -> UiCard:
	var card := View.card_of("AskingCard", Text.t("people.driver_asks"), [
			Text.t("people.asks_titular") % Text.currency(person["titularMonthlyCents"]), Text.t("people.asks_reserve") % Text.currency(person["reserveMonthlyCents"]),
			"%s. %s" % [band_text(person["band"], names), Text.t("people.band_note")]])
	_add_go_button(card)
	return card


## No cabeçalho, para a ação caber na primeira dobra, embora o bloco dela fique no fim.
func _add_go_button(card: UiCard) -> void:
	if not _go_text.is_empty():
		card.header_actions.add_child(Common.button("GoToAction", _go_text, _go_to_action))


func _go_to_action() -> void:
	var scroll := Common.scroll_of(self)
	if scroll != null:
		scroll.scroll_vertical += roundi(_action.global_position.y - scroll.global_position.y)
	Common.focus_first(_action)


func _attributes_card(person: Dictionary, names: CatalogNames) -> UiCard:
	var card := View.card_of("AttributesCard", Text.t("people.driver_attributes"), [])
	card.content.add_child(View.label_of(Text.t("people.estimate_note"), ThemeFactory.LABEL_AUX))
	if person.has("contractId"):
		card.content.add_child(View.label_of(Text.t("people.no_evolution"), ThemeFactory.LABEL_AUX))
	attributes = UiAttributes.new()
	attributes.set_items(person["attributes"].map(func(a: Dictionary) -> Dictionary:
		var gain: int = a.get("gain", 0)
		return {"name": names.name_of(a["attributeId"]), "value": str(a["value"]),
				"potential": Text.t("people.potential") % a["potential"] if a.has("potential") else "",
				"gain": Text.t("people.gain") % gain if gain > 0 else ""}))
	card.content.add_child(attributes)
	return card
