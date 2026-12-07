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
const Flaky := preload("res://tests/fixtures/career/flaky_session.gd")
const H := preload("res://core/application/career/career_handlers.gd")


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


## C03: tela sobre a sessão instável (consultas que falham sob comando).
func _open_flaky(prepare: Callable = Callable()) -> Array:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var inner := F.session()
	if prepare.is_valid():
		prepare.call(inner)
	var flaky := Flaky.new(inner)
	var screen := Screen.new()
	h.host.add_child(screen)
	screen.setup(flaky)
	await h.settle(6)
	return [h, screen, inner, flaky]


func _badge_text(screen: Screen) -> String:
	return screen.error_badge.text if screen.error_badge.visible else ""


## C03: comando de criação aceito, consulta seguinte falha. Sem sucesso falso,
## sem estado antigo, sem nova constituição por retry; recuperável.
func test_c03_confirm_accepted_refresh_fails_then_recovers(t) -> void:
	var o: Array = await _open_flaky(func(s) -> void: F.set_draft(s, F.ready_patch(F.options(s), 0)))
	var h = o[0]
	var screen: Screen = o[1]
	var inner = o[2]
	var flaky = o[3]
	var emitted: Array = []
	screen.team_created.connect(func(st: Dictionary) -> void: emitted.append(st))
	screen.go_to_step(Screen.Step.SUMMARY)
	await h.settle(3)
	flaky.fail_queries_after = H.CMD_CONFIRM_CREATION
	screen.confirm_button.activated.emit()
	await h.settle(2)
	screen.dialog.confirm_button.activated.emit()
	await h.settle(3)
	t.eq(F.state(inner)["phase"], "team_created", "comando aceito pela sessão")
	t.eq(emitted.size(), 0, "sem team_created enquanto a leitura falha")
	t.is_false(screen.is_created(), "tela não finge estado criado com dado antigo")
	t.is_true(screen.refresh_failed, "falha de atualização separada do sucesso do comando")
	t.is_true(screen.retry_button.visible, "Tentar novamente visível")
	t.is_true(_badge_text(screen).contains("atualizar"), "motivo visível: %s" % _badge_text(screen))
	t.is_true(screen.confirm_button == null or screen.confirm_button.disabled, "confirmação bloqueada")
	if screen.confirm_button != null:
		screen.confirm_button.activated.emit()
	await h.settle(2)
	t.is_false(screen.dialog.is_open(), "nenhum novo diálogo de criação")
	screen._dialog_action = "confirm"
	screen._on_dialog_confirmed()
	screen._confirm_once()
	screen.retry_button.activated.emit()
	await h.settle(3)
	t.eq(flaky.executed.get(H.CMD_CONFIRM_CREATION), 1, "retry e reentradas não repetem a constituição")
	t.eq(screen.confirm_requests, 1, "uma única requisição de criação")
	t.eq(emitted.size(), 0, "retry com falha persistente: ainda sem sucesso")
	flaky.heal()
	screen.retry_button.activated.emit()
	await h.settle(3)
	t.is_true(screen.is_created(), "recuperada: tela mostra a equipe criada")
	t.is_false(screen.retry_button.visible, "retry some após recuperar")
	t.is_false(screen.error_badge.visible, "aviso de atualização some")
	t.eq(emitted.size(), 1, "team_created emitido uma vez, após leitura confirmada")
	t.eq(emitted[0] if emitted.size() > 0 else null, F.state(inner), "sinal com o estado recém-lido")
	screen.retry_button.activated.emit()
	await h.settle(2)
	t.eq(emitted.size(), 1, "sem emissão repetida")
	t.eq(flaky.executed.get(H.CMD_CONFIRM_CREATION), 1, "ainda um único comando de criação")
	h.dispose()


## C03: leitura que não reflete o comando aceito (estado antigo) não vira sucesso.
func test_c03_stale_read_after_confirm_is_not_success(t) -> void:
	var o: Array = await _open_flaky(func(s) -> void: F.set_draft(s, F.ready_patch(F.options(s), 1)))
	var h = o[0]
	var screen: Screen = o[1]
	var inner = o[2]
	var flaky = o[3]
	var emitted: Array = []
	screen.team_created.connect(func(st: Dictionary) -> void: emitted.append(st))
	flaky.stale_state = F.state(inner)
	screen.go_to_step(Screen.Step.SUMMARY)
	await h.settle(3)
	screen._dialog_action = "confirm"
	screen._on_dialog_confirmed()
	await h.settle(3)
	t.eq(F.state(inner)["phase"], "team_created", "comando aceito")
	t.eq(emitted.size(), 0, "estado antigo não emite sucesso")
	t.is_true(screen.refresh_failed and screen.retry_button.visible, "inconsistência tratada como falha de atualização")
	flaky.heal()
	screen.retry_button.activated.emit()
	await h.settle(3)
	t.eq(emitted.size(), 1, "sucesso após leitura coerente")
	t.eq(flaky.executed.get(H.CMD_CONFIRM_CREATION), 1, "um único comando")
	h.dispose()


## C03: patch aceito com consulta seguinte falhando — sem acesso a .value de
## falha, sem erro de script, tela recuperável e sem dado parcial.
func test_c03_patch_accepted_refresh_fails(t) -> void:
	var o: Array = await _open_flaky()
	var h = o[0]
	var screen: Screen = o[1]
	var inner = o[2]
	var flaky = o[3]
	for failing in [H.QRY_GET_CREATION_QUOTE, H.QRY_GET_STATE]:
		flaky.failing_queries = [failing] as Array[String]
		var country := "Brasil" if failing == H.QRY_GET_CREATION_QUOTE else "Argentina"
		var b := _button(screen, country)
		t.is_true(b != null, "botão %s" % country)
		if b == null:
			continue
		await _press(h, b)
		t.eq(F.state(inner)["draft"]["countryId"], "country:%s" % ("br" if failing == H.QRY_GET_CREATION_QUOTE else "ar"),
				"comando aplicado (%s falhando)" % failing)
		t.is_true(screen.refresh_failed and screen.retry_button.visible, "falha de atualização visível (%s)" % failing)
		t.is_true(_badge_text(screen).contains("atualizar"), "motivo (%s)" % failing)
		flaky.heal()
		screen.retry_button.activated.emit()
		await h.settle(3)
		t.is_false(screen.refresh_failed, "recuperada (%s)" % failing)
		t.eq(screen.draft()["countryId"], F.state(inner)["draft"]["countryId"], "tela relida da sessão (%s)" % failing)
	h.dispose()


## C03: falha já na abertura (opções) — retry recupera sem dado inventado.
func test_c03_setup_refresh_failure_recoverable(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var flaky := Flaky.new(F.session())
	flaky.failing_queries = [H.QRY_GET_CREATION_OPTIONS] as Array[String]
	var screen := Screen.new()
	h.host.add_child(screen)
	screen.setup(flaky)
	await h.settle(4)
	t.is_true(screen.refresh_failed and screen.retry_button.visible, "falha de abertura recuperável")
	t.is_true(screen.options.is_empty(), "sem opções inventadas")
	flaky.heal()
	screen.retry_button.activated.emit()
	await h.settle(4)
	t.is_false(screen.refresh_failed, "recuperada")
	t.is_true(_button(screen, "Brasil") != null, "identidade renderizada com opções reais")
	h.dispose()


## C03 residual (rodada 2): tentativas reais de navegar, editar, limpar e
## confirmar com a tela bloqueada.
func _try_everything(h, screen: Screen) -> void:
	screen.next_button.activated.emit()
	screen.rail.item_selected.emit("summary")
	for st in [Screen.Step.INVESTOR, Screen.Step.INFRASTRUCTURE, Screen.Step.SUMMARY]:
		screen.go_to_step(st)
	screen._toggle_center("facility:research_chassis")
	screen._apply({"name": "Nova"})
	screen.clear_button.activated.emit()
	screen._dialog_action = "clear"
	screen._on_dialog_confirmed()
	screen._dialog_action = "confirm"
	screen._on_dialog_confirmed()
	screen._confirm_once()
	await h.settle(3)


func _assert_blocked(t, screen: Screen, label: String) -> void:
	t.is_true(screen.refresh_failed and screen.retry_button.visible and not screen.retry_button.disabled,
			"%s: só Tentar novamente ativo" % label)
	t.is_true(screen.next_button.disabled and screen.back_button.disabled and screen.clear_button.disabled,
			"%s: navegação e limpeza bloqueadas" % label)
	t.is_true(screen.rail.items().all(func(i): return i.disabled), "%s: trilho bloqueado" % label)
	t.eq(screen.step_box.get_child_count(), 0, "%s: nenhum controle sobre dados desatualizados" % label)
	t.is_false(screen.dialog.is_open(), "%s: nenhum diálogo aberto" % label)


func test_c03_initial_failure_each_query_blocks_until_retry(t) -> void:
	var research := ["facility:research_aero", "facility:research_power"]
	for failing in [H.QRY_GET_STATE, H.QRY_GET_CREATION_OPTIONS, H.QRY_GET_CREATION_QUOTE]:
		var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
		var inner := F.session()
		F.set_draft(inner, F.ready_patch(F.options(inner), 0, research))
		var before := F.state(inner)
		var flaky := Flaky.new(inner)
		flaky.failing_queries = [failing] as Array[String]
		var screen := Screen.new()
		h.host.add_child(screen)
		screen.setup(flaky)
		await h.settle(4)
		_assert_blocked(t, screen, failing)
		await _try_everything(h, screen)
		_assert_blocked(t, screen, failing + " após tentativas")
		t.eq(screen.step, Screen.Step.IDENTITY, "%s: passo inalterado" % failing)
		t.eq(flaky.executed, {}, "%s: nenhum comando enviado" % failing)
		t.eq(F.state(inner), before, "%s: rascunho intacto (seleção preservada)" % failing)
		flaky.heal()
		screen.retry_button.activated.emit()
		await h.settle(3)
		t.is_true(screen.data_ready() and not screen.retry_button.visible, "%s: recuperada" % failing)
		screen.next_button.activated.emit()
		await h.settle(2)
		t.eq(screen.step, Screen.Step.INVESTOR, "%s: navegação reabilitada" % failing)
		screen.go_to_step(Screen.Step.SUMMARY)
		await h.settle(2)
		t.is_false(screen.confirm_button.disabled, "%s: confirmação reabilitada após releitura completa" % failing)
		h.dispose()


## Depois de patch aceito com releitura falha, o estado local fica antigo:
## editar centros a partir dele não pode sobrescrever a seleção confirmada.
func test_c03_stale_selection_not_overwritten(t) -> void:
	var o: Array = await _open_flaky(func(s) -> void: F.set_draft(s, F.ready_patch(F.options(s), 0, ["facility:research_aero"])))
	var h = o[0]
	var screen: Screen = o[1]
	var inner = o[2]
	var flaky = o[3]
	screen.go_to_step(Screen.Step.INFRASTRUCTURE)
	await h.settle(3)
	flaky.failing_queries = [H.QRY_GET_CREATION_QUOTE] as Array[String]
	var add := Harness.find_all(screen, "VBoxContainer").filter(func(b): return b is UiButton and b.text == "Adicionar" and b.accessible_name.contains("potência"))
	t.eq(add.size(), 1, "botão do centro de unidade de potência")
	await _press(h, add[0])
	var confirmed: Array = ["facility:research_aero", "facility:research_power"]
	t.eq(F.state(inner)["draft"]["researchCenterIds"], confirmed, "patch aceito pela sessão")
	_assert_blocked(t, screen, "após patch")
	await _try_everything(h, screen)
	t.eq(F.state(inner)["draft"]["researchCenterIds"], confirmed, "seleção confirmada não foi sobrescrita")
	t.eq(flaky.executed.get(H.CMD_SET_DRAFT), 1, "nenhum comando adicional")
	t.eq(flaky.executed.get(H.CMD_CONFIRM_CREATION), null, "nenhuma criação")
	flaky.heal()
	screen.retry_button.activated.emit()
	await h.settle(3)
	t.eq(screen.draft()["researchCenterIds"], confirmed, "tela relida com a seleção real")
	t.eq(screen.step, Screen.Step.INFRASTRUCTURE, "volta ao passo em que estava")
	h.dispose()


## Diálogo de confirmação aberto quando a falha ocorre: fecha e não executa;
## após o retry a confirmação funciona uma única vez.
func test_c03_open_dialog_then_failure_then_retry(t) -> void:
	var o: Array = await _open_flaky(func(s) -> void: F.set_draft(s, F.ready_patch(F.options(s), 2)))
	var h = o[0]
	var screen: Screen = o[1]
	var inner = o[2]
	var flaky = o[3]
	screen.go_to_step(Screen.Step.SUMMARY)
	await h.settle(3)
	screen.confirm_button.activated.emit()
	await h.settle(2)
	t.is_true(screen.dialog.is_open(), "diálogo aberto")
	flaky.failing_queries = [H.QRY_GET_STATE] as Array[String]
	screen._reload()
	await h.settle(2)
	_assert_blocked(t, screen, "falha com diálogo aberto")
	screen.dialog.confirm_button.activated.emit()
	await _try_everything(h, screen)
	t.eq(F.state(inner)["phase"], "setup_pending", "confirmação atrasada não executada")
	t.eq(screen.confirm_requests, 0, "nenhuma requisição de criação")
	flaky.heal()
	screen.retry_button.activated.emit()
	await h.settle(3)
	screen.confirm_button.activated.emit()
	await h.settle(2)
	screen.dialog.confirm_button.activated.emit()
	await h.settle(3)
	t.is_true(screen.is_created(), "criada após recuperar")
	t.eq(flaky.executed.get(H.CMD_CONFIRM_CREATION), 1, "um único comando de criação")
	h.dispose()
