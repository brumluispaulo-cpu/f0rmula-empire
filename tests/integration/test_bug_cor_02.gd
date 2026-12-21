extends RefCounted
## BUG-COR-02 (0.1.1) — UX-COR-01: grade de amostras tocáveis com o campo
## #RRGGBB como opção avançada, e limite de 7 caracteres depois de normalizar,
## com erro específico de tamanho. Tela real, cliques e teclas reais.
## O formato gravado continua #RRGGBB (save inalterado).

const Harness := preload("res://tests/support/ui_harness.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const UiField := preload("res://ui/components/ui_field.gd")
const Swatch := preload("res://ui/components/ui_color_swatch.gd")
const Swatches := preload("res://ui/screens/team_creation/color_swatches.gd")
const Screen := preload("res://ui/screens/team_creation/team_creation_screen.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Text := preload("res://ui/screens/team_creation/team_creation_text.gd")
const PtBr := preload("res://localization/pt_br.gd")
const En := preload("res://localization/en.gd")

const KEYS := ["primaryColor", "secondaryColor"]


func _open(h) -> Array:
	var screen := Screen.new()
	h.host.add_child(screen)
	var s := F.session()
	screen.setup(s)
	await h.settle(6)
	return [screen, s]


func _swatch(screen, key: String, id: String) -> Swatch:
	for sw: Swatch in screen.color_swatches[key]:
		if Swatches.id_of(sw.hex) == id:
			return sw
	return null


## Toque real: rola até a amostra e clica no centro dela.
func _tap(h, screen, sw: Control) -> void:
	screen.shell.content_scroll.ensure_control_visible(sw)
	await h.settle(2)
	h.click(sw)
	await h.settle(2)


func _selected_ids(screen, key: String) -> Array:
	var out: Array = []
	for sw: Swatch in screen.color_swatches[key]:
		if sw.selected:
			out.append(Swatches.id_of(sw.hex))
	return out


func test_palette_well_formed_and_named(t) -> void:
	var re := RegEx.create_from_string("^#[0-9A-F]{6}$")
	var ids: Array = []
	var hexes: Array = []
	var bad: Array = []
	for item: Dictionary in Swatches.PALETTE:
		ids.append(item["id"])
		hexes.append(item["hex"])
		if re.search(item["hex"]) == null:
			bad.append(item["hex"])
		for table: Dictionary in [PtBr.CREATION, En.CREATION]:
			if not table.has("team_creation.swatch." + item["id"]):
				bad.append("sem nome: " + item["id"])
	t.eq(Swatches.PALETTE.size(), 24, "24 amostras (cerca de 24, UX-COR-01)")
	t.eq(bad, [], "todas no formato gravado #RRGGBB maiúsculo e com nome em pt-BR e en")
	var unique_ids := {}
	var unique_hex := {}
	for i in ids.size():
		unique_ids[ids[i]] = true
		unique_hex[hexes[i]] = true
	t.eq([unique_ids.size(), unique_hex.size()], [24, 24], "IDs e cores sem repetição")
	t.eq(Swatches.id_of("#123456"), "", "cor fora da paleta não tem amostra")


func test_grid_visible_and_advanced_collapsed_by_default(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var o: Array = await _open(h)
	var screen = o[0]
	for key: String in KEYS:
		var list: Array = screen.color_swatches[key]
		t.eq(list.size(), 24, "%s: 24 amostras" % key)
		var visible := list.filter(func(sw: Swatch) -> bool: return sw.is_visible_in_tree())
		t.eq(visible.size(), 24, "%s: todas visíveis" % key)
		var small := list.filter(func(sw: Swatch) -> bool:
			return sw.size.x < Tokens.TOUCH_TARGET_SECONDARY or sw.size.y < Tokens.TOUCH_TARGET_SECONDARY)
		t.eq(small.size(), 0, "%s: alvo de toque de pelo menos 48" % key)
		t.eq(_selected_ids(screen, key), [], "%s: nada escolhido no rascunho vazio" % key)
	t.is_false(screen.color_advanced_box.is_visible_in_tree(), "campo #RRGGBB recolhido (opção avançada)")
	t.eq(screen.color_advanced_button.text, Text.t("team_creation.color_advanced_show"), "botão para abrir o campo")
	h.dispose()


func test_tap_swatch_writes_draft_and_marks_selection(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var o: Array = await _open(h)
	var screen = o[0]
	var s = o[1]
	await _tap(h, screen, _swatch(screen, "primaryColor", "red"))
	t.eq(F.state(s)["draft"]["primaryColor"], "#D7192D", "toque grava a cor principal no formato #RRGGBB")
	t.eq(F.state(s)["draft"]["secondaryColor"], null, "a secundária não muda")
	t.eq(_selected_ids(screen, "primaryColor"), ["red"], "só a amostra tocada fica marcada")
	var red := _swatch(screen, "primaryColor", "red")
	t.is_true(String(red.accessibility_name).ends_with("(" + Text.t("team_creation.chosen") + ")"), "seleção dita no nome acessível, não só pela cor")
	t.eq(screen.color_fields["primaryColor"].text(), "#D7192D", "o campo avançado mostra o mesmo valor")
	await _tap(h, screen, _swatch(screen, "primaryColor", "navy"))
	t.eq([F.state(s)["draft"]["primaryColor"], _selected_ids(screen, "primaryColor")], ["#0E1F4D", ["navy"]], "trocar de amostra troca a cor")
	await _tap(h, screen, _swatch(screen, "secondaryColor", "white"))
	t.eq(F.state(s)["draft"]["secondaryColor"], "#FFFFFF", "secundária por toque")
	t.eq(_selected_ids(screen, "primaryColor"), ["navy"], "as grades são independentes")
	t.eq(screen.identity_preview[0].primary, Color("#0E1F4D"), "prévia com a cor principal")
	t.eq(screen.identity_preview[0].secondary, Color("#FFFFFF"), "prévia com a cor secundária")
	var pending: Array = screen.quote.get("pending", [])
	t.is_false(pending.has("primaryColor") or pending.has("secondaryColor"), "as cores saem da lista do que falta escolher")
	# Volta ao passo: a seleção é reconstruída a partir do rascunho.
	screen.go_to_step(screen.Step.INVESTOR)
	await h.settle(2)
	screen.go_to_step(screen.Step.IDENTITY)
	await h.settle(2)
	t.eq([_selected_ids(screen, "primaryColor"), _selected_ids(screen, "secondaryColor")], [["navy"], ["white"]], "seleção preservada")
	t.is_false(screen.color_advanced_box.is_visible_in_tree(), "cor da paleta não abre a opção avançada")
	h.dispose()


func test_every_swatch_accepted_by_domain(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var o: Array = await _open(h)
	var screen = o[0]
	var s = o[1]
	var refused: Array = []
	for sw: Swatch in screen.color_swatches["primaryColor"]:
		sw.pressed.emit()
		if F.state(s)["draft"]["primaryColor"] != sw.hex:
			refused.append(sw.hex)
	t.eq(refused, [], "as 24 cores são aceitas pelo domínio sem mudança de regra")
	h.dispose()


func test_advanced_field_and_swatch_stay_in_sync(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var o: Array = await _open(h)
	var screen = o[0]
	var s = o[1]
	await _tap(h, screen, screen.color_advanced_button.button)
	t.is_true(screen.color_advanced_box.is_visible_in_tree(), "toque abre o campo #RRGGBB")
	t.eq(screen.color_advanced_button.text, Text.t("team_creation.color_advanced_hide"), "o botão passa a ocultar")
	var cf: UiField = screen.color_fields["primaryColor"]
	cf.input.grab_focus()
	await h.type_text_per_frame("1fa34a")
	t.eq(F.state(s)["draft"]["primaryColor"], "#1FA34A", "valor digitado normalizado no rascunho")
	t.eq(_selected_ids(screen, "primaryColor"), ["green"], "valor da paleta digitado marca a amostra")
	cf.set_text("")
	cf.input.grab_focus()
	await h.type_text_per_frame("#123456")
	t.eq([F.state(s)["draft"]["primaryColor"], _selected_ids(screen, "primaryColor")], ["#123456", []], "cor própria: nenhuma amostra marcada")
	cf.input.release_focus()
	# Ao voltar ao passo com uma cor fora da paleta, o campo avançado abre sozinho.
	screen._color_advanced = false
	screen.go_to_step(screen.Step.INVESTOR)
	await h.settle(2)
	screen.go_to_step(screen.Step.IDENTITY)
	await h.settle(2)
	t.is_true(screen.color_advanced_box.is_visible_in_tree(), "cor própria no rascunho mostra o campo avançado")
	t.eq(screen.color_fields["primaryColor"].text(), "#123456", "com o valor gravado")
	await _tap(h, screen, screen.color_advanced_button.button)
	t.is_false(screen.color_advanced_box.is_visible_in_tree(), "toque oculta de novo")
	t.eq(F.state(s)["draft"]["primaryColor"], "#123456", "ocultar não apaga a cor")
	h.dispose()


func test_length_error_pure(t) -> void:
	var msg := func(n: int) -> String: return Text.t("reason.color_length") % n
	var cases := [
		["", ""], ["#1A2B3C", ""], ["#1A2B3C4", msg.call(8)], ["#1A2B3C4D5", msg.call(10)],
		["#", msg.call(1)], ["#1A2", msg.call(4)], ["#ABCDE", msg.call(6)],
		# Caracteres inválidos curtos ficam com o erro de formato do domínio.
		["#GG", ""], ["##FF", ""], ["#XYZ", ""],
		# Mais de 7 é sempre erro de tamanho, mesmo com caracteres inválidos.
		["#GGGGGGGG", msg.call(9)],
	]
	for c in cases:
		t.eq(Screen.color_length_error(c[0]), c[1], "tamanho de %s" % JSON.stringify(c[0]))
	t.is_true((msg.call(8) as String).contains("7"), "mensagem cita o tamanho certo")
	t.is_false(msg.call(8) == Text.reason("invalid_color"), "mensagem própria, diferente do erro de formato")


func test_length_limit_on_typed_field(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var o: Array = await _open(h)
	var screen = o[0]
	var s = o[1]
	screen.color_advanced_button.button.pressed.emit()
	await h.settle(2)
	var cf: UiField = screen.color_fields["primaryColor"]
	cf.input.grab_focus()
	await h.type_text_per_frame("#1a2b3c4")
	t.eq(F.state(s)["draft"]["primaryColor"], null, "8 caracteres depois de normalizar: fora do rascunho")
	t.eq(cf.error(), Text.t("reason.color_length") % 8, "erro específico de tamanho")
	t.eq([cf.text(), cf.input.caret_column], ["#1a2b3c4", 8], "texto e cursor intactos durante a digitação")
	await h.key(KEY_BACKSPACE)
	t.eq([F.state(s)["draft"]["primaryColor"], cf.error()], ["#1A2B3C", ""], "apagar o excesso grava e limpa o erro")
	# Sem #, 9 dígitos normalizam para 10.
	cf.set_text("")
	cf.input.grab_focus()
	await h.type_text_per_frame("1a2b3c4d5")
	t.eq([F.state(s)["draft"]["primaryColor"], cf.error()], [null, Text.t("reason.color_length") % 10], "sem #, longo demais")
	cf.input.release_focus()
	await h.settle(2)
	t.eq(cf.text(), "#1A2B3C4D5", "ao sair, mostra a forma normalizada inteira, sem corte")
	t.eq(cf.error(), Text.t("reason.color_length") % 10, "erro continua visível")
	# Espaços não contam: " ff 00 00 " vira #FF0000 (7).
	cf.set_text("")
	cf.input.grab_focus()
	await h.type_text_per_frame("ff 00 00")
	t.eq([F.state(s)["draft"]["primaryColor"], cf.error()], ["#FF0000", ""], "espaços removidos antes de medir")
	# Curto e válido até ali: tamanho; caractere inválido: formato.
	cf.set_text("")
	cf.input.grab_focus()
	await h.type_text_per_frame("#1a2")
	t.eq(cf.error(), Text.t("reason.color_length") % 4, "curto: erro de tamanho")
	cf.set_text("")
	cf.input.grab_focus()
	await h.type_text_per_frame("#12345g")
	t.eq(cf.error(), Text.reason("invalid_color"), "7 com caractere inválido: erro de formato")
	# Tocar uma amostra resolve o erro.
	await _tap(h, screen, _swatch(screen, "primaryColor", "gold"))
	t.eq([F.state(s)["draft"]["primaryColor"], cf.error(), cf.text()], ["#C9A227", "", "#C9A227"], "amostra corrige o campo")
	h.dispose()


func test_compact_layout_without_overflow(t) -> void:
	for size in [Vector2i(960, 540), Vector2i(1280, 720)]:
		for profile in [Tokens.Profile.NORMAL, Tokens.Profile.LARGE]:
			var h = Harness.create(size, profile)
			var o: Array = await _open(h)
			var screen = o[0]
			screen.color_advanced_button.button.pressed.emit()
			await h.settle(4)
			var content: Rect2 = Harness.rect(screen.shell.content_scroll)
			var out: Array = []
			for key: String in KEYS:
				for sw: Swatch in screen.color_swatches[key]:
					var r := Harness.rect(sw)
					if r.position.x < content.position.x - 0.5 or r.end.x > content.end.x + 0.5:
						out.append(sw.name)
			t.eq(out, [], "%s perfil %d: amostras dentro da largura do conteúdo" % [size, profile])
			h.dispose()


## B1 (AUD-BUG-COR-02): a entrada completa é mantida até normalizar; só então
## o tamanho é medido. Um prefixo cortado nunca é aceito. Cada caso por
## digitação (um caractere por quadro) e por inserção em bloco (colar), com
## o erro e o rascunho conferidos depois de confirmar (sair do campo).
const B1_CASES := [
	# [entrada completa, rascunho esperado, tamanho do erro (0 = sem erro), texto no campo depois de confirmar]
	["#ff 00 00a", null, 8, "#FF0000A"],
	[" #ff 00 00 ", "#FF0000", 0, "#FF0000"],
]


func _b1_open(h) -> Array:
	var o: Array = await _open(h)
	o[0].color_advanced_button.button.pressed.emit()
	await h.settle(2)
	return o


## `signalled`: a inserção emitiu `text_changed` (teclas). `insert_text_at_caret`
## não emite no Godot 4.7.2, como a composição do teclado: o valor só chega
## ao rascunho no commit, e o rascunho antes dele deve continuar vazio.
func _b1_check(t, h, screen, s, c: Array, how: String, signalled: bool = true) -> void:
	var cf: UiField = screen.color_fields["primaryColor"]
	var expected_error := "" if c[2] == 0 else Text.t("reason.color_length") % c[2]
	t.eq(cf.text(), c[0], "%s %s: entrada completa no campo, sem corte" % [how, JSON.stringify(c[0])])
	var before: Array = [c[1], expected_error] if signalled else [null, ""]
	t.eq([F.state(s)["draft"]["primaryColor"], cf.error()], before, "%s %s: rascunho e erro antes de confirmar" % [how, JSON.stringify(c[0])])
	cf.input.release_focus()
	await h.settle(2)
	t.eq([F.state(s)["draft"]["primaryColor"], cf.error(), cf.text()], [c[1], expected_error, c[3]],
			"%s %s: rascunho, erro e texto depois de confirmar" % [how, JSON.stringify(c[0])])
	# Confirmar de novo (Próximo grava os campos) não muda o resultado.
	screen._commit_text_fields()
	await h.settle(1)
	t.eq([F.state(s)["draft"]["primaryColor"], cf.error()], [c[1], expected_error], "%s %s: estável no commit seguinte" % [how, JSON.stringify(c[0])])


func test_b1_full_input_typed_per_frame(t) -> void:
	for c: Array in B1_CASES:
		var h = Harness.create(Vector2i(960, 540), Tokens.Profile.NORMAL)
		var o: Array = await _b1_open(h)
		var cf: UiField = o[0].color_fields["primaryColor"]
		cf.input.grab_focus()
		await h.type_text_per_frame(c[0])
		t.eq(cf.input.caret_column, (c[0] as String).length(), "digitado %s: cursor no fim do digitado" % JSON.stringify(c[0]))
		await _b1_check(t, h, o[0], o[1], c, "digitado")
		h.dispose()


func test_b1_full_input_block_insert(t) -> void:
	for c: Array in B1_CASES:
		for mode in ["teclas no mesmo quadro", "colar"]:
			var h = Harness.create(Vector2i(960, 540), Tokens.Profile.NORMAL)
			var o: Array = await _b1_open(h)
			var cf: UiField = o[0].color_fields["primaryColor"]
			cf.input.grab_focus()
			if mode == "colar":
				cf.input.insert_text_at_caret(c[0])
			else:
				h.type_text(c[0])
			await h.settle(2)
			await _b1_check(t, h, o[0], o[1], c, "bloco (%s)" % mode, mode != "colar")
			h.dispose()


## Sem `text_changed` (composição do teclado): o texto inteiro chega ao
## rascunho só no commit e também não é cortado.
func test_b1_full_input_committed_without_text_changed(t) -> void:
	for c: Array in B1_CASES:
		var h = Harness.create(Vector2i(960, 540), Tokens.Profile.NORMAL)
		var o: Array = await _b1_open(h)
		var cf: UiField = o[0].color_fields["primaryColor"]
		cf.input.text = c[0]  # atribuição direta não emite text_changed
		cf.commit()
		await h.settle(1)
		var expected_error := "" if c[2] == 0 else Text.t("reason.color_length") % c[2]
		t.eq([F.state(o[1])["draft"]["primaryColor"], cf.error(), cf.text()], [c[1], expected_error, c[3]],
				"commit() %s: rascunho, erro e texto" % JSON.stringify(c[0]))
		h.dispose()
