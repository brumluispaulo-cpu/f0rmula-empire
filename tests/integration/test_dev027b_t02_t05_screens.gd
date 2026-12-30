extends RefCounted
## DEV-027B T02, T04 e T05 na tela — cada número é o da consulta: Resumo (A02), o relatório
## que fecha (A03), o empréstimo (A04), a oferta e o contrato (A06). M1, M2, M14 e M28.

const Co := preload("res://tests/fixtures/ui/company_app.gd")
const Lab := preload("res://tests/fixtures/time/advance_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const Text := preload("res://ui/screens/app_text.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const Result := preload("res://core/contracts/result.gd")

const MAIN := "sponsor_slot:main"


## Conta de 1/5 maior que o caixa: o primeiro dia negativo é ele, e o livre já é negativo.
func test_summary_numbers(t) -> void:
	var s := Co.career([L.AERO])
	var owed: int = E.balance(s)["cashCents"] + 300000000
	Lab.owe(s, "grande", owed, D.at(5, 1))
	var c = await Co.open(s)
	var b: Dictionary = E.balance(s)
	var cap: Dictionary = E.cap(s)
	t.eq(c.texts(c.node("CashCard")), ["Caixa", Text.currency(b["cashCents"]), "Livre até 31/12: " + Text.currency(b["freeCashCents"]),
			"Os compromissos até 31/12 passam do caixa em %s" % Text.currency(-b["freeCashCents"]), "Já comprometido: " + Text.currency(b["pendingCents"])], "caixa")
	t.eq(c.texts(c.node("CapCard")), ["Teto da temporada", "Gasto: " + Text.currency(cap["spentCents"]), "Comprometido: " + Text.currency(cap["reservedCents"]),
			"Margem do teto: " + Text.currency(cap["marginCents"]), "Limite: " + Text.currency(cap["capCents"])], "teto, sozinho")
	var days: Array = s.query(F.qry("economy:projection", {"until": {"season": 1, "month": 12, "day": 31}})).value["days"]
	var lowest: Dictionary = days.reduce(func(a: Dictionary, x: Dictionary) -> Dictionary: return x if x["balanceCents"] < a["balanceCents"] else a)
	var lines: Array = c.texts(c.node("ProjectionCard"))
	t.eq(lines.slice(1, 4), ["Menor saldo: %s, em %s" % [Text.currency(lowest["balanceCents"]), Text.date_short(lowest["date"])],
			"Saldo em 31/12: " + Text.currency(days[-1]["balanceCents"]), "Falta dinheiro a partir de 1 mai"], "projeção, com o primeiro dia negativo")
	t.is_true(lines[4].contains("não entram"), "e o que não conta")
	c.close()


## Vender instalação é patrimônio, nunca receita; e o relatório fecha linha a linha.
func test_report_closes(t) -> void:
	var s := Co.career([L.AERO])
	K.take(s, 20000000)
	C.go_to(s, D.at(2, 5))
	t.ok(L.sell(s, L.AERO), "vende")
	C.accept(s, C.offer(s, MAIN)["id"])
	var r: Dictionary = s.query(F.qry("economy:monthly_report", {"season": 1, "month": 2})).value
	t.is_true(r["assets"]["saleCents"] > 0 and r["incomeCents"] > 0, "há venda e receita")
	var c = await Co.open(s)
	await c.section("movements")
	await c.tap("income")
	await c.tap("expenses")
	var lines: Array = c.texts(c.node("ReportCard"))
	for part: Array in [["Caixa no começo: ", r["openingCashCents"]], ["Receitas: ", r["incomeCents"]], ["Despesas: ", r["expensesCents"]], ["Juros de empréstimos, já nas despesas: ", _interest(r)],
			["Empréstimos: ", r["financing"]["netCents"]], ["Patrimônio: ", r["assets"]["netCents"]], ["Venda de instalações: ", r["assets"]["saleCents"]], ["Caixa no fim: ", r["closingCashCents"]]]:
		t.is_true(lines.any(func(l: String) -> bool: return l == part[0] + Text.currency(part[1])), "%s%s em %s" % [part[0], Text.currency(part[1]), lines])
	t.eq(r["openingCashCents"] + r["incomeCents"] - r["expensesCents"] + r["financing"]["netCents"] + r["assets"]["netCents"], r["closingCashCents"], "fecha")
	t.is_false(c.texts(c.node("Lines_income")).any(func(l: String) -> bool: return l.contains("Venda")), "venda fora das receitas")
	c.close()


static func _interest(r: Dictionary) -> int:
	return r["expenses"].filter(func(l: Dictionary) -> bool: return l["kind"] == "loan_interest")[0]["amountCents"]


func test_loan_detail(t) -> void:
	var s := Co.career()
	K.take(s, 20000000)
	C.go_to(s, D.at(4, 2))
	var l: Dictionary = K.ask(s, "loans").value[0]
	t.is_true(l["interestPaidCents"] != l["futureInterestCents"], "juros pagos e futuros diferentes")
	var c = await Co.open(s)
	await c.section("loans")
	await c.tap(l["id"])
	var lines: Array = c.texts(c.node("LoanCard"))
	for wanted: String in ["Empréstimo de US$ 200.000", "Contratado em 1 jan, por 12 meses", "Saldo: " + Text.currency(l["balanceCents"]), "Parcela mensal: " + Text.currency(l["installmentCents"]),
			"Pagas: 3 de 12", "Juros pagos: " + Text.currency(l["interestPaidCents"]), "Juros futuros: " + Text.currency(l["futureInterestCents"]),
			"1 mai: " + Text.currency(l["nextInstallments"][0]["amountCents"])]:
		t.is_true(lines.has(wanted), "%s em %s" % [wanted, lines])
	await c.press("RepayLoan")
	t.eq([c.node("RepayLoan"), c.note().begins_with("Empréstimo quitado")], [null, true], c.note())
	c.home().handle_back()
	await c.settle()
	t.is_true(c.node("Repaid").text.contains("1"), "vai para os quitados: " + c.node("Repaid").text)
	await c.press("Repaid")
	t.is_true(c.texts(c.node("RepaidLines"))[0].contains(Text.currency(l["principalCents"])), "linha do quitado")
	c.close()


## O que a oferta promete, no cartão; e o contrato, depois de uma parcela.
func test_offer_and_contract(t) -> void:
	var s := Co.career()
	C.go_to(s, D.at(2, 3))
	var offer: Dictionary = C.ask(s, "offers").value["slots"][0]["offers"][0]
	var plan: Dictionary = offer["plan"]
	var c = await Co.open(s, "contracts")
	await c.tap(MAIN)
	var lines: Array = c.texts(c.node("Offer"))
	for wanted: String in [Text.currency(offer["season1ValueCents"]), "Valor anual: " + Text.currency(offer["annualValueCents"]), "Entram ao assinar: " + Text.currency(plan["dueNowCents"]),
			"Por mês, no dia 1: %s, %d vezes" % [Text.currency(plan["installmentCents"]), plan["installments"]]]:
		t.is_true(lines.has(wanted), "%s em %s" % [wanted, lines])
	t.is_true(c.all_text().contains("O patrocinador não negocia valores."), "sem contraproposta")
	var before: int = E.balance(s)["cashCents"]
	await c.press("Accept")
	await c.confirm()
	t.eq(E.balance(c.session())["cashCents"] - before, plan["dueNowCents"], "entra o prometido")
	c.close()
	C.accept(s, offer["id"])
	C.go_to(s, D.at(3, 2))
	var contract: Dictionary = C.ask(s, "contracts").value[0]
	c = await Co.open(s, "contracts")
	await c.tap(MAIN)
	lines = c.texts(c.node("ContractCard"))
	for wanted: String in ["Assinado em 3 fev", "Próxima parcela: %s, em 1 abr" % Text.currency(contract["schedule"][0]["amountCents"]),
			"Falta receber nesta temporada: " + Text.currency(contract["remainingCents"])]:
		t.is_true(lines.has(wanted), "%s em %s" % [wanted, lines])
	c.close()


## Carreira anterior ao módulo comercial: a primeira geração é amanhã, e não no dia 1.
func test_next_offers_of_an_older_career(t) -> void:
	var s := Co.career()
	C.go_to(s, D.at(3, 14))
	var snapshot: Dictionary = s.capture_snapshot().value
	var section: Dictionary = snapshot["payload"]["modules"]["commercial"]["data"]
	section.merge({"offers": [], "nextOffersAt": D.at(3, 15)}, true)
	var older: Result = M.restore(snapshot, Co.registry())
	t.ok(older, "abre")
	var c = await Co.open(older.value, "contracts")
	await c.tap(MAIN)
	t.is_true(c.all_text().contains("15 mar"), "novas ofertas amanhã: " + c.all_text())
	c.close()
