extends Control
## Prévia do aplicativo para capturas reais do DEV-007 (fora do runtime; não
## exportada). Usa o controlador raiz real com entropia roteirizada e a
## composição real; o fluxo passa pelas telas de verdade.
## Uso: godot --path . res://tests/fixtures/app_preview/app_preview.tscn --
##   --scenario=<menu_empty|creation_typed|home|menu_session|discard_modal|
##   home_failure|credits> [--base=WxH] [--profile=small|large]
##   [--insets=l,t,r,b] [--scroll=end] [--capture=arquivo.png]
## DEV-008 (armazenamento em user://_test_saves/, apagado ao fim): cenários
##   slots_new, slots_mixed, slots_full, creation_saved, home_saved,
##   recover_modal, delete_active_modal, menu_saves, save_failed.
## DEV-009 (preferências em user://_test_saves/.../preferences, apagadas ao
##   fim): --lang=pt_BR|en e --text=small|normal|large valem para qualquer
##   cenário; cenários settings, settings_edited, settings_failed,
##   settings_discard_modal, settings_recovered, settings_unknown_temporary
##   (auditoria final A01/A02: versão desconhecida, leitura negada, só na sessão).

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const AppFixture := preload("res://tests/fixtures/app/app_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Flaky := preload("res://tests/fixtures/career/flaky_session.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const T08 := preload("res://tests/integration/test_dev008_t08_layout.gd")
const PrefStore := preload("res://persistence/preferences/preferences_store.gd")
const Prefs := preload("res://core/contracts/preferences.gd")
const Spy := preload("res://tests/fixtures/prefs/spy_effects.gd")
const SETTINGS_SCENARIOS := ["settings", "settings_edited", "settings_failed", "settings_discard_modal", "settings_recovered",
		"settings_unknown_temporary"]
const SAVE_SCENARIOS := ["slots_new", "slots_mixed", "slots_full", "creation_saved", "home_saved", "recover_modal",
		"delete_active_modal", "menu_saves", "save_failed"]

var fx
var app: Control
var _args := {}
var _root := ""
var _fs = null
var _pfs = null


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
	var scenario: String = _args.get("scenario", "menu_empty")
	var store = null
	if scenario in SAVE_SCENARIOS:
		_root = SF.new_root()
		_fs = Faulty.new()
		_prepare_saves(scenario)
		store = SF.store(_root, _fs)
	fx = AppFixture.new(null, store)
	app = fx.app
	if scenario in SETTINGS_SCENARIOS or _args.has("lang") or _args.has("text"):
		if _root.is_empty():
			_root = SF.new_root()
		var dir := _root + "/preferences"
		var p := Prefs.defaults()
		p["language"] = _args.get("lang", "pt_BR")
		p["textSize"] = _args.get("text", "normal")
		var seed_store := PrefStore.new(Faulty.new(), dir)
		seed_store.save_prefs(p)
		seed_store.save_prefs(p)
		if scenario == "settings_recovered":
			SF.write_bytes(dir + "/settings.json", "{".to_ascii_buffer())
		if scenario == "settings_unknown_temporary":
			DirAccess.remove_absolute(dir + "/" + PrefStore.PREVIOUS)
			SF.write_bytes(dir + "/settings.json", (PrefStore.encode(p).value as PackedByteArray).get_string_from_ascii() \
					.replace("\"schemaVersion\": 1", "\"schemaVersion\": 4").to_ascii_buffer())
		_pfs = Faulty.new()
		app.configure_preferences(PrefStore.new(_pfs, dir), Spy.new())
	if _args.get("scenario", "") == "home_failure":
		fx.wrap = func(s) -> RefCounted: return Flaky.new(s)
	add_child(app)
	if _args.has("insets"):
		var p: PackedStringArray = str(_args["insets"]).split(",")
		app.set_insets(SafeArea.from_logical(p[0].to_float(), p[1].to_float(), p[2].to_float(), p[3].to_float()))
	_run.call_deferred(_args.get("scenario", "menu_empty"))


func _prepare_saves(scenario: String) -> void:
	match scenario:
		"slots_mixed", "recover_modal", "menu_saves":
			T08.populate(_root)
		"slots_full":
			var st = SF.store(_root)
			for i in 5:
				st.write_snapshot("slot:%d" % (i + 1), SF.draft_snapshot(700 + i, "Equipe %d" % (i + 1)))
		"delete_active_modal":
			SF.store(_root).write_snapshot("slot:1", SF.created_snapshot(801))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _create_team() -> void:
	app.career.on_menu_action("new")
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
			app.career.on_menu_action("new")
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
				app.career.on_menu_action("new")
		"home_failure":
			await _create_team()
			app.navigate(app.Router.Route.MAIN_MENU)
			await _frames(2)
			app.session.failing_queries = [H.QRY_GET_OVERVIEW] as Array[String]
			app.career.on_menu_action("continue")
		"credits":
			app.career.on_menu_action("credits")
		"settings_unknown_temporary":
			app.career.on_menu_action("settings")
			await _frames(3)
			app.screen.buttons["maxFps|60"].activated.emit()
			await _frames(2)
			app.screen.apply_button.activated.emit()
			await _frames(2)
			_pfs.deny = ["read"]
			app.dialog.confirm_button.activated.emit()
			await _frames(3)
			app.screen.temporary_button.activated.emit()
			await _frames(2)
			app.dialog.confirm_button.activated.emit()
			await _frames(3)
		"settings", "settings_edited", "settings_failed", "settings_discard_modal", "settings_recovered":
			app.career.on_menu_action("settings")
			await _frames(3)
			if scenario != "settings" and scenario != "settings_recovered":
				app.screen.buttons["maxFps|60"].activated.emit()
				await _frames(2)
				app.screen.buttons["volume_down|volumeAlerts"].activated.emit()
				await _frames(2)
				if scenario == "settings_edited":
					app.screen.buttons["textSize|large"].activated.emit()
					await _frames(2)
				if scenario == "settings_failed":
					_pfs.deny = ["write"]
					app.screen.apply_button.activated.emit()
				if scenario == "settings_discard_modal":
					app.screen.back_button.activated.emit()

		"slots_new", "slots_full":
			app.career.on_menu_action("new")
		"slots_mixed":
			app.career.on_menu_action("load")
		"recover_modal":
			app.career.on_menu_action("load")
			await _frames(3)
			app.slots.on_slot_action("recover", "slot:2")
		"delete_active_modal":
			app.career.on_menu_action("load")
			await _frames(3)
			app.slots.on_slot_action("load", "slot:1")
			await _frames(4)
			app.navigate(app.Router.Route.MAIN_MENU)
			await _frames(2)
			app.career.on_menu_action("load")
			await _frames(3)
			app.slots.on_slot_action("delete", "slot:1")
		"creation_saved", "save_failed", "home_saved":
			app.career.on_menu_action("new")
			await _frames(3)
			app.slots.on_slot_action("use", "slot:2")
			await _frames(3)
			F.set_draft(app.session, {"name": "Brum Racing", "countryId": "country:br"})
			app.screen._reload()
			app.screen.changed.emit()
			if scenario == "save_failed":
				_fs.deny = ["rename"]
			if scenario == "home_saved":
				F.set_draft(app.session, F.ready_patch(F.options(app.session), 2))
				var creation = app.screen
				creation._reload()
				creation.go_to_step(creation.Step.SUMMARY)
				await _frames(2)
				creation._dialog_action = "confirm"
				creation._on_dialog_confirmed()
				await _frames(4)
			app.screen.save_requested.emit()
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
	if not _root.is_empty():
		SF.wipe(_root)
	print("[preview] captura ", path, " ", img.get_size(), " err=", err, " | cenário ", _args.get("scenario", "menu_empty"),
			" | rota ", app.current_route_id())
	get_tree().quit(0 if err == OK else 1)
