extends RefCounted
## DEV-010-M §4 — marca Motorsport Empire no aplicativo: identidade dos dois
## presets e do projeto, as quatro chaves nos dois idiomas, menu, créditos e
## criação de equipe nas telas reais, troca de idioma em execução e depois de
## reabrir com as preferências gravadas. Preferências e saves só em
## user://_test_saves/ (apagado ao fim), nunca no user:// de produção.

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const Spy := preload("res://tests/fixtures/prefs/spy_effects.gd")
const Store := preload("res://persistence/preferences/preferences_store.gd")
const PtBr := preload("res://localization/pt_br.gd")
const En := preload("res://localization/en.gd")

const BRAND := "Motorsport Empire"
## Nomes anteriores que não podem aparecer em texto visível do produto.
const OLD_NAMES := ["Fórmula 1000", "Formula 1000", "Formula Empire", "Fórmula Empire", "nome de trabalho", "working title"]
const SUBTITLE := {
	"pt_BR": "Motorsport Empire — nova carreira na Fórmula 3000",
	"en": "Motorsport Empire — new career in Formula 3000",
}


func test_presets_and_project_identity(t) -> void:
	var cfg := ConfigFile.new()
	t.eq(cfg.load("res://export_presets.cfg"), OK, "presets carregam")
	t.eq(cfg.get_value("preset.0", "name"), "Android Debug (Gradle, API 29)", "nome do preset 0 mantido (I26)")
	t.eq(cfg.get_value("preset.1", "name"), "Android Debug (template, teste rapido)", "nome do preset 1 mantido")
	for section in ["preset.0.options", "preset.1.options"]:
		t.eq(cfg.get_value(section, "package/name"), BRAND, "%s: rótulo Motorsport Empire" % section)
		t.eq(cfg.get_value(section, "package/unique_name"), "com.motorsportempire.manager", "%s: pacote D1-b preservado" % section)
		t.eq(cfg.get_value(section, "version/name"), "0.1.0", "%s: versão 0.1.0 preservada" % section)
		t.eq(cfg.get_value(section, "version/code"), 1, "%s: version/code 1 (PD-09, sem APK anterior)" % section)
	t.eq(ProjectSettings.get_setting("application/config/name"), BRAND, "config/name (A3)")
	t.eq(ProjectSettings.get_setting("application/config/description"),
			"Motorsport Empire — DEV-001 / Fundação em desenvolvimento", "config/description: só o nome muda")
	t.eq(ProjectSettings.get_setting("application/config/version"), "0.1.0", "config/version preservada")
	t.eq(ProjectSettings.get_setting("application/run/main_scene"), "res://ui/composition/app_root.tscn", "entrada real preservada")


func test_brand_keys_in_both_languages(t) -> void:
	for pair in [["pt_BR", PtBr], ["en", En]]:
		var lang: String = pair[0]
		var table = pair[1]
		t.eq(table.APP["app.name"], BRAND, "%s: app.name" % lang)
		t.eq(table.APP["credits.project"], BRAND, "%s: credits.project" % lang)
		t.eq(table.APP["app.brand_note"], BRAND, "%s: app.brand_note" % lang)
		t.eq(table.CREATION["team_creation.subtitle"], SUBTITLE[lang], "%s: team_creation.subtitle" % lang)
		var stale: Array = []
		for section in [table.APP, table.CREATION]:
			for k: String in section:
				for old: String in OLD_NAMES:
					if (section[k] as String).contains(old):
						stale.append("%s (%s)" % [k, old])
		t.eq(stale, [], "%s: nenhum texto com nome anterior" % lang)


static func _labels(root: Node) -> Array:
	var out: Array = []
	for n in Fx.Harness.find_all(root, "Label"):
		if (n as Label).is_visible_in_tree():
			out.append((n as Label).text)
	return out


func _check_brand(t, texts: Array, where: String) -> void:
	t.is_true(texts.has(BRAND), "%s: marca visível" % where)
	var stale: Array = []
	for s: String in texts:
		for old: String in OLD_NAMES:
			if s.contains(old):
				stale.append(s)
	t.eq(stale, [], "%s: sem nome anterior" % where)


func _menu_and_credits(t, h, fx, lang: String) -> void:
	var app = fx.app
	if app.current_route_id() != "main_menu":
		app.navigate(app.Router.Route.MAIN_MENU)
		await h.settle(3)
	_check_brand(t, _labels(app.screen), "menu %s" % lang)
	t.eq(app.screen.buttons["new"].text, "New career" if lang == "en" else "Nova carreira", "menu no idioma %s" % lang)
	await fx.menu_press(h, "credits")
	t.eq(app.current_route_id(), "credits", "créditos abertos (%s)" % lang)
	_check_brand(t, _labels(app.screen), "créditos %s" % lang)
	app.screen.back_button.activated.emit()
	await h.settle(3)


func _creation_subtitle(t, h, app, lang: String) -> void:
	if app.current_route_id() != "team_creation":
		t.is_true(app.navigate(app.Router.Route.TEAM_CREATION).is_ok, "criação reaberta (%s)" % lang)
		await h.settle(3)
	t.eq(app.current_route_id(), "team_creation", "criação aberta (%s)" % lang)
	var texts := _labels(app.screen)
	t.is_true(texts.has(SUBTITLE[lang]), "criação %s: subtítulo com a marca" % lang)
	var stale := texts.filter(func(s: String) -> bool: return OLD_NAMES.any(func(o: String) -> bool: return s.contains(o)))
	t.eq(stale, [], "criação %s: sem nome anterior" % lang)


func test_runtime_switch_and_reopen(t) -> void:
	var root := SF.new_root()
	var dir := root + "/preferences"
	var o: Array = await Fx.open_with_prefs(Store.new(Faulty.new(), dir), Spy.new(), Vector2i(1280, 720),
			Fx.Tokens.Profile.NORMAL, null, SF.store(root))
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await _menu_and_credits(t, h, fx, "pt_BR")
	await fx.menu_press(h, "new")
	app.screen.buttons["use|slot:1"].activated.emit()
	await h.settle(3)
	t.eq(app.current_route_id(), "team_creation", "criação pela tela real")
	await _creation_subtitle(t, h, app, "pt_BR")
	# Troca de idioma em execução, com a carreira em criação viva.
	app.navigate(app.Router.Route.MAIN_MENU)
	await h.settle(3)
	await fx.menu_press(h, "settings")
	app.screen.buttons["language|en"].activated.emit()
	await h.settle(3)
	app.screen.apply_button.activated.emit()
	await h.settle(3)
	t.eq(Store.new(Faulty.new(), dir).load_prefs()["prefs"]["language"], "en", "idioma gravado em user://_test_saves/")
	await _menu_and_credits(t, h, fx, "en")
	await _creation_subtitle(t, h, app, "en")
	h.dispose()
	# Reabertura: novo processo lendo as mesmas preferências, sem carreira.
	var spy := Spy.new()
	var o2: Array = await Fx.open_with_prefs(Store.new(Faulty.new(), dir), spy)
	var h2 = o2[0]
	var fx2 = o2[1]
	t.eq(spy.last()["language"], "en", "reabertura aplica o idioma gravado")
	t.eq(fx2.app.session, null, "reabertura sem carreira criada")
	await _menu_and_credits(t, h2, fx2, "en")
	h2.dispose()
	SF.wipe(root)
	t.is_false(DirAccess.dir_exists_absolute(root), "diretório de teste removido")
