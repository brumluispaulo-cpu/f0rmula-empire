extends Control
## Prévia do aplicativo para capturas reais do DEV-007 (fora do runtime; não
## exportada). Usa o controlador raiz real com entropia roteirizada e a
## composição real; o fluxo passa pelas telas de verdade.
## Uso: godot --path . res://tests/fixtures/app_preview/app_preview.tscn --
##   --scenario=<menu_empty|creation_typed|home|menu_session|discard_modal|
##   home_failure|credits> [--base=WxH] [--profile=small|large]
##   [--insets=l,t,r,b] [--scroll=end] [--capture=arquivo.png]

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const AppFixture := preload("res://tests/fixtures/app/app_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Flaky := preload("res://tests/fixtures/career/flaky_session.gd")
const H := preload("res://core/application/career/career_handlers.gd")

var fx
var app: Control
var _args := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if _args.has("base"):
		var wh: PackedStringArray = str(_args["base"]).split("x")
		get_window().content_scale_size = Vector2i(wh[0].to_int(), wh[1].to_int())
	var profile: int = {"small": Tokens.Profile.SMALL, "large": Tokens.Profile.LARGE}.get(_args.get("profile", ""), Tokens.Profile.NORMAL)
	ThemeFactory.apply_profile(self, profile)
	fx = AppFixture.new()
	app = fx.app
	if _args.get("scenario", "") == "home_failure":
		fx.wrap = func(s) -> RefCounted: return Flaky.new(s)
	add_child(app)
	if _args.has("insets"):
		var p: PackedStringArray = str(_args["insets"]).split(",")
		app.set_insets(SafeArea.from_logical(p[0].to_float(), p[1].to_float(), p[2].to_float(), p[3].to_float()))
	_run.call_deferred(_args.get("scenario", "menu_empty"))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _create_team() -> void:
	app._on_menu_action("new")
	await _frames(3)
	var s = app.session.inner if app.session is Flaky else app.session
	F.set_draft(s, F.ready_patch(F.options(s), 2, ["facility:research_aero", "facility:research_power"]))
	var creation = app.screen
	creation._reload()
	creation.go_to_step(creation.Step.SUMMARY)
	await _frames(2)
	creation._dialog_action = "confirm"
	creation._on_dialog_confirmed()
	await _frames(4)


func _run(scenario: String) -> void:
	await _frames(3)
	match scenario:
		"creation_typed":
			app._on_menu_action("new")
			await _frames(4)
			app.screen.name_field.input.grab_focus()
			await _frames(1)
			for ch in "Brum Racing":  # TEC-002-P05: um caractere por quadro, eventos reais
				for pressed in [true, false]:
					var e := InputEventKey.new()
					e.pressed = pressed
					e.unicode = ch.unicode_at(0)
					get_viewport().push_input(e)
				await _frames(1)
		"home":
			await _create_team()
		"menu_session", "discard_modal":
			await _create_team()
			app.navigate(app.Router.Route.MAIN_MENU)
			await _frames(3)
			if scenario == "discard_modal":
				app._on_menu_action("new")
		"home_failure":
			await _create_team()
			app.navigate(app.Router.Route.MAIN_MENU)
			await _frames(2)
			app.session.failing_queries = [H.QRY_GET_OVERVIEW] as Array[String]
			app._on_menu_action("continue")
		"credits":
			app._on_menu_action("credits")
	await _frames(4)
	if _args.has("capture"):
		_capture(str(_args["capture"]))


func _capture(path: String) -> void:
	await _frames(6)
	if _args.get("scroll", "") == "end" and app.screen.get("shell") != null:
		var sc: ScrollContainer = app.screen.shell.content_scroll
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
		await _frames(4)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("[preview] captura ", path, " ", img.get_size(), " err=", err, " | cenário ", _args.get("scenario", "menu_empty"),
			" | rota ", app.current_route_id())
	get_tree().quit(0 if err == OK else 1)
