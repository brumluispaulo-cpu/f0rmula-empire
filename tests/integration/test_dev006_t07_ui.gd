extends RefCounted
## DEV-006 T07 — tela de criação (headless, entrada real pela viewport):
## fluxo completo, voltar/editar sem perder rascunho, limpar com confirmação,
## erro visível, bloqueio da confirmação com motivo, clique duplo, sucesso
## conferido por consulta, prévia simbólica, larguras e texto grande.

const Result := preload("res://core/contracts/result.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const Screen := preload("res://ui/screens/team_creation/team_creation_screen.gd")
const Preview := preload("res://ui/screens/team_creation/identity_preview.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")


func _open(size: Vector2i = Vector2i(1280, 720), profile: int = Tokens.Profile.NORMAL) -> Array:
	var h = Harness.create(size, profile)
	var screen := Screen.new()
	h.host.add_child(screen)
	var s := F.session()
	screen.setup(s)
	await h.settle(6)
	return [h, screen, s]


func _button(screen: Screen, text: String) -> UiButton:
	for b in Harness.find_all(screen, "VBoxContainer"):
		if b is UiButton and b.text == text:
			return b
	return null


func _press(h, b: UiButton) -> void:
	b.activated.emit()
	await h.settle(3)


func test_full_flow_and_success_via_query(t) -> void:
	var o: Array = await _open()
	var h = o[0]
	var screen: Screen = o[1]
	var s = o[2]
	screen.name_field.input.grab_focus()
	h.type_text("Equipe Teste")
	await h.settle(3)
	t.eq(F.state(s)["draft"]["name"], "Equipe Teste", "nome digitado chega ao rascunho por comando")
	await _press(h, _button(screen, "Brasil"))
	screen.color_fields["primaryColor"].input.text = "#112233"
	screen.color_fields["primaryColor"].input.text_changed.emit("#112233")
	screen.color_fields["secondaryColor"].input.text = "#F0F0F0"
	screen.color_fields["secondaryColor"].input.text_changed.emit("#F0F0F0")
	await _press(h, _button(screen, "Órbita"))
	await _press(h, _button(screen, "Faixa"))
	screen.go_to_step(Screen.Step.INVESTOR)
	await h.settle(3)
	var choose := Harness.find_all(screen, "VBoxContainer").filter(func(b): return b is UiButton and b.text == "Escolher")
	t.eq(choose.size(), 5, "cinco investidores na tela")
	await _press(h, choose[2])
	screen.go_to_step(Screen.Step.INFRASTRUCTURE)
	await h.settle(3)
	var add := Harness.find_all(screen, "VBoxContainer").filter(func(b): return b is UiButton and b.text == "Adicionar")
	t.eq(add.size(), 7, "sete centros para adicionar")
	await _press(h, add.filter(func(b): return b.accessible_name.contains("aerodinâmica"))[0])
	t.eq(F.state(s)["draft"]["researchCenterIds"], ["facility:research_aero"], "centro adicionado")
	screen.go_to_step(Screen.Step.SUMMARY)
	await h.settle(3)
	t.is_false(screen.confirm_button.disabled, "confirmação habilitada com tudo escolhido")
	screen.confirm_button.activated.emit()
	await h.settle(3)
	t.is_true(screen.dialog.is_open(), "confirmação explícita em diálogo")
	screen.dialog.confirm_button.activated.emit()
	await h.settle(4)
	var st := F.state(s)
	t.eq(st["phase"], "team_created", "equipe criada (consulta real)")
	t.eq(st["team"]["name"], "Equipe Teste", "nome confirmado")
	t.eq(st["finance"]["cashCents"], 2000000000 - 140000000 - 35000000, "caixa efetivo da Torvian com aero")
	t.is_true(screen.is_created(), "tela mostra a equipe criada")
	var texts := Harness.find_all(screen, "Label").map(func(l): return (l as Label).text)
	t.is_true(texts.has("Equipe Teste"), "nome exibido")
	t.is_true(texts.any(func(x): return x.contains("US$ 18.250.000")), "caixa exibido: %s" % [texts.filter(func(x): return x.contains("US$"))])
	t.is_true(texts.any(func(x): return x.contains("Sede: Brasil")), "sede exibida")
	h.dispose()


func test_back_edit_keeps_draft_and_errors_visible(t) -> void:
	var o: Array = await _open()
	var h = o[0]
	var screen: Screen = o[1]
	var s = o[2]
	F.set_draft(s, {"name": "Mantida", "countryId": "country:br"})
	screen._reload()
	screen.go_to_step(Screen.Step.SUMMARY)
	await h.settle(3)
	t.is_true(screen.confirm_button.disabled, "confirmação bloqueada com pendências")
	t.is_true(screen.confirm_button.reason_text().contains("cor principal") and screen.confirm_button.is_reason_visible(),
			"motivo textual visível: %s" % screen.confirm_button.reason_text())
	screen.go_to_step(Screen.Step.IDENTITY)
	await h.settle(3)
	t.eq(screen.name_field.text(), "Mantida", "voltar não perde o rascunho")
	screen.name_field.input.text = " Mantida"
	screen.name_field.input.text_changed.emit(" Mantida")
	await h.settle(2)
	t.is_true(screen.name_field.error().contains("espaços"), "erro visível no campo: %s" % screen.name_field.error())
	t.eq(F.state(s)["draft"]["name"], null, "nome inválido não fica no rascunho")
	h.dispose()


func test_clear_requires_confirmation(t) -> void:
	var o: Array = await _open()
	var h = o[0]
	var screen: Screen = o[1]
	var s = o[2]
	F.set_draft(s, {"name": "Para limpar"})
	screen._reload()
	await h.settle(2)
	screen.clear_button.activated.emit()
	await h.settle(2)
	t.is_true(screen.dialog.is_open(), "limpar pede confirmação")
	screen.dialog.cancel()
	await h.settle(2)
	t.eq(F.state(s)["draft"]["name"], "Para limpar", "cancelar mantém")
	screen.clear_button.activated.emit()
	await h.settle(2)
	screen.dialog.confirm_button.activated.emit()
	await h.settle(3)
	t.eq(F.state(s)["draft"]["name"], null, "confirmar limpa")
	t.eq(F.state(s)["phase"], "setup_pending", "carreira não é excluída")
	h.dispose()


func test_double_confirmation_executes_once(t) -> void:
	var o: Array = await _open()
	var h = o[0]
	var screen: Screen = o[1]
	var s = o[2]
	F.set_draft(s, F.ready_patch(F.options(s), 0))
	screen._reload()
	screen.go_to_step(Screen.Step.SUMMARY)
	await h.settle(3)
	var seq_before: int = s.last_sequence()
	screen._dialog_action = "confirm"
	screen._on_dialog_confirmed()
	screen._dialog_action = "confirm"
	screen._on_dialog_confirmed()
	screen._confirm_once()
	await h.settle(3)
	t.eq(screen.confirm_requests, 1, "uma única requisição de criação")
	t.eq(s.last_sequence(), seq_before + 1, "um único comando confirmado")
	t.eq(F.state(s)["phase"], "team_created", "criada")
	h.dispose()


func test_preview_and_layouts(t) -> void:
	for spec in [[Vector2i(1600, 720), Tokens.Profile.NORMAL], [Vector2i(960, 540), Tokens.Profile.LARGE], [Vector2i(1280, 720), Tokens.Profile.SMALL]]:
		var o: Array = await _open(spec[0], spec[1])
		var h = o[0]
		var screen: Screen = o[1]
		var s = o[2]
		F.set_draft(s, F.ready_patch(F.options(s), 4))
		screen._reload()
		for step in [Screen.Step.IDENTITY, Screen.Step.INVESTOR, Screen.Step.INFRASTRUCTURE, Screen.Step.SUMMARY]:
			screen.go_to_step(step)
			await h.settle(3)
			var area := Harness.rect(screen.shell)
			for b in Harness.find_all(screen.shell.footer, "Button"):
				t.is_true(Harness.contains(area, Harness.rect(b)), "%s passo %d: rodapé dentro da área" % [spec[0], step])
		var previews := Harness.find_all(screen, "Control").filter(func(c): return c is Preview)
		t.is_true(previews.size() >= 2, "%s: prévia simbólica presente" % spec[0])
		h.dispose()
