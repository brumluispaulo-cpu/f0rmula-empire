extends RefCounted
## DEV-028A T07 — quadro e detalhe (§4.2): vazio, uma pessoa, todas as vagas; prazos do
## contrato; folha sem pilotos; nomes dos grupos.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const Text := preload("res://ui/screens/app_text.gd")
const P := Lab.P
const C := Lab.C
const D := Lab.D
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")


func test_empty(t) -> void:
	var lab = await Lab.open(Lab.rich())
	await lab.go("people")
	var shown: String = lab.text()
	for line in ["Você ainda não tem funcionários.", "US$ 0 por mês", "Centros de pesquisa: Nenhuma vaga", "Garagem: 0 de 6 ocupadas", "Fábrica: 0 de 3 ocupadas", "Mecânico, Engenheiro de corrida"]:
		t.is_true(shown.contains(line), "%s em %s" % [line, shown])
	t.is_true(shown.contains("A instalação que as oferece ainda não foi construída."), "por que não há vaga")
	t.eq(lab.panel().lists, [] as Array, "sem lista")
	await lab.pick("history")
	t.is_true(lab.text().contains("Nenhuma contratação ainda."), "histórico vazio")
	lab.close()


func test_payroll_and_people(t) -> void:
	var s := Lab.rich()
	P.hire(s, P.MECHANIC)
	P.hire(s, P.COMMERCIAL)
	P.hire_driver(s, P.TITULAR)
	var lab = await Lab.open(s)
	await lab.go("people")
	var payroll: Dictionary = P.ask(s, "people:payroll").value
	var card: Array = lab.lines(lab.node("PayrollCard"))
	t.eq(card.slice(1), ["%s por mês" % Text.currency(payroll["staffMonthlyCents"]), "Conta no teto: " + Text.currency(payroll["byKind"]["salary_capped"]),
			"Fora do teto: " + Text.currency(payroll["byKind"]["salary_other"])], "folha dos funcionários")
	t.is_true(payroll["staffMonthlyCents"] < payroll["monthlyCents"], "há piloto na folha da equipe, e ele não entra")
	var departments: Array = P.ask(s, "people:staff").value.filter(func(d: Dictionary) -> bool: return not d["staff"].is_empty())
	t.eq(lab.panel().lists.size(), departments.size(), "um bloco por departamento com gente")
	for d: Dictionary in departments:
		var monthly: int = payroll["departments"].filter(func(p: Dictionary) -> bool: return p["departmentId"] == d["departmentId"])[0]["monthlyCents"]
		t.is_true(lab.text().contains("Folha por mês: " + Text.currency(monthly)), "folha do departamento")
	var person: Dictionary = departments[0]["staff"][0]
	var row: Array = lab.lines(lab.row(person["personId"]))
	t.is_true("\n".join(row).contains("Até 31/12, temporada 1") and "\n".join(row).contains("%s por mês" % Text.currency(person["monthlyCents"])), "linha: %s" % [row])
	await lab.tap(person["personId"])
	var shown: String = lab.text()
	for line in ["%d anos" % person["age"], "País: ", "Departamento: ", "até 31/12, temporada 1", "Define o salário pedido.", "Atributos: chegam na versão 0.3.0.", "Histórico na equipe", "Contratação", "Faixa salarial 1, inicial"]:
		t.is_true(shown.contains(line), "%s em %s" % [line, shown])
	t.is_false(shown.contains("A renovação chega") or shown.to_lower().contains("nível"), "sem aviso cedo, e sem nota")
	lab.close()


func test_every_vacancy(t) -> void:
	var s := Lab.rich([L.AERO])
	P.leave_margin(s, 1000000000)
	for group: Dictionary in P.ask(s, "people:capacity").value:
		for i in int(group["capacity"]):
			P.propose(s, group["functionIds"][i % group["functionIds"].size()], 1 + i / 3 % 5)
	C.go_to(s, D.at(1, 5))
	var lab = await Lab.open(s)
	await lab.go("people")
	for group: Dictionary in P.ask(s, "people:capacity").value:
		t.eq(group["occupied"], group["capacity"], "%s cheio" % group["groupId"])
		if group["capacity"] > 0:
			t.is_true(lab.text().contains("%d de %d ocupadas" % [group["capacity"], group["capacity"]]), group["groupId"])
	t.eq(lab.panel().lists.reduce(func(sum: int, l) -> int: return sum + l.rows().size(), 0), P.staff_count(s), "todos no quadro")
	await lab.go("market")
	t.is_false(lab.text().contains(" vagas\n"), "nenhuma função com vaga")
	lab.close()


## 91 e 31 dias ainda no nível anterior; 90 e 30 já no seguinte.
func test_contract_deadline(t) -> void:
	var s := Lab.rich()
	P.hire(s, P.MECHANIC)
	var id: String = P.people(s)["contracts"][0]["personId"]
	for case: Array in [[D.at(10, 1), 91, UiBadge.Status.NEUTRAL], [D.at(10, 2), 90, UiBadge.Status.WARNING], [D.at(11, 30), 31, UiBadge.Status.WARNING],
			[D.at(12, 1), 30, UiBadge.Status.CRITICAL], [D.at(12, 30), 1, UiBadge.Status.CRITICAL]]:
		C.go_to(s, case[0])
		var lab = await Lab.open(s)
		await lab.go("people")
		var badge = Lab.Harness.find_all(lab.row(id), "PanelContainer").filter(func(c: Node) -> bool: return c is UiBadge)[0]
		var words := "1 dia" if case[1] == 1 else "%d dias" % case[1]
		t.eq([badge.status, badge.text], [case[2], "Até 31/12, temporada 1" if case[1] == 91 else "Termina em " + words], "%d dias, na linha" % case[1])
		await lab.tap(id)
		t.eq([lab.node("Ending") != null, lab.text().contains("A renovação chega com a virada de temporada")], [case[1] <= 90, case[1] <= 90], "%d dias, no detalhe" % case[1])
		lab.close()


func test_history_section(t) -> void:
	var s := Lab.rich()
	P.hire(s, P.MECHANIC)
	var gone: Dictionary = P.people(s)["contracts"][0]
	P.terminate(s, gone["id"])
	P.hire(s, P.COMMERCIAL)
	var lab = await Lab.open(s)
	await lab.go("people")
	await lab.pick("history")
	var rows: Array = P.ask(s, "people:history", {"kind": "staff"}).value
	var titles: Array = lab.lines(lab.node("HistoryCard")).filter(func(l: String) -> bool: return l.contains(": ") and not l.contains(" · "))
	t.eq(titles, rows.map(func(r: Dictionary) -> String: return "%s: %s %s" % ["Contratação" if r["kind"] == "hired" else "Rescisão", r["name"]["given"], r["name"]["family"]]), "na ordem, com quem saiu")
	t.is_true(lab.text().contains("Multa: " + Text.currency(rows.filter(func(r: Dictionary) -> bool: return r["kind"] == "terminated")[0]["penaltyCents"])), "multa")
	lab.close()
