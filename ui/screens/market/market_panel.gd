extends VBoxContainer
## Painel da área Mercado (DEV-028A §4.1): aba Contratações, com as funções, as pessoas
## livres de uma função, a proposta e a lista de propostas. Contrato dos painéis:
## ui/composition/area_panels.gd.
##
## - Cada mudança de lugar relê tudo; falha de leitura não deixa dado antigo à vista.
## - Voltar: da pessoa à lista de onde veio; das pessoas às funções; da resposta às
##   propostas, sempre na mesma posição. Trocar de seção não cria passo.
## - A última seção vale enquanto a sessão durar, também ao reabrir a área.

signal state_changed
signal confirm_requested(texts: Dictionary, on_confirm: Callable)
signal open_area_requested(area: String, tab: String, item_id: String)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const SectionPicker := preload("res://ui/components/ui_section_picker.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const Command := preload("res://core/contracts/command.gd")
const Result := preload("res://core/contracts/result.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")
const StaffDetail := preload("res://ui/screens/people/staff_detail.gd")
const HiringView := preload("res://ui/screens/market/hiring_view.gd")
const OfferForm := preload("res://ui/screens/market/offer_form.gd")
const OffersView := preload("res://ui/screens/market/offers_view.gd")

## Lugares do painel. FUNCTIONS e OFFERS são também as seções do seletor e os destinos
## reservados dos atalhos.
const FUNCTIONS := "staff"
const OFFERS := "offers"
const PEOPLE := "people"
const PERSON := "person"
const ANSWER := "answer"
const QUERIES := {"free": ["market:list", {}], "capacity": ["people:capacity", {}], "offers": ["market:offers", {}],
		"delinquency": ["economy:delinquency", {}], "calendar": ["calendar:now", {}]}

## {session: WeakRef, section}: a posição não prolonga a vida da sessão.
static var _last: Dictionary = {}

var session: RefCounted = null  # CareerSession (fachada)
var version_of: Callable = func(_area: String, _tab: String) -> String: return ""
## Leitura atual, ou vazio: QUERIES, `now`, `pending` e `answers` de funcionários, `who`
## (código -> quem é) e o que o lugar pede: `person`, `quote`, `history`, `team`.
var data: Dictionary = {}
var place := FUNCTIONS
var function_id := ""
var person_id := ""
var form: OfferForm = null
var lists: Array[UiTouchList] = []
var picker: SectionPicker = null
var _names: CatalogNames
var _message := ""
## Lugar de lista -> posição em que ele estava ao abrir um item.
var _positions: Dictionary = {}
## A pessoa foi aberta pelas propostas: é para lá que se volta.
var _from_offers := false


func setup(career_session: RefCounted, names: CatalogNames) -> void:
	session = career_session
	_names = names
	add_theme_constant_override(&"separation", Tokens.SPACE_L)
	if not _last.is_empty() and _last["session"].get_ref() == session:
		place = _last["section"]


func reload() -> bool:
	data = _read()
	_render()
	return not data.is_empty()


## Pelo menu ou pela aba: a última seção, na lista.
func open_tab(_id: String) -> void:
	place = _section()
	person_id = ""
	if not data.is_empty():
		_show(place)


## Só por atalho: "" e "staff" são as funções; "offers", as propostas; o código de uma
## pessoa livre, a proposta a ela.
func open_item(item_id: String) -> bool:
	_positions = {}
	_from_offers = false
	if item_id in ["", FUNCTIONS, OFFERS]:
		_show(OFFERS if item_id == OFFERS else FUNCTIONS)
		return true
	if data.is_empty() or not _of_person(data["free"], item_id).is_empty():
		_show(PERSON, item_id)
		return true
	_show(FUNCTIONS, "", Text.t("people.unavailable"))
	return false


func focus_first() -> void:
	Common.focus_first(self)


func handle_back() -> bool:
	if place in [FUNCTIONS, OFFERS]:
		return false
	var target := FUNCTIONS
	if place == ANSWER or (place == PERSON and _from_offers):
		target = OFFERS
	elif place == PERSON:
		target = PEOPLE
	_show(target)
	if not Common.restore_position(lists, _positions.get(target, {})):
		focus_first()
	return true


# --- Leitura -------------------------------------------------------------------

## {} se alguma consulta falhou. Item aberto que não existe mais: volta à lista e avisa.
func _read() -> Dictionary:
	var out := Common.read(session, QUERIES)
	if out.is_empty():
		return {}
	out["now"] = out["calendar"]["instant"]
	for kind: String in ["pending", "answers"]:
		out[kind] = out["offers"][kind].filter(func(o: Dictionary) -> bool: return o["role"] == "")
	var ids: Array = (out["pending"] + out["answers"]).map(func(o: Dictionary) -> String: return o["personId"])
	var more := {"identify": ["people:identify", {"personIds": ids}]}
	if place == PERSON:
		out["person"] = _of_person(out["free"], person_id)
		if out["person"].is_empty():
			_leave(OFFERS if _from_offers else PEOPLE if not function_id.is_empty() else FUNCTIONS)
		else:
			function_id = out["person"]["functionId"]
			more.merge({"quote": ["market:quote", {"personId": person_id}], "history": ["people:history", {"personId": person_id}]})
	elif place == ANSWER:
		if _of_person(out["answers"], person_id).is_empty():
			_leave(OFFERS)
		else:
			more["team"] = ["people:staff", {}]
	var rest := Common.read(session, more)
	if rest.is_empty():
		return {}
	out["who"] = {}
	for p: Dictionary in rest["identify"]:
		out["who"][p["personId"]] = p
	return out.merged(rest)


func _leave(target: String) -> void:
	place = target
	person_id = ""
	_message = Text.t("people.unavailable")


static func _of_person(rows: Array, id: String) -> Dictionary:
	for row: Dictionary in rows:
		if row["personId"] == id:
			return row
	return {}


# --- Lugar ----------------------------------------------------------------------

func _section() -> String:
	return OFFERS if place in [OFFERS, ANSWER] or (place == PERSON and _from_offers) else FUNCTIONS


func _show(new_place: String, person: String = "", message: String = "") -> void:
	place = new_place
	person_id = person
	_message = message
	_last = {"session": weakref(session), "section": _section()}
	reload()
	Common.scroll_to_top(self)


func _open(new_place: String, id: String) -> void:
	_positions[place] = Common.position_of(lists, id)
	_from_offers = _section() == OFFERS
	if new_place == PEOPLE:
		function_id = id
	_show(new_place, "" if new_place == PEOPLE else id)
	focus_first()


func _on_section(id: String) -> void:
	_from_offers = false
	_show(id)
	for option in picker.options() if picker != null else []:
		if option.item_id == id:
			option.grab_focus()


# --- Proposta -------------------------------------------------------------------

func _quote(monthly_cents: int, seasons: int) -> Variant:
	return Common.ask(session, "market:quote", {"personId": person_id, "monthlyCents": monthly_cents, "durationSeasons": seasons})


func _on_send(monthly_cents: int, seasons: int, after_season: bool) -> void:
	var send := _send.bind(person_id, monthly_cents, seasons)
	if not after_season:
		send.call()
		return
	confirm_requested.emit({"title": Text.t("market.send_title"), "message": Text.t("market.send_after_season"),
			"confirm": Text.t("market.send") % Text.currency(monthly_cents)}, send)


## Aceita: relê, e o formulário dá lugar à situação. Recusada: o motivo fica no
## formulário, com os valores escolhidos.
func _send(id: String, monthly_cents: int, seasons: int) -> void:
	var c := Command.create("market:offer", {"personId": id, "monthlyCents": monthly_cents, "durationSeasons": seasons})
	var r: Result = session.execute(c.value) if c.is_ok else c
	if not r.is_ok:
		form.show_refusal(Reason.text(r.context.get("reason")))
		return
	reload()
	Common.scroll_to_top(self)
	focus_first()
	state_changed.emit()


func _on_read_failed() -> void:
	data = {}
	_render()
	focus_first()


# --- Apresentação ---------------------------------------------------------------

func _render() -> void:
	Common.clear(self)
	form = null
	picker = null
	lists = []
	if data.is_empty():
		add_child(Common.error_state(_retry))
		return
	match place:
		PERSON:
			_render_person()
		ANSWER, OFFERS:
			_render_offers()
		_:
			_render_hiring()


func _render_hiring() -> void:
	var view := HiringView.new(_names)
	if place == PEOPLE:
		_add_notices()
		view.show_people(function_id, data["capacity"], data["free"], version_of)
	else:
		_add_picker()
		_add_notices()
		view.show_functions(data["capacity"], data["free"])
	view.function_opened.connect(func(id: String) -> void: _open(PEOPLE, id))
	view.person_opened.connect(func(id: String) -> void: _open(PERSON, id))
	view.back_requested.connect(handle_back)
	view.shortcut.connect(open_area_requested.emit)
	if view.list != null:
		lists = [view.list]
	add_child(view)


func _render_offers() -> void:
	var view := OffersView.new(_names, data["who"])
	if place == ANSWER:
		var in_team: bool = data["team"].any(func(d: Dictionary) -> bool: return not _of_person(d["staff"], person_id).is_empty())
		view.show_answer(_of_person(data["answers"], person_id), in_team, not _of_person(data["free"], person_id).is_empty())
	else:
		_add_picker()
		_add_notices()
		view.show_lists(data["pending"], data["answers"])
	view.person_opened.connect(func(id: String) -> void: _open(PERSON, id))
	view.answer_opened.connect(func(id: String) -> void: _open(ANSWER, id))
	view.back_requested.connect(handle_back)
	view.roster_requested.connect(func(id: String) -> void: open_area_requested.emit("people", "staff", id))
	lists = view.lists
	add_child(view)


func _render_person() -> void:
	var person: Dictionary = data["person"]
	add_child(StaffDetail.identity(person, _names, handle_back))
	var sent := _of_person(data["pending"], person_id)
	if sent.is_empty():
		form = OfferForm.new(data["quote"], data["now"], _is_ended(), _quote)
		form.send_requested.connect(_on_send)
		form.read_failed.connect(_on_read_failed)
		add_child(form)
	else:
		add_child(Common.badge("Sent", UiBadge.Status.POSITIVE, Text.t("market.sent") % [Text.currency(sent["monthlyCents"]), Common.seasons_text(sent["durationSeasons"]),
				Text.date_short(sent["respondsAt"])]))
	for card in StaffDetail.extra_cards(person, data["history"], _names):
		add_child(card)


func _add_picker() -> void:
	var waiting: int = data["pending"].size()
	picker = SectionPicker.new()
	picker.set_items([{"id": FUNCTIONS, "label": Text.t("market.staff")},
			{"id": OFFERS, "label": Text.t("market.offers") if waiting == 0 else Text.t("market.offers_count") % waiting}])
	picker.select(place)
	picker.section_selected.connect(_on_section)
	add_child(picker)


func _add_notices() -> void:
	Common.add_notices(self, _message, data["now"], _is_ended())


func _is_ended() -> bool:
	return data["delinquency"]["endedAt"] != null


func _retry() -> void:
	reload()
	focus_first()
