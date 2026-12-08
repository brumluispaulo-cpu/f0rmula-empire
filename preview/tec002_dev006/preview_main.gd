extends Control
## TEC-002 — ENTRADA EXPERIMENTAL de validação do DEV-006 no Android.
##
## Existe só na branch tech/002-dev006-preview e nunca é integrada ao runtime
## definitivo. É a cena principal APENAS quando a feature de exportação
## `tec002_preview` está ativa (preset experimental "Android Debug TEC-002
## (prévia DEV-006)"); o boot da main (ui/boot/boot.tscn) continua sendo a cena
## principal em qualquer outro caso.
##
## O que faz: cria uma sessão de carreira NOVA, só em memória, pela composição
## de produção (CareerComposition.create_new) com ID e seed de TESTE
## identificados na tela, e injeta essa sessão na tela real de criação da
## equipe (TeamCreationScreen). Toda regra vem da sessão real: não há dados
## preenchidos, sessão falsa ou lógica de negócio própria aqui.
## O que não faz: salvar, carregar, navegar para menus futuros ou simular
## qualquer funcionalidade ainda indisponível. "Reiniciar prévia" descarta a
## sessão (com confirmação explícita) e cria outra do zero.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiDialog := preload("res://ui/components/ui_confirm_dialog.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const Screen := preload("res://ui/screens/team_creation/team_creation_screen.gd")
const Diagnostics := preload("res://preview/tec002_dev006/diagnostics/diagnostics.gd")
const DiagPanel := preload("res://preview/tec002_dev006/diagnostics/diag_panel.gd")
const DiagStore := preload("res://preview/tec002_dev006/diagnostics/diag_store.gd")

## Valores de TESTE (não são defaults de produção): exibidos na faixa.
const PREVIEW_CAREER_ID := "career:tec002-preview"
const PREVIEW_SEED := 20261207
const BANNER_TITLE := "TESTE DEV-006 — sem salvamento"
const RESTART_TITLE := "Reiniciar a prévia?"
const RESTART_MESSAGE := "Todo o progresso desta prévia será perdido: identidade, investidor, instalações e a equipe criada, se houver. Nada é salvo. Uma sessão nova começará do zero."

var background: ColorRect
var safe_margin: MarginContainer
var banner_title: Label
var banner_info: Label
var restart_button: UiButton
var holder: Control
var error_label: Label
var restart_dialog: UiDialog
## TEC-002.1: diagnóstico local (só no APK experimental; ver diagnostics.gd).
var diagnostics: Diagnostics = null
var diag_button: UiButton
var diag_panel: DiagPanel
## Pasta de diagnóstico forçada pelos testes da prévia (antes de entrar na árvore).
## Vazio = só ativa com Diagnostics.allowed(), isto é, no APK experimental.
var diagnostics_test_dir := ""
var screen: Screen = null
var session = null
## Quantas sessões já foram criadas nesta execução (1 = a inicial).
var session_count: int = 0
var _insets_override: Variant = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ThemeFactory.apply_profile(self, Tokens.DEFAULT_PROFILE)
	_build()
	if Diagnostics.allowed() or not diagnostics_test_dir.is_empty():
		_start_diagnostics(diagnostics_test_dir if not diagnostics_test_dir.is_empty() else DiagStore.DEFAULT_DIR)
	get_viewport().size_changed.connect(_apply_insets)
	_apply_insets()
	start_session()


## Margens seguras explícitas (testes); sem isso, usa a área segura do display.
func set_insets_override(insets: Dictionary) -> void:
	_insets_override = insets
	_apply_insets()


func _apply_insets() -> void:
	if safe_margin == null:
		return  # ainda não montada: _ready aplica a margem guardada
	var m: Dictionary = _insets_override if _insets_override != null else SafeArea.from_display()
	for side in ["left", "top", "right", "bottom"]:
		safe_margin.add_theme_constant_override("margin_" + side, int(ceil(float(m[side]))))
	restart_dialog.set_insets(m)
	diag_panel.set_insets(m)


func _build() -> void:
	background = ColorRect.new()
	background.color = Tokens.BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	safe_margin = MarginContainer.new()
	safe_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(safe_margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	safe_margin.add_child(column)
	# Faixa fixa de identificação da prévia.
	var banner := PanelContainer.new()
	banner.name = "PreviewBanner"
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#78350F")
	style.border_color = Tokens.WARNING
	style.border_width_bottom = 2
	style.content_margin_left = Tokens.SPACE_L
	style.content_margin_right = Tokens.SPACE_L
	style.content_margin_top = Tokens.SPACE_XS
	style.content_margin_bottom = Tokens.SPACE_XS
	banner.add_theme_stylebox_override(&"panel", style)
	column.add_child(banner)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	banner.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override(&"separation", 0)
	row.add_child(texts)
	banner_title = Label.new()
	banner_title.name = "BannerTitle"
	banner_title.theme_type_variation = ThemeFactory.LABEL_SECTION
	banner_title.add_theme_color_override(&"font_color", Color("#FEF3C7"))
	banner_title.text = BANNER_TITLE
	texts.add_child(banner_title)
	banner_info = Label.new()
	banner_info.name = "BannerInfo"
	banner_info.theme_type_variation = ThemeFactory.LABEL_AUX
	banner_info.add_theme_color_override(&"font_color", Color("#FDE68A"))
	banner_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(banner_info)
	restart_button = UiButton.new()
	restart_button.name = "RestartButton"
	restart_button.text = "Reiniciar prévia"
	restart_button.variant = UiButton.Variant.SECONDARY
	restart_button.primary_target = false
	restart_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	restart_button.activated.connect(request_restart)
	row.add_child(restart_button)
	diag_button = UiButton.new()
	diag_button.name = "DiagnosticsButton"
	diag_button.text = "Diagnóstico"
	diag_button.variant = UiButton.Variant.SECONDARY
	diag_button.primary_target = false
	diag_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	diag_button.visible = false
	diag_button.activated.connect(open_diagnostics)
	row.add_child(diag_button)
	holder = Control.new()
	holder.name = "ScreenHolder"
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(holder)
	error_label = Label.new()
	error_label.theme_type_variation = ThemeFactory.LABEL_CRITICAL
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	error_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	error_label.visible = false
	holder.add_child(error_label)
	restart_dialog = UiDialog.new()
	restart_dialog.name = "RestartDialog"
	add_child(restart_dialog)
	restart_dialog.confirmed.connect(_on_restart_confirmed)
	diag_panel = DiagPanel.new()
	add_child(diag_panel)


## Cria uma sessão nova pela composição de produção e uma tela nova sobre ela.
## A sessão e a tela anteriores, se houver, são descartadas por inteiro.
func start_session() -> void:
	if screen != null:
		holder.remove_child(screen)
		screen.queue_free()
		screen = null
	session = null
	session_count += 1
	_update_info()
	var created := Composition.create_new(PREVIEW_CAREER_ID, PREVIEW_SEED)
	if not created.is_ok:
		if diagnostics != null:
			diagnostics.record("erro", {"origem": "composicao", "codigo": str(created.code)})
		error_label.text = "Não foi possível criar a sessão de teste (%s). Use \"Reiniciar prévia\" para tentar de novo." % created.code
		error_label.visible = true
		return
	error_label.visible = false
	session = created.value
	screen = Screen.new()
	screen.name = "TeamCreationScreen"
	holder.add_child(screen)
	screen.set_insets(SafeArea.zero())  # a margem segura já está aplicada acima
	if diagnostics != null:
		diagnostics.record("sessao_de_jogo", {"numero": session_count})
		screen.setup(diagnostics.wrap_session(session))  # só mede e repassa à sessão real
	else:
		screen.setup(session)


func request_restart() -> void:
	restart_dialog.open(RESTART_TITLE, RESTART_MESSAGE, "Descartar e reiniciar", "Cancelar", true)


func _on_restart_confirmed() -> void:
	if diagnostics != null:
		diagnostics.record("reinicio_previa", {"sessao_descartada": session_count})
	start_session()


func _start_diagnostics(dir: String) -> void:
	diagnostics = Diagnostics.new()
	diagnostics.name = "Diagnostics"
	add_child(diagnostics)
	if not diagnostics.start(dir, self):
		diagnostics.queue_free()
		diagnostics = null
		return
	diag_button.visible = true


func open_diagnostics() -> void:
	if diagnostics != null:
		diag_panel.open(diagnostics)


func _exit_tree() -> void:
	if diagnostics != null:
		diagnostics.shutdown()


func _update_info() -> void:
	banner_info.text = "Prévia experimental TEC-002 · sessão só em memória · ID de teste %s · seed de teste %d · sessão nº %d%s" % [
			PREVIEW_CAREER_ID, PREVIEW_SEED, session_count, " · diagnóstico local ativo" if diagnostics != null else ""]
