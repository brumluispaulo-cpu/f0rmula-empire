extends RefCounted
## DEV-030A T10 — alerta, crise, 31/12 e carreira encerrada: aviso fixo, avanço
## bloqueado com motivo, consulta e save livres; na sessão e depois de restaurar. M22 e
## M23.

const App := preload("res://tests/fixtures/time/time_app.gd")
const L := preload("res://tests/fixtures/time/advance_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const SeasonNotice := preload("res://core/application/time/season_notice.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Router := preload("res://ui/navigation/app_router.gd")

const SEASON_OVER := "Esta versão termina em 31 de dezembro. Você ainda pode consultar e salvar."


## Mostra `s` no Início do aplicativo, como a carreira aberta.
static func _show(a: RefCounted, s: RefCounted) -> Control:
	if a.app.current_route_id() == "manager_home":
		await a.menu()
	a.app._ctx.swap_session(s, "career:lab")
	a.app.saves.bind_new("slot:2")
	a.app.navigate(Router.Route.MANAGER_HOME)
	await a.h.settle(3)
	return a.app.screen


static func _notices(home: Control) -> Array:
	return home.panel.get_children().filter(func(c: Node) -> bool: return c is App.UiBadge).map(func(b) -> String: return b.text)


func _check(t, home: Control, notices: Array, advances: bool, label: String) -> void:
	t.eq(_notices(home), notices, "%s: aviso" % label)
	t.eq([home.turn_button.disabled, home.month_button.disabled, home.save_button.disabled], [not advances, not advances, false], "%s: avançar e salvar" % label)
	t.eq(home.turn_button.button.accessibility_description.is_empty(), advances, "%s: motivo do bloqueio" % label)
	home.open_area("start", "notifications")
	t.is_true(home.panel.is_visible_in_tree() and home.panel.get_child_count() > 0, "%s: consulta livre" % label)
	home.open_area("start", "panel")


func test_debt_from_alert_to_the_end(t) -> void:
	var a = await App.created()
	var s := L.broke()
	for stage: Array in [
		[D.at(3, 10), true, "Há conta vencida há 9 dias. Sem pagamento, a crise financeira começa em 81 dias."],
		[D.at(6, 9), true, Text.t("economy.stage.crisis") + " Sem pagamento, a insolvência chega em 20 dias."],
		[D.at(6, 29), false, "A equipe não pagou as dívidas a tempo e a carreira terminou em 29 jun. A conta que venceu primeiro: %s, US$ 1.000.000.000, em 1 mar. Você ainda pode consultar e salvar." % Text.t("economy.ledger.salary_other")],
	]:
		L.go(s, stage[0])
		var restored := Composition.restore(s.capture_snapshot().value, P.registry())
		t.ok(restored, "restaura")
		for one: RefCounted in [s, restored.value]:
			var home := await _show(a, one)
			_check(t, home, [stage[2]], stage[1], "%s, %s" % [stage[0], "na sessão" if one == s else "restaurada"])
	var ended: String = _notices(a.app.screen)[0]
	# Encerrada em 31/12: só o aviso da carreira.
	var panel = a.app.screen.panel
	panel.data["notices"]["now"] = D.at(12, 31, 23)
	panel._render()
	t.eq(_notices(a.app.screen), [ended], "em 31/12 vale o de carreira encerrada")
	a.close()


func test_season_end(t) -> void:
	var a = await App.created()
	C.go_to(a.app.session, D.at(12, 31, 22))
	a.app.screen.reload()
	_check(t, a.app.screen, [], true, "uma hora antes")
	var r: Dictionary = await a.advance("month")
	t.eq([r["stoppedBy"], r["to"]], ["season_end", D.at(12, 31, 23)], "último avanço")
	_check(t, a.app.screen, [SEASON_OVER], false, "31/12, 23h")
	a.app.screen.save_button.activated.emit()
	await a.h.settle(2)
	t.eq(a.app.screen.save_status_label.text, "Salvo em 31 dez", "salvar continua livre")
	await a.menu()
	await a.load_slot(1)
	_check(t, a.app.screen, [SEASON_OVER], false, "depois de carregar")
	a.app.time.advance("turn")
	await a.finish()
	t.eq(a.now()["instant"], D.at(12, 31, 23), "pedido por fora do botão: nada avança")
	a.close()


func test_season_notice(t) -> void:
	var now := D.at(3, 1)
	t.eq([SeasonNotice.passes_end(D.at(12, 31, 22), now), SeasonNotice.passes_end(D.at(12, 31, 23), now), SeasonNotice.passes_end(D.at(1, 1, 0, 2), now)],
			[false, false, true], "antes, em e depois de 31/12, 23h")
	t.eq([SeasonNotice.is_over(D.at(12, 31, 22)), SeasonNotice.is_over(D.at(12, 31, 23))], [false, true], "fim da versão")
