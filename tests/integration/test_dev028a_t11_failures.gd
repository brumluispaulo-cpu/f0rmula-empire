extends RefCounted
## DEV-028A T11 — falha em cada consulta: nenhum dado antigo à vista, com "Tentar
## novamente"; e a carreira encerrada.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const P := Lab.P
const FAILED := "A tela não conseguiu ler os dados da carreira."


static func _staffed() -> RefCounted:
	var s := Lab.rich()
	P.hire(s, P.MECHANIC)
	P.propose(s, P.COMMERCIAL)
	return s


## Falha ao abrir um lugar por dentro do painel: erro no painel, e volta com a nova tentativa.
func test_failure_inside(t) -> void:
	var s := _staffed()
	var hired: String = P.people(s)["contracts"][0]["personId"]
	var free: String = P.available(s, P.MECHANIC)[0]["personId"]
	var lab = await Lab.open(s)
	for case: Array in [["people", "", ["people:payroll", "people:capacity", "people:staff", "economy:delinquency", "calendar:now", "people:history"]],
			["people", hired, ["people:staff", "people:history", "people:terminate_quote"]],
			["market", "", ["market:list", "people:capacity", "market:offers", "economy:delinquency", "calendar:now", "people:identify"]],
			["market", free, ["market:list", "market:quote", "people:history"]]]:
		await lab.go(case[0])
		for type: String in case[2]:
			var label := "%s %s: %s" % [case[0], case[1], type]
			lab.spy.failing_queries = [type] as Array[String]
			lab.panel().open_item(case[1])
			await lab.settle()
			t.eq([lab.panel().data, lab.panel().get_child_count(), lab.node("ReadError") != null], [{}, 1, true], "%s: só o erro" % label)
			t.is_false(lab.text().contains("US$"), "%s: nenhum valor antigo" % label)
			lab.spy.heal()
			(lab.node("ReadError") as Variant).action_requested.emit()
			await lab.settle()
			t.is_true(not lab.panel().data.is_empty() and lab.text().contains("US$"), "%s: volta" % label)
			t.is_true(lab.panel().is_ancestor_of(lab.h.viewport.gui_get_focus_owner()), "%s: com o foco no conteúdo" % label)
			if not case[1].is_empty():
				t.eq(lab.panel().person_id, case[1], "%s: na mesma pessoa" % label)
	lab.close()


## Falha quando a moldura relê: ela esconde o painel e oferece a nova tentativa.
func test_failure_in_the_frame(t) -> void:
	var lab = await Lab.open(_staffed())
	for case: Array in [["people", "people:payroll"], ["market", "market:list"]]:
		await lab.go(case[0])
		lab.spy.failing_queries = [case[1]] as Array[String]
		lab.home.reload()
		await lab.settle()
		t.eq([lab.home.refresh_failed, lab.panel().is_visible_in_tree(), lab.panel().data], [true, false, {}], case[0])
		lab.spy.heal()
		lab.home.retry_button.activated.emit()
		await lab.settle()
		t.is_true(not lab.home.refresh_failed and lab.panel().is_visible_in_tree() and lab.text().contains("US$"), "%s: volta" % case[0])
	lab.close()


## A cotação falha no meio da escolha: some o que estava na tela, e nada é enviado.
func test_failure_while_quoting(t) -> void:
	var s := _staffed()
	var lab = await Lab.open(s)
	await lab.go("market", P.available(s, P.MECHANIC)[0]["personId"])
	lab.spy.failing_queries = ["market:quote"] as Array[String]
	lab.panel().form.seasons.more_button.pressed.emit()
	await lab.settle()
	t.eq([lab.panel().form, lab.node("ReadError") != null, lab.text().contains(FAILED)], [null, true, true], "ao mudar a duração")
	lab.spy.heal()
	lab.panel().reload()
	lab.spy.failing_queries = ["market:quote"] as Array[String]
	lab.panel().form._on_send()
	await lab.settle()
	t.eq([lab.panel().form, lab.spy.count("market:offer")], [null, 0], "ao enviar")
	lab.close()


func test_career_ended(t) -> void:
	var s := Lab.ended()
	t.is_true(P.ask(s, "economy:delinquency").value["endedAt"] != null, "encerrada")
	var lab = await Lab.open(s)
	var reason := "A carreira terminou. Você ainda pode consultar e salvar."
	await lab.go("people")
	t.is_true(lab.text().contains(reason) and not lab.panel().lists.is_empty(), "quadro com aviso e dados")
	await lab.go("people", P.people(s)["contracts"][0]["personId"])
	var button = lab.panel().detail.terminate_button
	t.eq([button.disabled, button.disabled_reason], [true, reason], "rescindir bloqueado")
	await lab.go("market")
	t.is_true(lab.text().contains(reason), "funções com aviso")
	await lab.go("market", P.available(s, P.MECHANIC)[0]["personId"])
	var form = lab.panel().form
	t.eq([form.send_button.disabled, form.situation.text], [true, reason], "proposta bloqueada")
	form._on_send()
	t.eq(lab.spy.count("market:offer"), 0, "nada enviado")
	lab.close()


## Em crise, a proposta continua permitida (E8); em 31/12, os avisos dizem o fim.
func test_crisis_and_season_end(t) -> void:
	var lab = await Lab.open(Lab.rich())
	lab.spy.replace["economy:delinquency"] = func(v: Dictionary) -> Dictionary: return v.merged({"stage": "crisis"}, true)
	await lab.go("market", P.available(lab.spy, P.MECHANIC)[0]["personId"])
	t.is_false(lab.panel().form.send_button.disabled, "crise não bloqueia")
	lab.close()
	var s := Lab.rich()
	Lab.C.go_to(s, Lab.D.at(12, 31, 23))
	lab = await Lab.open(s)
	for area in ["people", "market"]:
		await lab.go(area)
		t.is_true(lab.text().contains("Esta versão termina em 31 de dezembro"), area)
	lab.close()
