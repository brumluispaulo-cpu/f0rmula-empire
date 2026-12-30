extends RefCounted
## DEV-012 T14 e A13 — nomes vigentes (NOME-001) nas telas reais com saves da
## 0.1.x: cartões de slot, Início, criação e resumo, nos dois idiomas, em
## 960×540 com texto grande e em 1280×720. Rótulo antigo visível ou no texto de
## acessibilidade reprova. Evidência automatizada, sem aparelho físico.

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const Spy := preload("res://tests/fixtures/prefs/spy_effects.gd")
const Store := preload("res://persistence/preferences/preferences_store.gd")
const Prefs := preload("res://core/contracts/preferences.gd")
const FormatV1 := preload("res://tests/fixtures/saves/format_v1.gd")
const Saves := preload("res://tests/fixtures/modules/legacy_saves.gd")
const Brand := preload("res://tests/integration/test_dev010m_brand.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const ENTRY := "Empire Bronze"
const CASES := [
	[Vector2i(960, 540), "large", "pt_BR"], [Vector2i(960, 540), "large", "en"],
	[Vector2i(1280, 720), "normal", "pt_BR"], [Vector2i(1280, 720), "normal", "en"],
]


## Textos visíveis e de acessibilidade da tela.
static func _texts(root: Node) -> Array:
	var out: Array = []
	for type in ["Label", "Button"]:
		for c in Harness.find_all(root, type):
			if (c as Control).is_visible_in_tree():
				out.append_array([c.text, (c as Control).accessibility_name, (c as Control).accessibility_description, (c as Control).tooltip_text])
	return out


func _check(t, screen: Control, lang: String, where: String, needle: String = ENTRY) -> void:
	var texts := _texts(screen)
	t.is_true(texts.any(func(s: String) -> bool: return s.contains(needle)), "%s: mostra %s" % [where, needle])
	var stale := texts.filter(func(s: String) -> bool:
		return Brand._forbidden(lang).any(func(old: String) -> bool: return s.contains(old)))
	t.eq(stale, [], "%s: nenhum rótulo antigo" % where)
	for l in Harness.find_all(screen, "Label"):
		var label := l as Label
		if label.is_visible_in_tree() and label.text.contains(needle):
			t.eq(label.get_visible_line_count(), label.get_line_count(), "%s: rótulo sem corte de linha" % where)
			var r := label.get_global_rect()
			var window := label.get_viewport_rect()
			t.is_true(r.position.x >= -0.5 and r.end.x <= window.end.x + 0.5, "%s: rótulo na largura da janela" % where)
			if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
				var w := label.get_theme_font(&"font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
						label.get_theme_font_size(&"font_size")).x
				t.is_true(w <= label.size.x + 0.5, "%s: texto (%.0f) cabe no rótulo (%.0f)" % [where, w, label.size.x])


func test_labels_on_real_screens_with_old_saves(t) -> void:
	for case: Array in CASES:
		var lang: String = case[2]
		var where := "%s %s %s" % case
		var root := SF.new_root()
		for slot in [1, 2]:
			DirAccess.make_dir_recursive_absolute("%s/slot_%d" % [root, slot])
		var team_file := SF.file(root, 1, "copy_a.f1s")
		SF.write_bytes(team_file, Saves.bytes("V2_TEAM"))  # bytes reais da 0.1.x
		SF.write_bytes(SF.file(root, 2, "copy_a.f1s"), FormatV1.encode(2, 1, 2, Saves.envelope("V2_DRAFT")).value)
		var p: Dictionary = Prefs.defaults()
		p["language"] = lang
		p["textSize"] = case[1]
		Store.new(Faulty.new(), root + "/preferences").save_prefs(p)
		var o: Array = await Fx.open_with_prefs(Store.new(Faulty.new(), root + "/preferences"), Spy.new(), case[0],
				Fx.Tokens.Profile.NORMAL, null, SF.store(root))
		var h = o[0]
		var app = o[1].app
		await o[1].menu_press(h, "load")
		t.eq(app.current_route_id(), "slots", "%s: slots" % where)
		_check(t, app.screen, lang, "%s, cartões" % where)
		app.slots.on_slot_action("load", "slot:1")
		await h.settle(4)
		t.eq(app.current_route_id(), "manager_home", "%s: Início" % where)
		_check(t, app.screen, lang, "%s, Início" % where)
		t.eq(F.state(app.session)["categoryId"], "category:f3000", "%s: ID preservado" % where)
		t.eq(SF.read_bytes(team_file), Saves.bytes("V2_TEAM"), "%s: abrir não grava" % where)
		app.navigate(app.Router.Route.MAIN_MENU)
		await h.settle(3)
		await o[1].menu_press(h, "load")
		app.slots.on_slot_action("load", "slot:2")
		await h.settle(4)
		if app.dialog.is_open():
			app.dialog.confirm_button.activated.emit()
			await h.settle(4)
		t.eq(app.current_route_id(), "team_creation", "%s: criação" % where)
		_check(t, app.screen, lang, "%s, criação" % where, Brand.SUBTITLE[lang])
		app.screen.go_to_step(app.screen.Step.SUMMARY)
		await h.settle(3)
		_check(t, app.screen, lang, "%s, resumo" % where, Brand.SUBTITLE[lang])
		h.dispose()
		SF.wipe(root)


func test_exact_names_grids_and_order(t) -> void:
	var items: Array = F.reader().read_catalog("catalog:categories").value["payload"]["items"]
	t.eq(items.map(func(c: Dictionary) -> Array: return [c["id"], c["order"], c["gridSize"], c["namePtBr"], c["nameEn"]]), [
		["category:f3000", 1, 16, "Empire Bronze", "Empire Bronze"],
		["category:f2000", 2, 14, "Empire Silver", "Empire Silver"],
		["category:f1000", 3, 12, "Empire Gold", "Empire Gold"],
	], "§7.5: IDs, ordem, equipes e nomes")
