extends RefCounted
## DEV-008 T08 — layout da tela de slots e do estado de salvamento na
## matriz do DEV-003 (1280x720, 1440x720, 1600x720, 1920x1080, 960x540),
## três perfis de texto, insets assimétricos, foco, modal e rolagem, com
## estados mistos (salvo, recuperável, incompatível, corrompido, vazio).

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Format := preload("res://persistence/saves/save_file_format.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")

const MATRIX := [
	[Vector2i(1280, 720), Tokens.Profile.NORMAL],
	[Vector2i(1440, 720), Tokens.Profile.SMALL],
	[Vector2i(1600, 720), Tokens.Profile.LARGE],
	[Vector2i(1920, 1080), Tokens.Profile.NORMAL],
	[Vector2i(960, 540), Tokens.Profile.LARGE],
]


## Slots: 1 salvo, 2 recuperável, 3 incompatível (cópia anterior), 4 corrompido, 5 vazio.
static func populate(root: String) -> void:
	var st = SF.store(root)
	st.write_snapshot("slot:1", SF.created_snapshot(901))
	for i in 2:
		st.write_snapshot("slot:2", SF.draft_snapshot(902, "Rascunho com um nome bastante longo para testar quebra de linha %d" % i))
		st.write_snapshot("slot:3", SF.draft_snapshot(903, "Versão futura %d" % i))
	st.write_snapshot("slot:4", SF.draft_snapshot(904, "Danificado"))
	for c: Dictionary in st.inspect("slot:2").value["copies"]:
		if c["generation"] == 2:
			_flip(SF.file(root, 2, c["file"]), Format.HEADER_SIZE + 2)
	for c: Dictionary in st.inspect("slot:3").value["copies"]:
		if c["generation"] == 2:
			var p := SF.file(root, 3, c["file"])
			var b := SF.read_bytes(p)
			b.encode_u16(4, 3)
			var ctx := HashingContext.new()
			ctx.start(HashingContext.HASH_SHA256)
			ctx.update(b.slice(0, 80))
			var h := ctx.finish()
			for k in 32:
				b[80 + k] = h[k]
			SF.write_bytes(p, b)
	for c: Dictionary in st.inspect("slot:4").value["copies"]:
		_flip(SF.file(root, 4, c["file"]), Format.HEADER_SIZE + 1)


static func _flip(path: String, at: int) -> void:
	var b := SF.read_bytes(path)
	b[at] = b[at] ^ 0xFF
	SF.write_bytes(path, b)


func _check(t, screen: Control, label: String) -> void:
	var shell = screen.shell
	var area := Harness.rect(shell.safe_margin)
	var content_w: float = shell.content_scroll.size.x
	var overflow := 0
	for l in Harness.find_all(shell.content, "Label"):
		if (l as Label).is_visible_in_tree() and (l as Label).size.x > content_w + 1.0:
			overflow += 1
	t.eq(overflow, 0, "%s: sem texto mais largo que o conteúdo" % label)
	for b in Harness.find_all(shell.footer, "Button"):
		if (b as Control).is_visible_in_tree():
			t.is_true(Harness.contains(area, Harness.rect(b)), "%s: rodapé na área segura" % label)
	t.eq(shell.content_scroll.horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED, "%s: só rolagem vertical" % label)


func test_slots_matrix_states_and_focus(t) -> void:
	var root := SF.new_root()
	populate(root)
	for spec in MATRIX:
		var o: Array = await Fx.open(spec[0], spec[1], null, SF.store(root))
		var h = o[0]
		var fx = o[1]
		await fx.menu_press(h, "load")
		var s = fx.app.screen
		var label := "%s/%d" % [spec[0], spec[1]]
		var states := ["Salvo", "Cópia mais recente danificada", "Incompatível com esta versão", "Corrompido", "Vazio"]
		for i in 5:
			var txt := "\n".join(Harness.find_all(s.cards["slot:%d" % (i + 1)], "Label").map(func(l): return (l as Label).text))
			t.is_true(txt.contains(states[i]), "%s: slot %d em texto (%s)" % [label, i + 1, states[i]])
		t.eq(s.buttons.keys(), ["load|slot:1", "delete|slot:1", "recover|slot:2", "delete|slot:2", "load_older|slot:3",
				"delete|slot:3", "delete|slot:4"], "%s: ações por estado" % label)
		t.is_true(s.buttons["load|slot:1"].button.has_focus(), "%s: foco na primeira ação" % label)
		_check(t, s, label)
		var sc: ScrollContainer = s.shell.content_scroll
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
		await h.settle(2)
		t.is_true(Harness.contains(Harness.rect(sc), Harness.rect(s.cards["slot:5"])) or sc.get_v_scroll_bar().max_value <= sc.size.y,
				"%s: último slot alcançável por rolagem" % label)
		h.dispose()
	SF.wipe(root)


func test_insets_modal_and_save_status(t) -> void:
	var root := SF.new_root()
	populate(root)
	var o: Array = await Fx.open(Vector2i(1280, 720), Tokens.Profile.LARGE, null, SF.store(root))
	var h = o[0]
	var fx = o[1]
	fx.app.set_insets(SafeArea.from_logical(48, 8, 16, 32))
	await fx.menu_press(h, "load")
	_check(t, fx.app.screen, "insets assimétricos")
	fx.app.screen.buttons["recover|slot:2"].activated.emit()
	await h.settle(2)
	t.is_true(Harness.contains(fx.app.dialog.usable_rect(), Harness.rect(fx.app.dialog.panel)), "modal de recuperação na área segura")
	t.is_true(fx.app.dialog.cancel_button.button.has_focus() or fx.app.dialog.confirm_button.button.has_focus(), "foco preso no modal")
	fx.app.dialog.confirm_button.activated.emit()
	await h.settle(3)
	var c = fx.app.screen
	t.is_true(c.save_status_label.visible and c.save_status_label.text.contains("Slot 2 · salvo (cópia nº 1)"), "estado de salvamento visível na criação")
	t.is_true(c.save_button.visible and not c.save_button.disabled, "Salvar rascunho disponível")
	_check(t, c, "criação com estado de salvamento")
	h.dispose()
	SF.wipe(root)
