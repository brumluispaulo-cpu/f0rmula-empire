extends RefCounted
## Tipos de lançamento do razão (DEV-014 §4.2): tabela fechada, com sinal,
## classe do teto, fase em que vence e se o compromisso pode ser obrigatório.
## Os de crédito são da DEV-017 §4.4, os de patrimônio, da DEV-018 §4.4, e as
## multas de contrato, da DEV-021 §4.5, a mensalidade da academia, da DEV-023 §4.3; a compensação por jovem e a parcela da
## dívida reestruturada, da DEV-025B §4.9. Tipo novo só entra por uma entrega que revise a tabela da especificação.
##
## `capClass` é o ID em `catalog:cost_cap_scope`; "" = entrada ou crédito, sem
## classe. `phase` "" = só imediato: pedido de compromisso é recusado. `deferredPhase`,
## só na multa de rescisão, é a fase da obrigação que o próprio `economy` registra
## no lugar da cobrança quando há conta vencida (DEV-021C §4.3). Se a classe está dentro do teto quem diz é o catálogo (cost_cap.gd), nunca aqui.

const Result := preload("res://core/contracts/result.gd")

const INCOME := 1
const EXPENSE := -1
const FACILITY_SALE := "facility_sale"
const FACILITY_CANCEL_REFUND := "facility_cancel_refund"
const CONTRACT_TERMINATION := "contract_termination"
const TRANSFER_FEE := "transfer_fee"
const TRANSFER_INCOME := "transfer_income"
const ACADEMY_FEE := "academy_fee"
const COMPENSATION_FEE := "academy_compensation_fee"
const COMPENSATION_INCOME := "academy_compensation_income"
const RESTRUCTURED := "restructured_installment"
const _CLASS := "cost_cap_class:"

const KINDS := {
	"investor_capital": {"sign": INCOME, "capClass": "", "phase": "income", "canBeMandatory": false},
	"sponsor_income": {"sign": INCOME, "capClass": "", "phase": "income", "canBeMandatory": false},
	"broadcast_income": {"sign": INCOME, "capClass": "", "phase": "income", "canBeMandatory": false},
	"facility_purchase": {"sign": EXPENSE, "capClass": _CLASS + "facilities", "phase": "construction",
			"canBeMandatory": false},  # 029A.26
	"facility_maintenance": {"sign": EXPENSE, "capClass": _CLASS + "facilities", "phase": "maintenance",
			"canBeMandatory": true},  # 029A.26
	"salary_capped": {"sign": EXPENSE, "capClass": _CLASS + "capped_department_salaries", "phase": "payroll",
			"canBeMandatory": true},  # 029A.27
	"salary_driver": {"sign": EXPENSE, "capClass": _CLASS + "driver_salaries", "phase": "payroll",
			"canBeMandatory": true},  # 029A.27
	"salary_other": {"sign": EXPENSE, "capClass": _CLASS + "other_department_salaries", "phase": "payroll",
			"canBeMandatory": true},  # 029A.27
	"development": {"sign": EXPENSE, "capClass": _CLASS + "development_manufacturing_engineering",
			"phase": "monthly_decision", "canBeMandatory": false},  # 015.18
	"marketing": {"sign": EXPENSE, "capClass": _CLASS + "marketing", "phase": "monthly_decision",
			"canBeMandatory": false},  # ECO-003-D29
	ACADEMY_FEE: {"sign": EXPENSE, "capClass": _CLASS + "driver_development_fees", "phase": "payroll", "canBeMandatory": true},
	FACILITY_SALE: {"sign": INCOME, "capClass": "", "phase": "income", "canBeMandatory": false},
	FACILITY_CANCEL_REFUND: {"sign": INCOME, "capClass": "", "phase": "income", "canBeMandatory": false},
	CONTRACT_TERMINATION: {"sign": EXPENSE, "capClass": _CLASS + "contract_termination_fees", "phase": "", "canBeMandatory": false,
			"deferredPhase": "payroll"},
	TRANSFER_FEE: {"sign": EXPENSE, "capClass": _CLASS + "contract_termination_fees", "phase": "", "canBeMandatory": false},
	TRANSFER_INCOME: {"sign": INCOME, "capClass": "", "phase": "", "canBeMandatory": false},
	COMPENSATION_FEE: {"sign": EXPENSE, "capClass": _CLASS + "contract_termination_fees", "phase": "", "canBeMandatory": false},
	COMPENSATION_INCOME: {"sign": INCOME, "capClass": "", "phase": "", "canBeMandatory": false},
	RESTRUCTURED: {"sign": EXPENSE, "capClass": "", "phase": "installment", "canBeMandatory": true},
	"loan_disbursement": {"sign": INCOME, "capClass": "", "phase": "", "canBeMandatory": false},
	"loan_installment": {"sign": EXPENSE, "capClass": "", "phase": "installment", "canBeMandatory": true},
	"loan_prepayment": {"sign": EXPENSE, "capClass": "", "phase": "", "canBeMandatory": false},
}
## Só o próprio `economy` lança (DEV-017 §4.4): pedido de outro módulo é recusado.
const INTERNAL: Array[String] = ["loan_disbursement", "loan_installment", "loan_prepayment", RESTRUCTURED]
## Só uma rival pode ter (DEV-025B §4.9): a linha ou a obrigação na equipe do jogador é
## recusada.
const RIVAL_ONLY: Array[String] = [RESTRUCTURED]
## Dependem de resultado oficial de corrida (GP-06): conhecidos, ainda sem regra.
const BLOCKED: Array[String] = ["race_prize", "investor_settlement"]


## A linha da tabela, se `kind` existe, está liberado e tem o sinal pedido.
static func resolve(kind: Variant, sign_wanted: int) -> Result:
	if typeof(kind) == TYPE_STRING and BLOCKED.has(kind):
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "official_result_required", "field": "kind"})
	if typeof(kind) != TYPE_STRING or not KINDS.has(kind):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unknown_ledger_kind", "field": "kind"})
	if KINDS[kind]["sign"] != sign_wanted:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "ledger_kind_wrong_direction", "field": "kind"})
	return Result.success(KINDS[kind])


## Como `resolve`, para o tipo que veio num pedido de outro módulo.
static func resolve_request(kind: Variant, sign_wanted: int) -> Result:
	if typeof(kind) == TYPE_STRING and INTERNAL.has(kind):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "internal_kind", "field": "kind"})
	return resolve(kind, sign_wanted)


## Índice do primeiro lançamento com tipo fora da tabela ou sinal contrário; -1 se
## não há. Os `known` primeiros já foram aprovados e não são percorridos.
static func first_unexpected(ledger: Array, known: int = 0) -> int:
	var signs := {}
	for kind: String in KINDS:
		signs[kind] = KINDS[kind]["sign"]
	for i in range(known, ledger.size()):
		var entry: Dictionary = ledger[i]
		if signi(entry["amountCents"]) != signs.get(entry["kind"], 2):
			return i
	return -1


## Quantos lançamentos do começo de `ledger` são os de `approved`, os mesmos
## objetos: todos ou nenhum. O razão só cresce (CareerLedger.check_growth).
static func known_entries(ledger: Array, approved: Array) -> int:
	if ledger.size() < approved.size():
		return 0
	for i in approved.size():
		if not is_same(ledger[i], approved[i]):
			return 0
	return approved.size()
