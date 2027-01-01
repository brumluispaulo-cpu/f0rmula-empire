extends VBoxContainer
## Aba Academia de Pessoas (DEV-028C): Jovens, com o filtro gravado, Financiados e
## Observados; o detalhe do jovem, as escolhas de atributo, o filtro e a comparação.
## Lê as consultas, envia os comandos e guarda o lugar; as vistas só mostram.
##
## - Cada mudança de lugar relê tudo; falha de leitura não deixa dado antigo à vista.
## - Voltar: escolha -> filtro ou detalhe -> lista, na mesma posição. Seção não é passo.

signal state_changed
signal confirm_requested(texts: Dictionary, on_confirm: Callable)
signal open_area_requested(area: String, tab: String, item_id: String)
signal section_shown(id: String)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiContentState := preload("res://ui/components/ui_content_state.gd")
const SectionPicker := preload("res://ui/components/ui_section_picker.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const PendingItems := preload("res://core/application/notices/pending_items.gd")
const Command := preload("res://core/contracts/command.gd")
const Result := preload("res://core/contracts/result.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")
const YouthDetail := preload("res://ui/screens/people/youth_detail.gd")
const FilterForm := preload("res://ui/screens/people/youth_filter_form.gd")
const ChoiceView := preload("res://ui/screens/people/attribute_choice_view.gd")
const CompareView := preload("res://ui/screens/people/youth_compare_view.gd")
const OfferForm := preload("res://ui/screens/market/offer_form.gd")

const YOUTHS := PendingItems.YOUTHS_ITEM
const FUNDED := PendingItems.FUNDED_ITEM
const WATCHED := "watched"
const SECTIONS: Array[String] = [YOUTHS, FUNDED, WATCHED]
const FILTER_ROW := "filter"
## Passos acima da lista ou do detalhe.
const STEP_FILTER := "filter"
const STEP_FILTER_ATTRIBUTE := "filter_attribute"
const STEP_PRIORITIES := "priorities"
const ROLES: Array[String] = ["titular", "reserve"]
const QUERIES := {"youths": ["academy:list", {}], "filtered": ["academy:list", {"onlyFilter": true}], "filter": ["academy:filter", {}],
		"capacity": ["academy:capacity", {}], "works": ["facilities:works", {}], "offers": ["market:offers", {}], "drivers": ["people:drivers", {}],
		"delinquency": ["economy:delinquency", {}], "calendar": ["calendar:now", {}]}

var session: RefCounted
## Leitura atual, ou vazio: QUERIES, `now` e, no detalhe, `person`, `quote` e `offer_quotes`.
var data: Dictionary = {}
var section := YOUTHS
var person_id := ""
var step := ""
var flow: CompareView.Flow = null
var lists: Array[UiTouchList] = []
var picker: SectionPicker = null
## Vistas à mostra, ou null.
var detail: YouthDetail = null
var form: OfferForm = null
var filter_form: FilterForm = null
var choice: ChoiceView = null
var compare_view: CompareView = null
var _names: CatalogNames
var _message := ""
var _refused := {}
var _position: Dictionary = {}
## Posição do detalhe ao sair dele para um passo.
var _detail_scroll := 0
## Prioritários escolhidos para quem ainda não é financiado, e o rascunho do filtro.
var _priorities: Array = []
var _draft: Array = []
var _draft_index := 0


func _init(career_session: RefCounted, names: CatalogNames) -> void:
	session = career_session
	_names = names
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func reload() -> bool:
	data = _read()
	_render()
	return not data.is_empty()


## A lista da seção ou, com `person`, o detalhe dela.
func show_place(new_section: String, person: String = "", message: String = "") -> void:
	go_to(new_section, person, message)
	reload()
	Common.scroll_to_top(self)


## Só o lugar, sem ler: quem chama relê.
func go_to(new_section: String, person: String = "", message: String = "") -> void:
	section = new_section
	person_id = person
	step = ""
	flow = null
	_message = message
	_refused = {}
	_priorities = []
	section_shown.emit(section)


## Só por atalho: "" e `youths`, Jovens; `funded` e `watched`; o código de um jovem, o
## detalhe dele, que volta a Financiados se ele for um.
func open_item(item_id: String) -> bool:
	_position = {}
	if item_id.is_empty() or SECTIONS.has(item_id):
		show_place(YOUTHS if item_id.is_empty() else item_id)
		return true
	var youths: Variant = Common.ask(session, "academy:list")
	var youth := _of_person(youths if typeof(youths) == TYPE_ARRAY else [], item_id)
	if youth.is_empty():
		show_place(YOUTHS, "", Text.t("people.unavailable"))
		return false
	show_place(YOUTHS if youth["funding"] == null else FUNDED, item_id)
	return true


func focus_first() -> void:
	Common.focus_first(self, picker)


func handle_back() -> bool:
	if flow != null:
		_leave_comparison()
	elif step == STEP_FILTER_ATTRIBUTE:
		_show_filter()
	elif step == STEP_PRIORITIES:
		_return_to_detail("Priorities")
	elif step == STEP_FILTER or not person_id.is_empty():
		_return_to_list()
	else:
		return false
	return true


# --- Leitura -------------------------------------------------------------------

func _read() -> Dictionary:
	var out := Common.read(session, QUERIES)
	if out.is_empty():
		return {}
	out["now"] = out["calendar"]["instant"]
	if flow != null:
		if flow.settle(out["youths"]):
			return out
		flow = null
	if person_id.is_empty():
		return out
	out["person"] = _of_person(out["youths"], person_id)
	if out["person"].is_empty():
		step = ""
		if _of_person(out["drivers"], person_id).is_empty():
			person_id = ""
			_message = Text.t("people.unavailable")
		return out
	var more := {}
	if out["person"]["funding"] == null:
		more["quote"] = ["academy:quote", {"personId": person_id}]
	if out["person"]["band"] != null and _of_person(out["offers"]["pending"], person_id).is_empty():
		for role in ROLES:
			more[role] = ["market:quote", {"personId": person_id, "role": role}]
	var rest := Common.read(session, more)
	return {} if rest.is_empty() and not more.is_empty() else out.merged(rest)


static func _of_person(rows: Array, id: String) -> Dictionary:
	for row: Dictionary in rows:
		if row["personId"] == id:
			return row
	return {}


# --- Lugar ----------------------------------------------------------------------

func _on_section(id: String) -> void:
	show_place(id)
	focus_first()


func _on_item(id: String) -> void:
	_position = Common.position_of(lists, id)
	if id == FILTER_ROW:
		_draft = data["filter"]["minimums"].duplicate(true)
		_show_filter()
		return
	show_place(section, id)
	focus_first()


func _return_to_list() -> void:
	show_place(section)
	if not Common.restore_position(lists, _position):
		focus_first()


func _open_step(id: String) -> void:
	_keep_detail_scroll()
	step = id
	_refused = {}
	_rebuild_at_top()


func _rebuild_at_top() -> void:
	reload()
	Common.scroll_to_top(self)
	focus_first()


func _keep_detail_scroll() -> void:
	var scroll := Common.scroll_of(self)
	_detail_scroll = 0 if scroll == null else scroll.scroll_vertical


## De um passo ao detalhe, ou o detalhe relido no lugar: a mesma rolagem, com o foco no
## botão `focus`.
func _return_to_detail(focus: String) -> void:
	step = ""
	reload()
	if detail == null or find_child(focus, true, false) == null:
		focus_first()
		return
	# O botão pode ter ficado bloqueado: Observar, com a lista acima do máximo do catálogo.
	var open: Array = [focus, "Compare"].map(func(id: String) -> Variant: return find_child(id, true, false)).filter(
			func(b: Variant) -> bool: return b != null and not b.disabled)
	if open.is_empty():
		focus_first()
	else:
		open[0].button.grab_focus()
	Common.restore_scroll(detail, _detail_scroll)


# --- Comandos -------------------------------------------------------------------

## O motivo da recusa, ou "".
func _run(type: String, params: Dictionary) -> String:
	var c := Command.create(type, params)
	var r: Result = session.execute(c.value) if c.is_ok else c
	return "" if r.is_ok else Reason.text(r.context.get("reason"))


## Comando do detalhe: relê no lugar, com a recusa no bloco de onde saiu.
func _run_here(type: String, params: Dictionary, block: String, focus: String) -> void:
	var reason := _run(type, params)
	_refused = {} if reason.is_empty() else {block: reason}
	_return_to_detail(focus)
	if reason.is_empty():
		state_changed.emit()


## Sem treino até o fim da temporada, confirma; nos outros casos o custo já está à vista.
func _on_fund() -> void:
	_keep_detail_scroll()
	var quote: Dictionary = data["quote"]
	var fund := _fund.bind(person_id, _priorities.duplicate())
	if quote["evolvesThisSeason"]:
		fund.call()
		return
	confirm_requested.emit({"title": Text.t("academy.fund_title") % View.person_name(data["person"]["name"]),
			"message": Text.t("academy.fund_no_training") % Text.currency(quote["entryCents"]),
			"confirm": Text.t("academy.fund") % Text.currency(quote["entryCents"])}, fund)


func _fund(id: String, priorities: Array) -> void:
	_run_here("academy:fund", {"personId": id, "priorities": priorities}, "funding", "Priorities")


func _on_end() -> void:
	_keep_detail_scroll()
	var funding: Dictionary = data["person"]["funding"]
	var lines: Array = [Text.t("academy.end_no_penalty")]
	if funding["pendingCents"] > 0:
		lines.append(Text.t("academy.end_cancelled") % Text.currency(funding["pendingCents"]))
	if funding["overdueCents"] > 0:
		lines.append(Text.t("academy.end_overdue") % Text.currency(funding["overdueCents"]))
	lines.append_array([Text.t("academy.end_keeps"), Text.t("academy.end_again")])
	confirm_requested.emit({"title": Text.t("academy.end_title") % View.person_name(data["person"]["name"]), "message": "\n".join(lines),
			"confirm": Text.t("academy.end")}, _run_here.bind("academy:end_funding", {"personId": person_id}, "funding", "Priorities"))


func _on_watch(watch: bool) -> void:
	_keep_detail_scroll()
	_run_here("academy:watch" if watch else "academy:unwatch", {"personId": person_id}, "watch", "Watch")


func _on_priorities(ids: Array) -> void:
	if data["person"]["funding"] != null:
		_run_here("academy:set_priorities", {"personId": person_id, "priorities": ids}, "funding", "Priorities")
		return
	_priorities = ids
	_return_to_detail("Priorities")


# --- Filtro ---------------------------------------------------------------------

func _show_filter() -> void:
	step = STEP_FILTER
	_rebuild_at_top()


func _on_filter_attribute(index: int) -> void:
	_draft_index = index
	_open_step(STEP_FILTER_ATTRIBUTE)


func _on_filter_chosen(ids: Array) -> void:
	if _draft_index < _draft.size():
		_draft[_draft_index]["attributeId"] = ids[0]
	else:
		_draft.append({"attributeId": ids[0], "minEstimate": data["filter"]["lowestEstimate"]})
	_show_filter()


func _on_filter_removed(index: int) -> void:
	_draft.remove_at(index)
	_show_filter()


func _on_filter_applied(minimums: Array) -> void:
	var reason := _run("academy:set_filter", {"minimums": minimums})
	if not reason.is_empty():
		_refused = {"filter": reason}
		_show_filter()
		return
	_position = {}
	_return_to_list()
	state_changed.emit()


# --- Comparação -----------------------------------------------------------------

func _start_comparison() -> void:
	_keep_detail_scroll()
	flow = CompareView.Flow.new(person_id)
	_on_compare_moved(false)


func _on_compare_moved(keep_position: bool) -> void:
	reload()
	if compare_view != null:
		compare_view.settle_position(keep_position)
	else:
		Common.scroll_to_top(self)
		focus_first()


func _leave_comparison() -> void:
	if flow.back():
		_on_compare_moved(true)
		return
	flow = null
	_return_to_detail("Compare")


# --- Proposta -------------------------------------------------------------------

func _offer_quote(role: String, monthly_cents: int, seasons: int) -> Variant:
	return Common.ask(session, "market:quote", _terms(person_id, role, monthly_cents, seasons))


static func _terms(id: String, role: String, monthly_cents: int, seasons: int) -> Dictionary:
	return {"personId": id, "role": role, "monthlyCents": monthly_cents, "durationSeasons": seasons}


func _on_send(role: String, monthly_cents: int, seasons: int, after_season: bool) -> void:
	var send := _send.bind(_terms(person_id, role, monthly_cents, seasons))
	if not after_season:
		send.call()
		return
	confirm_requested.emit({"title": Text.t("market.send_title"), "message": Text.t("market.send_after_season"),
			"confirm": Text.t("market.send") % Text.currency(monthly_cents)}, send)


## Recusada: o motivo fica no formulário, com os valores escolhidos.
func _send(terms: Dictionary) -> void:
	var reason := _run("market:offer", terms)
	if not reason.is_empty():
		form.show_refusal(reason)
		return
	_rebuild_at_top()
	state_changed.emit()


func _on_read_failed() -> void:
	data = {}
	_render()
	focus_first()


# --- Apresentação ---------------------------------------------------------------

func _render() -> void:
	Common.clear(self)
	detail = null
	form = null
	filter_form = null
	choice = null
	compare_view = null
	picker = null
	lists = []
	add_theme_constant_override(&"separation", Tokens.SPACE_S if person_id.is_empty() else Tokens.SPACE_L)
	if data.is_empty():
		add_child(Common.error_state(_retry))
	elif flow != null:
		_render_comparison()
	elif step in [STEP_FILTER_ATTRIBUTE, STEP_PRIORITIES]:
		_render_choice()
	elif step == STEP_FILTER:
		_render_filter()
	elif person_id.is_empty():
		_render_list()
	elif data["person"].is_empty():
		_render_signed()
	else:
		_render_detail()


func _render_list() -> void:
	picker = SectionPicker.new()
	picker.set_items(SECTIONS.map(func(id: String) -> Dictionary: return {"id": id, "label": Text.t("academy.section_" + id)}))
	picker.select(section)
	picker.section_selected.connect(_on_section)
	add_child(picker)
	Common.add_notices(self, _message, data["now"], _is_ended())
	match section:
		FUNDED:
			_render_funded()
		WATCHED:
			var rows: Array = data["youths"].filter(func(y: Dictionary) -> bool: return y["watched"])
			add_child(View.label_of(Text.t("academy.watched_count") % [data["filter"]["watched"], data["filter"]["maxWatched"]], ThemeFactory.LABEL_BODY))
			_add_rows(rows, Text.t("academy.watched_empty"), Text.t("academy.see_youths"), _on_section.bind(YOUTHS))
		_:
			_render_youths()


## "9 de 12" compara as duas respostas da consulta: a regra do filtro não é repetida aqui.
func _render_youths() -> void:
	if data["youths"].is_empty():
		_add_rows([], Text.t("academy.not_born"))
		return
	var minimums: Array = data["filter"]["minimums"]
	var total := _count_text(data["youths"].size())
	var title: String = Text.t("academy.filter_off") % total
	if not minimums.is_empty():
		var parts: Array = minimums.map(func(m: Dictionary) -> String: return Text.t("academy.filter_part") % [_names.name_of(m["attributeId"]), m["minEstimate"]])
		title = Text.t("academy.filter_on") % [", ".join(parts), data["filtered"].size(), total]
	_add_list([{"id": FILTER_ROW, "title": title, "details": [Text.t("academy.filter_open")]}])
	_add_rows(data["filtered"], Text.t("academy.filter_empty"), Text.t("academy.filter_change"), _on_item.bind(FILTER_ROW))


func _render_funded() -> void:
	var capacity: Dictionary = data["capacity"]
	if capacity["level"] == 0:
		add_child(View.label_of(Text.t("academy.needs_centre"), ThemeFactory.LABEL_BODY))
	else:
		add_child(View.label_of(Text.t("academy.places") % [capacity["occupied"], capacity["capacity"]], ThemeFactory.LABEL_BODY))
	var in_works: bool = data["works"].any(func(w: Dictionary) -> bool: return w["facilityId"] == YouthDetail.TRAINING_CENTER)
	if capacity["free"] == 0 or capacity["isMaximum"] or in_works:
		YouthDetail.add_centre_notice(self, data, open_area_requested.emit)
	_add_rows(data["youths"].filter(func(y: Dictionary) -> bool: return y["funding"] != null), Text.t("academy.funded_empty"),
			Text.t("academy.see_youths"), _on_section.bind(YOUTHS))


func _add_list(items: Array) -> void:
	var list := UiTouchList.new()
	list.set_items(items)
	list.item_activated.connect(_on_item)
	lists.append(list)
	add_child(list)


func _add_rows(youths: Array, empty_text: String, action_text: String = "", action: Callable = Callable()) -> void:
	if not youths.is_empty():
		_add_list(youths.map(_item_of))
		return
	var state := UiContentState.new()
	state.name = "Empty"
	state.kind = UiContentState.Kind.EMPTY
	state.message = empty_text
	state.action_text = action_text
	if action.is_valid():
		state.action_requested.connect(action)
	add_child(state)


## Com filtro, em Jovens, as estimativas filtradas tomam o lugar do país.
func _item_of(y: Dictionary) -> Dictionary:
	var second := _names.name_of(y["countryId"])
	var minimums: Array = data["filter"]["minimums"]
	if section == YOUTHS and not minimums.is_empty():
		var values := _estimates(y)
		second = ", ".join(minimums.map(func(m: Dictionary) -> String: return "%s %d" % [_names.name_of(m["attributeId"]), values[m["attributeId"]]]))
	var item := {"id": y["personId"], "title": View.person_name(y["name"]), "details": [Text.t("people.age") % y["age"], second]}
	var status := _status_of(y)
	return item if status.is_empty() else item.merged({"status": status})


## O primeiro que valer. Em Financiados todos são financiados: quem já pode assinar vem antes.
func _status_of(y: Dictionary) -> Dictionary:
	var funded: bool = y["funding"] != null
	if not _of_person(data["offers"]["pending"], y["personId"]).is_empty():
		return {"kind": UiBadge.Status.POSITIVE, "text": Text.t("academy.state_sent")}
	if funded and not y["funding"]["monthPaid"]:
		return {"kind": UiBadge.Status.CRITICAL, "text": Text.t("academy.state_untrained")}
	var can_sign: bool = y["band"] != null
	if funded and not (section == FUNDED and can_sign):
		return {"kind": UiBadge.Status.POSITIVE, "text": Text.t("academy.state_funded")}
	if can_sign:
		return {"kind": UiBadge.Status.NEUTRAL, "text": Text.t("academy.state_can_sign")}
	return {"kind": UiBadge.Status.NEUTRAL, "text": Text.t("academy.state_watched")} if y["watched"] else {}


static func _estimates(y: Dictionary) -> Dictionary:
	var out := {}
	for a: Dictionary in y["attributes"]:
		out[a["attributeId"]] = a["value"]
	return out


static func _count_text(count: int) -> String:
	return Text.t("academy.count_one") if count == 1 else Text.t("academy.count_many") % count


func _render_detail() -> void:
	var y: Dictionary = data["person"]
	var sent := _of_person(data["offers"]["pending"], person_id)
	detail = YouthDetail.new(y, data, _names, {"status": _status_of(y), "priorities": _priorities, "sent": sent, "offer": _offer_block(y, sent),
			"ended": _is_ended(), "refused": _refused, "compare": CompareView.youths_blocked_reason(data["youths"])})
	detail.back_requested.connect(handle_back)
	detail.shortcut.connect(open_area_requested.emit)
	detail.priorities_requested.connect(_open_step.bind(STEP_PRIORITIES))
	detail.fund_requested.connect(_on_fund)
	detail.end_requested.connect(_on_end)
	detail.watch_requested.connect(_on_watch)
	detail.compare_requested.connect(_start_comparison)
	add_child(detail)


## Formulário, ou o aviso de proposta enviada; null antes dos 18. A consequência de assinar
## fica junto do botão de envio.
func _offer_block(y: Dictionary, sent: Dictionary) -> Control:
	if y["band"] == null:
		return null
	if not sent.is_empty():
		return Common.badge("Sent", UiBadge.Status.POSITIVE, "%s: %s" % [Common.role_text(sent["role"]),
				Text.t("market.sent") % [Text.currency(sent["monthlyCents"]), Common.seasons_text(sent["durationSeasons"]), Text.date_short(sent["respondsAt"])]])
	var notes: Array = [Text.t("people.no_evolution") if y["funding"] == null else Text.t("academy.signing_training")]
	if y["funding"] != null and y["funding"]["pendingCents"] > 0:
		notes.append(Text.t("academy.signing_reserved") % Text.currency(y["funding"]["pendingCents"]))
	notes.append(Text.t("academy.signing_band"))
	form = OfferForm.new({ROLES[0]: data[ROLES[0]], ROLES[1]: data[ROLES[1]]}, data["now"], _is_ended(), _offer_quote, notes)
	form.send_requested.connect(_on_send)
	form.read_failed.connect(_on_read_failed)
	return form


## Assinou enquanto o detalhe estava aberto.
func _render_signed() -> void:
	add_child(Common.button("Back", Text.t("people.back"), handle_back))
	var state := UiContentState.new()
	state.name = "Signed"
	state.kind = UiContentState.Kind.INFO
	state.title = View.person_name(_of_person(data["drivers"], person_id)["name"])
	state.message = Text.t("academy.signed")
	state.action_text = Text.t("academy.see_drivers")
	state.action_requested.connect(open_area_requested.emit.bind("people", "drivers", person_id))
	add_child(state)


func _render_filter() -> void:
	filter_form = FilterForm.new(_draft, data["filter"], _names, _is_ended(), _refused.get("filter", ""))
	filter_form.back_requested.connect(handle_back)
	filter_form.attribute_requested.connect(_on_filter_attribute)
	filter_form.removed.connect(_on_filter_removed)
	filter_form.applied.connect(_on_filter_applied)
	add_child(filter_form)


func _render_choice() -> void:
	var filter: Dictionary = data["filter"]
	var config := {"attributeIds": filter["attributeIds"], "marked": [], "used": [], "values": {}, "max": 1, "single": true}
	if step == STEP_PRIORITIES:
		var funding: Variant = data["person"]["funding"]
		config.merge({"marked": _priorities if funding == null else funding["priorities"], "values": _estimates(data["person"]),
				"max": filter["maxPriorities"], "single": false}, true)
	else:
		config["used"] = _draft.map(func(m: Dictionary) -> String: return m["attributeId"])
		if _draft_index < _draft.size():
			config["marked"] = [config["used"].pop_at(_draft_index)]
	choice = ChoiceView.new(config, _names)
	choice.back_requested.connect(handle_back)
	choice.chosen.connect(_on_priorities if step == STEP_PRIORITIES else _on_filter_chosen)
	lists = [choice.list]
	add_child(choice)


func _render_comparison() -> void:
	if flow.place == CompareView.VIEW:
		detail = YouthDetail.new(_of_person(data["youths"], flow.viewed), data, _names)
		detail.back_requested.connect(handle_back)
		add_child(detail)
		return
	compare_view = CompareView.new(flow, data["youths"], _names)
	compare_view.moved.connect(_on_compare_moved)
	compare_view.back_requested.connect(handle_back)
	lists = compare_view.lists
	add_child(compare_view)


func _is_ended() -> bool:
	return data["delinquency"]["endedAt"] != null


func _retry() -> void:
	reload()
	focus_first()
