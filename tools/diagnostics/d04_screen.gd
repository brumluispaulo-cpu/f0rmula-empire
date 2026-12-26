extends Control
## Tela de diagnóstico da D-04 (DEV-026A §4.11): cria os mundos sintéticos de 42
## equipes e mede salvar e carregar no aparelho, na pasta própria. Só existe no
## projeto preparado por prepare_d04.sh, que é outro aplicativo; o jogo não a cita.
## Com o argumento `auto` mede sozinha, escreve no log e fecha.

const SaveProbe := preload("res://tools/diagnostics/save_probe.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiButton := preload("res://ui/components/ui_button.gd")

const TIMES := 5
const KINDS := {"light": "Leve", "heavy": "Pesado"}
const LABELS := {"save": "Salvar", "first_save": "Primeiro salvamento depois de carregar", "load": "Carregar, dados prontos",
		"load_screen": "Carregar, tela Início pronta", "transition": "Primeiro salvamento depois de atualizar o jogo"}

var _lines: VBoxContainer
var _status: Label
var _buttons: Array[UiButton] = []
var _stage: Control


func _ready() -> void:
	ThemeFactory.apply_profile(self, Tokens.DEFAULT_PROFILE)
	var background := ColorRect.new()
	background.color = Tokens.BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_stage = Control.new()  # onde a tela Início aparece durante a medição da carga
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_stage)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, Tokens.SPACE_L)
	add_child(scroll)
	_lines = VBoxContainer.new()
	_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_lines)
	_label("Diagnóstico D-04: salvar e carregar", ThemeFactory.LABEL_TITLE)
	_label("Mundo sintético de 42 equipes, em pasta própria. Não é o jogo e não toca nas carreiras.", ThemeFactory.LABEL_AUX)
	_label("%s · %d núcleos · Android/SO %s" % [OS.get_model_name(), OS.get_processor_count(), OS.get_version()], ThemeFactory.LABEL_AUX)
	for kind: String in KINDS:
		var b := UiButton.new()
		b.text = "Medir o save %s" % KINDS[kind].to_lower()
		b.activated.connect(run.bind(kind))
		_lines.add_child(b)
		_buttons.append(b)
	_status = _label("Cada medição leva alguns minutos. Deixe a tela ligada.", ThemeFactory.LABEL_BODY)
	if OS.get_cmdline_user_args().has("auto"):
		await run("light", 1)
		get_tree().quit()


func run(kind: String, times: int = TIMES) -> void:
	for b in _buttons:
		b.disabled = true
	_status.text = "Montando o mundo sintético…"
	await _painted()
	var probe: SaveProbe = SaveProbe.begin(kind).value
	var rows := {}
	for i in times:
		_status.text = "Medindo %d de %d…" % [i + 1, times]
		await _painted()
		var one: Dictionary = await probe.measure(_stage)
		if not probe.problem.is_empty():
			break
		for id: String in one:
			rows.get_or_add(id, []).append(one[id])
	_status.text = "Pronto." if probe.problem.is_empty() else "Falhou: " + probe.problem
	print("[d04] ", _status.text)
	_label("Save %s, %.2f MB, mediana de %d" % [KINDS[kind].to_lower(), probe.size() / 1048576.0, times], ThemeFactory.LABEL_SECTION)
	for id: String in rows:
		var ms := SaveProbe.median(rows[id])
		var goal: int = SaveProbe.ROWS[id]
		_label("%s: %.2f s%s" % [LABELS[id], ms / 1000.0, "" if goal == 0 else " (meta %d s)" % (goal / 1000)],
				ThemeFactory.LABEL_CRITICAL if goal > 0 and ms > goal else ThemeFactory.LABEL_BODY)
	probe.finish()
	for b in _buttons:
		b.disabled = false


## Dois quadros: o texto novo aparece antes de a medição prender o motor.
func _painted() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _label(text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lines.add_child(l)
	if text.begins_with("Save ") or ": " in text:
		print("[d04] ", text)
	return l
