extends RefCounted
## DEV-030A T08 — atalhos, com painel dublê, e a moldura gerencial: região fixa, faixas,
## menu bloqueado, rodapé, voltar e troca de idioma. M18, M19, M33 a M35, M41 a M43.

const App := preload("res://tests/fixtures/time/time_app.gd")
const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const Probe := preload("res://tests/fixtures/ui/probe_panel.gd")
const AreaPanels := preload("res://ui/composition/area_panels.gd")
const PendingItems := preload("res://core/application/notices/pending_items.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")
const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const Checker := preload("res://tools/dependency_checker.gd")

const ORDER := ["start", "company", "people", "market", "engineering", "garage", "competition", "analysis"]
const VERSIONS := {"engineering": "0.3.0", "garage": "0.3.0", "competition": "0.4.0", "analysis": "0.4.0"}


## Carreira aberta com Empresa ligada ao painel dublê: Finanças, Contratos e uma aba
## bloqueada.
static func _with_probe() -> RefCounted:
	var a = await App.created()
	await a.menu()
	a.app.configure_areas(AreaPanels.AREAS.map(func(row: Dictionary) -> Dictionary:
		if row["id"] != "company":
			return row
		return row.merged({"panel": Probe, "tabs": [{"id": "finances", "label": "dest.company"}, {"id": "contracts", "label": "dest.people"},
				{"id": "facilities", "label": "dest.market", "blockedReason": "shell.blocked", "version": "0.2.0"}]}, true)))
	await a.load_slot(1)
	return a


func test_shortcut_contract(t) -> void:
	var a = await _with_probe()
	var home = a.app.screen
	home._item("company").pressed.emit()
	home.rail.item_selected.emit("company")
	await a.h.settle(2)
	var panel = home.panel
	home.tabs.tabs()[1].pressed.emit()
	home.tabs.tabs()[0].pressed.emit()
	await a.h.settle(1)
	t.eq([a.app._ctx.area_router.place(), panel.opened], [{"area": "company", "tab": "finances"}, []], "menu e abas não chamam open_item")
	home._open_shortcut("company", "contracts", "offers")
	home._open_shortcut("company", "contracts", "slot:main")
	home._open_shortcut("company", "contracts", "")
	home._open_shortcut("company", "", "")
	t.eq([a.app._ctx.area_router.place()["tab"], panel.opened], ["contracts", ["offers", "slot:main", "", ""]], "atalho chama sempre, também na mesma aba e sem item")
	home._open_shortcut("company", "facilities", "facility:garage")
	home._open_shortcut("garage", "hiring", "offers")
	home._open_shortcut("company", "nothing", "x")
	t.eq([panel.opened.size(), a.app._ctx.area_router.place()["tab"]], [4, "contracts"], "aba ou área bloqueada e desconhecida: nada se abre")
	home.open_area("start", "panel")
	home._open_shortcut("company", "finances", "")
	t.eq([home.panel.opened, home.panel != panel], [[""], true], "de outra área, no painel novo")
	home.panel.missing = true
	home._open_shortcut("company", "finances", "loan:9")
	t.is_true(home.panel.is_visible_in_tree() and home.blocked_label.text.is_empty() and not home.refresh_failed, "item que não existe mais: quem avisa é o painel")
	a.close()


## `itemId` de cada linha da §4.5, com um e com vários, e o destino em português no
## registro das áreas. As linhas vêm do cálculo real (T04); aqui, o caminho até o sinal.
func test_every_row_reaches_the_signal(t) -> void:
	var date := {"season": 1, "month": 3, "day": 1, "hour": 0}
	var rows: Array = [
		{"id": "a", "level": "critical", "kind": "overdue", "args": {"date": date, "count": 1, "amountCents": 100, "days": 1, "daysLeft": 5}, "target": {"area": "company", "tab": "finances", "itemId": ""}},
		{"id": "b", "level": "info", "kind": "sponsor_contracts", "args": {"date": date, "count": 1, "days": 80, "sponsorId": "x"}, "target": {"area": "company", "tab": "contracts", "itemId": "contract:1"}},
		{"id": "c", "level": "info", "kind": "offers_sent", "args": {"date": date, "count": 2}, "target": {"area": "market", "tab": "hiring", "itemId": "offers"}},
		{"id": "d", "level": "important", "kind": "works", "args": {"date": date, "count": 1, "lateDate": null, "facilityId": "facility:garage", "level": 2}, "target": {"area": "company", "tab": "facilities", "itemId": "facility:garage"}},
	]
	var got: Array = []
	var names := CatalogNames.new()
	var list := View.pending_list(rows, names, func(area: String, _tab: String) -> String: return "0.2.0" if area == "market" else "", func(area: String, tab: String, item: String) -> void: got.append([area, tab, item]))
	var h = Fx.Harness.create(Vector2i(960, 540))
	h.host.add_child(list)
	await h.settle(2)
	for row in list.rows():
		if not row.disabled:
			row.pressed.emit()
	t.eq(got, [["company", "finances", ""], ["company", "contracts", "contract:1"], ["company", "facilities", "facility:garage"]], "área, aba e item de cada linha")
	var blocked = list.rows()[2]
	t.eq([blocked.disabled, blocked.focus_mode], [true, Control.FOCUS_NONE], "destino bloqueado não responde")
	t.is_true(" ".join(Fx.Harness.find_all(blocked, "Label").map(func(l: Label) -> String: return l.text)).contains("0.2.0"), "e diz a versão")
	h.dispose()


func test_menu_order_blocked_and_icons(t) -> void:
	var a = await App.created()
	var home = a.app.screen
	var items: Array = home.rail.items()
	t.eq(items.map(func(i) -> String: return i.item_id), ORDER, "abertas primeiro")
	t.eq(AreaPanels.AREAS.map(func(r: Dictionary) -> String: return r["id"]), ORDER, "ordem do registro")
	var place: Dictionary = a.app._ctx.area_router.place()
	t.eq(items.filter(func(i) -> bool: return not VERSIONS.has(i.item_id)).map(func(i) -> String: return i.item_id), ["start", "company", "people", "market"], "Empresa (DEV-027B), Pessoas e Mercado (DEV-028A) abertas")
	for item in items.filter(func(i) -> bool: return VERSIONS.has(i.item_id)):
		item.grab_focus()
		var key := InputEventAction.new()
		key.action = &"ui_accept"
		key.pressed = true
		a.h.viewport.push_input(key)
		key = key.duplicate()
		key.pressed = false
		a.h.viewport.push_input(key)
		await a.h.settle(1)
		var id: String = item.item_id
		t.eq(home.blocked_label.text, "%s: chega na versão %s. Previsto: %s." % [Text.t("dest." + id), VERSIONS[id], Text.t("dest.%s_areas" % id)], "%s: motivo pelo teclado" % id)
		t.eq([item.button_pressed, items[0].button_pressed, a.app._ctx.area_router.place()], [false, true, place], "%s: seleção intacta" % id)
	home.tabs.tabs()[2].pressed.emit()
	await a.h.settle(1)
	t.eq([home.blocked_label.text, home.tabs.reason_row.visible, a.app._ctx.area_router.place()], ["Calendário: chega na versão 0.4.0.", false, place], "aba bloqueada: motivo na mesma faixa")
	home.tabs.tabs()[1].pressed.emit()
	await a.h.settle(1)
	t.eq(home.blocked_label.is_visible_in_tree(), false, "o próximo toque em aba fecha a faixa")
	a.app.handle_back()
	t.eq([a.app.current_route_id(), a.app._ctx.area_router.place()], ["manager_home", {"area": "start", "tab": "panel"}], "voltar: das Notificações ao Painel")
	a.app.handle_back()
	await a.h.settle(3)
	t.eq(a.app.current_route_id(), "main_menu", "e do Painel ao menu principal")
	a.close()


## Nada fica bloqueado ao toque na criação de equipe: o menu dela continua desabilitado.
func test_creation_menu_does_not_answer(t) -> void:
	var o: Array = await Fx.open()
	await o[1].new_career(o[0])
	var rail = o[1].app.screen.rail
	var asked: Array = []
	rail.blocked_pressed.connect(func(id: String) -> void: asked.append(id))
	o[1].app.screen._set_interaction_blocked(true)
	for item in rail.items():
		t.eq([item.disabled, item.toggle_mode, item.mark], [true, true, null], "%s: desabilitado, sem a marca de bloqueado" % item.item_id)
		item.pressed.emit()
	t.eq([rail.items().size(), asked], [4, []], "nenhum responde")
	t.is_false(o[1].app.screen.shell.fixed.visible, "região fixa oculta")
	o[0].dispose()


func test_fixed_region_and_bands(t) -> void:
	var a = await App.created(11, Vector2i(960, 540))
	var home = a.app.screen
	var top: float = home.tabs.global_position.y
	home._item("garage").pressed.emit()
	await a.h.settle(2)
	t.eq(home.tabs.global_position.y, top, "abrir a faixa não move as abas")
	t.is_true(home.blocked_label.global_position.y > home.tabs.get_global_rect().end.y - 1, "a faixa vem depois das abas")
	var band_top: float = home.blocked_label.global_position.y
	home.shell.content_scroll.scroll_vertical = 200
	await a.h.settle(2)
	t.eq([home.shell.content_scroll.scroll_vertical, home.tabs.global_position.y, home.blocked_label.global_position.y], [200, top, band_top], "rolar não move abas nem faixa")
	# Prioridade: erro, bloqueado, save; a mais fraca volta.
	home.set_save_status({"visible": true, "text": "save com atenção", "canSave": true, "state": "failed", "savedOn": null})
	var shown := func() -> Array: return [home.error_badge.is_visible_in_tree(), home.blocked_label.is_visible_in_tree(), home.save_note_label.is_visible_in_tree()]
	t.eq(shown.call(), [false, true, false], "bloqueado vence o save")
	var s = a.break_step(0)
	s.failing_queries = ["economy:balance"] as Array[String]
	home.reload()
	t.eq(shown.call(), [true, false, false], "erro vence todos")
	t.is_true(home.retry_button.button.has_focus() and home.shell.fixed.is_ancestor_of(home.retry_button), "Tentar novamente na faixa, com o foco")
	t.eq(Fx.Harness.find_all(home.shell.footer, "Button").size(), 4, "quatro botões no rodapé")
	t.eq([home._item("start").disabled, home.save_button.disabled, home.turn_button.disabled, home.month_button.disabled, home.menu_button.disabled], [true, true, true, true, false], "só o menu principal")
	s.heal()
	home.reload()
	t.eq(shown.call(), [false, true, false], "sai o erro, volta o bloqueado")
	home.open_area("start", "notifications")
	t.eq(shown.call(), [false, false, true], "sai o bloqueado, volta o save")
	home.set_save_status(a.app.saves.status(a.app.session))
	t.eq(shown.call(), [false, false, false], "nenhuma")
	a.close()


## Uma tabela só para o Início, sem os textos vencidos (§4.6).
func test_texts_moved_to_the_fragment(t) -> void:
	var tables := LocalizationSetup.tables()
	for language: String in tables:
		var app: Dictionary = tables[language]["APP"]
		t.eq(app.keys().filter(func(k: String) -> bool: return k.begins_with("home.") or k.begins_with("shell.future")), [], "%s: nada em APP" % language)
		t.is_true(tables[language]["MODULES"].keys().filter(func(k: String) -> bool: return k.begins_with("home.")).size() > 100, "%s: no fragmento" % language)
		for old in ["Nenhum tempo passa", "Livro-caixa inicial", "Finanças iniciais", "Áreas em desenvolvimento", "esta versão não salva"]:
			t.is_false((str(app) + str(tables[language]["MODULES"])).contains(old), "%s: sem '%s'" % [language, old])


## Sem painel que use a região fixa, ela não ocupa altura nem separação: as telas de fora
## do menu gerencial ficam como estavam (comparação com a base no relatório).
## Notificações só com linhas bloqueadas: o foco vai para a aba, e não some.
func test_shortcut_never_loses_focus(t) -> void:
	var a = await App.created()
	await a.menu()
	a.app.configure_areas(AreaPanels.AREAS.map(func(row: Dictionary) -> Dictionary:
		return row if row["id"] != "company" else row.merged({"panel": null, "blockedReason": "shell.blocked", "version": "0.2.0", "tabs": []}, true)))
	await a.load_slot(1)
	await a.advance()
	var home = a.app.screen
	home._open_shortcut("start", "notifications", "")
	await a.h.settle(2)
	t.eq([a.app._ctx.area_router.place()["tab"], a.h.viewport.gui_get_focus_owner()], ["notifications", home.tabs.tabs()[1]], "foco na aba aberta")
	a.close()


func test_empty_fixed_region_takes_no_space(t) -> void:
	var o: Array = await Fx.open()
	for route: String in ["", "credits"]:
		if not route.is_empty():
			await o[1].menu_press(o[0], route)
		var shell = o[1].app.screen.shell
		t.eq([shell.fixed.visible, shell.content_scroll.position.y, shell.content_scroll.size.y], [false, 0.0, shell.content_scroll.get_parent().size.y], "%s: a rolagem ocupa tudo" % o[1].app.current_route_id())
	o[0].dispose()


func test_footer_badge_and_icons(t) -> void:
	for language in ["pt_BR", "en"]:
		for profile in [Tokens.Profile.NORMAL, Tokens.Profile.LARGE]:
			var a = await App.created(11, Vector2i(960, 540), profile, language)
			var home = a.app.screen
			var buttons: Array = [home.menu_button, home.save_button, home.month_button, home.turn_button]
			t.eq(buttons.map(func(b) -> String: return b.text), ["Menu principal", "Salvar", "Até o fim do mês", "Avançar 3 dias"] if language == "pt_BR"
					else ["Main menu", "Save", "To month end", "Advance 3 days"], "%s: rótulos" % language)
			t.eq(buttons.map(func(b) -> float: return b.button.global_position.y).reduce(func(m: Array, y: float) -> Array: return m if m.has(y) else m + [y], []).size(), 1, "%s, %d: rodapé numa linha" % [language, profile])
			t.is_true(home.menu_button.global_position.x >= 0 and home.turn_button.get_global_rect().end.x <= 960, "%s, %d: dentro da tela" % [language, profile])
			t.eq([home.header.category_label.text, home.header.category_label.get_theme_color(&"font_color")], ["Empire Bronze", Tokens.CATEGORY_COLORS["category:f3000"]], "selo da categoria")
			a.close()
	var colors: Array = Tokens.CATEGORY_COLORS.values()
	t.eq(colors.map(func(c: Color) -> String: return c.to_html(false)), ["b68a5f", "b8c5d8", "d6b75b"], "as três cores")
	var sources := Checker.collect_project_sources()
	for path: String in sources:
		if path.begins_with("res://ui/") and not path in ["res://ui/theme/ui_tokens.gd", "res://ui/screens/manager_home/manager_header.gd"]:
			t.is_false((sources[path] as String).contains("CATEGORY_COLORS"), "%s: cores só no selo" % path)


func test_language_and_size_keep_summary_and_tab(t) -> void:
	var a = await App.created()
	await a.advance()
	a.app.screen.open_area("start", "notifications")
	Locale.set_language("en")
	a.app._rebuild_current()
	await a.h.settle(3)
	t.eq(a.app._ctx.area_router.place(), {"area": "start", "tab": "notifications"}, "aba mantida")
	t.is_true(a.text().contains("From 1 Jan to 4 Jan"), "resumo no idioma novo")
	Locale.set_language("pt_BR")
	a.close()
