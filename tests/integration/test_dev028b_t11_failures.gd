extends RefCounted
## DEV-028B T11 — falha em cada consulta das telas de piloto: só o erro, nenhum dado
## antigo, e "Tentar novamente" volta ao mesmo lugar; e a carreira encerrada.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const H := preload("res://tests/fixtures/modules/termination_lab.gd")
const P := Lab.P
const D := Lab.D
const REASON := "A carreira terminou. Você ainda pode consultar e salvar."


## Falha a consulta, relê, confere só o erro, conserta e tenta de novo.
func _fail(t, lab, type: String, label: String) -> void:
	lab.spy.failing_queries = [type] as Array[String]
	lab.panel().reload()
	await lab.settle()
	t.eq([lab.panel().data, lab.panel().get_child_count(), lab.node("ReadError") != null], [{}, 1, true], "%s, %s: só o erro" % [label, type])
	lab.spy.heal()
	(lab.node("ReadError") as Variant).action_requested.emit()
	await lab.settle()
	t.is_true(not lab.panel().data.is_empty() and lab.node("ReadError") == null, "%s, %s: volta" % [label, type])
	t.is_true(lab.panel().is_ancestor_of(lab.h.viewport.gui_get_focus_owner()), "%s, %s: com o foco no conteúdo" % [label, type])


func test_each_query(t) -> void:
	var s := Lab.with_drivers()
	var hired: String = P.ask(s, "people:drivers").value[0]["personId"]
	var free: String = P.drivers(s)[3]["personId"]
	var lab = await Lab.open(s)
	for case: Array in [["people", "", ["people:payroll", "people:roster", "people:drivers", "people:history", "economy:delinquency", "calendar:now"]],
			["people", hired, ["people:drivers", "people:terminate_quote", "people:history", "market:list"]],
			["market", "drivers", ["market:list", "people:driver_bands", "people:roster", "career:get_state"]],
			["market", free, ["market:list", "market:quote", "people:history", "people:drivers"]]]:
		await lab.go(case[0], case[1], "drivers" if case[0] == "people" else "")
		for type: String in case[2]:
			await _fail(t, lab, type, "%s '%s'" % [case[0], case[1]])
			t.eq(lab.panel().person_id, case[1] if case[1].begins_with("person:") else "", "no mesmo lugar")
	lab.close()


## Na comparação, a falha de uma das consultas não deixa metade à vista.
func test_comparison(t) -> void:
	var s := Lab.with_drivers()
	var lab = await Lab.open(s)
	var other: String = P.drivers(s)[0]["personId"]
	for hired in [true, false]:
		var first: String = P.ask(s, "people:drivers").value[0]["personId"] if hired else P.drivers(s)[5]["personId"]
		await lab.go("people" if hired else "market", first, "drivers" if hired else "")
		await lab.press("Compare")
		lab.panel().compare_view._on_chosen(other)
		await lab.settle()
		for type in ["people:drivers", "market:list", "people:driver_bands"]:
			await _fail(t, lab, type, "comparação")
			t.eq(lab.panel().compare_view.comparisons.size(), 3, "a mesma comparação")
		await lab.press("See1")
		await _fail(t, lab, "people:history", "ver")
	lab.close()


func test_rivals(t) -> void:
	var s := R.career()
	Lab.C.go_to(s, D.at(1, 3, 2))
	var lab = await Lab.open(s)
	await lab.go("market")
	await lab.tap("rivals")
	await _fail(t, lab, "rivals:teams", "lista")
	await lab.tap(lab.panel().lists[0].rows()[0].item_id)
	await _fail(t, lab, "rivals:team", "equipe")
	await lab.tap(lab.panel().lists[0].rows()[0].item_id)
	await _fail(t, lab, "rivals:team", "piloto")
	lab.close()


func test_refused_offer(t) -> void:
	var s := Lab.rich()
	var lab = await Lab.open(s)
	await lab.go("market", P.drivers(s)[0]["personId"])
	lab.spy.failing_commands = ["market:offer"] as Array[String]
	lab.panel().form._on_send()
	await lab.settle()
	t.is_true(lab.panel().form != null and P.market(s)["offers"].is_empty(), "recusada: o formulário continua")
	lab.close()


func test_career_ended(t) -> void:
	var made := H.in_debt()
	var s: RefCounted = made[0]
	var turn := D.turn(s)
	while turn.is_ok and turn.value["stoppedBy"] != "career_ended":
		turn = D.turn(s)
	t.is_true(P.ask(s, "economy:delinquency").value["endedAt"] != null, "encerrada")
	var lab = await Lab.open(s)
	await lab.go("people", "", "drivers")
	t.is_true(lab.text().contains(REASON) and not lab.panel().lists.is_empty(), "elenco com aviso e dados")
	await lab.go("people", made[1]["personId"], "drivers")
	var button = lab.node("Terminate") as Variant
	t.eq([button.disabled, button.disabled_reason], [true, REASON], "rescindir bloqueado")
	t.is_false(lab.panel().detail.compare_button.disabled, "comparar continua")
	await lab.go("market", P.drivers(s)[0]["personId"])
	var form = lab.panel().form
	t.eq([form.send_button.disabled, form.situation.text], [true, REASON], "proposta bloqueada")
	lab.close()
