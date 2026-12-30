extends RefCounted
## DEV-030A T11 — Início e moldura nos tamanhos, idiomas, margens e dados extremos da
## VISUAL-020 §8: sem corte nem rolagem horizontal, alvos de toque, e a primeira dobra em
## 960 × 540 com cada faixa.

const App := preload("res://tests/fixtures/time/time_app.gd")
const Extreme := preload("res://tests/fixtures/time/extreme_home.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")

const NORMAL := Tokens.Profile.NORMAL
const LARGE := Tokens.Profile.LARGE
const SIZES := [[Vector2i(960, 540), NORMAL], [Vector2i(960, 540), LARGE], [Vector2i(1280, 720), NORMAL], [Vector2i(1280, 720), LARGE], [Vector2i(1600, 720), NORMAL]]


## Nada passa da largura da região, nenhum texto é cortado, e os alvos têm o tamanho.
func _check(t, home: Control, label: String) -> void:
	var shell = home.shell
	var area := Harness.rect(shell.safe_margin)
	for region: Array in [[shell.header, area], [shell.fixed, area], [shell.footer, area], [shell.content, Harness.rect(shell.content_scroll)]]:
		var limit: Rect2 = region[1]
		for node: Control in Harness.find_all(region[0], "Label") + Harness.find_all(region[0], "Button"):
			if not node.is_visible_in_tree():
				continue
			var r := Harness.rect(node)
			if r.position.x < limit.position.x - 0.5 or r.end.x > limit.end.x + 0.5:
				t.is_true(false, "%s: '%s' fora da largura (%s em %s)" % [label, node.get(&"text"), r, limit])
			if node is Label and (node.clip_text or node.get_visible_line_count() < node.get_line_count()):
				t.is_true(false, "%s: '%s' cortado" % [label, node.text])
			if node is Button and minf(r.size.x, r.size.y) < Tokens.TOUCH_TARGET_SECONDARY - 0.5:
				t.is_true(false, "%s: alvo '%s' de %s" % [label, node.text, r.size])
	for b in [home.menu_button, home.save_button, home.month_button, home.turn_button]:
		t.is_true(b.button.size.y >= Tokens.TOUCH_TARGET_PRIMARY - 0.5 and Harness.contains(area, Harness.rect(b.button)), "%s: %s com 64 de altura, na área segura" % [label, b.text])
	t.eq(shell.content_scroll.horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED, "%s: só rolagem vertical" % label)
	t.is_true(shell.content_scroll.size.y >= Tokens.TOUCH_TARGET_PRIMARY, "%s: sobra conteúdo à vista" % label)


func _every_state(t, language: String, sizes: Array) -> void:
	for size: Array in sizes:
		var label := "%s, %s, %d" % [language, size[0], size[1]]
		var a = await App.created(11, size[0], size[1], language)
		var home = a.app.screen
		_check(t, home, label + ", vazio")
		a.app.set_insets(SafeArea.from_logical(48, 8, 16, 24))
		Extreme.fill(home)
		await a.h.settle(6)
		_check(t, home, label + ", painel extremo")
		home.open_area("start", "notifications")
		await a.h.settle(6)
		_check(t, home, label + ", notificações")
		home._item("market").pressed.emit()
		await a.h.settle(4)
		_check(t, home, label + ", bloqueado")
		var s = a.break_step(0)
		s.failing_queries = ["calendar:now"] as Array[String]
		home.reload()
		await a.h.settle(4)
		_check(t, home, label + ", erro")
		a.close()


func test_sizes_in_portuguese(t) -> void:
	await _every_state(t, "pt_BR", SIZES)


func test_sizes_in_english(t) -> void:
	await _every_state(t, "en", SIZES)


## O texto inteiro à vista, sem rolar.
func _in_first_fold(home: Control, wanted: Array) -> Array:
	var fold := Harness.rect(home.shell.content_scroll)
	var missing := wanted.duplicate()
	for l: Label in Harness.find_all(home.panel, "Label"):
		var r := Harness.rect(l)
		if missing.has(l.text) and l.is_visible_in_tree() and r.position.y >= fold.position.y - 0.5 and r.end.y <= fold.end.y + 0.5:
			missing.erase(l.text)
	return missing


## Motivo da parada e primeira pendência; sem os dois, caixa e teto. Sem faixa, com a do
## bloqueado de cada área e com a do save.
func test_first_fold(t) -> void:
	for language in ["pt_BR", "en"]:
		for profile in [NORMAL, LARGE]:
			var a = await App.created(11, Vector2i(960, 540), profile, language)
			await a.advance()
			var home = a.app.screen
			var reason: String = View.advance_lines(home.last_advance)[0]
			var first: String = View._pending_text(home.panel.data["pending"][0]["kind"], home.panel.data["pending"][0]["args"], home.panel._names)[0]
			var gone := {"last": home.panel.last_advance, "pending": home.panel.data["pending"]}
			for empty in [false, true]:
				home.panel.last_advance = {} if empty else gone["last"]
				home.panel.data["pending"] = [] if empty else gone["pending"]
				home.panel._render()
				var wanted: Array = [home.Text.t("home.balance"), home.Text.t("home.cap"), home.Text.t("home.cap_spent") % [home.Text.currency(0), home.Text.currency(2500000000)]] if empty else [reason, first]
				var bands: Array = [["sem faixa", func() -> void: home._set_blocked("")]]
				for id in ["company", "people", "market", "engineering", "garage", "competition", "analysis"]:
					bands.append([id, func() -> void: home._item(id).pressed.emit()])
				for state in ["migrated", "failed", "uncertain", "blocked"]:
					bands.append([state, func() -> void:
						home._set_blocked("")
						home.save_note_label.text = {"migrated": home.Text.t("save.migrated") % 1, "failed": home.Text.t("save.failed") % home.Text.reason("write_failed"),
								"uncertain": home.Text.t("save.indeterminate"), "blocked": home.Text.t("save.blocked") % home.Text.reason("session_blocked")}[state]
						home._refresh_bands()])
				for band: Array in bands:
					band[1].call()
					await a.h.settle(3)
					t.eq(_in_first_fold(home, wanted), [], "%s, %d, %s, %s" % [language, profile, "sem avanço nem pendência" if empty else "com os dois", band[0]])
				home.save_note_label.text = ""
			a.close()


## O que cada bloco diz: caixa e teto separados, todos os motivos da parada, o mais forte
## antes, e o da recusa.
func test_what_each_block_says(t) -> void:
	var a = await App.created()
	var home = a.app.screen
	Extreme.fill(home)
	home.panel.data["balance"] = {"cashCents": 700, "freeCashCents": 300, "overdueCents": 0}
	home.panel.data["notices"]["cap"] = {"marginCents": 5000, "spentCents": 2000, "reservedCents": 3000, "capCents": 10000}
	home.panel._render()
	t.eq(_lines(home, "BalanceCard"), ["Caixa", "US$ 7", "Livre até 31/12: US$ 3"], "caixa")
	t.eq(_lines(home, "CapCard"), ["Teto da temporada", "Gasto: US$ 20 de US$ 100", "Comprometido: US$ 30", "Margem: US$ 50"], "teto")
	home.open_area("start", "notifications")
	var summary := _lines(home, "SummaryCard")
	var stops: Array = ["overdue", "work", "payment", "answer", "offers", "stopped"].map(func(w: String) -> String: return home.Text.t("home.stop_" + w))
	t.eq(summary[1], "Parou por: " + " · ".join(stops), "todos os motivos, na ordem")
	t.is_true(summary.any(func(l: String) -> bool: return l == "Maximiliano Alexandre Albuquerque Vasconcelos não aceitou. O profissional recusou: o salário é menor que o pedido."), "recusa com o motivo: %s" % [summary])
	a.close()


static func _lines(home: Control, card: String) -> Array:
	var out: Array = Harness.find_all(home.panel.find_child(card, true, false), "Label").filter(func(l: Label) -> bool: return l.is_visible_in_tree()).map(func(l: Label) -> String: return l.text)
	out.reverse()
	return out
