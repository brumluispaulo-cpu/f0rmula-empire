extends VBoxContainer
## Propostas a funcionários e pilotos (DEV-028A §4.5): as que aguardam, a última resposta de cada
## profissional e o detalhe de uma resposta. Nome e função vêm de `people:identify`; o
## piloto mostra o papel no lugar da função (DEV-028B §4.5). Quem a consulta não conhece
## fica sem nome e sem toque.

signal person_opened(person_id: String)
signal answer_opened(person_id: String)
signal back_requested
signal roster_requested(person_id: String)
## Jovem: nunca está no Mercado, e a proposta a ele se faz na Academia.
signal youth_requested(person_id: String)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")

var lists: Array[UiTouchList] = []
var _names: CatalogNames
var _who: Dictionary
var _youths := {}


## `who`: código -> {name, functionId}, de `people:identify`; `youths`: `academy:list`, que
## diz quem é jovem hoje (DEV-028C §4.7), porque o papel vale também para piloto.
func _init(names: CatalogNames, who: Dictionary, youths: Array = []) -> void:
	_names = names
	_who = who
	for y: Dictionary in youths:
		_youths[y["personId"]] = true
	add_theme_constant_override(&"separation", Tokens.SPACE_L)


func show_lists(pending: Array, answers: Array) -> void:
	var waiting := View.card_of("PendingOffers", Text.t("market.waiting"), [Text.t("market.waiting_none")] if pending.is_empty() else [])
	_add_list(waiting, pending.map(func(o: Dictionary) -> Dictionary:
		return {"id": o["personId"], "title": _name(o["personId"]), "details": [_what(o), _salary(o)],
				"status": {"kind": UiBadge.Status.NEUTRAL, "text": Text.t("market.answer_on") % Text.date_short(o["respondsAt"])}}), _open_person)
	add_child(waiting)
	var answered := View.card_of("AnsweredOffers", Text.t("market.answered"), [Text.t("market.answered_none" if answers.is_empty() else "market.answered_note")])
	_add_list(answered, newest_first(answers).map(func(a: Dictionary) -> Dictionary:
		return {"id": a["personId"], "title": _name(a["personId"]), "details": [_salary(a), Common.seasons_text(a["durationSeasons"])],
				"status": _result(a)}), answer_opened.emit)
	add_child(answered)


## `in_team` e `is_free`: onde a pessoa está hoje. Em nenhum dos dois, só o texto.
func show_answer(answer: Dictionary, in_team: bool, is_free: bool) -> void:
	var id: String = answer["personId"]
	var card := View.card_of("AnswerCard", _name(id), [View.SEPARATOR.join([_what(answer), _salary(answer), Common.seasons_text(answer["durationSeasons"])])])
	card.header_actions.add_child(Common.button("Back", Text.t("people.back"), back_requested.emit))
	var result := _result(answer)
	card.content.add_child(Common.badge("Result", result["kind"], Text.t("market.answer_dated") % [result["text"], Text.date_long(answer["answeredAt"])]))
	if not answer["accepted"]:
		card.content.add_child(View.label_of(Reason.text(answer["reason"]), ThemeFactory.LABEL_BODY))
	if answer["accepted"] and in_team:
		card.content.add_child(Common.button("SeeInTeam", Text.t("market.see_in_team"), roster_requested.emit.bind(id)))
	elif not answer["accepted"] and (is_free or _youths.has(id)):
		card.content.add_child(Common.button("OfferAgain", Text.t("market.offer_again"), _open_person.bind(id)))
	add_child(card)


func _open_person(id: String) -> void:
	if _youths.has(id):
		youth_requested.emit(id)
	else:
		person_opened.emit(id)


static func newest_first(answers: Array) -> Array:
	var order := range(answers.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var at_a := _date_key(answers[a]["answeredAt"])
		var at_b := _date_key(answers[b]["answeredAt"])
		return at_a > at_b or (at_a == at_b and a < b))
	return order.map(func(i: int) -> Dictionary: return answers[i])


static func _date_key(at: Dictionary) -> Array:
	return [at["season"], at["month"], at["day"], at["hour"]]


func _add_list(card: UiCard, items: Array, open: Callable) -> void:
	if items.is_empty():
		return
	var list := UiTouchList.new()
	list.set_items(items)
	for row in list.rows():
		if not _who.has(row.item_id):
			row.disabled = true
			row.focus_mode = Control.FOCUS_NONE
	list.item_activated.connect(open)
	lists.append(list)
	card.content.add_child(list)


func _name(id: String) -> String:
	return View.person_name(_who[id]["name"] if _who.has(id) else null)


## A função ou, de piloto, o papel proposto.
func _what(offer: Dictionary) -> String:
	if offer["role"] != "":
		return Common.role_text(offer["role"])
	var id: String = offer["personId"]
	return _names.name_of(_who[id]["functionId"]) if _who.has(id) else CatalogNames.NO_NAME


static func _salary(offer: Dictionary) -> String:
	return Text.t("people.per_month") % Text.currency(offer["monthlyCents"])


static func _result(answer: Dictionary) -> Dictionary:
	return {"kind": UiBadge.Status.POSITIVE, "text": Text.t("market.accepted")} if answer["accepted"] \
			else {"kind": UiBadge.Status.WARNING, "text": Text.t("market.refused")}
