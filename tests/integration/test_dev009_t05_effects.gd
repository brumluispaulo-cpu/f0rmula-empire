extends RefCounted
## DEV-009 T05 — efeitos reais: três tamanhos de texto pelo ThemeFactory,
## limite de quadros 30/60 em Engine.max_fps (sem tocar física, tempo de
## simulação nem a carreira), volumes 0/50/100 independentes em barramentos
## nomeados, restaurar padrões e nenhum áudio artificial. Restaura
## Engine.max_fps e remove os barramentos criados.

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const Spy := preload("res://tests/fixtures/prefs/spy_effects.gd")
const Store := preload("res://persistence/preferences/preferences_store.gd")
const Prefs := preload("res://core/contracts/preferences.gd")
const Effects := preload("res://ui/composition/platform_effects.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")


static func _restore_audio(bus_count: int) -> void:
	while AudioServer.bus_count > bus_count:
		AudioServer.remove_bus(AudioServer.bus_count - 1)


func test_text_sizes_apply_to_present_and_future_screens(t) -> void:
	var root := SF.new_root()
	var o: Array = await Fx.open_with_prefs(Store.new(Faulty.new(), root + "/preferences"), Spy.new())
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	var sizes := {}
	for size in ["small", "large", "normal"]:
		if app.current_route_id() != "settings":
			await fx.menu_press(h, "settings")
		app.screen.buttons["textSize|" + size].activated.emit()
		await h.settle(2)
		app.screen.apply_button.activated.emit()
		await h.settle(3)
		var profile: int = {"small": Tokens.Profile.SMALL, "normal": Tokens.Profile.NORMAL, "large": Tokens.Profile.LARGE}[size]
		t.eq(ThemeFactory.profile_of(app.screen), profile, "%s: perfil na tela presente" % size)
		sizes[size] = app.screen.apply_button.button.get_theme_font_size(&"font_size")
		app.navigate(app.Router.Route.MAIN_MENU)
		await h.settle(3)
		t.eq(ThemeFactory.profile_of(app.screen), profile, "%s: perfil na tela seguinte (futura)" % size)
	t.is_true(sizes["small"] < sizes["normal"] and sizes["normal"] < sizes["large"], "fonte efetiva cresce: %s" % [sizes])
	h.dispose()
	SF.wipe(root)


func test_fps_limit_is_engine_only(t) -> void:
	var fps := Engine.max_fps
	var ticks := Engine.physics_ticks_per_second
	var time_scale := Engine.time_scale
	var bus_count := AudioServer.bus_count
	var root := SF.new_root()
	var o: Array = await Fx.open_with_prefs(Store.new(Faulty.new(), root + "/preferences"), Effects.new())
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	t.eq(Engine.max_fps, 30, "padrão aplicado: 30 FPS")
	await fx.new_career(h)
	var snap: Dictionary = app.session.capture_snapshot().value
	app.navigate(app.Router.Route.MAIN_MENU)
	await h.settle(2)
	await fx.menu_press(h, "settings")
	app.screen.buttons["maxFps|60"].activated.emit()
	await h.settle(2)
	app.screen.apply_button.activated.emit()
	await h.settle(3)
	t.eq(Engine.max_fps, 60, "60 FPS efetivo")
	t.eq([Engine.physics_ticks_per_second, Engine.time_scale], [ticks, time_scale], "física e escala de tempo intactas")
	t.is_true(ExactCompare.equals(app.session.capture_snapshot().value, snap), "carreira intacta (nenhum tempo passa)")
	app.screen.reset_button.activated.emit()
	await h.settle(2)
	app.dialog.confirm_button.activated.emit()
	await h.settle(3)
	t.eq(Engine.max_fps, 30, "restaurar padrões volta a 30 FPS")
	h.dispose()
	Engine.max_fps = fps
	_restore_audio(bus_count)
	SF.wipe(root)


func test_volumes_independent_named_buses(t) -> void:
	var fps := Engine.max_fps
	var bus_count := AudioServer.bus_count
	var master_db := AudioServer.get_bus_volume_db(0)
	var fx_effects := Effects.new()
	var idx: Dictionary = fx_effects.ensure_buses()
	t.eq(fx_effects.ensure_buses(), idx, "barramentos criados uma vez (idempotente)")
	for key: String in Effects.BUSES:
		t.eq(AudioServer.get_bus_name(idx[key]), String(Effects.BUSES[key]), "barramento nomeado %s" % key)
		t.eq(AudioServer.get_bus_send(idx[key]), &"Master", "%s envia ao Master" % key)
	var cases := [[100, 0.0, false], [50, linear_to_db(0.5), false], [0, Effects.MUTED_DB, true]]
	for c in cases:
		fx_effects.apply_volume("volumeEngines", c[0])
		t.is_true(is_equal_approx(AudioServer.get_bus_volume_db(idx["volumeEngines"]), c[1]), "motores %d%% = %.2f dB" % [c[0], c[1]])
		t.eq(AudioServer.is_bus_mute(idx["volumeEngines"]), c[2], "motores %d%%: mudo = %s" % [c[0], c[2]])
		t.eq([AudioServer.get_bus_volume_db(idx["volumeInterface"]), AudioServer.is_bus_mute(idx["volumeInterface"])], [0.0, false],
				"interface não muda com motores em %d%%" % c[0])
	t.is_true(absf(Effects.volume_db(50) - (-6.0206)) < 0.001, "50% ≈ −6,02 dB")
	fx_effects.apply({"maxFps": fps if fps in [30, 60] else 30, "volumeEngines": 100, "volumeInterface": 50, "volumeAlerts": 0,
			"language": "pt_BR", "textSize": "normal"})
	t.eq([AudioServer.is_bus_mute(idx["volumeAlerts"]), AudioServer.is_bus_mute(idx["volumeInterface"])], [true, false], "alertas mudos, interface não")
	t.eq(AudioServer.get_bus_volume_db(0), master_db, "Master intacto")
	Engine.max_fps = fps
	_restore_audio(bus_count)
	t.eq(AudioServer.bus_count, bus_count, "barramentos de teste removidos")


func test_no_artificial_audio(t) -> void:
	var o: Array = await Fx.open_with_prefs(null, Spy.new())
	var h = o[0]
	var fx = o[1]
	await fx.menu_press(h, "settings")
	var players: int = 0
	for type_name in ["AudioStreamPlayer", "AudioStreamPlayer2D", "AudioStreamPlayer3D"]:
		players += fx.app.get_tree().root.find_children("*", type_name, true, false).size()
	t.eq(players, 0, "nenhum reprodutor de áudio (sons ainda não existem)")
	var texts := "\n".join(Fx.Harness.find_all(fx.app.screen, "Label").map(func(l): return (l as Label).text))
	t.is_true(texts.contains("ainda não foram implementados"), "tela informa que os sons ainda não existem")
	h.dispose()
