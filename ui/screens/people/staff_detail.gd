extends VBoxContainer
## Detalhe de um funcionário contratado (DEV-028A §4.2 e §4.6): quem é, contrato, faixa
## salarial, histórico e rescisão, pelo bloco comum. Quem confirma e executa é o painel.
## `identity` e `extra_cards` servem também à pessoa livre, em Mercado.

signal back_requested
signal terminate_requested

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const PendingItems := preload("res://core/application/notices/pending_items.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")
const TerminationBlock := preload("res://ui/screens/people/termination_block.gd")

var terminate_button: UiButton


## `person`: linha de `people:staff`; `refused`: motivo da última recusa, ou "";
## `ended`: a carreira terminou, o que a cotação não diz.
func _init(person: Dictionary, quote: Dictionary, history: Array, now: Dictionary, refused: String, ended: bool, names: CatalogNames) -> void:
	add_theme_constant_override(&"separation", Tokens.SPACE_L)
	add_child(identity(person, names, back_requested.emit))
	add_child(_contract_card(person, now))
	var termination := TerminationBlock.new(quote, now, refused, ended)
	termination.terminate_requested.connect(terminate_requested.emit)
	terminate_button = termination.button
	add_child(termination)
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
	texts.add_child(View.label_of(View.SEPARATOR.join([names.name_of(person["functionId"]), Text.t("people.band_%d" % person["band"])]), ThemeFactory.LABEL_BODY))
	row.add_child(texts)
	row.add_child(Common.button("Back", Text.t("people.back"), back))
	return row


## O que vem depois do contrato ou da proposta: pessoa, faixa, atributos e histórico.
static func extra_cards(person: Dictionary, history: Array, names: CatalogNames) -> Array:
	return [View.card_of("PersonCard", Text.t("people.person"), [Text.t("people.age") % person["age"], Text.t("people.country") % names.name_of(person["countryId"]),
			Text.t("people.department") % names.name_of(person["departmentId"])]),
			View.card_of("BandCard", Text.t("people.band_%d" % person["band"]), [Text.t("people.band_note"), Text.t("people.attributes_blocked")]),
			Common.history_card(history, Text.t("people.history_here"), names, false)]


static func _contract_card(person: Dictionary, now: Dictionary) -> UiCard:
	var card := View.card_of("ContractCard", Text.t("people.contract"), [Text.t("people.contract_dates") % [Text.date_long(person["startDate"]), person["endSeason"]]])
	card.value_text = Text.t("people.per_month") % Text.currency(person["monthlyCents"])
	var notice := PendingItems.contract_notice(now, person["endSeason"])
	if notice["level"] != "":
		card.content.add_child(Common.badge("Ending", Common.notice_status(notice["level"]), Text.t("people.ends_in") % View.days_text(notice["days"])))
		card.content.add_child(View.label_of(Text.t("people.renewal"), ThemeFactory.LABEL_AUX))
	return card
