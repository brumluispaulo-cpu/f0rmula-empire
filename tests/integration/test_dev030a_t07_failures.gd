extends RefCounted
## DEV-030A T07 — falha num passo e na releitura: o que foi confirmado aparece, e nada
## antigo fica como atual. M25.

const App := preload("res://tests/fixtures/time/time_app.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Text := preload("res://ui/screens/app_text.gd")


func test_failed_step_keeps_the_progress(t) -> void:
	var a = await App.created()
	var s = a.break_step(0)
	await a.advance()
	var per_turn: int = s.steps
	s.steps = 0
	s.break_at = per_turn + 2
	var r: Dictionary = await a.advance("month")
	var at: Dictionary = a.now()["instant"]
	t.eq([r["stoppedBy"], r["from"], r["to"]], ["error", D.at(1, 4), at], "parou por erro, até onde foi")
	t.is_true(at != D.at(1, 4), "o progresso ficou")
	var text: String = a.text()
	for expected in ["O avanço parou em %d jan por um problema. O que aconteceu até aqui foi mantido." % at["day"], "De 4 jan a %d jan" % at["day"]]:
		t.is_true(text.contains(expected), "na tela: %s" % expected)
	t.is_true(text.contains("%d jan · temporada 1" % at["day"]), "cabeçalho na data confirmada")
	a.close()


## A releitura falha depois do último passo: nem Painel nem data antiga.
func test_failed_reading_after_the_advance(t) -> void:
	for query in ["career:get_state", "calendar:now", "career:get_overview", "economy:balance", "economy:obligations", "commercial:offers", "people:staff"]:
		var a = await App.created()
		var s = a.break_step(0)
		await a.hold("turn", 1)
		s = a.app.session
		s.failing_queries = [query] as Array[String]
		await a.resume()
		var home = a.app.screen
		t.eq([home.refresh_failed, home.panel.is_visible_in_tree(), home.error_badge.is_visible_in_tree()], [true, false, true], "%s: erro na faixa" % query)
		t.eq([home.header.date_label.text, home.header.cash_label.text, home.title_label.text], ["", "", Text.t("app.name")], "%s: nenhum dado antigo no cabeçalho" % query)
		t.eq([home.turn_button.disabled, home.month_button.disabled, home.save_button.disabled, home.menu_button.disabled], [true, true, true, false], "%s: só o menu" % query)
		t.is_true(home.retry_button.button.has_focus(), "%s: foco em tentar novamente" % query)
		s.heal()
		home.retry_button.activated.emit()
		await a.h.settle(2)
		t.eq([a.now()["instant"], home.refresh_failed, home.turn_button.disabled, home.save_button.disabled], [D.at(1, 4), false, false, false], "%s: recuperado" % query)
		t.is_true(a.text().contains("4 jan · temporada 1"), "%s: data confirmada" % query)
		a.close()


## Se só o resumo não pôde ser lido, a parada ainda aparece.
func test_missing_summary(t) -> void:
	var a = await App.created()
	await a.hold("turn", 1)
	a.app.session.failing_queries = ["market:offers"] as Array[String]
	a.app.time._resumed.connect(func() -> void: pass)
	await a.resume()
	var r: Dictionary = a.app._ctx.last_advance
	t.eq([r["summary"], r["to"]], [null, D.at(1, 4)], "sem resumo, com o fim")
	a.app.session.heal()
	a.app.screen.retry_button.activated.emit()
	await a.h.settle(2)
	t.is_true(a.text().contains("De 1 jan a 4 jan"), "o período aparece")
	a.close()
