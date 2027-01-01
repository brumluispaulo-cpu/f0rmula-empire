extends VBoxContainer
## Painel da área Pessoas: abas Funcionários (DEV-028A §4.1), com o Quadro, e Pilotos
## (DEV-028B §4.2), com o Elenco; nas duas, o detalhe da pessoa e o Histórico; nos
## pilotos, também a comparação. A aba Academia é toda de academy_view.gd (DEV-028C); aqui
## só se guarda a seção dela. Contrato dos painéis: ui/composition/area_panels.gd.
##
## - Cada mudança de lugar relê tudo; falha de leitura não deixa dado antigo à vista.
## - Voltar vai do detalhe à lista, na mesma posição. Trocar de seção não cria passo.
## - A última seção de cada aba vale enquanto a sessão durar, também ao reabrir a área.

signal state_changed
signal confirm_requested(texts: Dictionary, on_confirm: Callable)
signal open_area_requested(area: String, tab: String, item_id: String)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const SectionPicker := preload("res://ui/components/ui_section_picker.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const Command := preload("res://core/contracts/command.gd")
const Result := preload("res://core/contracts/result.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const StaffView := preload("res://ui/screens/people/staff_view.gd")
const StaffDetail := preload("res://ui/screens/people/staff_detail.gd")
const DriversView := preload("res://ui/screens/people/drivers_view.gd")
const DriverDetail := preload("res://ui/screens/people/driver_detail.gd")
const CompareView := preload("res://ui/screens/people/driver_compare_view.gd")
const TerminationBlock := preload("res://ui/screens/people/termination_block.gd")
const AcademyView := preload("res://ui/screens/people/academy_view.gd")

const ROSTER := "roster"
const HISTORY := "history"
const STAFF := "staff"
const DRIVERS := "drivers"
const ACADEMY := "academy"
const TITULAR := "titular"
## O que cada aba lê sempre.
const QUERIES := {
	STAFF: {"payroll": ["people:payroll", {}], "capacity": ["people:capacity", {}], "staff": ["people:staff", {}],
			"delinquency": ["economy:delinquency", {}], "calendar": ["calendar:now", {}]},
	DRIVERS: {"payroll": ["people:payroll", {}], "roster": ["people:roster", {}], "drivers": ["people:drivers", {}],
			"delinquency": ["economy:delinquency", {}], "calendar": ["calendar:now", {}]},
}

## {session: WeakRef, sections: {aba: seção}}: a posição não prolonga a vida da sessão.
static var _last: Dictionary = {}

var session: RefCounted = null  # CareerSession (fachada)
## Leitura atual, ou vazio: QUERIES da aba, `now`, `history` e, no detalhe, `person` e `quote`.
var data: Dictionary = {}
var tab := STAFF
var section := ROSTER
var person_id := ""
## Detalhe aberto, ou null: staff_detail.gd ou driver_detail.gd.
var detail: Control = null
## Comparação em curso, ou null, e a vista dela.
var flow: CompareView.Flow = null
var compare_view: CompareView = null
## Aba Academia, ou null nas outras.
var academy: AcademyView = null
var lists: Array[UiTouchList] = []:
	get:
		return lists if academy == null else academy.lists
var picker: SectionPicker = null:
	get:
		return picker if academy == null else academy.picker
var _names: CatalogNames
var _message := ""
var _refused := ""
var _position: Dictionary = {}
var _sections := {STAFF: ROSTER, DRIVERS: ROSTER, ACADEMY: AcademyView.YOUTHS}
## Rolagem do detalhe ao abrir a comparação.
var _detail_scroll := 0


func setup(career_session: RefCounted, names: CatalogNames) -> void:
	session = career_session
	_names = names
	add_theme_constant_override(&"separation", Tokens.SPACE_L)
	if not _last.is_empty() and _last["session"].get_ref() == session:
		_sections = _last["sections"]
		section = _sections[tab]


func reload() -> bool:
	if academy != null:
		academy.reload()
		data = academy.data
		return not data.is_empty()
	data = _read()
	_render()
	return not data.is_empty()


## Pelo menu ou pela aba: a última seção, na lista.
func open_tab(id: String) -> void:
	tab = id
	section = _sections[tab]
	person_id = ""
	flow = null
	_mount_academy()
	if academy != null:
		academy.go_to(section)
	if data.is_empty():
		return
	if academy != null:
		reload()
		StaffView.scroll_to_top(self)
	else:
		_show(section, "")


## Só por atalho: "" é o quadro ou o elenco; o código de uma pessoa da aba, o detalhe dela.
func open_item(item_id: String) -> bool:
	if academy != null:
		return academy.open_item(item_id)
	_position = {}
	if item_id.is_empty() or data.is_empty():
		_show(ROSTER, item_id)
		return true
	var known := not _find(data, item_id).is_empty()
	_show(ROSTER, item_id if known else "", "" if known else Text.t("people.unavailable"))
	return known


func focus_first() -> void:
	StaffView.focus_first(self, picker)


func handle_back() -> bool:
	if academy != null:
		return academy.handle_back()
	if flow != null:
		_leave_step()
		return true
	if person_id.is_empty():
		return false
	_return_to_roster("")
	return true


## A Academia vive enquanto a aba dela está aberta.
func _mount_academy() -> void:
	if (academy != null) == (tab == ACADEMY):
		return
	StaffView.clear(self)
	academy = null
	if tab != ACADEMY:
		return
	academy = AcademyView.new(session, _names)
	academy.state_changed.connect(state_changed.emit)
	academy.confirm_requested.connect(confirm_requested.emit)
	academy.open_area_requested.connect(open_area_requested.emit)
	academy.section_shown.connect(_keep_section)
	add_child(academy)


func _keep_section(id: String) -> void:
	section = id
	_sections[tab] = id
	_last = {"session": weakref(session), "sections": _sections}


# --- Leitura -------------------------------------------------------------------

## {} se alguma consulta falhou. Pessoa aberta que saiu da equipe: volta à lista e avisa.
func _read() -> Dictionary:
	var out := StaffView.read(session, QUERIES[tab])
	if out.is_empty():
		return {}
	out["now"] = out["calendar"]["instant"]
	if flow != null:
		return _read_comparison(out)
	var person := _find(out, person_id)
	if person.is_empty() and not person_id.is_empty():
		person_id = ""
		_message = Text.t("people.unavailable")
	var more := {"history": ["people:history", {"kind": "staff" if tab == STAFF else "driver"} if person.is_empty() else {"personId": person_id}]}
	if not person.is_empty():
		more["quote"] = ["people:terminate_quote", {"contractId": person["contractId"]}]
		if tab == DRIVERS:
			more["free_drivers"] = CompareView.QUERIES["free_drivers"]
	var rest := StaffView.read(session, more)
	return {} if rest.is_empty() else out.merged(rest).merged({"person": person})


## Os dois lados relidos; a comparação volta à escolha se um deles saiu, e à lista se
## não ficou nenhum.
func _read_comparison(out: Dictionary) -> Dictionary:
	var rest := StaffView.read(session, CompareView.QUERIES)
	if rest.is_empty():
		return {}
	out.merge(rest, true)
	if not flow.settle(out["drivers"] + out["free_drivers"]):
		flow = null
		return _read()
	if not flow.viewed.is_empty():
		var history := StaffView.read(session, {"viewed_history": ["people:history", {"personId": flow.viewed}]})
		return {} if history.is_empty() else out.merged(history)
	return out


## A linha da pessoa na aba lida, ou {}.
static func _find(from: Dictionary, id: String) -> Dictionary:
	var rows: Array = from.get("drivers", [])
	for department: Dictionary in from.get("staff", []):
		rows = rows + department["staff"]
	for person: Dictionary in rows:
		if person["personId"] == id:
			return person
	return {}


# --- Lugar ----------------------------------------------------------------------

func _show(new_section: String, person: String, message: String = "") -> void:
	section = new_section
	person_id = person
	flow = null
	_message = message
	_refused = ""
	_keep_section(section)
	reload()
	StaffView.scroll_to_top(self)


func _open_person(id: String) -> void:
	_position = StaffView.position_of(lists, id)
	_show(section, id)
	focus_first()


func _return_to_roster(message: String) -> void:
	_show(section, "", message)
	if not StaffView.restore_position(lists, _position):
		focus_first()


func _on_section(id: String) -> void:
	_show(id, "")
	focus_first()


# --- Comparação -----------------------------------------------------------------

func _start_comparison() -> void:
	var scroll := StaffView.scroll_of(self)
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
	_show(section, person_id)
	if detail is DriverDetail:
		detail.compare_button.button.grab_focus()
		StaffView.restore_scroll(detail, _detail_scroll)
	else:
		focus_first()


# --- Rescisão -------------------------------------------------------------------

func _ask_termination() -> void:
	var person: Dictionary = data["person"]
	var notes: Array = []
	if person.get("role", "") == TITULAR:
		var left: int = data["drivers"].filter(func(p: Dictionary) -> bool: return p["role"] == TITULAR).size() - 1
		notes = [Text.t("people.titulars_left_none") if left == 0 else Text.t("people.titulars_left_one") if left == 1 else Text.t("people.titulars_left_many") % left]
	confirm_requested.emit(TerminationBlock.confirmation(person, data["quote"], data["now"], notes), _terminate.bind(person["contractId"]))


## Só depois da confirmação. A recusa fica no detalhe, relido.
func _terminate(contract_id: String) -> void:
	var c := Command.create("people:terminate", {"contractId": contract_id})
	var r: Result = session.execute(c.value) if c.is_ok else c
	if not r.is_ok:
		_refused = Reason.text(r.context.get("reason"))
		reload()
		focus_first()
		return
	_return_to_roster(Text.t("people.terminated"))
	state_changed.emit()


# --- Apresentação ---------------------------------------------------------------

func _render() -> void:
	StaffView.clear(self)
	detail = null
	compare_view = null
	picker = null
	lists = []
	if data.is_empty():
		add_child(StaffView.error_state(_retry))
		return
	if flow != null:
		compare_view = CompareView.new(flow, data, _names)
		compare_view.moved.connect(_on_compare_moved)
		compare_view.back_requested.connect(handle_back)
		add_child(compare_view)
		return
	if not person_id.is_empty():
		_render_person()
		return
	picker = SectionPicker.new()
	picker.set_items([{"id": ROSTER, "label": Text.t("people.roster" if tab == STAFF else "people.driver_roster")}, {"id": HISTORY, "label": Text.t("people.history")}])
	picker.select(section)
	picker.section_selected.connect(_on_section)
	add_child(picker)
	StaffView.add_notices(self, _message, data["now"], _is_ended())
	var view: Variant = StaffView.new(_names) if tab == STAFF else DriversView.new(_names)
	if section == HISTORY:
		view.show_history(data["history"])
	else:
		view.show_roster(data)
	view.person_opened.connect(_open_person)
	view.market_requested.connect(open_area_requested.emit.bind("market", "hiring", tab))
	lists = view.lists
	add_child(view)


func _render_person() -> void:
	if tab == STAFF:
		var staff := StaffDetail.new(data["person"], data["quote"], data["history"], data["now"], _refused, _is_ended(), _names)
		staff.terminate_requested.connect(_ask_termination)
		detail = staff
	else:
		var block := TerminationBlock.new(data["quote"], data["now"], _refused, _is_ended())
		block.terminate_requested.connect(_ask_termination)
		var driver := DriverDetail.new(data["person"], data["now"], _names, {"history": data["history"], "action": block,
				"go_text": Text.t("people.go_to_termination"), "compare": CompareView.blocked_reason(data)})
		driver.compare_requested.connect(_start_comparison)
		detail = driver
	detail.connect(&"back_requested", handle_back)
	add_child(detail)


func _is_ended() -> bool:
	return data["delinquency"]["endedAt"] != null


func _retry() -> void:
	reload()
	focus_first()
