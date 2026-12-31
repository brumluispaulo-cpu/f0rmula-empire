extends RefCounted
## DEV-028B T05 — proposta a piloto (§4.5, A05): o papel, o pedido e o máximo de cada um,
## o passo, a vaga do papel certo e a ordem dos motivos.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const OfferForm := preload("res://ui/screens/market/offer_form.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const Text := preload("res://ui/screens/app_text.gd")
const P := Lab.P
const C := Lab.C
const D := Lab.D
## Tabela da §4.5, em dólares: faixa -> [pedido, máximo] de titular e de reserva.
const LIMITS := {
	"driver_salary_band:rookie": [[10000, 15000], [4000, 6000]], "driver_salary_band:prospect": [[25000, 37500], [10000, 15000]],
	"driver_salary_band:experienced": [[60000, 90000], [24000, 36000]], "driver_salary_band:elite": [[150000, 225000], [60000, 90000]],
	"driver_salary_band:exceptional": [[350000, 525000], [140000, 210000]],
}


static func _choose(lab, role: String) -> void:
	for option in lab.panel().form.roles.options():
		if option.item_id == role:
			option.pressed.emit()
	await lab.settle()


func test_limits_of_each_band_and_role(t) -> void:
	var s := Lab.rich()
	var lab = await Lab.open(s)
	for band: String in LIMITS:
		var person: Dictionary = P.drivers(s, band)[0]
		await lab.go("market", person["personId"])
		var form = lab.panel().form
		for i in 2:
			var role: String = [P.TITULAR, P.RESERVE][i]
			await _choose(lab, role)
			var asking: int = LIMITS[band][i][0] * 100
			var top: int = LIMITS[band][i][1] * 100
			var label := "%s, %s" % [band, role]
			var q: Dictionary = P.ask(s, "market:quote", {"personId": person["personId"], "role": role}).value
			t.eq([q["askingMonthlyCents"], q["topMonthlyCents"]], [asking, top], "%s: consulta" % label)
			t.eq([form.salary.value(), form.salary.min_label.text, form.salary.max_label.text], [asking, Text.t("market.salary_min") % Text.currency(asking), Text.t("market.salary_max") % Text.currency(top)], "%s: tela" % label)
			t.eq(form.quote, q, "%s: cotação do papel à vista" % label)
			form.salary.more_button.pressed.emit()
			t.eq(form.salary.value() - asking, 100000 if asking >= 1000000 else 10000, "%s: passo" % label)
			form.salary.input.text = "99999999"
			form.salary.commit()
			t.eq([form.salary.value(), form.salary.more_button.disabled], [top, true], "%s: 150%% do pedido do papel" % label)
			t.eq(P.ask(s, "market:quote", {"personId": person["personId"], "role": role, "monthlyCents": top}).value["monthlyCents"], top, "%s: aceito pela consulta" % label)
	lab.close()


## Um pedido que não divide exato arredonda para cima; funcionário e titular iguais a antes.
func test_top_rounds_up(t) -> void:
	var MarketQueries := load("res://modules/market/market_queries.gd")
	for case: Array in [[1000000, 15000, 1500000], [400001, 15000, 600002], [333, 15000, 500], [1, 15000, 2]]:
		t.eq(MarketQueries._top_cents(case[0], case[1]), case[2], str(case))


func test_change_of_role(t) -> void:
	var s := Lab.rich()
	var person: Dictionary = P.drivers(s, P.ELITE)[0]
	var lab = await Lab.open(s)
	await lab.go("market", person["personId"])
	var form = lab.panel().form
	t.eq(form.roles.options().map(func(o) -> String: return " ".join(lab.lines(o))), ["Titular, vagas: 2\npede US$ 150.000", "Reserva, vagas: 2\npede US$ 60.000"], "vagas e pedido em cada opção")
	t.is_true(lab.text().contains("O papel vale até o fim do contrato.") and not lab.text().contains("Salário ajustado"), "aviso do papel")
	form.seasons.more_button.pressed.emit()
	form.salary.input.text = "225000"
	form.salary.commit()
	await _choose(lab, P.RESERVE)
	t.eq([form.salary.value(), form.seasons.value(), form.quote["role"], form.quote["monthlyCents"]], [6000000, 2, P.RESERVE, 6000000], "volta ao pedido do papel; a duração fica")
	t.is_true(lab.text().contains("Salário ajustado ao papel") and lab.text().contains("Máximo: US$ 90.000"), "aviso e novo máximo")
	# De 60.000 a 90.000, de 1.000 em 1.000, o último toque para no máximo.
	for i in 40:
		form.salary.more_button.pressed.emit()
	t.eq(form.salary.value(), 9000000, "o último toque para no máximo")
	t.is_false(lab.text().contains("Salário ajustado"), "mexer no salário tira o aviso")
	var before: Dictionary = s.capture_snapshot().value
	var button: Button = form.send_button.button
	button.pressed.emit()
	button.pressed.emit()
	await lab.settle()
	t.eq([lab.spy.count("market:offer"), P.market(s)["offers"].map(func(o: Dictionary) -> Array: return [o["role"], o["monthlyCents"], o["durationSeasons"]])], [1, [[P.RESERVE, 9000000, 2]]], "um toque duplo, uma proposta, com o papel")
	t.is_true(before != s.capture_snapshot().value, "enviada")
	lab.close()


## Piloto fora do teto: nenhuma margem na tela.
func test_no_margin_for_drivers(t) -> void:
	var lab = await Lab.open(Lab.rich())
	await lab.go("market", P.drivers(lab.spy)[0]["personId"])
	t.is_true(lab.text().contains("Salário de piloto não conta no teto de gastos."), "diz por quê")
	t.is_false(lab.text().contains("Margem do teto") or lab.panel().form.quote["insideCap"], "sem margem")
	lab.close()


## O papel inicial olha as vagas já contadas as propostas enviadas.
## Cada caso: titulares contratados, propostas de titular, reservas contratados e o papel.
func test_first_role(t) -> void:
	for case: Array in [[0, 0, 0, P.TITULAR], [1, 1, 0, P.RESERVE], [0, 2, 0, P.RESERVE], [2, 0, 0, P.RESERVE], [0, 0, 2, P.TITULAR], [2, 0, 2, P.TITULAR]]:
		var s := Lab.rich()
		for hire: Array in [[P.TITULAR, case[0]], [P.RESERVE, case[2]]]:
			if hire[1] > 0:
				P.hire_driver(s, hire[0], hire[1])
		for i in case[1]:
			P.propose_driver(s, P.TITULAR)
		var lab = await Lab.open(s)
		await lab.go("market", P.drivers(s, P.PROSPECT)[0]["personId"])
		t.eq(lab.panel().form.roles.selected(), case[3], str(case))
		lab.close()


## Terceiro titular e terceiro reserva: bloqueados com o motivo do papel (A03).
func test_vacancy_of_the_role(t) -> void:
	var s := Lab.rich()
	P.hire_driver(s, P.TITULAR, 2)
	P.propose_driver(s, P.RESERVE)
	P.propose_driver(s, P.RESERVE)
	var lab = await Lab.open(s)
	var id: String = P.drivers(s, P.PROSPECT)[0]["personId"]
	await lab.go("market", id)
	var form = lab.panel().form
	t.eq([form.roles.selected(), form.send_button.disabled, form.situation.text], [P.TITULAR, true, "Não há vaga de titular."], "por contrato")
	await _choose(lab, P.RESERVE)
	t.eq([form.send_button.disabled, form.situation.text], [true, Text.t("market.pending_places")], "por proposta pendente")
	form._on_send()
	t.eq(lab.spy.count("market:offer"), 0, "nada sai")
	# Sem vaga e sem caixa: a vaga vem antes.
	P.leave_cash(s, 0)
	await _choose(lab, P.TITULAR)
	t.eq(form.situation.text, "Não há vaga de titular.", "a vaga antes do caixa")
	lab.close()
	for role in [P.TITULAR, P.RESERVE]:
		var q := {"role": role, "freeVacancies": 0, "blockedBy": "insufficient_free_cash", "freeVacanciesWithPending": 0, "blockedWithPending": null}
		t.eq(OfferForm.block_reason(q, false), "Não há vaga de titular." if role == P.TITULAR else "Não há vaga de reserva.", role)
	t.eq(OfferForm.block_reason({"role": "", "freeVacancies": 0, "blockedBy": null}, false), Reason.text("capacity_exceeded"), "funcionário como antes")


## Em 31/12 a proposta passa para a temporada seguinte, e a tela pergunta.
func test_last_day(t) -> void:
	var s := Lab.rich()
	C.go_to(s, D.at(12, 31, 2))
	var lab = await Lab.open(s)
	await lab.go("market", P.drivers(s, P.ROOKIE)[0]["personId"])
	t.is_true(lab.text().contains("temporada 2"), "compromisso da temporada 2")
	lab.panel().form._on_send()
	await lab.settle()
	t.eq([lab.dialog().is_open(), lab.spy.count("market:offer")], [true, 0], "pergunta antes")
	await lab.confirm()
	t.eq([lab.spy.count("market:offer"), P.market(s)["offers"][0]["role"]], [1, P.TITULAR], "e envia com o papel")
	lab.close()
