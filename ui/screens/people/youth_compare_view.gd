extends "res://ui/screens/people/driver_compare_view.gd"
## Comparação de dois jovens (DEV-028C §4.6): a dos pilotos, com as mesmas proibições,
## sem papel nem contrato. Os pontos ganhos não aparecem: só existem para quem treinou e
## pareceriam vantagem. O detalhe só para leitura (VIEW) é montado pela Academia.


## `youths`: `academy:list` inteira, sem o filtro.
func _init(flow: Flow, youths: Array, names: CatalogNames) -> void:
	super(flow, {"drivers": youths, "free_drivers": []}, names)


static func youths_blocked_reason(youths: Array) -> String:
	return "" if youths.size() >= 2 else Text.t("academy.compare_nobody")


func _show_choice() -> void:
	var fixed := _find(_flow.ids[1 - _flow.side])
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	var title := View.label_of(Text.t("people.compare_with") % View.person_name(fixed["name"]), ThemeFactory.LABEL_SECTION)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	heading.add_child(Common.button("Back", Text.t("people.back"), back_requested.emit))
	add_child(heading)
	if not _flow.message.is_empty():
		add_child(Common.badge("Message", UiBadge.Status.NEUTRAL, _flow.message))
	var others: Array = _data["drivers"].filter(func(y: Dictionary) -> bool: return y["personId"] != fixed["personId"])
	_add_choices("Youths", Text.t("academy.section_youths"), others.map(func(y: Dictionary) -> Dictionary:
		return {"id": y["personId"], "title": View.person_name(y["name"]), "details": [Text.t("people.age") % y["age"], _names.name_of(y["countryId"])]}))


func _show_comparison() -> void:
	var pair: Array = _flow.ids.map(_find)
	var titles: Array = pair.map(func(y: Dictionary) -> String: return View.person_name(y["name"]))
	var heading := View.card_of("Pair", Text.t("people.comparison"), [Text.t("people.compare_note"), Text.t("people.estimate_note")])
	heading.header_actions.add_child(Common.button("Back", Text.t("people.back"), back_requested.emit))
	add_child(heading)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	for side in pair.size():
		top.add_child(_side_box(side, titles[side]))
	heading.content.add_child(top)
	_add_table("Situation", Text.t("people.situation"), titles, [
			_row(Text.t("people.row_age"), pair, func(y: Dictionary) -> String: return Text.t("people.age") % y["age"]),
			_row(Text.t("academy.row_funding"), pair, func(y: Dictionary) -> String:
				return Text.t("academy.state_not_funded" if y["funding"] == null else "academy.state_funded"))])
	_add_table("Salaries", Text.t("people.money"), titles, [
			_row(Text.t("people.row_band"), pair, func(y: Dictionary) -> String: return _if_adult(y, func() -> String: return _names.name_of(y["band"]))),
			_row(Text.t("people.row_titular"), pair, func(y: Dictionary) -> String: return _if_adult(y, func() -> String: return Text.currency(y["titularMonthlyCents"]))),
			_row(Text.t("people.row_reserve"), pair, func(y: Dictionary) -> String: return _if_adult(y, func() -> String: return Text.currency(y["reserveMonthlyCents"])))])
	_add_table("Attributes", Text.t("people.driver_attributes"), titles, range(pair[0]["attributes"].size()).map(func(i: int) -> Dictionary:
		return _row(_names.name_of(pair[0]["attributes"][i]["attributeId"]), pair, func(y: Dictionary) -> String:
			return Text.t("people.compare_value") % [y["attributes"][i]["value"], y["attributes"][i]["potential"]])))


## Só quem já pode assinar tem faixa e pedidos.
static func _if_adult(y: Dictionary, value: Callable) -> String:
	return Text.t("academy.row_from_18") if y["band"] == null else value.call()
