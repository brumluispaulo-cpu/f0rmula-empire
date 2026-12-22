extends Control
## FIXTURE DE TESTE — prévia da tela de criação da equipe (DEV-006).
## Cria uma sessão real pela composição de produção com valores FIXOS de
## prévia (careerId "career:preview", seed 20261207 — identificados como
## valores de teste, não default de produção), injeta na tela e prepara um
## cenário por comandos reais da sessão. Fora do runtime e dos APKs (tests/*).
##
##   godot --path . --resolution 1280x720 res://tests/fixtures/team_creation_preview/team_creation_preview.tscn
##   argumentos após "--": --scenario=<nome> --profile=small|normal|large
##     --insets=E,T,D,B --base=LxA --scroll=end --capture=/caminho.png --frames=N
## Cenários: identity_empty, identity_filled, investor, infrastructure,
##   summary_incomplete, summary_ready, summary_long_name, confirm_dialog,
##   clear_dialog, created, name_rejected (C01), refresh_failed (C03: criação
##   aceita e leitura seguinte falhando, via FlakySession de tests/).

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const Screen := preload("res://ui/screens/team_creation/team_creation_screen.gd")
const Command := preload("res://core/contracts/command.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Flaky := preload("res://tests/fixtures/career/flaky_session.gd")
const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")

const PREVIEW_CAREER_ID := "career:preview"
const PREVIEW_SEED := 20261207
const LONG_NAME := "Escuderia Internacional de Engenharia Avançada e Competição São João da Boa Vista — Equipe de Desenvolvimento"

var screen: Screen
var session
var _args := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if _args.has("base"):
		var wh: PackedStringArray = str(_args["base"]).split("x")
		get_window().content_scale_size = Vector2i(wh[0].to_int(), wh[1].to_int())
	LocalizationSetup.install(_args.get("lang", "pt_BR"))
	var profile: int = {"small": Tokens.Profile.SMALL, "large": Tokens.Profile.LARGE}.get(_args.get("profile", ""), Tokens.Profile.NORMAL)
	ThemeFactory.apply_profile(self, profile)
	session = Composition.create_new(PREVIEW_CAREER_ID, PREVIEW_SEED).value
	prepare(session, _args.get("scenario", "identity_empty"))
	screen = Screen.new()
	add_child(screen)
	if _args.has("insets"):
		var p: PackedStringArray = str(_args["insets"]).split(",")
		screen.set_insets(SafeArea.from_logical(p[0].to_float(), p[1].to_float(), p[2].to_float(), p[3].to_float()))
	if _args.get("scenario", "") == "refresh_failed":
		session = Flaky.new(session)
	screen.setup(session)
	if _args.has("dpi"):
		# UX-UI-04: densidade lógica simulada (Android densityDpi).
		screen.shell.dpi_override = int(_args["dpi"])
	show_scenario(screen, _args.get("scenario", "identity_empty"))
	if _args.has("capture"):
		_capture.call_deferred(str(_args["capture"]), int(_args.get("frames", "10")))


static func _apply_patch(s, patch: Dictionary) -> void:
	s.execute(Command.create(H.CMD_SET_DRAFT, patch).value)


## Prepara o rascunho do cenário com comandos reais.
static func prepare(s, scenario: String) -> void:
	var opts: Dictionary = s.query(preload("res://core/contracts/query.gd").create(H.QRY_GET_CREATION_OPTIONS).value).value
	if scenario == "identity_empty":
		return
	if scenario in ["colors_swatches", "colors_advanced_length"]:
		# BUG-COR-02: cores escolhidas pelas amostras (valores da paleta).
		_apply_patch(s, {"name": "Equipe Aurora", "countryId": opts["countries"][0]["id"], "primaryColor": "#D7192D",
				"secondaryColor": "#FFFFFF", "symbolId": opts["symbols"][3]["id"], "liveryId": opts["liveries"][1]["id"]})
		return
	_apply_patch(s, {"name": "Equipe Aurora", "countryId": opts["countries"][0]["id"], "primaryColor": "#0E7490",
			"secondaryColor": "#FDE68A", "symbolId": opts["symbols"][3]["id"], "liveryId": opts["liveries"][1]["id"]})
	if scenario in ["identity_filled", "investor", "name_rejected"]:
		return
	if scenario == "summary_incomplete":
		_apply_patch(s, {"countryId": null, "secondaryColor": null})
		return
	_apply_patch(s, {"investorId": opts["initialInvestors"][1]["id"],
			"researchCenterIds": ["facility:research_aero", "facility:research_power", "facility:research_chassis"]})
	if scenario == "summary_long_name":
		_apply_patch(s, {"name": LONG_NAME, "primaryColor": "#1D4ED8", "secondaryColor": "#1E40AF"})


static func show_scenario(screen: Screen, scenario: String) -> void:
	match scenario:
		"investor":
			screen.go_to_step(Screen.Step.INVESTOR)
		"infrastructure":
			screen.go_to_step(Screen.Step.INFRASTRUCTURE)
		"summary_incomplete", "summary_ready", "summary_long_name":
			screen.go_to_step(Screen.Step.SUMMARY)
		"confirm_dialog":
			screen.go_to_step(Screen.Step.SUMMARY)
			screen._on_confirm_pressed()
		"clear_dialog":
			screen._on_clear()
		"colors_advanced_length":
			# Campo avançado aberto com 8 caracteres: erro de tamanho.
			screen.color_advanced_button.button.pressed.emit()
			var cf = screen.color_fields["secondaryColor"]
			cf.input.text = "#FFFFFF0"
			cf.input.text_changed.emit("#FFFFFF0")
		"name_rejected":
			# Nome só com seletor de variação (sem conteúdo visível): recusado.
			screen.name_field.input.text = "\ufe0f"
			screen.name_field.input.text_changed.emit("\ufe0f")
		"refresh_failed":
			screen.go_to_step(Screen.Step.SUMMARY)
			screen.session.fail_queries_after = H.CMD_CONFIRM_CREATION
			screen._on_confirm_pressed()
			screen.dialog.confirm_button.activated.emit()
		"created":
			# Fluxo real pela tela: Resumo -> Criar equipe -> diálogo -> confirmar.
			screen.go_to_step(Screen.Step.SUMMARY)
			screen._on_confirm_pressed()
			screen.dialog.confirm_button.activated.emit()  # o botão real do diálogo


func _capture(path: String, frames: int) -> void:
	for i in maxi(frames, 2):
		await get_tree().process_frame
	if _args.get("scroll", "") == "colors":
		# BUG-COR-02: rola até a seção de cores (topo das amostras).
		var section: Control = screen.color_swatches["primaryColor"][0].get_parent().get_parent()
		var y := section.position.y
		if screen.color_advanced_box.visible:
			y += screen.color_advanced_button.position.y  # mostra o campo e o erro
		screen.shell.content_scroll.scroll_vertical = int(y)
		for i in 4:
			await get_tree().process_frame
	if _args.get("scroll", "") == "end":
		screen.shell.content_scroll.scroll_vertical = int(screen.shell.content_scroll.get_v_scroll_bar().max_value)
		for i in 4:
			await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("[preview] captura ", path, " ", img.get_size(), " err=", err, " | cenário ", _args.get("scenario", "identity_empty"))
	get_tree().quit(0 if err == OK else 1)
