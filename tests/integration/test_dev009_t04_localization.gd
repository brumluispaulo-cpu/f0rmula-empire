extends RefCounted
## DEV-009 T04 — localização: paridade de chaves e marcadores pt-BR/en,
## varredura dos textos visíveis das telas reais nos dois idiomas (menu,
## créditos, slots, criação em todos os passos, Início, configurações,
## diálogos, erros e nomes acessíveis), fallback seguro, nomes de catálogo,
## moeda e data, e alternância repetida sem tocar estado, sequência, RNG,
## slot, rascunho nem saves.

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const Spy := preload("res://tests/fixtures/prefs/spy_effects.gd")
const Store := preload("res://persistence/preferences/preferences_store.gd")
const Prefs := preload("res://core/contracts/preferences.gd")
const T08 := preload("res://tests/integration/test_dev008_t08_layout.gd")
const PtBr := preload("res://localization/pt_br.gd")
const En := preload("res://localization/en.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CreationText := preload("res://ui/screens/team_creation/team_creation_text.gd")
const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")

## Marcas de português que não podem aparecer na interface em inglês.
const PT_MARKERS := ["ção", "ções", "ã", "õ", "Nenhum", "Salvar", "Voltar", "Início", "Configura", "carreira", "Não ", " não "]


static func _placeholders(s: String) -> Array:
	var re := RegEx.create_from_string("%[-0-9]*[sd%]")
	return re.search_all(s).map(func(m: RegExMatch) -> String: return m.get_string())


func test_key_and_placeholder_parity(t) -> void:
	t.eq(LocalizationSetup.problems(), [] as Array[String], "montagem sem erro")
	var pairs := [["APP", PtBr.APP, En.APP], ["CREATION", PtBr.CREATION, En.CREATION]]
	for id: String in LocalizationSetup.FRAGMENTS["pt_BR"]:
		pairs.append([id, LocalizationSetup.FRAGMENTS["pt_BR"][id], LocalizationSetup.FRAGMENTS["en"][id]])
	for pair: Array in pairs:
		var section: String = pair[0]
		var pt: Dictionary = pair[1]
		var en: Dictionary = pair[2]
		var pk := pt.keys()
		var ek := en.keys()
		pk.sort()
		ek.sort()
		t.eq(ek, pk, "%s: mesmas chaves nos dois idiomas" % section)
		var bad: Array = []
		for k: String in pt:
			if en.has(k) and _placeholders(pt[k]) != _placeholders(en[k]):
				bad.append(k)
			if (pt[k] as String).strip_edges().is_empty() or (en.get(k, "x") as String).strip_edges().is_empty():
				bad.append(k + " (vazio)")
		t.eq(bad, [], "%s: marcadores equivalentes e na mesma ordem, nenhum texto vazio" % section)


func test_fallback_and_reasons(t) -> void:
	t.eq(Text.t("chave.que.nao.existe"), "", "chave desconhecida: vazio, nunca a chave interna")
	Locale.install({"pt_BR": {"APP": {"so.pt": "só em pt"}}, "en": {"APP": {}}}, "en")
	t.eq(Text.t("so.pt"), "só em pt", "ausente em en: usa pt-BR")
	t.is_false(Locale.set_language("fr"), "idioma sem tabela recusado")
	t.eq(Locale.language(), "en", "idioma mantido")
	LocalizationSetup.install("en")
	t.eq(Text.reason("codigo_inventado"), "unexpected error.", "motivo desconhecido: texto genérico, sem código")
	t.eq(CreationText.reason("codigo_inventado"), "An unexpected error occurred.", "motivo de domínio desconhecido")
	t.eq(Text.currency(140000050), "US$ 1,400,000.50", "moeda em inglês")
	t.eq(Text.currency(-250000), "−US$ 2,500", "negativo em inglês")
	LocalizationSetup.install("pt_BR")
	t.eq(Text.currency(140000050), "US$ 1.400.000,50", "moeda em pt-BR (inalterada)")
	t.eq(Text.t("home.date") % [1, 3, 2], "Temporada 1 · dia 03/02", "data pt-BR")
	LocalizationSetup.install("en")
	t.eq(Text.t("home.date") % [1, 3, 2], "Season 1 · day 03/02", "data en (dia/mês, mesmo valor)")
	var item := {"namePtBr": "Fórmula Horizonte", "nameEn": "Horizon Formula"}
	t.eq(Text.catalog_name(item), "Horizon Formula", "nome de catálogo em inglês")
	t.eq(Text.catalog_name({"namePtBr": "Só PT", "nameEn": ""}), "Só PT", "sem tradução real: fallback pt-BR documentado")


## Textos visíveis e acessíveis de uma árvore.
static func _texts(root: Node) -> Array:
	var out: Array = []
	for n in Fx.Harness.find_all(root, "Control"):
		var c := n as Control
		if not c.is_visible_in_tree():
			continue
		if c is Label:
			out.append((c as Label).text)
		if c is Button:
			out.append((c as Button).text)
			out.append(String((c as Button).accessibility_name))
			out.append(String((c as Button).accessibility_description))
		if c is LineEdit:
			out.append((c as LineEdit).placeholder_text)
		out.append(c.tooltip_text)
	return out.filter(func(s: String) -> bool: return not s.is_empty())


## Texto que não é da interface: nomes digitados pelos fixtures e nomes
## próprios cujo `nameEn` no catálogo é igual ao português (dado oficial).
const PLAYER_TEXT := ["Versão futura", "Rascunho com um nome bastante longo", "Danificado", "Equipe Fixture"]


static func _catalog_en_names() -> Array:
	var out: Array = []
	var dir := "res://data/catalogs/v2"
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			var j := JSON.new()
			j.parse(FileAccess.get_file_as_string(dir.path_join(f)))
			_collect_en(j.data, out)
	return out


static func _collect_en(v: Variant, out: Array) -> void:
	if typeof(v) == TYPE_DICTIONARY:
		for k in v:
			if str(k).ends_with("En") and typeof(v[k]) == TYPE_STRING:
				out.append(v[k])
			_collect_en(v[k], out)
	elif typeof(v) == TYPE_ARRAY:
		for x in v:
			_collect_en(x, out)


func _check_texts(t, texts: Array, lang: String, where: String) -> void:
	var key_like := RegEx.create_from_string("^[a-z_]+(\\.[A-Za-z0-9_]+)+$")
	var problems: Array = []
	var foreign: Array = PLAYER_TEXT + _catalog_en_names()
	for raw: String in texts:
		var s := raw
		for f: String in foreign:
			s = s.replace(f, "")
		if key_like.search(s) != null or s.contains("%s") or s.contains("%d"):
			problems.append(s)
		if lang == "en":
			for m: String in PT_MARKERS:
				if s.contains(m):
					problems.append("%s [%s]" % [s, m])
	t.eq(problems, [], "%s (%s): todos os textos traduzidos e formatados" % [where, lang])


func _open_lang(lang: String, root: String, career_store = null) -> Array:
	var dir := root + "/preferences"
	var prefs := Prefs.defaults()
	prefs["language"] = lang
	Store.new(Faulty.new(), dir).save_prefs(prefs)
	return await Fx.open_with_prefs(Store.new(Faulty.new(), dir), Spy.new(), Vector2i(1280, 720),
			Fx.Tokens.Profile.NORMAL, null, career_store)


func test_real_screens_fully_translated(t) -> void:
	for lang in ["pt_BR", "en"]:
		var root := SF.new_root()
		T08.populate(root)
		var o: Array = await _open_lang(lang, root, SF.store(root))
		var h = o[0]
		var fx = o[1]
		var app = fx.app
		_check_texts(t, _texts(app), lang, "menu")
		await fx.menu_press(h, "credits")
		var credits := _texts(app).filter(func(s: String) -> bool: return not s.contains("\n") or s.length() < 200)
		_check_texts(t, credits, lang, "créditos (sem o texto original da licença)")
		app.navigate(app.Router.Route.MAIN_MENU)
		await h.settle(3)
		await fx.menu_press(h, "load")
		_check_texts(t, _texts(app), lang, "carregar (estados mistos)")
		app.screen.buttons["recover|slot:2"].activated.emit()
		await h.settle(2)
		_check_texts(t, _texts(app.dialog), lang, "diálogo de recuperação")
		app.dialog.cancel_button.activated.emit()
		await h.settle(2)
		app.navigate(app.Router.Route.MAIN_MENU)
		await h.settle(3)
		await fx.menu_press(h, "new")
		_check_texts(t, _texts(app), lang, "nova carreira (slots)")
		app.screen.buttons["use|slot:5"].activated.emit()
		await h.settle(3)
		var c = app.screen
		for step in [c.Step.IDENTITY, c.Step.INVESTOR, c.Step.INFRASTRUCTURE, c.Step.SUMMARY]:
			c.go_to_step(step)
			await h.settle(2)
			_check_texts(t, _texts(app), lang, "criação passo %d" % step)
		c.save_button.activated.emit()
		await h.settle(2)
		F.set_draft(app.session, F.ready_patch(F.options(app.session), 0, []))
		await fx.confirm_current(h)
		t.eq(app.current_route_id(), "manager_home", "%s: Início" % lang)
		var home := _texts(app)
		_check_texts(t, home, lang, "Início")
		var category := "Empire Bronze"  # NOME-001: igual nos dois idiomas
		t.is_true(home.any(func(s: String) -> bool: return s.contains(category)), "%s: categoria do catálogo no idioma (%s)" % [lang, category])
		t.is_true(home.any(func(s: String) -> bool: return RegEx.create_from_string("US\\$ \\d+\\%s\\d{3}" % ("," if lang == "en" else ".")).search(s) != null), "%s: moeda no formato do idioma" % lang)
		app.navigate(app.Router.Route.MAIN_MENU)
		await h.settle(3)
		await fx.menu_press(h, "settings")
		_check_texts(t, _texts(app), lang, "configurações")
		app.screen.buttons["volume_down|volumeEngines"].activated.emit()
		await h.settle(2)
		app.handle_back()
		await h.settle(2)
		_check_texts(t, _texts(app.dialog), lang, "diálogo de descarte")
		h.dispose()
		SF.wipe(root)


func test_repeated_switching_preserves_career(t) -> void:
	var root := SF.new_root()
	var career_fs := Faulty.new()
	var dir := root + "/preferences"
	var o: Array = await Fx.open_with_prefs(Store.new(Faulty.new(), dir), Spy.new(), Vector2i(1280, 720),
			Fx.Tokens.Profile.NORMAL, null, SF.store(root, career_fs))
	var h = o[0]
	var fx = o[1]
	var app = fx.app
	await fx.menu_press(h, "new")
	app.screen.buttons["use|slot:1"].activated.emit()
	await h.settle(3)
	F.set_draft(app.session, {"name": "Equipe Ünïcode 東京"})
	var snap: Dictionary = app.session.capture_snapshot().value
	var binding: Dictionary = app.saves.binding()
	var ops: int = career_fs.count("write") + career_fs.count("rename") + career_fs.count("remove") + career_fs.count("make_dir")
	for lang in ["en", "pt_BR", "en", "pt_BR", "en"]:
		app.navigate(app.Router.Route.MAIN_MENU)
		await h.settle(2)
		await fx.menu_press(h, "settings")
		app.screen.buttons["language|" + lang].activated.emit()
		await h.settle(2)
		app.screen.apply_button.activated.emit()
		await h.settle(3)
		t.eq(Locale.language(), lang, "idioma %s aplicado" % lang)
	t.is_true(ExactCompare.equals(app.session.capture_snapshot().value, snap), "estado, sequência e RNG idênticos após cinco trocas")
	t.eq(app.saves.binding(), binding, "slot e estado de salvamento idênticos")
	t.eq(career_fs.count("write") + career_fs.count("rename") + career_fs.count("remove") + career_fs.count("make_dir"), ops,
			"nenhuma escrita de carreira")
	app.navigate(app.Router.Route.MAIN_MENU)
	await h.settle(2)
	await fx.menu_press(h, "continue")
	t.eq(app.current_route_id(), "team_creation", "Continuar volta à criação")
	t.eq(app.screen.name_field.text(), "Equipe Ünïcode 東京", "nome do jogador intacto e não traduzido")
	t.eq(app.screen.next_button.text, "Next", "criação no idioma novo")
	h.dispose()
	SF.wipe(root)
