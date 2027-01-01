extends VBoxContainer
## Painel da área Mercado: aba Contratações, com três opções. Funcionários (DEV-028A
## §4.1): as funções, as pessoas livres de uma e as equipes rivais da categoria. Pilotos
## (DEV-028B §4.4): os livres, com filtro. Propostas: as que aguardam e as respostas. Do
## detalhe de um livre sai a proposta e, de piloto, a comparação. Contrato dos painéis:
## ui/composition/area_panels.gd.
##
## - Cada mudança de lugar relê tudo; falha de leitura não deixa dado antigo à vista.
## - Voltar: da pessoa à lista de onde veio; das pessoas às funções; da resposta às
##   propostas; do piloto rival à equipe, dela à lista e daí às funções, sempre na mesma
##   posição. Trocar de seção não cria passo.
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
const RivalView := preload("res://ui/screens/market/rival_view.gd")
const DriverDetail := preload("res://ui/screens/people/driver_detail.gd")
const CompareView := preload("res://ui/screens/people/driver_compare_view.gd")

## Lugares do painel. FUNCTIONS, DRIVERS e OFFERS são também as seções do seletor e os
## destinos reservados dos atalhos.
const FUNCTIONS := "staff"
const DRIVERS := "drivers"
const OFFERS := "offers"
const PEOPLE := "people"
const PERSON := "person"
const ANSWER := "answer"
const RIVALS := "rivals"
const RIVAL := "rival"
const RIVAL_DRIVER := "rival_driver"
const SECTIONS: Array[String] = [FUNCTIONS, DRIVERS, OFFERS]
const ROLES: Array[String] = ["titular", "reserve"]
const QUERIES := {"free": ["market:list", {}], "free_drivers": ["market:list", {"kind": "driver"}], "bands": ["people:driver_bands", {}],
		"roster": ["people:roster", {}], "career": ["career:get_state", {}], "capacity": ["people:capacity", {}], "offers": ["market:offers", {}],
		"delinquency": ["economy:delinquency", {}], "calendar": ["calendar:now", {}]}

## {session: WeakRef, section}: a posição não prolonga a vida da sessão.
static var _last: Dictionary = {}

var session: RefCounted = null  # CareerSession (fachada)
var version_of: Callable = func(_area: String, _tab: String) -> String: return ""
## Leitura atual, ou vazio: QUERIES, `now`, `who` (código -> quem é) e o que o lugar pede:
## `person`, `quotes` por papel, `history`, `team`, `drivers`, `teams`, `rival`.
var data: Dictionary = {}
var place := FUNCTIONS
var function_id := ""
var person_id := ""
var team_id := ""
## Código do piloto rival aberto.
var rival_driver := ""
## Faixa do filtro de pilotos, "" = todas. Vale enquanto o painel existir.
var band := ""
var form: OfferForm = null
var detail: DriverDetail = null
## Comparação em curso, ou null, e a vista dela.
var flow: CompareView.Flow = null
var compare_view: CompareView = null
var lists: Array[UiTouchList] = []
var picker: SectionPicker = null
var _names: CatalogNames
var _bands: SectionPicker = null
var _message := ""
## Lugar de lista -> posição em que ele estava ao abrir um item.
var _positions: Dictionary = {}
## A pessoa foi aberta pelas propostas: é para lá que se volta.
var _from_offers := false
## A pessoa aberta é piloto.
var _is_driver := false
## Rolagem do detalhe ao abrir a comparação.
var _detail_scroll := 0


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
	flow = null
	if not data.is_empty():
		_show(place)


## Só por atalho: "" e "staff" são as funções; "drivers", os pilotos, sem filtro;
## "offers", as propostas; o código de uma pessoa livre, a proposta a ela, na opção dela.
## Quem não está livre: a lista da opção que estava aberta.
func open_item(item_id: String) -> bool:
	var section := _section()
	_positions = {}
	_from_offers = false
	if item_id == "" or item_id in SECTIONS:
		if item_id == DRIVERS:
			band = ""
		_show(FUNCTIONS if item_id == "" else item_id)
		return true
	if data.is_empty() or not _of_person(data["free"] + data["free_drivers"], item_id).is_empty():
		_show(PERSON, item_id)
		return true
	_show(section, "", Text.t("people.unavailable"))
	return false


func focus_first() -> void:
	Common.focus_first(self, picker)


func handle_back() -> bool:
	if flow != null:
		_leave_step()
		return true
	if place in SECTIONS:
		return false
	var target := _list_of_person()
	match place:
		ANSWER:
			target = OFFERS
		PEOPLE, RIVALS:
			target = FUNCTIONS
		RIVAL:
			target = RIVALS
		RIVAL_DRIVER:
			target = RIVAL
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
	if flow != null:
		return _read_comparison(out)
	var ids: Array = (out["offers"]["pending"] + out["offers"]["answers"]).map(func(o: Dictionary) -> String: return o["personId"])
	var more := {"identify": ["people:identify", {"personIds": ids}]}
	match place:
		PERSON:
			more.merge(_person_queries(out))
		ANSWER:
			if _of_person(out["offers"]["answers"], person_id).is_empty():
				_leave(OFFERS)
			else:
				more.merge({"team": ["people:staff", {}], "drivers": ["people:drivers", {}]})
		RIVALS:
			more["teams"] = ["rivals:teams", {"categoryId": out["career"]["categoryId"]}]
		RIVAL, RIVAL_DRIVER:
			more["rival"] = ["rivals:team", {"teamId": team_id}]
	var rest := Common.read(session, more)
	if rest.is_empty():
		return {}
	if place == RIVAL_DRIVER and _of_person(rest["rival"]["drivers"], rival_driver).is_empty():
		_leave(RIVAL)  # o elenco muda todo mês: ele pode não ser mais desta equipe
	if rest.has("titular"):
		out["quotes"] = {ROLES[0]: rest[ROLES[0]], ROLES[1]: rest[ROLES[1]]}
	elif rest.has("quote"):
		out["quotes"] = {"": rest["quote"]}
	out["who"] = {}
	for p: Dictionary in rest["identify"]:
		out["who"][p["personId"]] = p
	return out.merged(rest)


## O que ler da pessoa livre: para piloto, uma cotação por papel, porque a opção mostra as
## vagas e o pedido dos dois. Quem não está mais livre: a lista de onde veio, com o aviso.
func _person_queries(out: Dictionary) -> Dictionary:
	out["person"] = _of_person(out["free"] + out["free_drivers"], person_id)
	if out["person"].is_empty():
		_leave(_list_of_person())
		return {}
	_is_driver = not out["person"].has("functionId")
	var queries := {"history": ["people:history", {"personId": person_id}]}
	if not _is_driver:
		function_id = out["person"]["functionId"]
		return queries.merged({"quote": ["market:quote", {"personId": person_id}]})
	queries["drivers"] = ["people:drivers", {}]
	for role in ROLES:
		queries[role] = ["market:quote", {"personId": person_id, "role": role}]
	return queries


## Os dois lados relidos; a comparação volta à escolha se um deles saiu, e à lista se não
## ficou nenhum.
func _read_comparison(out: Dictionary) -> Dictionary:
	var rest := Common.read(session, {"drivers": ["people:drivers", {}]})
	if rest.is_empty():
		return {}
	out.merge(rest)
	if not flow.settle(out["drivers"] + out["free_drivers"]):
		flow = null
		return _read()
	if not flow.viewed.is_empty():
		var history := Common.read(session, {"viewed_history": ["people:history", {"personId": flow.viewed}]})
		return {} if history.is_empty() else out.merged(history)
	return out


## A lista a que a pessoa aberta volta.
func _list_of_person() -> String:
	if _from_offers:
		return OFFERS
	if _is_driver:
		return DRIVERS
	return FUNCTIONS if function_id.is_empty() else PEOPLE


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
	if place in [OFFERS, ANSWER] or (place == PERSON and _from_offers):
		return OFFERS
	return DRIVERS if place == DRIVERS or (place == PERSON and _is_driver) else FUNCTIONS


func _show(new_place: String, person: String = "", message: String = "") -> void:
	place = new_place
	person_id = person
	flow = null
	_message = message
	_last = {"session": weakref(session), "section": _section()}
	reload()
	Common.scroll_to_top(self)


func _open(new_place: String, id: String) -> void:
	_positions[place] = Common.position_of(lists, id)
	_from_offers = _section() == OFFERS
	match new_place:
		PEOPLE:
			function_id = id
		RIVAL:
			team_id = id
		RIVAL_DRIVER:
			rival_driver = id
	_show(new_place, id if new_place in [PERSON, ANSWER] else "")
	focus_first()


func _on_section(id: String) -> void:
	_from_offers = false
	_show(id)
	focus_first()


func _on_band(id: String) -> void:
	band = id
	_show(DRIVERS)
	Common.focus_first(self, _bands)


# --- Comparação -----------------------------------------------------------------

func _start_comparison() -> void:
	var scroll := Common.scroll_of(self)
	_detail_scroll = 0 if scroll == null else scroll.scroll_vertical
	flow = CompareView.Flow.new(person_id)
	_on_compare_moved(false)


func _on_compare_moved(keep_position: bool) -> void:
	reload()
	if compare_view != null:
		compare_view.settle_position(keep_position)
	else:
		focus_first()


## Um passo atrás na comparação; do primeiro, ao detalhe de onde se partiu.
func _leave_step() -> void:
	if flow.back():
		_on_compare_moved(true)
		return
	_show(PERSON, person_id)
	if detail != null:
		detail.compare_button.button.grab_focus()
		Common.restore_scroll(detail, _detail_scroll)
	else:
		focus_first()


# --- Proposta -------------------------------------------------------------------

func _quote(role: String, monthly_cents: int, seasons: int) -> Variant:
	return Common.ask(session, "market:quote", _terms(person_id, role, monthly_cents, seasons))


## O papel só vai para piloto: funcionário não tem.
static func _terms(id: String, role: String, monthly_cents: int, seasons: int) -> Dictionary:
	var terms := {"personId": id, "monthlyCents": monthly_cents, "durationSeasons": seasons}
	return terms if role == "" else terms.merged({"role": role})


func _on_send(role: String, monthly_cents: int, seasons: int, after_season: bool) -> void:
	var send := _send.bind(person_id, role, monthly_cents, seasons)
	if not after_season:
		send.call()
		return
	confirm_requested.emit({"title": Text.t("market.send_title"), "message": Text.t("market.send_after_season"),
			"confirm": Text.t("market.send") % Text.currency(monthly_cents)}, send)


## Aceita: relê, e o formulário dá lugar à situação. Recusada: o motivo fica no
## formulário, com os valores escolhidos.
func _send(id: String, role: String, monthly_cents: int, seasons: int) -> void:
	var c := Command.create("market:offer", _terms(id, role, monthly_cents, seasons))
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
	detail = null
	compare_view = null
	picker = null
	_bands = null
	lists = []
	# Na lista de pilotos a altura é pouca: o filtro vem antes da primeira linha (§4.4).
	add_theme_constant_override(&"separation", Tokens.SPACE_S if place == DRIVERS else Tokens.SPACE_L)
	if data.is_empty():
		add_child(Common.error_state(_retry))
		return
	if flow != null:
		compare_view = CompareView.new(flow, data, _names)
		compare_view.moved.connect(_on_compare_moved)
		compare_view.back_requested.connect(handle_back)
		add_child(compare_view)
		return
	match place:
		PERSON:
			_render_person()
		ANSWER, OFFERS:
			_render_offers()
		RIVALS, RIVAL, RIVAL_DRIVER:
			_render_rivals()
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
		if place == DRIVERS:
			view.show_drivers(data["roster"], data["free_drivers"], data["bands"], band)
			_bands = view.bands
		else:
			view.show_functions(data["capacity"], data["free"], data["career"]["categoryId"])
	view.function_opened.connect(func(id: String) -> void: _open(PEOPLE, id))
	view.person_opened.connect(func(id: String) -> void: _open(PERSON, id))
	view.band_selected.connect(_on_band)
	view.rivals_requested.connect(func() -> void: _open(RIVALS, HiringView.RIVALS))
	view.back_requested.connect(handle_back)
	view.shortcut.connect(open_area_requested.emit)
	for list: UiTouchList in [view.list, view.rivals_link]:
		if list != null:
			lists.append(list)
	add_child(view)


func _render_rivals() -> void:
	var view := RivalView.new(_names)
	match place:
		RIVALS:
			view.show_teams(data["career"]["categoryId"], data["teams"])
		RIVAL:
			if _message != "":
				_add_notices()
			view.show_team(data["rival"])
		_:
			view.show_driver(_of_person(data["rival"]["drivers"], rival_driver), data["now"])
	view.team_opened.connect(func(id: String) -> void: _open(RIVAL, id))
	view.driver_opened.connect(func(id: String) -> void: _open(RIVAL_DRIVER, id))
	view.back_requested.connect(handle_back)
	if view.list != null:
		lists = [view.list]
	add_child(view)


func _render_offers() -> void:
	var view := OffersView.new(_names, data["who"])
	if place == ANSWER:
		var in_team: bool = not _of_person(data["drivers"], person_id).is_empty() or data["team"].any(
				func(d: Dictionary) -> bool: return not _of_person(d["staff"], person_id).is_empty())
		view.show_answer(_of_person(data["offers"]["answers"], person_id), in_team, not _of_person(data["free"] + data["free_drivers"], person_id).is_empty())
	else:
		_add_picker()
		_add_notices()
		view.show_lists(data["offers"]["pending"], data["offers"]["answers"])
	view.person_opened.connect(func(id: String) -> void: _open(PERSON, id))
	view.answer_opened.connect(func(id: String) -> void: _open(ANSWER, id))
	view.back_requested.connect(handle_back)
	view.roster_requested.connect(func(id: String) -> void: open_area_requested.emit("people", "staff" if _of_person(data["drivers"], id).is_empty() else "drivers", id))
	lists = view.lists
	add_child(view)


func _render_person() -> void:
	var person: Dictionary = data["person"]
	var sent := _of_person(data["offers"]["pending"], person_id)
	var action: Control = null
	if sent.is_empty():
		form = OfferForm.new(data["quotes"], data["now"], _is_ended(), _quote)
		form.send_requested.connect(_on_send)
		form.read_failed.connect(_on_read_failed)
		action = form
	else:
		var text := Text.t("market.sent") % [Text.currency(sent["monthlyCents"]), Common.seasons_text(sent["durationSeasons"]), Text.date_short(sent["respondsAt"])]
		action = Common.badge("Sent", UiBadge.Status.POSITIVE, text if sent["role"] == "" else "%s: %s" % [Common.role_text(sent["role"]), text])
	if _is_driver:
		_render_driver(person, action)
		return
	add_child(StaffDetail.identity(person, _names, handle_back))
	add_child(action)
	for card in StaffDetail.extra_cards(person, data["history"], _names):
		add_child(card)


## O formulário fica no fim, com um botão que leva a ele; a proposta já enviada vem antes
## de tudo, porque não há o que fazer ali.
func _render_driver(person: Dictionary, action: Control) -> void:
	var parts := {"history": data["history"], "compare": CompareView.blocked_reason(data)}
	if form == null:
		add_child(action)
	else:
		parts.merge({"action": form, "go_text": Text.t("market.go_to_offer")})
	detail = DriverDetail.new(person, data["now"], _names, parts)
	detail.back_requested.connect(handle_back)
	detail.compare_requested.connect(_start_comparison)
	add_child(detail)


func _add_picker() -> void:
	var waiting: int = data["offers"]["pending"].size()
	picker = SectionPicker.new()
	picker.set_items([{"id": FUNCTIONS, "label": Text.t("market.staff")}, {"id": DRIVERS, "label": Text.t("market.drivers")},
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
