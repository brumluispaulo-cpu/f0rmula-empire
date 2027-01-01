extends RefCounted
## DEV-028B T08 — rescisão de piloto (§4.3, A09), pelo mesmo bloco dos funcionários: à
## vista, sem caixa, adiada e na temporada seguinte; e quantos titulares ficam.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const H := preload("res://tests/fixtures/modules/termination_lab.gd")
const TerminationBlock := preload("res://ui/screens/people/termination_block.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const Text := preload("res://ui/screens/app_text.gd")
const P := Lab.P
const D := Lab.D


func test_paid_now(t) -> void:
	for role in [P.TITULAR, P.RESERVE]:
		var made := H.hired(role)
		var s: RefCounted = made[0]
		var lab = await Lab.open(s)
		await lab.go("people", made[1]["personId"], "drivers")
		var quote := H.quote(s, made[1]["id"])
		for line: String in TerminationBlock.quote_lines(quote, D.now(s)):
			t.is_true(lab.text(lab.node("TerminationCard")).contains(line), "%s no detalhe: %s" % [role, line])
		var before: Dictionary = s.capture_snapshot().value
		await lab.press("Terminate")
		var message: String = lab.dialog().message_label.text
		t.eq([lab.dialog().is_open(), lab.spy.count("people:terminate"), lab.dialog().confirm_button.text], [true, 0, "Rescindir, multa de " + Text.currency(quote["penaltyCents"])], "%s: só pergunta" % role)
		t.eq(message.contains("A equipe fica sem titular."), role == P.TITULAR, "%s: %s" % [role, message])
		lab.dialog().cancel()
		await lab.settle()
		t.is_true(ExactCompare.equals(s.capture_snapshot().value, before), "%s: cancelar não muda nada" % role)
		await lab.press("Terminate")
		await lab.confirm()
		t.eq([lab.spy.count("people:terminate"), P.ask(s, "people:drivers").value, lab.panel().person_id], [1, [], ""], "%s: saiu" % role)
		t.is_true(lab.text().contains("Contrato rescindido"), "%s: recado" % role)
		t.eq(P.ask(s, "economy:balance").value["freeCashCents"], quote["freeCashAfterCents"], "%s: caixa livre como cotado" % role)
		lab.close()


func test_titulars_left(t) -> void:
	var s := Lab.with_drivers()
	var lab = await Lab.open(s)
	var team: Array = P.ask(s, "people:drivers").value
	for case: Array in [[team[2], "titular"], [team[0], "A equipe fica com 1 titular."], [team[1], "A equipe fica sem titular."]]:
		await lab.go("people", case[0]["personId"], "drivers")
		await lab.press("Terminate")
		var message: String = lab.dialog().message_label.text
		t.eq(message.contains(case[1]), case[0]["role"] == P.TITULAR, message)
		await lab.confirm()
	t.eq(P.ask(s, "people:drivers").value, [], "os três")
	lab.close()


func test_deferred(t) -> void:
	var made := H.in_debt()
	var lab = await Lab.open(made[0])
	await lab.go("people", made[1]["personId"], "drivers")
	var quote := H.quote(made[0], made[1]["id"])
	t.is_true(quote["dueAt"] != null and quote["overdueCents"] > 0, "carreira com vencido")
	await lab.press("Terminate")
	var message: String = lab.dialog().message_label.text
	t.is_true(message.contains("Como há conta vencida, ela não é cobrada agora.") and message.contains("continua devido") and not message.contains("paga agora"), message)
	lab.dialog().cancel()
	await lab.settle()
	lab.spy.replace["people:terminate_quote"] = func(v: Dictionary) -> Dictionary: return v.merged({"dueAt": {"season": 2, "month": 1, "day": 1, "hour": 0}}, true)
	lab.home.reload()
	await lab.settle()
	t.is_true(lab.text().contains("Só vence na temporada 2"), "na temporada seguinte")
	lab.close()


func test_no_cash_and_refusal(t) -> void:
	var s := Lab.rich()
	P.hire_driver(s, P.TITULAR)
	Lab.C.go_to(s, D.at(12, 2))
	P.leave_cash(s, 0)
	var contract: Dictionary = P.people(s)["contracts"][0]
	var lab = await Lab.open(s)
	await lab.go("people", contract["personId"], "drivers")
	t.eq(H.quote(s, contract["id"])["blockedBy"], "insufficient_free_cash", "cenário")
	var button = (lab.node("Terminate") as Variant)
	t.eq([button.disabled, button.disabled_reason], [true, Reason.text("insufficient_free_cash")], "bloqueado com o motivo")
	lab.close()
	var made := H.hired()
	lab = await Lab.open(made[0])
	await lab.go("people", made[1]["personId"], "drivers")
	lab.spy.failing_commands = ["people:terminate"] as Array[String]
	await lab.press("Terminate")
	await lab.confirm()
	t.eq([lab.panel().person_id, P.ask(made[0], "people:drivers").value.size()], [made[1]["personId"], 1], "recusada: continua no detalhe")
	t.is_true(lab.text().contains(Text.t("io.unknown") + " Nada foi cobrado."), "com o motivo")
	lab.close()
