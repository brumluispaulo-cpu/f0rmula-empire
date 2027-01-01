extends VBoxContainer
## Filtro dos jovens (DEV-028C §4.5): atributo e mínimo por linha. O rascunho é do painel,
## que o guarda durante a escolha do atributo; aqui ele só é mostrado e editado.
## Aplicar lê antes o que está sendo digitado. Sem mudança, fica bloqueado: reenviar o
## mesmo filtro já deixaria a carreira como não salva.

signal back_requested
## Escolher o atributo da linha `index`; igual ao tamanho do rascunho, uma linha nova.
signal attribute_requested(index: int)
signal removed(index: int)
signal applied(minimums: Array)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiStepper := preload("res://ui/components/ui_stepper.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const Common := preload("res://ui/screens/people/staff_view.gd")

const STEP := 5
## Mais algarismos que isto não é uma estimativa.
const MAX_DIGITS := 9

var steppers: Array[UiStepper] = []
var apply_button: UiButton
var clear_button: UiButton
var add_button: UiButton
var _draft: Array
var _filter: Dictionary
var _ended: bool
var _notice: UiBadge


## `draft`: [{attributeId, minEstimate}], alterado no lugar; `filter`: `academy:filter`.
func _init(draft: Array, filter: Dictionary, names: CatalogNames, ended: bool, refused: String) -> void:
	_draft = draft
	_filter = filter
	_ended = ended
	add_theme_constant_override(&"separation", Tokens.SPACE_M)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override(&"separation", Tokens.SPACE_S)
	var title := View.label_of(Text.t("academy.filter"), ThemeFactory.LABEL_SECTION)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	heading.add_child(Common.button("Back", Text.t("people.back"), back_requested.emit))
	add_child(heading)
	add_child(View.label_of(Text.t("academy.filter_note"), ThemeFactory.LABEL_AUX))
	for i in draft.size():
		_add_row(i, names.name_of(draft[i]["attributeId"]))
	_notice = Common.badge("Notice", UiBadge.Status.CRITICAL, "")
	add_child(_notice)
	_show_notice(refused)
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override(&"h_separation", Tokens.SPACE_S)
	actions.add_theme_constant_override(&"v_separation", Tokens.SPACE_S)
	add_child(actions)
	add_button = Common.button("Add", Text.t("academy.filter_add"), _ask_attribute.bind(draft.size()))
	apply_button = Common.button("Apply", Text.t("academy.filter_apply"), _on_apply, UiButton.Variant.PRIMARY)
	clear_button = Common.button("Clear", Text.t("academy.filter_clear"), func() -> void: applied.emit([]))
	for b: UiButton in [apply_button, add_button, clear_button]:
		actions.add_child(b)
	_block(add_button, _limit_text() if draft.size() >= filter["maxMinimums"] else "")
	_block(clear_button, Text.t("academy.unchanged") if filter["minimums"].is_empty() else "")
	_refresh()


## Número inteiro, ou null se não serve.
static func parse_estimate(text: String) -> Variant:
	var clean := text.strip_edges()
	return clean.to_int() if clean.is_valid_int() and clean.length() <= MAX_DIGITS else null


func _add_row(index: int, title: String) -> void:
	var card := View.card_of("Minimum%d" % index, title, [])
	var stepper := UiStepper.new()
	stepper.name = "Stepper%d" % index
	stepper.configure({"min": _filter["lowestEstimate"], "max": _filter["highestEstimate"], "step": STEP, "value": _draft[index]["minEstimate"],
			"format": func(v: int) -> String: return str(v), "parse": parse_estimate, "texts": {"name": "%s, %s" % [Text.t("academy.minimum"), title],
			"decrease": Text.t("academy.minimum_less"), "increase": Text.t("academy.minimum_more"), "min": Text.t("academy.minimum_low"),
			"max": Text.t("academy.minimum_high"), "invalid": Text.t("academy.minimum_invalid")}})
	stepper.value_changed.connect(func(value: int) -> void:
		_draft[index]["minEstimate"] = value
		_refresh())
	stepper.input.text_changed.connect(func(_text: String) -> void: _refresh())
	steppers.append(stepper)
	card.content.add_child(stepper)
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override(&"h_separation", Tokens.SPACE_S)
	actions.add_child(Common.button("Attribute%d" % index, Text.t("academy.filter_attribute"), _ask_attribute.bind(index)))
	actions.add_child(Common.button("Remove%d" % index, Text.t("academy.filter_remove"), _on_remove.bind(index)))
	card.content.add_child(actions)
	add_child(card)


func _limit_text() -> String:
	var limit: int = _filter["maxMinimums"]
	return Text.t("academy.filter_limit_one") if limit == 1 else Text.t("academy.filter_limit_many") % limit


## O que está sendo digitado já conta como mudança: sem isso, o botão não responderia ao
## toque que confirma o número.
func _refresh() -> void:
	var typing := steppers.any(func(s: UiStepper) -> bool: return s.input.text != str(s.value()))
	var reason := ""
	if _draft.size() > _filter["maxMinimums"]:
		reason = _limit_text()
	elif _draft == _filter["minimums"] and not typing:
		reason = Text.t("academy.unchanged")
	_block(apply_button, reason)


func _block(b: UiButton, reason: String) -> void:
	if _ended:
		reason = Text.t("people.career_ended")
	b.disabled_reason = reason
	b.disabled = not reason.is_empty()


func _commit() -> void:
	for s in steppers:
		s.commit()


func _ask_attribute(index: int) -> void:
	_commit()
	attribute_requested.emit(index)


func _on_remove(index: int) -> void:
	_commit()
	removed.emit(index)


func _on_apply() -> void:
	_commit()
	# O aviso do seletor passa para cá: o próximo toque já aplica o valor à vista.
	for s in steppers:
		if s.error_label.visible:
			_show_notice(s.error_label.text)
			s.error_label.text = ""
			s.error_label.visible = false
			_refresh()
			return
	_refresh()
	if not apply_button.disabled:
		applied.emit(_draft.duplicate(true))


func _show_notice(text: String) -> void:
	_notice.text = text
	_notice.visible = not text.is_empty()
