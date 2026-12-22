extends RefCounted
## BUG-COR-01 + UX-COR-01 (0.1.1) — teste físico do APK 0.1.0 (#117): a cor
## digitada não chegava ao rascunho e "Criar equipe" seguia bloqueado.
## Causas reproduzidas aqui, com a tela real e eventos de tecla reais:
##   (1) o domínio só aceita #RRGGBB maiúsculo, e o teclado do celular digita
##       minúsculas (e o criador digitou "FF0000" sem #): o valor era recusado;
##   (2) texto presente no LineEdit sem `text_changed` (composição do teclado
##       ainda não confirmada) se perdia ao sair do campo ou ao trocar de passo.
## Correção: normalizar antes de validar (acrescentar #, maiúsculas, sem
## espaços), gravar também ao sair do campo, no Enter/Concluir e antes de
## navegar ou confirmar; teclado sem sugestões; exemplo distinto de valor.
## O formato gravado continua #RRGGBB (save inalterado).

const Harness := preload("res://tests/support/ui_harness.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const UiField := preload("res://ui/components/ui_field.gd")
const Screen := preload("res://ui/screens/team_creation/team_creation_screen.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Text := preload("res://ui/screens/team_creation/team_creation_text.gd")


func _open(h) -> Array:
	var screen := Screen.new()
	h.host.add_child(screen)
	var s := F.session()
	screen.setup(s)
	await h.settle(6)
	# BUG-COR-02: o campo #RRGGBB é opção avançada, recolhida por padrão.
	screen.color_advanced_button.button.pressed.emit()
	await h.settle(2)
	return [screen, s]


func test_normalize_color_pure(t) -> void:
	var cases := [
		["#1A2B3C", "#1A2B3C"], ["#1a2b3c", "#1A2B3C"], ["FF0000", "#FF0000"], ["ff0000", "#FF0000"],
		[" #ff0000 ", "#FF0000"], ["ff 00 00", "#FF0000"], ["\t#aBc123\n", "#ABC123"],
		["", ""], ["   ", ""], ["#", "#"], ["#12", "#12"], ["##ff0000", "##FF0000"], ["xyz", "#XYZ"],
	]
	for c in cases:
		t.eq(Screen.normalize_color(c[0]), c[1], "normalizar %s" % JSON.stringify(c[0]))


func test_lowercase_and_missing_hash_typed_reach_draft(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var o: Array = await _open(h)
	var screen = o[0]
	var s = o[1]
	for c in [["primaryColor", "#1a2b3c", "#1A2B3C"], ["secondaryColor", "ff0000", "#FF0000"]]:
		var cf: UiField = screen.color_fields[c[0]]
		cf.input.grab_focus()
		await h.type_text_per_frame(c[1])
		t.eq(F.state(s)["draft"][c[0]], c[2], "%s: '%s' digitado chega ao rascunho como %s" % [c[0], c[1], c[2]])
		t.eq(cf.error(), "", "%s: sem erro depois de completo" % c[0])
		t.eq([cf.text(), cf.input.caret_column], [c[1], c[1].length()], "%s: texto e cursor intactos durante a digitação" % c[0])
		cf.input.release_focus()
		await h.settle(2)
		t.eq(cf.text(), c[2], "%s: ao sair, o campo mostra o valor gravado canônico" % c[0])
	h.dispose()


func test_spaces_are_removed(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var o: Array = await _open(h)
	var screen = o[0]
	var s = o[1]
	var cf: UiField = screen.color_fields["primaryColor"]
	cf.input.grab_focus()
	await h.type_text_per_frame(" #00ff7f")
	t.eq(F.state(s)["draft"]["primaryColor"], "#00FF7F", "espaço inicial e minúsculas corrigidos")
	h.dispose()


## Composição do teclado: o texto está no LineEdit, mas `text_changed` não
## chegou. Atribuir `LineEdit.text` não emite o sinal, como na composição.
func test_uncommitted_text_saved_on_focus_exit(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var o: Array = await _open(h)
	var screen = o[0]
	var s = o[1]
	var cf: UiField = screen.color_fields["primaryColor"]
	cf.input.grab_focus()
	await h.settle(1)
	cf.input.text = "#a0b0c0"
	await h.settle(1)
	t.eq(F.state(s)["draft"]["primaryColor"], null, "sem text_changed, nada gravado ainda (cenário reproduzido)")
	cf.input.release_focus()
	await h.settle(2)
	t.eq(F.state(s)["draft"]["primaryColor"], "#A0B0C0", "gravado ao sair do campo")
	h.dispose()


func test_uncommitted_text_saved_on_submit(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var o: Array = await _open(h)
	var screen = o[0]
	var s = o[1]
	var cf: UiField = screen.color_fields["secondaryColor"]
	cf.input.grab_focus()
	await h.settle(1)
	cf.input.text = "0a0b0c"
	await h.key(KEY_ENTER)
	await h.settle(2)
	t.eq(F.state(s)["draft"]["secondaryColor"], "#0A0B0C", "gravado no Enter/Concluir do teclado")
	h.dispose()


## Sem sair do campo: "Avançar" troca de passo e reconstrói a tela; o valor
## pendente precisa ir para o rascunho antes.
func test_uncommitted_text_saved_before_step_change_and_confirm_enabled(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var o: Array = await _open(h)
	var screen = o[0]
	var s = o[1]
	screen.name_field.input.grab_focus()
	await h.type_text_per_frame("Equipe Cor")
	for key in ["primaryColor", "secondaryColor"]:
		screen.color_fields[key].input.text = "#112233" if key == "primaryColor" else "f0f0f0"
	screen.go_to_step(screen.Step.SUMMARY)
	await h.settle(3)
	var d: Dictionary = F.state(s)["draft"]
	t.eq([d["primaryColor"], d["secondaryColor"]], ["#112233", "#F0F0F0"], "cores pendentes gravadas antes de trocar de passo")
	var pending: String = screen._blocking_reason()
	t.is_false(pending.contains(Text.t("field.primaryColor")), "cor principal fora da lista 'Falta escolher'")
	t.is_false(pending.contains(Text.t("field.secondaryColor")), "cor secundária fora da lista 'Falta escolher'")
	h.dispose()


func test_invalid_stays_out_and_save_format_unchanged(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var o: Array = await _open(h)
	var screen = o[0]
	var s = o[1]
	var cf: UiField = screen.color_fields["primaryColor"]
	cf.input.grab_focus()
	await h.type_text_per_frame("#12345g")
	t.eq(F.state(s)["draft"]["primaryColor"], null, "valor inválido fora do rascunho")
	t.is_false(cf.error().is_empty(), "erro visível")
	cf.input.release_focus()
	await h.settle(2)
	t.eq(cf.text(), "#12345G", "ao sair, o campo mostra a entrada normalizada, ainda inválida")
	t.eq(F.state(s)["draft"]["primaryColor"], null, "continua fora do rascunho")
	t.is_false(cf.error().is_empty(), "erro continua visível")
	h.dispose()


func test_keyboard_without_suggestions_and_distinct_placeholder(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var o: Array = await _open(h)
	var screen = o[0]
	for key in ["primaryColor", "secondaryColor"]:
		var cf: UiField = screen.color_fields[key]
		t.eq(cf.input.virtual_keyboard_type, LineEdit.KEYBOARD_TYPE_PASSWORD,
				"%s: tipo de teclado sem sugestões (única opção do Godot 4.7.2 que as desliga no Android)" % key)
		t.is_false(cf.input.secret, "%s: texto visível (não é campo secreto)" % key)
		t.eq(cf.input.placeholder_text, Text.t("team_creation.color_placeholder"), "%s: exemplo localizado" % key)
		t.is_false(Screen.normalize_color(cf.input.placeholder_text).length() == 7
				and Screen.normalize_color(cf.input.placeholder_text).begins_with("#"),
				"%s: o exemplo não é um valor #RRGGBB válido" % key)
		# BUG-COR-02 B1: sem limite bruto; a entrada inteira é normalizada antes de medir.
		t.eq([cf.max_length, cf.input.max_length], [0, 0], "%s: sem corte antes da normalização (admite espaços)" % key)
	t.eq(screen.name_field.input.virtual_keyboard_type, LineEdit.KEYBOARD_TYPE_DEFAULT, "nome mantém o teclado padrão")
	h.dispose()


func test_ui_field_committed_signal(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var f := UiField.new()
	f.label_text = "Campo"
	h.host.add_child(f)
	var got: Array = []
	f.committed.connect(func(x: String) -> void: got.append(x))
	await h.settle(2)
	f.input.grab_focus()
	await h.settle(1)
	f.input.text = "abc"
	f.input.release_focus()
	await h.settle(1)
	f.input.grab_focus()
	await h.settle(1)
	await h.key(KEY_ENTER)
	f.commit()
	t.eq(got, ["abc", "abc", "abc"], "committed ao sair, no Enter e por chamada explícita")
	h.dispose()
