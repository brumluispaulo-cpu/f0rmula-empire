extends RefCounted
## DEV-028A T06 — rescisão (§4.6): multa à vista e adiada, salário vencido, caixa, e
## nada acontece sem a confirmação.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const H := preload("res://tests/fixtures/modules/termination_lab.gd")
const TerminationBlock := preload("res://ui/screens/people/termination_block.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const Text := preload("res://ui/screens/app_text.gd")
const P := Lab.P
const D := Lab.D
const NOW := {"season": 1, "month": 2, "day": 3, "hour": 0}
const QUOTE := {"contractId": "c", "personId": "p", "penaltyCents": 100000, "cancelledPayrollCents": 200000, "overdueCents": 0, "freeCashCents": 300000,
		"freeCashAfterCents": 400000, "blockedBy": null}
const LATER := "Como há conta vencida, ela não é cobrada agora."
const NEXT := "Só vence na temporada 2 e por isso não aparece no caixa livre desta temporada."


func test_lines_by_due_date(t) -> void:
	var paid := "Multa: US$ 1.000, paga agora"
	var tail: Array = ["Folha que deixa de ser paga até 31/12: US$ 2.000", "Caixa livre depois: US$ 4.000"]
	t.eq(TerminationBlock.quote_lines(QUOTE, NOW), [paid] + tail, "sem o campo")
	t.eq(TerminationBlock.quote_lines(QUOTE.merged({"dueAt": null}), NOW), [paid] + tail, "nulo")
	t.eq(TerminationBlock.quote_lines(QUOTE.merged({"dueAt": D.at(3, 1)}), NOW), ["Multa: US$ 1.000, vence em 1 mar · temporada 1. " + LATER] + tail, "no mês seguinte")
	t.eq(TerminationBlock.quote_lines(QUOTE.merged({"dueAt": {"season": 2, "month": 1, "day": 1, "hour": 0}, "overdueCents": 50000}, true), NOW),
			["Multa: US$ 1.000, vence em 1 jan · temporada 2. " + LATER, NEXT, tail[0], "O salário vencido de US$ 500 continua devido.", tail[1]], "na temporada seguinte, com vencido")
	var texts := TerminationBlock.confirmation({"name": null}, QUOTE, NOW)
	t.eq([texts["confirm"], texts["message"].ends_with("\nA pessoa sai hoje e volta ao mercado. Não dá para desfazer.")], ["Rescindir, multa de US$ 1.000", true], "diálogo")


func test_paid_now(t) -> void:
	var made := H.hired("")
	var s: RefCounted = made[0]
	var id: String = made[1]["id"]
	var lab = await Lab.open(s)
	await lab.go("people", made[1]["personId"])
	var quote := H.quote(s, id)
	for line: String in TerminationBlock.quote_lines(quote, D.now(s)):
		t.is_true(lab.text().contains(line), "no detalhe: %s" % line)
	var before: Dictionary = s.capture_snapshot().value
	await lab.press("Terminate")
	t.eq([lab.dialog().is_open(), lab.spy.count("people:terminate"), lab.dialog().confirm_button.text], [true, 0, "Rescindir, multa de " + Text.currency(quote["penaltyCents"])], "só pergunta")
	t.is_true(lab.dialog().message_label.text.contains("Multa: %s, paga agora" % Text.currency(quote["penaltyCents"])), "multa no diálogo")
	lab.dialog().cancel()
	await lab.settle()
	t.is_true(ExactCompare.equals(s.capture_snapshot().value, before), "cancelar não muda nada")
	var changed: Array = []
	lab.panel().state_changed.connect(func() -> void: changed.append(1))
	await lab.press("Terminate")
	await lab.confirm()
	t.eq([lab.spy.count("people:terminate"), P.staff_count(s), changed.size(), lab.panel().person_id], [1, 0, 1, ""], "o último funcionário também sai")
	t.is_true(lab.text().contains("Contrato rescindido") and lab.text().contains("Você ainda não tem funcionários."), "recado e quadro vazio")
	t.eq(P.ask(s, "economy:balance").value["freeCashCents"], quote["freeCashAfterCents"], "caixa livre como cotado")
	await lab.pick("history")
	t.is_false(lab.text().contains("Contrato rescindido"), "o recado é só da ação")
	lab.close()


## Conta vencida: a multa é adiada, e o salário vencido continua devido (DEV-021C).
func test_deferred(t) -> void:
	var made := H.in_debt("")
	var lab = await Lab.open(made[0])
	await lab.go("people", made[1]["personId"])
	var quote := H.quote(made[0], made[1]["id"])
	t.is_true(quote["dueAt"] != null and quote["overdueCents"] > 0, "carreira com vencido")
	await lab.press("Terminate")
	var message: String = lab.dialog().message_label.text
	t.is_true(message.contains(LATER) and message.contains("O salário vencido de %s continua devido." % Text.currency(quote["overdueCents"])) and not message.contains("paga agora"), message)
	t.is_false((message + lab.text()).to_lower().contains("crise"), "sem a palavra crise")
	await lab.confirm()
	t.eq(P.staff_count(made[0]), 0, "rescindido")
	lab.close()


func test_no_cash_and_refusal(t) -> void:
	var s := Lab.rich()
	P.hire(s, P.MECHANIC)
	# Só a folha deste ano cobriria a multa: sem caixa e com dezembro no fim, não cobre.
	Lab.C.go_to(s, D.at(12, 2))
	P.leave_cash(s, 0)
	var contract: Dictionary = P.people(s)["contracts"][0]
	var lab = await Lab.open(s)
	await lab.go("people", contract["personId"])
	var quote := H.quote(s, contract["id"])
	t.eq(quote["blockedBy"], "insufficient_free_cash", "cenário")
	var button = lab.panel().detail.terminate_button
	t.eq([button.disabled, button.disabled_reason], [true, Reason.text("insufficient_free_cash")], "botão bloqueado com o motivo")
	lab.close()
	# Recusa depois de confirmar: fica no detalhe, com o motivo.
	var made := H.hired("")
	lab = await Lab.open(made[0])
	await lab.go("people", made[1]["personId"])
	lab.spy.failing_commands = ["people:terminate"] as Array[String]
	await lab.press("Terminate")
	await lab.confirm()
	t.eq([lab.panel().person_id, P.staff_count(made[0])], [made[1]["personId"], 1], "continua no detalhe")
	t.is_true(lab.text().contains(Text.t("io.unknown") + " Nada foi cobrado."), "com o motivo")
	lab.close()


## A carreira mudou com o diálogo aberto: a confirmação não executa.
func test_stale_confirmation(t) -> void:
	var made := H.hired("")
	var lab = await Lab.open(made[0])
	await lab.go("people", made[1]["personId"])
	await lab.press("Terminate")
	lab.app.app._ctx.swap_session(Lab.Spy.new(P.career()), "career:lab2")
	lab.dialog().confirm_button.activated.emit()
	await lab.settle()
	t.eq([lab.spy.count("people:terminate"), P.staff_count(made[0])], [0, 1], "vencida, não executa")
	lab.close()
