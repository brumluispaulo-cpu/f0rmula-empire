extends VBoxContainer
## Painel da área Pessoas (DEV-028A §4.1): aba Funcionários, com o Quadro, o detalhe da
## pessoa e o Histórico. Contrato dos painéis: ui/composition/area_panels.gd.
##
## - Cada mudança de lugar relê tudo; falha de leitura não deixa dado antigo à vista.
## - Voltar vai do detalhe ao quadro, na mesma posição. Trocar de seção não cria passo.
## - A última seção vale enquanto a sessão durar, também ao reabrir a área.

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

const ROSTER := "roster"
const HISTORY := "history"
const QUERIES := {"payroll": ["people:payroll", {}], "capacity": ["people:capacity", {}], "staff": ["people:staff", {}],
		"delinquency": ["economy:delinquency", {}], "calendar": ["calendar:now", {}]}

## {session: WeakRef, section}: a posição não prolonga a vida da sessão.
static var _last: Dictionary = {}

var session: RefCounted = null  # CareerSession (fachada)
## Leitura atual, ou vazio: QUERIES, `now`, `history` e, no detalhe, `person` e `quote`.
var data: Dictionary = {}
var section := ROSTER
var person_id := ""
var detail: StaffDetail = null
var lists: Array[UiTouchList] = []
var picker: SectionPicker = null
var _names: CatalogNames
var _message := ""
var _refused := ""
var _position: Dictionary = {}


func setup(career_session: RefCounted, names: CatalogNames) -> void:
	session = career_session
	_names = names
	add_theme_constant_override(&"separation", Tokens.SPACE_L)
	if not _last.is_empty() and _last["session"].get_ref() == session:
		section = _last["section"]


func reload() -> bool:
	data = _read()
	_render()
	return not data.is_empty()


## Pelo menu ou pela aba: a última seção, na lista.
func open_tab(_id: String) -> void:
	person_id = ""
	if not data.is_empty():
		_show(section, "")


## Só por atalho: "" é o quadro; o código de uma pessoa, o detalhe dela.
func open_item(item_id: String) -> bool:
	_position = {}
	if item_id.is_empty() or data.is_empty():
		_show(ROSTER, item_id)
		return true
	var known := not _find(data["staff"], item_id).is_empty()
	_show(ROSTER, item_id if known else "", "" if known else Text.t("people.unavailable"))
	return known


func focus_first() -> void:
	StaffView.focus_first(self)


func handle_back() -> bool:
	if person_id.is_empty():
		return false
	_return_to_roster("")
	return true


# --- Leitura -------------------------------------------------------------------

## {} se alguma consulta falhou. Pessoa aberta que saiu do quadro: volta à lista e avisa.
func _read() -> Dictionary:
	var out := StaffView.read(session, QUERIES)
	if out.is_empty():
		return {}
	out["now"] = out["calendar"]["instant"]
	var person := _find(out["staff"], person_id)
	if person.is_empty() and not person_id.is_empty():
		person_id = ""
		_message = Text.t("people.unavailable")
	var more := {"history": ["people:history", {"kind": "staff"} if person.is_empty() else {"personId": person_id}]}
	if not person.is_empty():
		more["quote"] = ["people:terminate_quote", {"contractId": person["contractId"]}]
	var rest := StaffView.read(session, more)
	return {} if rest.is_empty() else out.merged(rest).merged({"person": person})


static func _find(departments: Array, id: String) -> Dictionary:
	for department: Dictionary in departments:
		for person: Dictionary in department["staff"]:
			if person["personId"] == id:
				return person
	return {}


# --- Lugar ----------------------------------------------------------------------

func _show(new_section: String, person: String, message: String = "") -> void:
	section = new_section
	person_id = person
	_message = message
	_refused = ""
	_last = {"session": weakref(session), "section": section}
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
	for option in picker.options() if picker != null else []:
		if option.item_id == id:
			option.grab_focus()


# --- Rescisão -------------------------------------------------------------------

func _ask_termination() -> void:
	confirm_requested.emit(StaffDetail.confirmation(data["person"], data["quote"], data["now"]), _terminate.bind(data["person"]["contractId"]))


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
	picker = null
	lists = []
	if data.is_empty():
		add_child(StaffView.error_state(_retry))
		return
	if not person_id.is_empty():
		detail = StaffDetail.new(data["person"], data["quote"], data["history"], data["now"], _refused, _names)
		detail.back_requested.connect(handle_back)
		detail.terminate_requested.connect(_ask_termination)
		add_child(detail)
		return
	picker = SectionPicker.new()
	picker.set_items([{"id": ROSTER, "label": Text.t("people.roster")}, {"id": HISTORY, "label": Text.t("people.history")}])
	picker.select(section)
	picker.section_selected.connect(_on_section)
	add_child(picker)
	StaffView.add_notices(self, _message, data["now"], data["delinquency"]["endedAt"] != null)
	var view := StaffView.new(_names)
	if section == HISTORY:
		view.show_history(data["history"])
	else:
		view.show_roster(data)
	view.person_opened.connect(_open_person)
	view.market_requested.connect(open_area_requested.emit.bind("market", "hiring", "staff"))
	lists = view.lists
	add_child(view)


func _retry() -> void:
	reload()
	focus_first()
