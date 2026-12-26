extends RefCounted

const Context := preload("res://tests/support/test_context.gd")
const Inputs := preload("res://tests/experiments/economic_balance/economic_inputs.gd")
const Rules := preload("res://tests/experiments/economic_balance/economic_rules.gd")
const H := preload("res://tests/experiments/economic_balance/hypotheses.gd")
const Ledger := preload("res://tests/experiments/economic_balance/ledger.gd")
const Track := preload("res://tests/experiments/economic_balance/trajectory.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Money := preload("res://core/domain/values/money.gd")
const Result := preload("res://core/contracts/result.gd")


func test_catalog_inputs_and_initial_construction(t: Context) -> void:
	var input := Inputs.catalog_data()
	t.ok(input, "catálogos reais válidos")
	var data: Dictionary = input.value
	t.eq(data["investor_profiles"].size(), 5, "todos os perfis")
	for tier in range(3):
		var scenario := _new(data, tier)
		t.is_true(scenario.month(1, 1), "janeiro operacional")
		var cap: int = [2_500_000_000, 7_500_000_000, 20_000_000_000][tier]
		t.eq(scenario.cap, cap, "teto do catálogo")
		var build: int = [140_000_000, 245_000_000, 385_000_000][tier]
		t.eq(scenario.book.flows["construction"], build, "custo inicial atômico por nível")
		t.eq(scenario.gross_assets, build, "patrimônio pelo desembolso")
		t.eq(scenario.book.flows["maintenance"], 2_800_000 * (tier + 1), "manutenção mensal")
		t.eq(scenario.book.consumed, scenario.book.flows["staff_in"], "construção e manutenção fora do teto")
		t.is_true(not scenario.investor_id.is_empty(), "oferta inicial associada ao investidor real")


func test_conservation_and_int64_overflow(t: Context) -> void:
	var book := Ledger.new()
	t.ok(book.credit("tv", 1_000), "receita")
	t.ok(book.due("gp", 800, 1), "custo no teto")
	t.ok(book.due("maintenance", 500, 1), "custo fora do teto")
	book.settle()
	t.eq(book.cash, 0, "pagamento parcial sem caixa negativo")
	t.eq(book.overdue(), 300, "obrigação remanescente")
	t.eq(book.consumed, 800, "teto pelo custo incorrido")
	t.ok(book.credit("tv", 400), "segundo crédito")
	book.settle()
	t.eq(book.cash, 100, "saldo depois da liquidação")
	t.eq(book.flows["tv"] - book.flows["paid"], book.cash, "conservação")
	t.eq(book.oldest(), -1, "recompõe após liquidar")
	book = Ledger.new()
	t.ok(book.credit("tv", Int64.MAX), "limite superior de int64")
	t.fails(book.credit("tv", 1), Result.OVERFLOW, "overflow de crédito")
	t.eq(book.cash, Int64.MAX, "overflow deixa saldo intacto")
	t.ok(book.due("gp", Int64.MAX, 0), "contas a pagar no limite")
	t.fails(book.due("gp", 1, 1), Result.OVERFLOW, "overflow de obrigação")
	t.eq(book.overdue(), Int64.MAX, "overflow deixa obrigações intactas")
	t.fails(Money.apply_ratio(Int64.MAX, 103, 100, Rules.ROUND), Result.OVERFLOW, "inflação fora de faixa")
	t.fails(Rules.payment(Int64.MAX, 36), Result.OVERFLOW, "empréstimo fora da faixa")


func test_fines_bonuses_prizes_and_cap_reserve(t: Context) -> void:
	for gap in range(8):
		var expected: int = [0, -5, -10, -20, -30, -40, -50, -50][gap]
		t.eq(Rules.investor_adjustment(10_000, 2, 2 + gap), expected * 100, "multa pela posição")
	t.eq(Rules.investor_adjustment(10_000, 6, 4), 1_000, "bônus progressivo")
	t.eq(Rules.investor_adjustment(10_000, 12, 1), 2_500, "bônus limitado")
	t.eq(Rules.championship(400, 50, 16, 16), 50, "prêmio no extremo")
	t.eq(Rules.championship(400, 50, 16, 2), 377, "interpolação explícita")
	t.eq(Rules.available_cap(1000, 700, 300), 0, "sem margem após compromissos")
	t.eq(Rules.available_cap(1000, 700, 301), 0, "não permite gasto adicional")
	t.eq(Rules.available_cap(1000, 700, 299), 1, "fronteira exata")
	t.eq(Rules.available_cap(0, Int64.MAX, Int64.MAX), 0, "limite sem wrap em extremos")
	t.eq(Rules.credit_limit(Int64.MAX), 2_767_011_611_056_432_742, "30% truncado sem overflow")


func test_terms_aggregate_credit_amortization_and_early_payment(t: Context) -> void:
	var data: Dictionary = Inputs.catalog_data().value
	var track := _new(data, 0)
	t.is_true(track.month(1, 1), "abertura")
	track.guaranteed = 1_000_000
	track._open_loan(200_000, 12)
	track._open_loan(200_000, 24)
	t.eq(track.debt(), 200_000, "teste de capacidade barra segunda parcela")
	track.assumptions = H.BASE.duplicate()
	track.assumptions["service_share_pct"] = 100
	track._open_loan(200_000, 24)
	t.eq(track.debt(), 300_000, "saldo agregado limitado a 30%")
	track._open_loan(1, 36)
	t.eq(track.debt(), 300_000, "bloqueia acima do limite")
	track.cash_capacity = track.book.cash
	track._early_pay(5)
	t.eq(track.debt(), 0, "quitação antecipada liquida principal")
	t.eq(track.book.flows["principal_paid"], 300_000, "somente saldo antecipado")
	t.eq(track.book.flows.get("interest", 0), 0, "sem juros futuros na antecipação")
	for term in Rules.TERMS:
		var note: Dictionary = Rules.loan(1_000_000, term).value
		var principal := 0
		var interest := 0
		for installment in range(term):
			var bill := Rules.installment(note)
			if installment < term - 1:
				t.eq(bill["principal"] + bill["interest"], note["fixed"], "parcela fixa antes da última")
			note["overdue"] -= bill["principal"]
			principal += bill["principal"]
			interest += bill["interest"]
		t.eq(note["scheduled"], 0, "amortização completa ao vencer")
		t.eq(principal, 1_000_000, "conservação do principal")
		t.is_true(interest > 10_000, "contrato integral acumula juros acima do primeiro mês")
	var unpaid: Dictionary = Rules.loan(1_000_000, 12).value
	var bill := Rules.installment(unpaid)
	t.eq(unpaid["scheduled"] + unpaid["overdue"], 1_000_000, "vencimento sem pagamento preserva dívida")
	t.eq(Rules.installment(unpaid)["interest"], bill["interest"], "juros sobre saldo ainda em aberto")


func test_inflation_contracts_and_rollover(t: Context) -> void:
	var data: Dictionary = Inputs.catalog_data().value
	var track := _new(data, 0)
	for month in range(1, 13):
		t.is_true(track.month(1, month), "primeira temporada")
	var old_cap := track.cap
	var old_cash := track.book.cash
	var payroll := track._payroll()
	var investor_payment: int = track._investor["annual"]
	t.eq(track.races, 24, "24 corridas")
	t.is_true(track.month(2, 1), "abertura da segunda temporada")
	t.eq(track.cap, Rules.ratio(old_cap, 103), "teto indexado")
	t.eq(track._payroll(), payroll, "contrato salarial vigente sem correção")
	t.eq(track.book.flows["investment"], investor_payment, "contrato do investidor vigente")
	t.eq(track.book.consumed, track.book.flows["staff_in"], "reinício do consumo")
	var credits: int = track.book.flows["investment"] + track.book.flows["tv"] + track.book.flows.get("sponsor", 0)
	t.eq(track.book.cash, old_cash + credits - track.book.flows["paid"], "saldo carregado integral")
	t.eq(track.book.flows["maintenance"], Rules.ratio(track._facilities.values().reduce(
		func(total: int, f: Dictionary) -> int: return total + f["level"] * f["record"]["baseMonthlyMaintenanceCents"], 0), 103),
		"manutenção reajustada")


func test_insolvency_without_expected_revenues(t: Context) -> void:
	var book := Ledger.new()
	t.is_false(book.expired(999), "caixa zero sem vencimento")
	t.ok(book.due("staff_out", 100, 20), "primeira obrigação")
	t.is_false(book.expired(109), "prazo ainda aberto aos 89 dias")
	t.is_true(book.expired(110), "expira em 90 dias")
	t.ok(book.credit("tv", 100), "liquida antes do encerramento")
	book.settle()
	t.is_false(book.expired(110), "recuperação com pagamento integral")
	var config := H.BASE.duplicate()
	config.merge({"sponsor_probability": 0, "investor_probability": 0, "tv_enabled": false,
		"prizes_enabled": false, "investor_years": 1}, true)
	var track := _new(Inputs.catalog_data().value, 0, config)
	for year in range(1, 20):
		for month in range(1, 13):
			if not track.month(year, month):
				break
		if track.expired_day >= 0:
			break
	t.is_true(track.expired_day > 365, "exaustão de caixa após contrato, sem injeção gratuita")
	t.eq(track.expired_day - track.book.oldest(), 90, "prazo em dias corridos")
	t.eq(track.guaranteed, 0, "nenhuma receita assumida na projeção de crédito")
	t.eq(track.project_capacity, 0, "inadimplência bloqueia expansão")


func test_reproducible_and_bounds(t: Context) -> void:
	var data: Dictionary = Inputs.catalog_data().value
	var a := _new(data, 2)
	var b := _new(data, 2)
	for year in range(1, 6):
		for month in range(1, 13):
			t.eq(a.month(year, month), b.month(year, month), "mesmo estado de execução")
			t.eq(a.book.flows, b.book.flows, "mesmas receitas e despesas")
			t.eq(a.book.cash, b.book.cash, "mesmo saldo")
			t.is_true(a.book.consumed + a.reserve_cap <= a.cap, "compromissos cobertos pelo teto")
			t.is_true(a.book.cash >= 0, "saldo sem descoberto")


func _new(data: Dictionary, tier: int, config: Dictionary = H.BASE) -> Track:
	var track := Track.new()
	track.configure(data, tier, 0, H.STRATEGIES[2], H.BASE if config.is_empty() else config, 123456)
	return track


func test_settlement_overflow_does_not_move_second_payment(t: Context) -> void:
	var book := Ledger.new()
	t.ok(book.credit("tv", Int64.MAX), "primeiro crédito")
	t.ok(book.due("staff_out", Int64.MAX, 1), "primeira obrigação")
	t.ok(book.settle(), "primeira liquidação")
	t.ok(book.credit("sponsor", 1), "outro tipo de receita permite novo crédito")
	t.ok(book.due("maintenance", 1, 1), "outra obrigação ainda cabe")
	t.fails(book.settle(), Result.OVERFLOW, "total periódico de pagamentos excederia int64")
	t.eq(book.cash, 1, "caixa do segundo pagamento intacto")
	t.eq(book.overdue(), 1, "obrigação do segundo pagamento intacta")
	t.eq(book.flows["paid"], Int64.MAX, "total pago intacto")


func test_config_and_initial_funding(t: Context) -> void:
	var data: Dictionary = Inputs.catalog_data().value
	var config := H.BASE.duplicate()
	config["facility_month"] = 13
	t.fails(Track.new().configure(data, 0, 0, H.STRATEGIES[0], config, 1),
		Result.INVALID_ARGUMENT, "mês fora da faixa")
	t.fails(Track.new().configure(data, 0, 0, H.STRATEGIES[0], H.BASE, Int64.MAX),
		Result.INVALID_ARGUMENT, "semente inválida antes da soma")
	t.fails(Rules.loan(100, 18), Result.INVALID_ARGUMENT, "prazo fora da faixa")
	var track := _new(data, 0)
	track._funding = track._funding.duplicate()
	track._funding["capitalCents"] = 1
	t.is_false(track.month(1, 1), "capital insuficiente antes da transmissão")
	t.fails(track.failure, Result.INVALID_STATE, "falha explícita de configuração financeira")
	t.eq(track.gross_assets, 0, "sem ativo fictício")
	t.eq(track.book.cash, 1, "sem pagamento parcial de instalações")


func test_updated_reserve_and_sequential_optional_expenses(t: Context) -> void:
	var track := _new(Inputs.catalog_data().value, 0)
	t.is_true(track.month(1, 1), "primeiro mês")
	var before := track.cash_capacity
	var principal := 12_000_000
	track._open_loan(principal, 24)
	t.eq(track.debt(), principal, "empréstimo aceito")
	var service: int = Rules.payment(principal, 24).value
	t.eq(track.cash_capacity, before + principal - service * track.strategy["reserve"], "colchão reserva parcelas novas")
	track.guaranteed = 0
	var available := track.cash_capacity
	track._spend_regulated("components", available + 1, 32)
	t.eq(track.cash_capacity, 0, "primeira despesa usa somente caixa livre")
	var cash := track.book.cash
	track._spend_regulated("external", 100, 32)
	track._facility_project(32)
	t.eq(track.book.cash, cash, "segunda despesa e obra respeitam colchão no mesmo mês")
	t.eq(track.blocked, 101, "registra demanda recusada")
	t.eq(track._facilities["facility:research_aero"]["ready"], -1, "obra sem caixa não inicia")


func test_championship_ties_round_final_value(t: Context) -> void:
	t.eq(Rules.championship(3, 2, 3, 2), 3, "2,5 arredondado sobre o prêmio final")
	t.eq(Rules.championship(3, 2, 3, 1), 3, "campeão")
	t.eq(Rules.championship(3, 2, 3, 3), 2, "último")
