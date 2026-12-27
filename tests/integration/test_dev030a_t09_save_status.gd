extends RefCounted
## DEV-030A T09 — situação do save na moldura: os oito estados e a ordem entre eles, a
## data certa depois de salvar, avançar e carregar, o save convertido e a confirmação de
## saída. M21, M26 e M39.

const App := preload("res://tests/fixtures/time/time_app.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const PL := preload("res://tests/fixtures/saves/pers_lab.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")


static func _seen(a: RefCounted) -> Array:
	var home = a.app.screen
	return [a.app.saves.status(a.app.session)["state"], home.save_status_label.text, home.save_note_label.is_visible_in_tree()]


func test_dates_follow_the_game(t) -> void:
	var a = await App.created()
	t.eq(_seen(a), ["clean", "Salvo em 1 jan", false], "carregado")
	await a.advance()
	t.eq(_seen(a), ["dirty", "Não salvo desde 1 jan", false], "avançou: a data é a do save")
	await a.advance()
	t.eq(_seen(a)[1], "Não salvo desde 1 jan", "outro avanço não muda a data")
	a.app.screen.save_button.activated.emit()
	await a.h.settle(2)
	t.eq(_seen(a), ["clean", "Salvo em 7 jan", false], "salvou")
	t.eq(a.app.saves.status(a.app.session)["savedOn"], {"season": 1, "month": 1, "day": 7}, "savedOn")
	await a.menu()
	await a.load_slot(1)
	t.eq(_seen(a), ["clean", "Salvo em 7 jan", false], "carregou")
	a.close()


## Estados forçados no coordenador, do mais fraco ao mais forte: cada um vence os de antes.
func test_states_and_their_order(t) -> void:
	var a = await App.created()
	var co = a.app.saves
	var s = a.break_step(0)
	var push := func() -> Array:
		a.app.slots.push_save_status()
		return _seen(a)
	co.migrated = true
	t.eq(push.call(), ["migrated", "Convertido, falta salvar", true], "convertido")
	App.D.turn(a.app.session)
	t.eq(push.call(), ["dirty", "Não salvo desde 1 jan", false], "alterado vence convertido")
	var held = co.saved
	co.saved = null
	t.eq(push.call(), ["never", "Ainda não salvo", false], "nunca salvo")
	co.last_error = "io"
	t.eq(push.call(), ["failed", "Falha ao salvar", true], "falha vence nunca salvo")
	co.indeterminate = true
	t.eq(push.call(), ["uncertain", "Save não confirmado", true], "incerto vence falha")
	s.blocked = true
	t.eq(push.call(), ["blocked", "Salvar indisponível agora", true], "bloqueado vence incerto")
	t.is_true(a.app.screen.save_button.disabled, "e não salva")
	co.slot = ""
	t.eq(push.call(), ["unavailable", "Sem armazenamento", true], "sem armazenamento vence todos")
	t.eq(a.app.screen.save_note_label.text, co.status(s)["text"], "a faixa traz o texto completo")
	co.saved = held
	a.close()


## Save antigo de verdade, aberto pela tela.
func test_converted_save(t) -> void:
	var a = await App.open()
	PL.plant(a.root, 1, "a", PL.sample("d22_team"))
	await a.menu()
	await a.load_slot(1)
	t.eq(_seen(a), ["migrated", "Convertido, falta salvar", true], "nunca aparece como Salvo em")
	a.app.request_quit()
	t.eq([a.app.dialog.is_open(), a.fx.quit_calls], [false, 1], "sair não pede confirmação")
	await a.advance()
	t.eq(_seen(a)[0], "dirty", "depois de avançar")
	a.close()
	a = await App.open()
	PL.plant(a.root, 1, "a", PL.sample("d22_team"))
	await a.load_slot(1)
	a.app.screen.save_button.activated.emit()
	await a.h.settle(2)
	t.eq(_seen(a)[0], "clean", "depois de salvar")
	a.close()


func test_quit_confirmation(t) -> void:
	var a = await App.created()
	var ask := func() -> Array:
		a.app.request_quit()
		var d = a.app.dialog
		var out: Array = [d.message_label.text, d.confirm_button.text] if d.is_open() else []
		if d.is_open():
			d.cancel_button.activated.emit()
		return out
	t.eq(ask.call(), [], "salvo e intacto: não pergunta")
	a.fx.quit_calls = 0
	App.D.step(a.app.session, App.D.at(1, 1, 5))
	t.eq(ask.call(), ["O que mudou desde o último save será perdido. Agora: 1 jan. Último save: 1 jan.", "Sair sem salvar"], "no mesmo dia, ainda diz que mudou")
	await a.advance()
	t.eq(ask.call()[0], "O que mudou desde o último save será perdido. Agora: 4 jan. Último save: 1 jan.", "duas datas do jogo")
	a.app.saves.indeterminate = true
	t.eq(ask.call()[0], "O que mudou desde o último save será perdido. Agora: 4 jan. Último save confirmado: 1 jan.", "incerto")
	var real = a.app.session
	var stuck = a.break_step(0)
	stuck.blocked = true
	t.eq([a.app.saves.status(stuck)["state"], ask.call()[0].ends_with("Último save confirmado: 1 jan.")], ["blocked", true], "bloqueada e incerta: a pergunta não esconde a incerteza")
	a.app._ctx.session = real
	a.app.saves.saved = null
	t.eq(ask.call(), ["Não foi possível confirmar o último save.", "Sair sem salvar"], "incerto, sem data")
	a.app.saves.indeterminate = false
	t.eq(ask.call(), ["Esta carreira ainda não foi salva e será perdida.", "Sair sem salvar"], "nunca salva")
	Locale.set_language("en")
	t.eq(ask.call(), ["This career has not been saved yet and will be lost.", "Quit without saving"], "inglês")
	Locale.set_language("pt_BR")
	t.eq(a.fx.quit_calls, 0, "cancelar não sai")
	a.close()
