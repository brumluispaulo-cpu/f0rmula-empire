extends RefCounted
## DEV-028C T07 e T08 — filtro gravado e observação (§4.5, A04, A06). Alvos de M2 a M7 e M30.

const Y := preload("res://tests/fixtures/ui/youth_lab.gd")
const A := Y.A
const C := Y.C
const D := Y.D
const P := Y.P


static func _form(lab) -> Control:
	return Y.academy(lab).filter_form


static func _ids(s: RefCounted, params: Dictionary = {}) -> Array:
	return A.ask(s, "list", params).value.map(func(y: Dictionary) -> String: return y["personId"])


## Um mínimo em Velocidade que só parte dos 12 atende.
static func _half(s: RefCounted) -> int:
	var values: Array = A.ask(s, "list").value.map(func(y: Dictionary) -> int: return y["attributes"][0]["value"])
	values.sort()
	return values[6]


static func _smaller(s: RefCounted, limits: Dictionary) -> RefCounted:
	return Y.M.restore(A.snapshot(s), P.registry([], true, P.Production.random_source, P.academy_slice().merged(limits, true))).value


func test_apply_and_clear(t) -> void:
	var s := A.career()
	var minimum := _half(s)
	var lab = await Y.open(s)
	await Y.go(lab)
	t.is_true(lab.text().contains("Sem filtro: 12 jovens") and Y.shown(lab) == _ids(s), "sem filtro: todos, na ordem da consulta")
	await lab.tap("filter")
	t.eq([_form(lab).apply_button.disabled, _form(lab).clear_button.disabled], [true, true], "nada a aplicar nem a limpar")
	await lab.press("Add")
	await lab.tap(A.ids([0])[0])
	await lab.press("Use")
	var stepper = _form(lab).steppers[0]
	t.eq([stepper.value(), stepper.min_label.text, stepper.max_label.text], [0, "Menor: 0", "Maior: 100"], "limites da consulta")
	stepper.more_button.pressed.emit()
	t.eq(stepper.value(), 5, "passo de 5")
	# O número ainda digitado vale ao aplicar.
	stepper.input.text = str(minimum)
	stepper.input.text_changed.emit(stepper.input.text)
	await lab.press("Apply")
	t.eq([A.ask(s, "filter").value["minimums"], lab.spy.count("academy:set_filter")], [[{"attributeId": A.ids([0])[0], "minEstimate": minimum}], 1], "gravado uma vez")
	var passing := _ids(s, {"onlyFilter": true})
	t.is_true(passing.size() in range(1, 12), "controle: parte deles")
	t.eq(Y.shown(lab), passing, "exatamente os da consulta")
	var title: String = lab.home._names.name_of(A.ids([0])[0])
	t.is_true(lab.text().contains("%s a partir de %d: %d de 12 jovens" % [title, minimum, passing.size()]), lab.text())
	t.is_true("\n".join(lab.lines(lab.row(passing[0]))).contains("%s %d" % [title, A.row(s, passing[0])["attributes"][0]["value"]]), "a estimativa na linha")
	# Reabrir o mesmo não reenvia.
	await lab.tap("filter")
	t.eq([_form(lab).apply_button.disabled, _form(lab).apply_button.disabled_reason], [true, "Nada mudou."], "sem mudança")
	await lab.back()
	await lab.tap("filter")
	await lab.press("Clear")
	t.eq([A.ask(s, "filter").value["minimums"], Y.shown(lab).size()], [[], 12], "limpo")
	lab.close()


func test_form(t) -> void:
	var s := A.career()
	Y.set_filter(s, [[0, 1], [3, 2]])
	var lab = await Y.open(s)
	await Y.go(lab)
	await lab.tap("filter")
	await lab.press("Add")
	t.is_true(lab.row(A.ids([0])[0]).disabled and lab.row(A.ids([3])[0]).disabled and not lab.row(A.ids([1])[0]).disabled, "o já usado, bloqueado")
	await lab.tap(A.ids([1])[0])
	await lab.tap(A.ids([2])[0])
	await lab.press("Use")
	t.eq(Y.academy(lab)._draft.map(func(m: Dictionary) -> String: return m["attributeId"]), A.ids([0, 3, 2]), "um só por linha")
	t.eq([_form(lab).add_button.disabled, _form(lab).add_button.disabled_reason], [true, "O filtro aceita no máximo 3 atributos."], "no limite")
	await lab.press("Remove1")
	_form(lab).steppers[0].input.text = "abc"
	_form(lab).steppers[0].input.text_changed.emit("abc")
	await lab.press("Apply")
	t.eq([lab.spy.count("academy:set_filter"), lab.node("Notice").visible], [0, true], "texto que não serve: nada sai")
	await lab.press("Attribute0")
	await lab.back()
	t.eq(Y.academy(lab)._draft.size(), 2, "voltar da escolha mantém o rascunho")
	await lab.back()
	t.eq([A.ask(s, "filter").value["minimums"].size(), Y.academy(lab).step, lab.row("filter").has_focus()], [2, "", true], "voltar descarta, na mesma posição")
	# Recusa do comando: o motivo fica, e o rascunho também.
	await lab.tap("filter")
	await lab.press("Remove0")
	lab.spy.failing_commands = ["academy:set_filter"] as Array[String]
	await lab.press("Apply")
	t.is_true(_form(lab) != null and lab.node("Notice").visible and Y.academy(lab)._draft.size() == 1, "recusado")
	lab.close()


func test_sections_ignore_the_filter(t) -> void:
	var s := A.career()
	var ids := _ids(s)
	A.fund(s, ids[2])
	A.run(s, "watch", {"personId": ids[4]})
	Y.set_filter(s, [[0, 100]])
	t.eq(_ids(s, {"onlyFilter": true}), [], "controle: ninguém atende")
	var lab = await Y.open(s)
	await Y.go(lab)
	t.is_true(lab.text().contains("Nenhum jovem atende ao filtro.") and lab.text().contains("0 de 12 jovens"), "vazio do filtro")
	for case: Array in [["funded", [ids[2]]], ["watched", [ids[4]]]]:
		await lab.pick(case[0])
		t.eq(Y.shown(lab), case[1], "%s: sem o filtro" % case[0])
	t.is_true(lab.text().contains("Observados: 1 de 24"), "contagem")
	await lab.pick("youths")
	await lab.use((lab.node("Empty") as Variant).action_button.button)
	t.is_true(_form(lab) != null, "Mudar filtro")
	lab.close()


## O treino leva um jovem a passar do mínimo: ele entra sozinho, pela estimativa.
func test_training_brings_one_in(t) -> void:
	var s := A.career()
	var id: String = A.youth_ids(s)[0]
	A.fund(s, id, [0])
	var value: int = A.row(s, id)["attributes"][0]["value"]
	Y.set_filter(s, [[0, value + 1]])
	t.is_true(A.row(s, id)["attributes"][0]["potential"] > value, "controle: o potencial já passa")
	var lab = await Y.open(s)
	await Y.go(lab)
	t.is_false(Y.shown(lab).has(id), "ainda não")
	C.go_to(s, D.at(10, 2))
	lab.home.reload()
	await lab.settle()
	t.is_true(A.row(s, id)["attributes"][0]["value"] > value and Y.shown(lab).has(id), "entra")
	lab.close()


## Catálogo com menos que o gravado: tudo à vista, e só tirar o excesso libera.
func test_above_the_catalog(t) -> void:
	var s := A.career()
	Y.set_filter(s, [[0, 1], [1, 1], [2, 1]])
	for i in 3:
		A.run(s, "watch", {"personId": A.youth_ids(s)[i]})
	s = _smaller(s, {"filterMax": 2, "watchlistMax": 2})
	var lab = await Y.open(s)
	await Y.go(lab)
	await lab.tap("filter")
	t.eq(_form(lab).steppers.size(), 3, "as três linhas")
	var limit := "O filtro aceita no máximo 2 atributos."
	t.eq([_form(lab).apply_button.disabled_reason, _form(lab).add_button.disabled_reason, _form(lab).clear_button.disabled], [limit, limit, false], "com o número do catálogo")
	await lab.press("Remove1")
	t.eq(_form(lab).apply_button.disabled, false, "sem o excesso, aplica")
	await lab.press("Apply")
	t.eq(A.ask(s, "filter").value["minimums"].size(), 2, "gravado")
	await lab.pick("watched")
	t.is_true(lab.text().contains("Observados: 3 de 2") and Y.shown(lab).size() == 3, "a lista inteira")
	await Y.go(lab, A.youth_ids(s)[5])
	t.eq((lab.node("Watch") as Variant).disabled_reason, "A lista de observação está cheia. Limite: 2.", "cheia")
	await Y.go(lab, A.youth_ids(s)[0])
	t.is_false((lab.node("Watch") as Variant).disabled, "tirar é livre")
	await lab.press("Watch")
	t.eq(A.ask(s, "filter").value["watched"], 2, "tirado")
	t.eq([(lab.node("Watch") as Variant).disabled, (lab.node("Compare") as Variant).button.has_focus()], [true, true], "bloqueado, o foco passa ao botão ao lado")
	lab.close()


func test_one_minimum(t) -> void:
	var lab = await Y.open(_smaller(A.career(), {"filterMax": 1}))
	await Y.go(lab)
	await lab.tap("filter")
	await lab.press("Add")
	await lab.tap(A.ids([0])[0])
	await lab.press("Use")
	t.eq(_form(lab).add_button.disabled_reason, "O filtro aceita no máximo 1 atributo.", "no singular")
	lab.close()


func test_watch(t) -> void:
	var s := A.career()
	var id: String = A.youth_ids(s)[7]
	var lab = await Y.open(s)
	await Y.go(lab, id)
	await lab.press("Watch")
	t.is_true(A.row(s, id)["watched"] and lab.text().contains("Deixar de observar") and lab.text().contains("Observado"), "observado")
	t.is_true(lab.node("Watch").button.has_focus() and not lab.dialog().is_open(), "no lugar, sem diálogo")
	lab.spy.failing_commands = ["academy:unwatch"] as Array[String]
	await lab.press("Watch")
	t.is_true(A.row(s, id)["watched"] and lab.node("RefusedWatch") != null, "recusa no lugar")
	lab.spy.failing_commands = [] as Array[String]
	await lab.press("Watch")
	t.is_true(not A.row(s, id)["watched"] and lab.node("RefusedWatch") == null, "tirado")
	lab.close()
