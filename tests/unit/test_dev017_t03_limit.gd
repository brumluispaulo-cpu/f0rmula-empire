extends RefCounted
## DEV-017 T03 — limite de 30% nas três categorias, principal mínimo, dívida pelo
## saldo, tipos internos e recorte do catálogo (E6, B4; A06, A07, A09).

const Result := preload("res://core/contracts/result.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")
const CreditRules := preload("res://core/domain/economy/credit_rules.gd")
const Requests := preload("res://core/domain/economy/economy_requests.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Loans := preload("res://core/domain/economy/loans.gd")
const TeamCredit := preload("res://core/domain/economy/team_credit.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const Cases := preload("res://tests/fixtures/catalogs/catalog_cases.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")

const NOW := {"instant": {"season": 1, "month": 1, "day": 10, "hour": 9}, "phase": ""}


func test_boundary_in_the_three_categories(t) -> void:
	# Transmissão de cada categoria (catálogo) sozinha e com patrocínio.
	for base: int in [200000000, 1000000000, 4000000000, 200000000 + 204000000]:
		var share := base * 3 / 10
		t.ok_value(TeamCredit.limit(K.team(), E.slice(), base),
				{"baseCents": base, "limitCents": share, "debtCents": 0, "availableCents": share}, "30%% de %d" % base)
		t.ok(TeamCredit.take(K.team(), E.slice(), NOW, base, share, 24), "igual ao limite")
		t.eq(K.why(TeamCredit.take(K.team(), E.slice(), NOW, base, share + 1, 24)), [Result.INVALID_STATE, "debt_limit_exceeded"], "um centavo acima")
	t.eq(TeamCredit.limit(K.team(), E.slice(), 9).value["limitCents"], 2, "fração de centavo não conta")
	t.fails(TeamCredit.limit(K.team(), E.slice(), 9223372036854775807), Result.OVERFLOW, "conta verificada")


## A dívida soma saldos: parcela paga devolve limite; só os juros não contam.
func test_debt_uses_the_balance(t) -> void:
	var slice := E.slice()
	var base := K.BROADCAST
	var team := K.apply(K.team(), TeamCredit.take(K.team(), slice, NOW, base, 40000000, 12))
	t.eq(TeamCredit.limit(team, slice, base).value, {"baseCents": base, "limitCents": 60000000, "debtCents": 40000000, "availableCents": 20000000}, "um empréstimo")
	t.eq(K.why(TeamCredit.take(team, slice, NOW, base, 20000001, 12)), [Result.INVALID_STATE, "debt_limit_exceeded"], "o segundo soma")
	team = K.apply(team, TeamCredit.take(team, slice, NOW, base, 20000000, 36))
	t.eq(TeamCredit.limit(team, slice, base).value["availableCents"], 0, "limite usado")
	var id: String = team["section"]["loans"][0]["id"]
	team["section"]["loans"] = Loans.mark_paid(team["section"]["loans"], id, 0, 50)
	var first: Dictionary = Loans.schedule_of(team["section"]["loans"][0], slice["credit"])[0]
	t.eq(TeamCredit.limit(team, slice, base).value["availableCents"], first["principalCents"], "volta só o principal pago")
	# Base menor que a dívida: disponível é zero, não negativo.
	t.eq(TeamCredit.limit(team, slice, 100).value["availableCents"], 0, "sem disponível negativo")


## A base vem do `commercial`: contratos sim; parte final, empréstimo e capital não.
func test_base_in_the_career(t) -> void:
	var s := K.career()
	t.eq(K.ask(s, "debt_limit").value["baseCents"], K.BROADCAST, "só a transmissão")
	C.accept(s, C.offer(s, C.SLOTS[0])["id"])
	var with_sponsor: int = K.BROADCAST + 240000000 - 36000000
	t.eq(K.ask(s, "debt_limit").value, {"baseCents": with_sponsor, "limitCents": with_sponsor * 3 / 10, "debtCents": 0,
			"availableCents": with_sponsor * 3 / 10, "debtLimitBp": 3000, "minimumPrincipalCents": K.MIN, "termsMonths": [12, 24, 36],
			"monthlyInterestBp": 100, "activeLoans": 0, "maxActiveLoans": 20}, "com o patrocínio, sem a parte final de 15%")
	var capital: int = F.state(s)["finance"]["capitalReceivedCents"]
	t.is_true(capital > 0, "há capital do investidor, fora da base")
	t.ok(K.take(s, 50000000), "empréstimo")
	E.emit(s, [["income_requested", E.charge("sponsor_income", 90000000, "avulsa")]])
	t.eq(K.ask(s, "debt_limit").value["baseCents"], with_sponsor, "nem o empréstimo nem outra entrada de caixa mudam a base")


func test_minimum_principal(t) -> void:
	var terms := func(amount: int, term: int) -> Array: return K.why(TeamCredit.take(K.team(), E.slice(), NOW, K.BROADCAST, amount, term))
	t.eq(terms.call(K.MIN - 1, 12), [Result.INVALID_ARGUMENT, "below_minimum_principal"], "um centavo abaixo de US$ 10.000")
	t.eq([terms.call(K.MIN, 12)[0], terms.call(K.MIN + 1, 36)[0]], ["OK", "OK"], "igual e acima")
	for term: int in [0, 1, 11, 13, 48]:
		t.eq(terms.call(K.MIN, term), [Result.INVALID_ARGUMENT, "term_not_available"], "%d meses" % term)


## No máximo 20 ativos (PEND-016-03). Contam os ativos, não os da lista; o motivo
## vem antes do limite de dívida, porque nenhum valor resolveria.
func test_active_loans(t) -> void:
	var slice := E.slice()
	var team := K.team()
	for n in range(1, 21):
		var done := TeamCredit.take(team, slice, NOW, K.BROADCAST, K.MIN, 12)
		t.ok(done, "%d.º" % n)
		if not done.is_ok:
			return
		team = K.apply(team, done)
	var next := func(base: int, amount: int) -> Result: return TeamCredit.take(team, slice, NOW, base, amount, 12)
	t.fails(next.call(K.BROADCAST, K.MIN), Result.INVALID_STATE, "21.º")
	t.eq(next.call(K.BROADCAST, K.MIN).context, {"reason": "loan_limit_reached", "field": "loans"}, "motivo")
	t.eq(K.why(next.call(100, K.MIN))[1], "loan_limit_reached", "antes do limite de dívida")
	t.eq(K.why(next.call(K.BROADCAST, K.MIN - 1)), [Result.INVALID_ARGUMENT, "below_minimum_principal"], "pedido inválido continua sendo o primeiro motivo")
	var quote: Dictionary = TeamCredit.quote(team, slice, NOW, K.BROADCAST, K.MIN, 12).value
	t.eq([quote["allowed"], quote["reason"], quote["availableCents"]], [false, "loan_limit_reached", 40000000], "a cotação avisa, com limite de dívida sobrando")
	# Pago até a última parcela, sai da conta e continua na lista.
	var id: String = team["section"]["loans"][0]["id"]
	for i in 12:
		t.eq(K.why(next.call(K.BROADCAST, K.MIN))[1], "loan_limit_reached", "faltam %d parcelas" % (12 - i))
		team["section"]["loans"] = Loans.mark_paid(team["section"]["loans"], id, i, 50 + i)
	t.eq([team["section"]["loans"].size(), Loans.active_count(team["section"]["loans"])], [20, 19], "uma vaga")
	t.ok(next.call(K.BROADCAST, K.MIN), "outro no lugar")


## Caixa livre negativo não impede: as parcelas são obrigatórias (E7, A09).
func test_free_cash_is_no_barrier(t) -> void:
	var s := K.opened(100)
	K.owe(s, "folha", 900000000, D.at(12, 1))
	t.is_true(E.balance(s)["freeCashCents"] < -800000000, "caixa livre negativo")
	t.ok(K.take(s, K.MIN), "aceito")
	t.is_true(s.query(F.qry("economy:obligations")).value.filter(func(o: Dictionary) -> bool: return o["requester"] == "economy").all(
			func(o: Dictionary) -> bool: return not o["voluntary"] and o["phase"] == "installment"), "obrigatórias, na fase das parcelas")


## `loan_*` só pelo próprio `economy` (§4.4).
func test_internal_kinds(t) -> void:
	var s := K.opened(100000)
	var before := D.section(s, "economy")
	var internal := [Result.INVALID_ARGUMENT, "internal_kind"]
	for kind: String in LedgerKinds.INTERNAL:
		for event: Array in [["charge_requested", E.charge(kind, 10, "x")], ["income_requested", E.charge(kind, 10, "x")],
				["obligation_requested", E.commitment("x", [E.due(10, D.at(2, 1), "installment")], {"kind": kind})]]:
			t.eq(K.why(E.emit(s, [event])), internal, "%s em %s" % [kind, event[0]])
		t.eq(K.why(K.ask(s, "can_charge", {"kind": kind, "amountCents": 1})), internal, "%s na prévia" % kind)
	t.eq(D.section(s, "economy"), before, "nada mudou")
	# A obrigação guardada com tipo só imediato também é recusada.
	t.ok(LedgerKinds.resolve("loan_disbursement", LedgerKinds.INCOME), "o próprio economy resolve")


func test_malformed_commands(t) -> void:
	var s := K.opened(0)
	for payload: Dictionary in [{}, {"amountCents": K.MIN}, {"amountCents": 1e6, "termMonths": 12}, {"amountCents": K.MIN, "termMonths": "12"},
			{"amountCents": K.MIN, "termMonths": 12, "x": 1}]:
		t.fails(s.execute(F.cmd("economy:take_loan", payload)), Result.INVALID_ARGUMENT, "take_loan %s" % payload)
		t.fails(K.ask(s, "loan_quote", payload), Result.INVALID_ARGUMENT, "loan_quote %s" % payload)
	for payload: Dictionary in [{}, {"loanId": 3}, {"loanId": "loan:1", "x": 1}]:
		t.fails(s.execute(F.cmd("economy:repay_loan", payload)), Result.INVALID_ARGUMENT, "repay_loan %s" % payload)
	t.eq(K.why(K.repay(s, "loan:999")), [Result.NOT_FOUND, "unknown_loan"], "empréstimo desconhecido")


## A cotação usa a mesma conta da contratação.
func test_quote(t) -> void:
	var s := K.opened(0)
	var before := K.M.fingerprint(s)
	var quote: Dictionary = K.ask(s, "loan_quote", {"termMonths": 12, "amountCents": 60000000}).value
	t.eq([quote["installmentCents"], quote["totalInterestCents"], quote["availableCents"], quote["allowed"], quote["reason"]],
			[5330927, 3971127, 60000000, true, null], "no limite")
	var over: Dictionary = K.ask(s, "loan_quote", {"amountCents": 60000001, "termMonths": 12}).value
	t.eq([over["allowed"], over["reason"]], [false, "debt_limit_exceeded"], "acima")
	t.eq(K.M.fingerprint(s), before, "pura")
	K.take(s, 60000000)
	t.eq(s.query(F.qry("economy:obligations")).value.map(func(o: Dictionary) -> Array: return [o["amountCents"], o["dueAt"]]),
			quote["schedule"].slice(0, 11).map(func(i: Dictionary) -> Array: return [i["amountCents"], i["dueAt"]]), "parcelas iguais às cotadas")


func test_slice(t) -> void:
	var credit: Dictionary = E.slice()["credit"]
	t.eq(credit, {"monthlyInterestBp": 100, "termsMonths": [12, 24, 36], "debtLimitBp": 3000, "minimumPrincipalCents": K.MIN, "maxActiveLoans": 20,
			"crisisDays": 90, "insolvencyDays": 120}, "valores do catálogo")
	t.is_true(credit.is_read_only() and credit["termsMonths"].is_read_only(), "imutável")
	var payload := func() -> Dictionary: return F.reader().read_catalog(CatalogSchema.CREDIT).value["payload"].duplicate(true)
	for change: Array in [["multipleLoans", false, Result.NOT_IMPLEMENTED], ["earlyRepaymentReducesFutureInterest", false, Result.NOT_IMPLEMENTED],
			["status", "disabled", Result.NOT_IMPLEMENTED], ["monthlyInterestBp", 0, Result.INVALID_STATE]]:
		var bad: Dictionary = payload.call()
		bad["items"][0][change[0]] = change[1]
		t.fails(CreditRules.slice_from(bad), change[2], "%s = %s" % [change[0], change[1]])


## O catálogo recusa insolvência antes ou junto da crise e mínimo sem formato.
func test_catalog_rules(t) -> void:
	for value: String in ["90", "89"]:
		Cases.expect_reject(t, Cases.mutated(t, "credit.json", '"insolvencyDays": 120', '"insolvencyDays": ' + value), Result.INVALID_STATE,
				"insolvency_not_after_crisis", "insolvência %s" % value)
	Cases.expect_reject(t, Cases.mutated(t, "credit.json", '"crisisDays": 90', '"crisisDays": 0'), Result.INVALID_STATE, "out_of_range", "crise 0")
	Cases.expect_reject(t, Cases.mutated(t, "credit.json", '"maxActiveLoans": 20', '"maxActiveLoans": 0'), Result.INVALID_STATE, "out_of_range", "nenhum empréstimo")
	Cases.expect_reject(t, Cases.mutated(t, "credit.json", '"minimumPrincipalCents": "1000000"', '"minimumPrincipalCents": 1000000'), Result.INVALID_STATE,
			"money_not_string", "mínimo sem aspas")
	Cases.expect_reject(t, Cases.mutated(t, "credit.json", '"schemaVersion": 2', '"schemaVersion": 1'), Result.NOT_IMPLEMENTED, "unknown_schema_version", "schemaVersion 1")
