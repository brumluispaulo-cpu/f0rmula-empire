extends RefCounted
## DEV-028C T13 — falha em cada consulta, carreira encerrada e save antigo (§4.9, A12).

const Y := preload("res://tests/fixtures/ui/youth_lab.gd")
const A := Y.A
const D := Y.D
const P := Y.P
const ENDED := "A carreira terminou. Você ainda pode consultar e salvar."


## Falha a consulta, relê, confere só o erro, conserta e tenta de novo, no mesmo lugar.
func _fail(t, lab, type: String, label: String) -> void:
	var view = Y.academy(lab)
	var place := [view.section, view.person_id, view.step]
	lab.spy.failing_queries = [type] as Array[String]
	lab.panel().reload()
	await lab.settle()
	t.eq([lab.panel().data, view.get_child_count(), lab.node("ReadError") != null], [{}, 1, true], "%s, %s: só o erro" % [label, type])
	lab.spy.heal()
	(lab.node("ReadError") as Variant).action_requested.emit()
	await lab.settle()
	t.is_true(lab.node("ReadError") == null and not view.data.is_empty(), "%s, %s: volta" % [label, type])
	t.eq([view.section, view.person_id, view.step], place, "%s, %s: no mesmo lugar" % [label, type])
	t.is_true(view.is_ancestor_of(lab.h.viewport.gui_get_focus_owner()), "%s, %s: com o foco no conteúdo" % [label, type])


func test_each_query(t) -> void:
	var s := A.career()
	var adult: String = Y.adults(s)[0]
	var lab = await Y.open(s)
	for item in ["", "funded", "watched"]:
		await Y.go(lab, item)
		for type: String in ["academy:list", "academy:filter", "academy:capacity", "facilities:works", "market:offers", "people:drivers", "economy:delinquency", "calendar:now"]:
			await _fail(t, lab, type, "'%s'" % item)
	await Y.go(lab, adult)
	for type in ["academy:list", "academy:quote", "market:quote"]:
		await _fail(t, lab, type, "detalhe")
	await lab.press("Priorities")
	await _fail(t, lab, "academy:filter", "escolha")
	await Y.go(lab)
	await lab.tap("filter")
	await _fail(t, lab, "academy:filter", "filtro")
	lab.close()


## A cotação falha no meio do formulário: o erro, e não os números antigos.
func test_quote_fails_in_the_form(t) -> void:
	var s := A.career()
	var lab = await Y.open(s)
	var view = await Y.go(lab, Y.adults(s)[0])
	lab.spy.failing_queries = ["market:quote"] as Array[String]
	view.form.salary.more_button.pressed.emit()
	await lab.settle()
	t.is_true(lab.node("ReadError") != null and view.form == null, "erro")
	lab.close()


func test_career_ended(t) -> void:
	var s := A.career()
	var ids := A.youth_ids(s)
	A.fund(s, ids[0])
	Y.Lab.K.owe(s, "folha", 100000000000, D.at(2, 5))
	var turn := D.turn(s)
	while turn.is_ok and turn.value["stoppedBy"] != "career_ended":
		turn = D.turn(s)
	t.is_true(P.ask(s, "economy:delinquency").value["endedAt"] != null, "controle: encerrada")
	var lab = await Y.open(s)
	await Y.go(lab)
	t.is_true(lab.text().contains(ENDED) and Y.shown(lab).size() > 0, "consulta livre")
	for case: Array in [[ids[0], ["Priorities", "EndFunding", "Watch"]], [ids[1], ["Priorities", "Fund", "Watch"]]]:
		await Y.go(lab, case[0])
		t.eq(case[1].map(func(n: String) -> String: return (lab.node(n) as Variant).disabled_reason), case[1].map(func(_n: String) -> String: return ENDED), "comandos bloqueados")
		t.is_false((lab.node("Compare") as Variant).disabled, "comparar não é comando")
	for id in ids:
		if A.row(s, id)["band"] != null:
			await Y.go(lab, id)
			t.is_true(Y.academy(lab).form.send_button.disabled, "nem proposta")
			break
	await Y.go(lab)
	await lab.tap("filter")
	t.eq([Y.academy(lab).filter_form.apply_button.disabled_reason, Y.academy(lab).filter_form.add_button.disabled_reason], [ENDED, ENDED], "nem filtro")
	lab.close()


func test_old_save(t) -> void:
	var s: RefCounted = Y.M.restore(P.as_dev022(P.career().capture_snapshot().value), P.registry()).value
	t.eq(A.ask(s, "list").value, [], "controle: nenhum jovem")
	var lab = await Y.open(s)
	await Y.go(lab)
	t.is_true(lab.text().contains("Os jovens chegam no próximo avanço") and lab.panel().lists.is_empty(), "aviso, sem linha de filtro")
	for case: Array in [["funded", "Você ainda não financia nenhum jovem."], ["watched", "Você ainda não observa nenhum jovem."]]:
		await lab.pick(case[0])
		t.is_true(lab.text().contains(case[1]), case[1])
	await lab.use((lab.node("Empty") as Variant).action_button.button)
	t.eq(Y.academy(lab).section, "youths", "Ver jovens")
	lab.close()
