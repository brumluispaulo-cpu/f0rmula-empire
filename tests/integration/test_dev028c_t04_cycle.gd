extends RefCounted
## DEV-028C T04 — o ciclo inteiro pela tela (A02), por toque e por teclado, com save no
## meio: construir o centro, filtrar, observar, comparar, financiar, avançar, ver os pontos
## ganhos, trocar prioritários, propor aos 18 e achá-lo em Pilotos. O save fica igual ao
## dos mesmos comandos sem a tela (A13).

const Y := preload("res://tests/fixtures/ui/youth_lab.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Lab := Y.Lab
const A := Y.A
const P := Y.P
const GAIN := "nesta temporada"


func test_cycle_by_touch(t) -> void:
	await _cycle(t, false)


func test_cycle_by_keyboard(t) -> void:
	await _cycle(t, true)


func _cycle(t, keyboard: bool) -> void:
	var lab = await Lab.open_saved(11)
	var twin := Lab.App.twin(lab.app.snapshot(), 0)
	# Sem centro: Financiados leva a ele.
	await Y.go(lab, "funded")
	t.is_true(lab.text().contains("A academia precisa de um Centro de treinamento."), "sem centro")
	await lab.use_button("SeeCentre", keyboard)
	t.eq(lab.app.app._ctx.area_router.place(), {"area": "company", "tab": "facilities"}, "ao centro")
	t.ok(Y.L.build(lab.session(), Y.L.TRAINING), "constrói")
	t.ok(Y.L.build(twin, Y.L.TRAINING), "o mesmo sem tela")
	_go_to(lab.session(), twin, Y.D.at(1, 16, 1))
	await Y.go(lab)
	# O primeiro a fazer 18 depois de dois treinos.
	var chosen: Array = A.birthdays(lab.session()).filter(func(x: Array) -> bool: return x[1]["month"] >= 4)[0]
	var id: String = chosen[0]
	# Filtro em que ele passa, e a lista menor.
	await lab.use_row("filter", keyboard)
	await lab.use_button("Add", keyboard)
	await lab.use_row(A.ids([0])[0], keyboard)
	await lab.use_button("Use", keyboard)
	for i in 2:
		await lab.use(Y.academy(lab).filter_form.steppers[0].more_button, keyboard)
	await lab.use_button("Apply", keyboard)
	Y.set_filter(twin, [[0, 10]])
	t.eq(Y.shown(lab), _ids(A.ask(lab.session(), "list", {"onlyFilter": true}).value), "só quem atende")
	t.is_true(Y.shown(lab).has(id), "controle: ele atende")
	await lab.use_row(id, keyboard)
	await lab.use_button("Watch", keyboard)
	A.run(twin, "watch", {"personId": id})
	t.is_true(lab.text().contains("Deixar de observar"), "observado")
	await lab.use_button("Compare", keyboard)
	var other: String = A.youth_ids(lab.session()).filter(func(x: String) -> bool: return x != id)[0]
	await lab.use_row(other, keyboard)
	t.eq(Y.academy(lab).compare_view.comparisons.size(), 3, "os dois lado a lado")
	await lab.back()
	await lab.back()
	t.eq([Y.academy(lab).flow, Y.academy(lab).person_id], [null, id], "de volta a ele")
	# Financiar com prioritários.
	await lab.use_button("Priorities", keyboard)
	for i in 2:
		await lab.use_row(A.ids([i])[0], keyboard)
	await lab.use_button("Use", keyboard)
	await lab.use_button("Fund", keyboard)
	t.ok(A.fund(twin, id, [0, 1]), "o mesmo sem tela")
	t.is_true(not lab.dialog().is_open() and lab.text().contains("Financiado desde 16 jan"), "financiado, sem diálogo")
	await lab.use(lab.home.save_button.button, keyboard)
	await lab.app.menu()
	await lab.app.load_slot(1)
	lab.home = lab.app.app.screen
	# Treina até os 18 e mostra o que subiu.
	var birthday: Dictionary = chosen[1]
	_go_to(lab.session(), twin, A.day(birthday))
	await Y.go(lab, "funded")
	t.is_true(lab.text().contains("Pode assinar"), "a seção diz quem pode assinar")
	await lab.use_row(id, keyboard)
	t.eq(lab.lines(lab.node("AttributesCard")).filter(func(l: String) -> bool: return l.contains(GAIN)).size(),
			A.row(lab.session(), id)["attributes"].filter(func(a: Dictionary) -> bool: return a["gain"] > 0).size(), "os pontos ganhos")
	t.is_true(lab.text(lab.node("AttributesCard")).contains(GAIN), "controle: ganhou")
	await lab.use_button("Priorities", keyboard)
	await lab.use_row(A.ids([0])[0], keyboard)
	await lab.use_row(A.ids([4])[0], keyboard)
	await lab.use_button("Use", keyboard)
	t.ok(A.run(twin, "set_priorities", {"personId": id, "priorities": A.ids([1, 4])}), "o mesmo sem tela")
	t.eq(A.row(lab.session(), id)["funding"]["priorities"], A.ids([1, 4]), "trocados")
	# Propor, esperar e achar em Pilotos.
	await lab.use_button("GoToAction", keyboard)
	await lab.use_button("Send", keyboard)
	t.ok(P.offer_driver(twin, id, "titular", A.row(twin, id)["titularMonthlyCents"]), "proposta, sem tela")
	t.is_true(lab.text().contains("Titular: Proposta enviada") and lab.node("GoToAction") == null, "enviada")
	_go_to(lab.session(), twin, Y.D.at(birthday["month"], birthday["day"] + 1, 1))
	lab.home.reload()
	await lab.settle()
	t.is_true(lab.text().contains("Agora é piloto da equipe"), "assinou com o detalhe aberto")
	await lab.use((lab.node("Signed") as Variant).action_button.button, keyboard)
	t.eq([lab.app.app._ctx.area_router.place(), lab.panel().person_id], [{"area": "people", "tab": "drivers"}, id], "em Pilotos")
	t.is_true(ExactCompare.equals(lab.app.snapshot()["payload"], twin.capture_snapshot().value["payload"]), "save igual ao dos mesmos comandos sem a tela")
	lab.close()


static func _go_to(a: RefCounted, b: RefCounted, at: Dictionary) -> void:
	Y.C.go_to(a, at)
	Y.C.go_to(b, at)


static func _ids(rows: Array) -> Array:
	return rows.map(func(y: Dictionary) -> String: return y["personId"])
