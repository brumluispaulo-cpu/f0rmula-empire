extends RefCounted
## TEC-002-P05 (incorporado ao DEV-007): cursor voltava ao início a cada letra
## ("Brum" virava "murB"). Causa reproduzida: `UiField.set_error` reaplicava
## `LineEdit.max_length` a cada tecla, e esse setter leva o cursor à coluna 0.
## Entrada por eventos de tecla reais, um caractere por quadro (o LineEdit
## emite `text_changed` adiado; tudo no mesmo quadro mascarava o defeito).
## Colagem real e composição IME exigem área de transferência/teclado do
## sistema: cobertas aqui por rajada de caracteres; aparelho físico pendente.

const Harness := preload("res://tests/support/ui_harness.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const UiField := preload("res://ui/components/ui_field.gd")
const Screen := preload("res://ui/screens/team_creation/team_creation_screen.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")


## Campo ligado como na tela: a cada edição, erro aparece/some (dígito = erro).
func _field(h, max_len: int = 160) -> UiField:
	var f := UiField.new()
	f.label_text = "Nome"
	f.max_length = max_len
	f.edited.connect(func(t: String) -> void: f.set_error("erro" if t.contains("1") else ""))
	h.host.add_child(f)
	return f


func _focused(h, max_len: int = 160) -> UiField:
	var f := _field(h, max_len)
	await h.settle(2)
	f.input.grab_focus()
	await h.settle(1)
	return f


func test_char_by_char_keeps_order_and_caret(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var f: UiField = await _focused(h)
	var word := "Brum Racing"
	for i in word.length():
		h.type_text(word.substr(i, 1))
		await h.settle(1)
		t.eq(f.input.caret_column, i + 1, "cursor após '%s'" % word.substr(0, i + 1))
	t.eq(f.text(), word, "ordem preservada (antes: murB)")
	t.is_true(f.input.has_focus(), "foco preservado")
	h.dispose()


func test_error_toggle_mid_typing_keeps_caret(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var f: UiField = await _focused(h)
	var word := "ab1cd"
	for i in word.length():
		h.type_text(word.substr(i, 1))
		await h.settle(1)
		t.eq(f.input.caret_column, i + 1, "cursor com erro alternando (%d)" % i)
	t.eq([f.text(), f.error()], ["ab1cd", "erro"], "texto e erro corretos")
	await h.key(KEY_LEFT)
	await h.key(KEY_LEFT)
	await h.key(KEY_BACKSPACE)
	t.eq([f.text(), f.error(), f.input.caret_column], ["abcd", "", 2], "apagar no meio remove o dígito e limpa o erro sem mover o cursor")
	h.dispose()


func test_insert_select_replace_delete(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var f: UiField = await _focused(h)
	await h.type_text_per_frame("Brm")
	await h.key(KEY_LEFT)
	await h.type_text_per_frame("u")
	t.eq([f.text(), f.input.caret_column], ["Brum", 3], "inserção no meio")
	await h.key(KEY_END)
	await h.type_text_per_frame(" X")
	await h.key(KEY_LEFT, true)
	t.is_true(f.input.has_selection(), "seleção com shift")
	await h.type_text_per_frame("Y")
	t.eq([f.text(), f.input.caret_column], ["Brum Y", 6], "seleção substituída")
	await h.key(KEY_BACKSPACE)
	await h.key(KEY_BACKSPACE)
	t.eq([f.text(), f.input.caret_column], ["Brum", 4], "apagar no fim")
	await h.key(KEY_HOME, true)
	await h.type_text_per_frame("Z")
	t.eq([f.text(), f.input.caret_column], ["Z", 1], "selecionar tudo e substituir")
	await h.key(KEY_HOME)
	await h.key(KEY_DELETE)
	t.eq([f.text(), f.input.caret_column], ["", 0], "delete")
	h.dispose()


func test_accents_and_burst_paste_like(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var f: UiField = await _focused(h)
	var word := "Ação Ñandú Øre 東京"
	await h.type_text_per_frame(word)
	t.eq([f.text(), f.input.caret_column], [word, word.length()], "acentos e outros alfabetos em ordem")
	for i in 3:
		await h.key(KEY_LEFT)
	h.type_text(" colado")  # rajada no mesmo quadro: como colagem/commit de IME
	await h.settle(2)
	t.eq(f.text(), "Ação Ñandú Øre colado 東京", "rajada inserida no cursor")
	t.eq(f.input.caret_column, word.length() - 3 + 7, "cursor depois da rajada, sem ir ao fim nem ao início")
	h.dispose()


func test_max_length_and_static_setters_only_on_change(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var f: UiField = await _focused(h, 7)
	await h.type_text_per_frame("#1A2B3C9")
	t.eq([f.text(), f.input.caret_column], ["#1A2B3C", 7], "limite respeitado sem mover o cursor")
	await h.key(KEY_LEFT)
	await h.key(KEY_LEFT)
	f.set_error("x")
	f.set_error("")
	f.max_length = 7
	f.disabled = false
	f.placeholder = ""
	t.eq(f.input.caret_column, 5, "erro e configuração repetida não movem o cursor")
	h.dispose()


func test_team_creation_name_and_colors(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var screen := Screen.new()
	h.host.add_child(screen)
	var s := F.session()
	screen.setup(s)
	await h.settle(6)
	screen.name_field.input.grab_focus()
	await h.type_text_per_frame("Brum")
	t.eq([screen.name_field.text(), F.state(s)["draft"]["name"]], ["Brum", "Brum"], "nome real digitado letra a letra")
	t.eq(screen.name_field.input.caret_column, 4, "cursor no fim do que foi digitado")
	await h.key(KEY_HOME)
	await h.type_text_per_frame(" ")
	t.eq(screen.name_field.input.caret_column, 1, "erro de espaço inicial não move o cursor")
	t.is_false(screen.name_field.error().is_empty(), "erro visível")
	t.eq(F.state(s)["draft"]["name"], null, "nome inválido fora do rascunho")
	await h.key(KEY_BACKSPACE)
	t.eq([screen.name_field.text(), screen.name_field.error(), F.state(s)["draft"]["name"]], ["Brum", "", "Brum"], "corrigido")
	await h.key(KEY_END)
	await h.type_text_per_frame(" Ação")
	t.eq(F.state(s)["draft"]["name"], "Brum Ação", "acentos no nome real")
	# BUG-COR-02: o campo #RRGGBB é opção avançada, recolhida por padrão.
	screen.color_advanced_button.button.pressed.emit()
	await h.settle(2)
	for key in ["primaryColor", "secondaryColor"]:
		var cf: UiField = screen.color_fields[key]
		cf.input.grab_focus()
		await h.type_text_per_frame("#1A2B3C")
		t.eq([cf.text(), cf.input.caret_column, F.state(s)["draft"][key]], ["#1A2B3C", 7, "#1A2B3C"], "cor %s digitada" % key)
	h.dispose()
