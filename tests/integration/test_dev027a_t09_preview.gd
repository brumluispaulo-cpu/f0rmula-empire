extends RefCounted
## DEV-027A T09 — os componentes juntos, na vitrine montada como a VISUAL-020 §5.2,
## nos dois idiomas, com texto normal e grande, em todos os tamanhos da §8; mede a
## altura que sobra para o conteúdo em 960 × 540.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const Preview := preload("res://tests/fixtures/ui_preview/base_preview.gd")
const UiTabs := preload("res://ui/components/ui_tabs.gd")

const NORMAL := Tokens.Profile.NORMAL
const LARGE := Tokens.Profile.LARGE
const SIZES := [[Vector2i(960, 540), NORMAL], [Vector2i(960, 540), LARGE], [Vector2i(1280, 720), NORMAL],
		[Vector2i(1280, 720), LARGE], [Vector2i(1600, 720), NORMAL]]
## Piso técnico: metade dos 540. A VISUAL-020 §5.2 calculava 299 e 288, sem medir; o
## medido fica no log e no relatório.
const MIN_CONTENT_HEIGHT := 270.0


func _preview(h, lang: String, profile: int, people: int = 3) -> Preview:
	var p := Preview.new()
	p.lang = lang
	p.profile = profile
	p.people = people
	h.host.add_child(p)
	await h.settle(8)
	return p


func test_components_fit_every_size_and_language(t) -> void:
	for lang in ["pt", "en"]:
		for spec: Array in SIZES:
			var h = Harness.create(spec[0], spec[1])
			var p := await _preview(h, lang, spec[1])
			var where := "%s %s perfil %d" % [lang, spec[0], spec[1]]
			var screen := Rect2(Vector2.ZERO, spec[0])
			var width := Harness.rect(p.content_scroll)
			t.is_true(Harness.contains(screen, Harness.rect(p.tabs)) and Harness.contains(screen, width), "%s: abas e conteúdo na tela" % where)
			t.eq(p.shell.footer.get_line_count(), 1, "%s: rodapé em uma linha" % where)
			for b: UiTabs.ChoiceButton in p.tabs.tabs() + p.picker.options():
				t.is_true(b.size.x + 0.5 >= b.word_width() and Harness.contains(Harness.rect(b), Harness.rect(b.caption)), "%s: %s sem corte" % [where, b.item_id])
			for c: Control in [p.picker, p.amount, p.term, p.list, p.attributes, p.comparison]:
				t.is_true(c.get_combined_minimum_size().x <= width.size.x, "%s: cabe na largura" % where)
			for label: Label in Harness.find_all(p.content_scroll, "Label"):
				t.is_true(label.get_visible_line_count() == label.get_line_count(), "%s: texto inteiro: %s" % [where, label.text])
			for row in p.list.rows():
				t.is_true(row.size.y >= 64.0 and Harness.contains(Harness.rect(row), Harness.rect(row.badge)), "%s: linha da lista" % where)
			p.loading.open(p.t("loading"), p.t("stop"))
			await h.settle()
			t.is_true(Harness.contains(screen, Harness.rect(p.loading.panel)), "%s: painel de carregamento na tela" % where)
			h.dispose()


func test_content_height_with_fixed_tabs(t) -> void:
	for profile: int in [NORMAL, LARGE]:
		for lang in ["pt", "en"]:
			var h = Harness.create(Vector2i(960, 540), profile)
			var p := await _preview(h, lang, profile)
			var height := p.content_scroll.size.y
			print("[dev027a] conteúdo com abas em 960 × 540, %s, texto %s: %.0f" % [lang, Tokens.PROFILE_IDS[profile], height])
			t.is_true(height >= MIN_CONTENT_HEIGHT, "altura do conteúdo: %.0f" % height)
			h.dispose()


func test_preview_money_goes_through_the_screen(t) -> void:
	var h = Harness.create(Vector2i(960, 540))
	for lang in ["pt", "en"]:
		var p := await _preview(h, lang, NORMAL)
		var texts := [p.amount.input.text, p.amount.min_label.text, p.amount.max_label.text]
		t.eq(texts, ["US$ 1.000.000", "Mínimo US$ 50.000", "Máximo US$ 13.250.000"] if lang == "pt"
				else ["US$ 1,000,000", "Minimum US$ 50,000", "Maximum US$ 13,250,000"], "o valor em centavos não aparece")
		p.amount.input.text = "250000"
		p.amount.commit()
		t.eq([p.amount.value(), p.amount.input.text], [25_000_000, "US$ 250.000" if lang == "pt" else "US$ 250,000"], "digitado em dólares")
		p.free()
	h.dispose()
