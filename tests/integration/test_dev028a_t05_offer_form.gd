extends RefCounted
## DEV-028A T05 — formulário de proposta: valores, digitação, envio com o número em
## edição, toque longo, os quatro motivos em ordem, toque duplo, recusa e 31/12.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const OfferForm := preload("res://ui/screens/market/offer_form.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const P := Lab.P
const C := Lab.C
const D := Lab.D
const STEP := 10000
const OK_TEXT := "Pode ser enviada"


## Aberto no primeiro livre da função. [lab, pessoa]
func _open(s: RefCounted, function_id: String = P.MECHANIC) -> Array:
	var person: Dictionary = P.available(s, function_id).filter(func(p: Dictionary) -> bool: return not p["offerPending"])[0]
	var lab = await Lab.open(s)
	await lab.go("market", person["personId"])
	return [lab, person]


func test_values_and_quote(t) -> void:
	var s := Lab.rich()
	var o: Array = await _open(s, P.RACE_ENGINEER)
	var lab = o[0]
	var asking: int = o[1]["askingMonthlyCents"]
	var form = lab.panel().form
	t.eq([form.salary.value(), form.seasons.value()], [asking, 1], "começa no pedido e em uma temporada")
	t.eq([form.salary.less_button.disabled, form.seasons.less_button.disabled], [true, true], "que são os mínimos")
	form.salary.more_button.pressed.emit()
	t.eq(form.salary.value(), asking + STEP, "passo de US$ 100")
	t.eq([form.quote["monthlyCents"], form.send_button.text], [asking + STEP, "Enviar proposta de %s por mês" % Text.currency(asking + STEP)], "cotação refeita com o salário")
	var before: int = lab.spy.queries.count("market:quote")
	form.seasons.more_button.pressed.emit()
	t.eq([form.quote["durationSeasons"], lab.spy.queries.count("market:quote") - before], [2, 1], "e com a duração")
	t.is_true(lab.text().contains("Contrato até 31/12, temporada 2"), "fim à vista")
	for i in 8:
		form.seasons.more_button.pressed.emit()
	t.eq([form.seasons.value(), form.seasons.more_button.disabled], [5, true], "cinco é o máximo")
	form.salary.input.text = "999.999"
	form.salary.commit()
	t.eq(form.salary.value(), asking * 3 / 2, "acima do máximo vira 150% do pedido")
	form.salary.input.text = "1"
	form.salary.commit()
	t.eq(form.salary.value(), asking, "abaixo do mínimo vira o pedido")
	# Tudo o que aparece é o que a consulta respondeu.
	var q: Dictionary = P.ask(s, "market:quote", {"personId": o[1]["personId"], "durationSeasons": 5}).value
	t.eq(form.quote, q, "cotação à vista")
	var shown: String = lab.text()
	for key in ["immediateCents", "untilSeasonEndCents", "payrollMonthlyCents", "payrollMonthlyAfterCents", "freeCashCents", "freeMarginCents"]:
		t.is_true(shown.contains(Text.currency(q[key])), "%s à vista" % key)
	for line in ["Compromisso até 31/12, temporada 1: ", "Pago ao começar, em ", "Salário não é o único critério", "Quanto mais longo o contrato",
			"Depois de enviada, a proposta não pode ser cancelada.", "Define o salário pedido.", "Atributos: chegam na versão 0.3.0."]:
		t.is_true(shown.contains(line), line)
	t.is_false(shown.contains("nenhuma outra equipe"), "as rivais disputam (PEND-028A-02)")
	t.is_true(shown.contains("Faixa salarial 1") and not shown.to_lower().contains("nível") and not shown.to_lower().contains("nota"), "faixa é salarial, nunca nota")
	lab.close()


## Quem não conta no teto não mostra margem.
func test_margin_only_inside_the_cap(t) -> void:
	for case: Array in [[P.MECHANIC, true], [P.COMMERCIAL, false]]:
		var o: Array = await _open(Lab.rich(), case[0])
		t.eq([o[0].panel().form.quote["insideCap"], o[0].text().contains("Margem do teto")], [case[1], case[1]], case[0])
		o[0].close()


func test_typed_dollars(t) -> void:
	for language in ["pt_BR", "en"]:
		Locale.set_language(language)
		var sep := "." if language == "pt_BR" else ","
		var other := "," if language == "pt_BR" else "."
		var good := {"6000": 600000, "6%s000" % sep: 600000, "US$ 6%s000" % sep: 600000, " 6000 ": 600000, "1%s234%s567" % [sep, sep]: 123456700, "0": 0, "007": 700}
		for text: String in good:
			t.eq(OfferForm.parse_dollars(text), good[text], "%s: '%s'" % [language, text])
		for text: String in ["", "abc", "-5", "6%s000" % other, "6%s00" % sep, "60%s0000" % sep, "%s600" % sep, "6000%s50" % other, "6 000", "6e3", "1".repeat(16), "٦", "6000\n1", "+5"]:
			t.eq(OfferForm.parse_dollars(text), null, "%s: '%s' não serve" % [language, text])
	Locale.set_language("pt_BR")


## O número que ainda está sendo digitado é o que sai; texto que não serve não envia nada.
func test_send_while_typing(t) -> void:
	var s := Lab.rich()
	var o: Array = await _open(s, P.RACE_ENGINEER)
	var lab = o[0]
	var form = lab.panel().form
	var input: LineEdit = form.salary.input
	for text in ["abc", ""]:
		input.grab_focus()
		await lab.h.settle(2)
		input.text = text
		form._on_send()
		t.eq([lab.spy.count("market:offer"), form.salary.value()], [0, o[1]["askingMonthlyCents"]], "'%s': nada enviado, valor mantido" % text)
		t.is_true(form.situation.text.begins_with("Digite o salário em dólares inteiros."), "'%s': motivo à vista" % text)
		# Também quando o toque no botão tira antes o foco do campo.
		input.grab_focus()
		await lab.h.settle(2)
		input.text = text + "x"
		await lab.use_button("Send")
		t.eq(lab.spy.count("market:offer"), 0, "'%s': pelo toque também" % text)
	input.text = "5555"
	form.salary.commit()
	t.eq(form.situation.text, OK_TEXT, "valor bom tira o aviso")
	input.grab_focus()
	await lab.h.settle(2)
	input.text = "6.000"
	form._on_send()
	await lab.settle()
	t.eq([lab.spy.count("market:offer"), P.market(s)["offers"][0]["monthlyCents"]], [1, 600000], "vai o que estava sendo digitado")
	lab.close()


## O valor digitado que não cabe também não sai.
func test_typed_value_that_does_not_fit(t) -> void:
	var s := Lab.rich()
	var person: Dictionary = P.available(s, P.MECHANIC)[0]
	P.leave_cash(s, P.ask(s, "market:quote", {"personId": person["personId"]}).value["untilSeasonEndCents"])
	var o: Array = await _open(s)
	var form = o[0].panel().form
	t.is_false(form.send_button.disabled, "o pedido cabe justo")
	form.salary.input.text = "3500"
	form._on_send()
	t.eq([o[0].spy.count("market:offer"), form.send_button.disabled, form.situation.text], [0, true, Reason.text("insufficient_free_cash")], "o digitado não cabe")
	o[0].close()


## O toque longo atravessa várias cotações sem parar: nenhuma cotação reconfigura o seletor.
func test_long_press(t) -> void:
	var o: Array = await _open(Lab.rich(), P.RACE_ENGINEER)
	var lab = o[0]
	var form = lab.panel().form
	var button: Button = form.salary.more_button
	var before: int = lab.spy.queries.count("market:quote")
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = button.get_global_rect().get_center()
	e.global_position = e.position
	lab.h.viewport.push_input(e)
	var limit := Time.get_ticks_msec() + 8000
	while form.salary.value() < o[1]["askingMonthlyCents"] + 6 * STEP and Time.get_ticks_msec() < limit:
		await lab.h.settle(1)
	t.is_true(form.salary.value() >= o[1]["askingMonthlyCents"] + 6 * STEP, "seis passos num toque só: %d" % form.salary.value())
	t.eq(form.quote["monthlyCents"], form.salary.value(), "com a cotação do último")
	t.is_true(lab.spy.queries.count("market:quote") - before >= 6, "uma cotação por passo")
	e = e.duplicate()
	e.pressed = false
	lab.h.viewport.push_input(e)
	await lab.h.settle(2)
	var stopped: int = form.salary.value()
	await lab.h.host.get_tree().create_timer(0.3).timeout
	t.eq(form.salary.value(), stopped, "soltar para")
	lab.close()


## Um motivo por vez, na ordem da §4.4.
func test_reason_order(t) -> void:
	var clear := {"role": "", "freeVacancies": 2, "blockedBy": null, "freeVacanciesWithPending": 1, "blockedWithPending": null}
	var steps: Array = [
		[{"blockedWithPending": "insufficient_free_cash"}, "Com as propostas que você já enviou, o caixa livre não cobre esta."],
		[{"blockedWithPending": "cap_margin_exceeded"}, "Com as propostas que você já enviou, a margem do teto não cobre esta."],
		[{"freeVacanciesWithPending": 0}, "As propostas que você já enviou ocupam as vagas."],
		[{"blockedBy": "insufficient_free_cash"}, Reason.text("insufficient_free_cash")],
		[{"freeVacancies": 0}, Reason.text("capacity_exceeded")]]
	t.eq(OfferForm.block_reason(clear, false), "", "nada impede")
	var joined := clear.duplicate()
	for step: Array in steps:
		t.eq(OfferForm.block_reason(clear.merged(step[0], true), false), step[1], "sozinho: %s" % [step[0]])
		joined.merge(step[0], true)
		t.eq(OfferForm.block_reason(joined, false), step[1], "com os de baixo: %s" % [step[0]])
	t.is_true(OfferForm.block_reason(joined, true).begins_with("A carreira terminou"), "encerrada vence todos")


func test_reasons_in_real_careers(t) -> void:
	# 1. Sem vaga e sem caixa: a vaga é que aparece.
	var s := Lab.rich()
	P.leave_cash(s, 0)
	await _blocked(t, s, P.ENGINEER, Reason.text("capacity_exceeded"), "sem vaga")
	# 2. Não cabe nem sozinha.
	await _blocked(t, s, P.MECHANIC, Reason.text("insufficient_free_cash"), "sem caixa")
	s = Lab.rich()
	P.leave_margin(s, 0)
	await _blocked(t, s, P.MECHANIC, Reason.text("cap_margin_exceeded"), "sem margem")
	# 3. As seis vagas da garagem, divididas entre as duas funções, já têm proposta.
	s = Lab.rich()
	for i in 6:
		P.propose(s, P.MECHANIC if i % 2 == 0 else P.RACE_ENGINEER)
	await _blocked(t, s, P.MECHANIC, "As propostas que você já enviou ocupam as vagas.", "vagas ocupadas pelas pendentes")
	# 4. Cabe sozinha, não com a que já foi.
	for case: Array in [["leave_cash", "caixa livre"], ["leave_margin", "margem do teto"]]:
		s = Lab.rich()
		var cost: int = P.ask(s, "market:quote", {"personId": P.available(s, P.MECHANIC)[0]["personId"]}).value["untilSeasonEndCents"]
		(P.leave_cash if case[0] == "leave_cash" else P.leave_margin).call(s, cost * 3 / 2)
		P.propose(s, P.MECHANIC)
		await _blocked(t, s, P.MECHANIC, "Com as propostas que você já enviou, %s não cobre esta." % ("o caixa livre" if case[1] == "caixa livre" else "a margem do teto"), case[1])


func _blocked(t, s: RefCounted, function_id: String, reason: String, label: String) -> void:
	var o: Array = await _open(s, function_id)
	var form = o[0].panel().form
	t.eq([form.situation.text, form.send_button.disabled, form.send_button.disabled_reason], [reason, true, reason], label)
	form._on_send()
	t.eq(o[0].spy.count("market:offer"), 0, "%s: nada enviado" % label)
	o[0].close()


func test_double_tap_and_sent(t) -> void:
	var s := Lab.rich()
	var o: Array = await _open(s)
	var lab = o[0]
	var changed: Array = []
	lab.panel().state_changed.connect(func() -> void: changed.append(1))
	var button: Button = lab.node("Send").button
	lab.home.shell.content_scroll.ensure_control_visible(button)
	await lab.settle()
	lab.h.click(button)
	lab.h.click(button)
	await lab.settle()
	t.eq([lab.spy.count("market:offer"), P.market(s)["offers"].size(), changed.size()], [1, 1, 1], "um envio, um aviso à moldura")
	t.is_true(lab.panel().form == null and lab.text().contains("Proposta enviada: %s por mês, 1 temporada. Resposta em 4 jan" % Text.currency(o[1]["askingMonthlyCents"])), "o formulário dá lugar à situação")
	t.is_true(lab.home.header.save_label.text.length() > 0, "a moldura relê")
	await lab.back()
	t.is_true("\n".join(lab.lines(lab.row(o[1]["personId"]))).contains("Proposta enviada"), "e a lista também diz")
	await lab.go("market", o[1]["personId"])
	t.is_true(lab.panel().form == null, "reaberta: sem formulário")
	lab.close()


## A lista ficou velha: outra pessoa já ocupou, ou o comando falhou. Valores mantidos.
func test_refusal_after_the_tap(t) -> void:
	var s := Lab.rich()
	var o: Array = await _open(s)
	var lab = o[0]
	var form = lab.panel().form
	form.salary.more_button.pressed.emit()
	form.seasons.more_button.pressed.emit()
	lab.spy.failing_commands = ["market:offer"] as Array[String]
	await lab.press("Send")
	t.eq([form.situation.text, form.salary.value(), form.seasons.value()], [Text.t("io.unknown") + " Nada foi cobrado.", o[1]["askingMonthlyCents"] + STEP, 2], "falha interna: genérico, valores mantidos")
	lab.spy.failing_commands.clear()
	P.offer(s, o[1]["personId"], o[1]["askingMonthlyCents"])
	await lab.press("Send")
	t.eq([lab.panel().form, form.situation.text], [form, Reason.text("offer_already_pending") + " Nada foi cobrado."], "lista desatualizada")
	t.eq(P.market(s)["offers"].size(), 1, "nenhuma a mais")
	lab.close()


func test_last_day(t) -> void:
	var s := Lab.rich()
	C.go_to(s, D.at(12, 31))
	var o: Array = await _open(s)
	var lab = o[0]
	var q: Dictionary = lab.panel().form.quote
	t.eq([q["startsAt"], q["untilSeasonEndCents"]], [{"season": 2, "month": 1, "day": 1, "hour": 0}, o[1]["askingMonthlyCents"] * 12], "a temporada 2 inteira")
	var shown: String = lab.text()
	for line in ["Compromisso até 31/12, temporada 2: " + Text.currency(q["untilSeasonEndCents"]), "Caixa livre de hoje", "Contrato até 31/12, temporada 2"]:
		t.is_true(shown.contains(line), line)
	await lab.press("Send")
	t.eq([lab.dialog().is_open(), lab.dialog().message_label.text, lab.spy.count("market:offer")], [true, "A resposta chega em 1/1; esta versão para em 31/12. Enviar mesmo assim?", 0], "pede confirmação")
	lab.dialog().cancel()
	await lab.settle()
	t.eq([lab.spy.count("market:offer"), lab.panel().form != null], [0, true], "cancelar não envia")
	await lab.press("Send")
	await lab.confirm()
	t.eq([lab.spy.count("market:offer"), lab.panel().form], [1, null], "confirmar envia")
	lab.close()
	s = Lab.rich()
	C.go_to(s, D.at(12, 30))
	o = await _open(s)
	t.is_true(o[0].text().contains("Caixa livre\n"), "na véspera, sem 'de hoje'")
	await o[0].press("Send")
	t.eq([o[0].dialog().is_open(), o[0].spy.count("market:offer")], [false, 1], "e sem diálogo")
	o[0].close()
