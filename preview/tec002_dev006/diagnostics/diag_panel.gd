extends Control
## TEC-002.1 — painel do diagnóstico local (só na prévia): situação dos
## registros, "Compartilhar relatório (ZIP)", "Limpar registros" (com
## confirmação) e "Fechar". Sobreposição em tela cheia dentro da área segura.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiDialog := preload("res://ui/components/ui_confirm_dialog.gd")
const Report := preload("res://preview/tec002_dev006/diagnostics/diag_report.gd")

const TITLE := "Diagnóstico local (versão de teste)"
const NOTE := "Registra navegação, toques, operações, erros, desempenho e dados técnicos do aparelho, só neste aparelho e só o que está nas listas fechadas do jogo: textos digitados, mensagens de erro, identificadores do aparelho e dados pessoais ficam de fora. Nada é enviado sozinho: o relatório só sai quando você toca em Compartilhar."
const CLEAR_TITLE := "Limpar os registros de diagnóstico?"
const CLEAR_MESSAGE := "Todos os eventos e relatórios gerados neste aparelho serão apagados, inclusive os de versões anteriores da prévia. Isso não afeta a prévia nem a equipe em criação."

var diagnostics = null  # diagnostics.gd
var safe_margin: MarginContainer
var status_label: Label
var result_label: Label
var text_scroll: ScrollContainer
var share_button: UiButton
var clear_button: UiButton
var close_button: UiButton
var clear_dialog: UiDialog
var last_report: Dictionary = {}
var last_share: Dictionary = {}


func _init() -> void:
	name = "DiagnosticsPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Tokens.OVERLAY_DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	safe_margin = MarginContainer.new()
	safe_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(safe_margin)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_margin.add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = ThemeFactory.PANEL_DIALOG
	panel.custom_minimum_size = Vector2(640, 0)
	center.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	panel.add_child(outer)
	# Textos roláveis; os botões ficam fixos abaixo, sempre visíveis.
	var scroll := ScrollContainer.new()
	scroll.name = "TextScroll"
	text_scroll = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 240)
	outer.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", Tokens.SPACE_M)
	scroll.add_child(column)
	column.add_child(_label(TITLE, ThemeFactory.LABEL_SECTION))
	column.add_child(_label(NOTE, ThemeFactory.LABEL_AUX))
	status_label = _label("", ThemeFactory.LABEL_BODY)
	column.add_child(status_label)
	result_label = _label("", ThemeFactory.LABEL_BODY)
	result_label.visible = false
	column.add_child(result_label)
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override(&"h_separation", Tokens.SPACE_M)
	actions.add_theme_constant_override(&"v_separation", Tokens.SPACE_M)
	outer.add_child(actions)
	share_button = _button("Compartilhar relatório (ZIP)", UiButton.Variant.PRIMARY, share_report, actions)
	clear_button = _button("Limpar registros", UiButton.Variant.CRITICAL, request_clear, actions)
	close_button = _button("Fechar", UiButton.Variant.SECONDARY, close, actions)
	clear_dialog = UiDialog.new()
	add_child(clear_dialog)
	clear_dialog.confirmed.connect(_on_clear_confirmed)


func _label(text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text = text
	return l


func _button(text: String, variant: UiButton.Variant, action: Callable, parent: Node) -> UiButton:
	var b := UiButton.new()
	b.text = text
	b.variant = variant
	b.activated.connect(action)
	parent.add_child(b)
	return b


func set_insets(insets: Dictionary) -> void:
	for side in ["left", "top", "right", "bottom"]:
		safe_margin.add_theme_constant_override("margin_" + side, int(ceil(float(insets.get(side, 0)))))
	clear_dialog.set_insets(SafeArea.zero())


func open(diag) -> void:
	diagnostics = diag
	result_label.visible = false
	refresh_status()
	visible = true
	diagnostics.record("painel_diagnostico", {"aberto": true})


func close() -> void:
	visible = false
	if diagnostics != null:
		diagnostics.record("painel_diagnostico", {"aberto": false})


func is_open() -> bool:
	return visible


func refresh_status() -> void:
	var s: Dictionary = diagnostics.status()
	var prev: Dictionary = s["anterior"]
	var prev_text := "nenhuma abertura anterior registrada"
	if not prev.is_empty():
		prev_text = "abertura anterior encerrou normalmente" if prev.get("encerramento_limpo", false) \
				else "abertura anterior SEM encerramento normal (%s)" % Report.classify(prev)
	status_label.text = "Abertura nº %d · %d eventos · %.1f de %.0f KB usados · %s." % [s["abertura"], s["eventos"],
			s["bytes"] / 1024.0, s["capacidade"] / 1024.0, prev_text]
	if not str(s.get("erro", "")).is_empty():
		status_label.text += " Registro interrompido: %s." % s["erro"]
	if int(s.get("legado_bytes", 0)) > 0:
		status_label.text += " Há %.1f KB de registros da versão anterior: não entram no relatório e são apagados em \"Limpar registros\"." % (int(s["legado_bytes"]) / 1024.0)
	if not str(s.get("erro_estado", "")).is_empty():
		status_label.text += " Atenção: %s." % s["erro_estado"]


func share_report() -> void:
	last_report = diagnostics.build_report()
	if not last_report.get("ok", false):
		_show_result("Não foi possível gerar o relatório: %s." % last_report.get("erro", "erro desconhecido"))
		diagnostics.record("compartilhamento", {"ok": false, "etapa": "zip", "erro": str(last_report.get("erro", ""))})
		return
	last_share = Report.share(last_report["caminho"])
	diagnostics.record("compartilhamento", {"ok": last_share["ok"], "metodo": last_share["metodo"], "bytes": last_report["bytes"]})
	_show_result("Relatório gerado (%d eventos, %.1f KB). %s" % [last_report["eventos"], last_report["bytes"] / 1024.0, last_share["mensagem"]])
	refresh_status()


func request_clear() -> void:
	clear_dialog.open(CLEAR_TITLE, CLEAR_MESSAGE, "Limpar registros", "Cancelar", true)


func _on_clear_confirmed() -> void:
	if diagnostics.clear_records():
		_show_result("Registros de diagnóstico apagados.")
	else:
		_show_result("Nem todos os registros puderam ser apagados (%s). Tente de novo." % diagnostics.store.error)
	refresh_status()


func _show_result(text: String) -> void:
	result_label.text = text
	result_label.visible = true
	_scroll_to_result()


## Leva a mensagem para a área visível depois que o layout se atualiza.
func _scroll_to_result() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_instance_valid(text_scroll) and result_label.visible:
		text_scroll.scroll_vertical = int(text_scroll.get_v_scroll_bar().max_value)
