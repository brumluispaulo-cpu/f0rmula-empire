extends RefCounted
## DEV-028A T09 — propostas e respostas (§4.5): aceita, cada motivo de resposta, quem
## saiu depois, nome desconhecido, ordem, e funcionários e pilotos juntos (DEV-028B §4.5).

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const Table := preload("res://tests/fixtures/ui/reason_table.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const OffersView := preload("res://ui/screens/market/offers_view.gd")
const P := Lab.P
const D := Lab.D


static func _detail(lab) -> String:
	return "\n".join(lab.lines(lab.node("AnswerCard")))


func test_accepted_refused_and_gone(t) -> void:
	var s := Lab.rich()
	var hired := P.propose(s, P.MECHANIC)
	var refused: Dictionary = P.available(s, P.RACE_ENGINEER)[0]
	P.offer(s, refused["personId"], refused["askingMonthlyCents"] - 100)
	var titular := P.propose_driver(s, P.TITULAR)
	Lab.C.go_to(s, D.at(1, 5))
	var waiting := P.propose(s, P.COMMERCIAL)
	var reserve := P.propose_driver(s, P.RESERVE)
	var lab = await Lab.open(s)
	await lab.go("market", "offers")
	var ids: Array = lab.panel().lists.map(func(l) -> Array: return l.rows().map(func(r) -> String: return r.item_id))
	t.eq(ids, [[waiting["personId"], reserve["personId"]], [hired["personId"], refused["personId"], titular["personId"]]], "de todos, em duas listas")
	t.is_true("\n".join(lab.lines(lab.row(reserve["personId"]))).contains("Reserva"), "piloto: o papel no lugar da função")
	await lab.tap(titular["personId"])
	t.is_true(_detail(lab).contains("Titular") and lab.node("SeeInTeam") != null, "e no detalhe da resposta")
	await lab.back()
	t.is_true("\n".join(lab.lines(lab.row(waiting["personId"]))).contains("Resposta em 6 jan") and lab.text().contains("Última resposta de cada profissional"), "aguardando")
	await lab.tap(refused["personId"])
	t.is_true(_detail(lab).contains("Recusada em 4 jan · temporada 1") and _detail(lab).contains(Reason.text("below_asking")), _detail(lab))
	t.eq([lab.node("SeeInTeam") != null, lab.node("OfferAgain") != null], [false, true], "recusada e livre: propor de novo")
	await lab.press("OfferAgain")
	t.eq([lab.panel().person_id, lab.panel().form != null], [refused["personId"], true], "à proposta")
	await lab.back()
	t.eq(lab.panel().place, "offers", "e volta às propostas, de onde veio")
	await lab.tap(hired["personId"])
	t.is_true(_detail(lab).contains("Aceita em 4 jan · temporada 1") and lab.node("OfferAgain") == null, "aceita")
	await lab.back()
	t.is_true(lab.row(hired["personId"]).has_focus(), "voltar mantém a posição")
	P.terminate(s, P.contract(s, hired["personId"])["id"])
	await lab.tap(hired["personId"])
	t.eq([lab.node("SeeInTeam") != null, lab.node("OfferAgain") != null], [false, false], "saiu depois: só o texto")
	await lab.back()
	await lab.tap(waiting["personId"])
	t.is_true(lab.panel().place == "person" and lab.panel().form == null, "a que aguarda abre a pessoa")
	lab.close()


func test_every_reason_order_and_unknown(t) -> void:
	var s := Lab.rich()
	var people: Array = P.available(s, P.MECHANIC)
	var reasons: Array = Table.RESPONSE.keys() + ["capacity_exceeded", "insufficient_free_cash", "cap_margin_exceeded", "person_unavailable"]
	var answers: Array = []
	for i in reasons.size():
		answers.append({"personId": people[i]["personId"], "role": "", "monthlyCents": 250000, "durationSeasons": 1, "accepted": false, "reason": reasons[i], "answeredAt": D.at(1, 3 + i / 2)})
	answers.append({"personId": "person:99999", "role": "", "monthlyCents": 250000, "durationSeasons": 2, "accepted": true, "reason": "", "answeredAt": D.at(1, 1)})
	var lab = await Lab.open(s)
	lab.spy.replace["market:offers"] = func(v: Dictionary) -> Dictionary: return v.merged({"answers": answers}, true)
	await lab.go("market", "offers")
	var rows: Array = lab.panel().lists[0].rows()
	t.eq(rows.map(func(r) -> String: return r.item_id), [6, 7, 4, 5, 2, 3, 0, 1, 8].map(func(i: int) -> String: return answers[i]["personId"]), "mais nova antes; empate na ordem recebida")
	var unknown: Button = lab.row("person:99999")
	t.is_true(unknown.disabled and unknown.focus_mode == Control.FOCUS_NONE and lab.lines(unknown).has("—") and not "\n".join(lab.lines(unknown)).contains("99999"), "sem nome: travessão, sem toque")
	for i in reasons.size():
		await lab.tap(answers[i]["personId"])
		t.is_true(_detail(lab).contains(Reason.text(reasons[i])) and not _detail(lab).contains(reasons[i]), reasons[i])
		await lab.back()
	t.eq(OffersView.newest_first([]), [], "nenhuma")
	lab.close()
	lab = await Lab.open(Lab.rich())
	await lab.go("market", "offers")
	t.is_true(lab.text().contains("Nenhuma proposta aguardando resposta.") and lab.text().contains("Nenhuma resposta ainda."), "vazio")
	lab.close()
