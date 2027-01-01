extends RefCounted
## A que entidade cada tipo de lançamento do razão pode se referir (DEV-026A §4.9,
## 08). Puro. O núcleo já conferiu que a referência existe ou existiu; aqui, só se
## ela combina com o tipo. Entidade encerrada continua válida, e obrigação paga
## sai com o ID da obrigação. Tipo novo ganha linha na entrega que o criar;
## `development` e `marketing` não têm recusa.

const StableId := preload("res://core/domain/values/stable_id.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Int64 := preload("res://core/domain/values/int64.gd")

const TEAM := "team"
const INSTANCE := "facility_instance"
const WORK := "facility_work"
const CONTRACT := "staff_contract"
const FUNDING := "academy_funding"
const OBLIGATION := "obligation"
const LOAN := "loan"
const PURCHASE := "facility_purchase"
## A multa sai no ato, pelo contrato, ou pela fila das vencidas, pela obrigação.
const ACCEPTED := {
	"investor_capital": ["investor"],
	"sponsor_income": ["sponsor_contract"],
	"broadcast_income": [TEAM],
	PURCHASE: [WORK, INSTANCE],
	LedgerKinds.FACILITY_SALE: [INSTANCE],
	LedgerKinds.FACILITY_CANCEL_REFUND: [WORK],
	"facility_maintenance": [OBLIGATION],
	"salary_capped": [CONTRACT, OBLIGATION],
	"salary_driver": [CONTRACT, OBLIGATION],
	"salary_other": [CONTRACT, OBLIGATION],
	LedgerKinds.CONTRACT_TERMINATION: [CONTRACT, OBLIGATION],
	LedgerKinds.TRANSFER_FEE: [CONTRACT],
	LedgerKinds.TRANSFER_INCOME: [CONTRACT],
	LedgerKinds.COMPENSATION_FEE: [CONTRACT],
	LedgerKinds.COMPENSATION_INCOME: [FUNDING],
	LedgerKinds.ACADEMY_FEE: [FUNDING, OBLIGATION],
	"loan_disbursement": [LOAN],
	"loan_prepayment": [LOAN],
	"loan_installment": [OBLIGATION],
}


## Índice do primeiro lançamento com referência que não é do tipo; -1 se não há.
## Compra citada pela instalação só existe na abertura, cujo custo total vem da
## prova (`infrastructure_cents`): o que passar dele foi inventado.
static func first_unexpected(ledger: Array, infrastructure_cents: int) -> int:
	var opening := 0
	for i in ledger.size():
		var entry: Dictionary = ledger[i]
		if not ACCEPTED.has(entry["kind"]):
			continue
		var id_namespace := StableId.namespace_of(entry["referenceId"])
		if not ACCEPTED[entry["kind"]].has(id_namespace):
			return i
		if entry["kind"] == PURCHASE and id_namespace == INSTANCE:
			var sum := Int64.subtract(opening, entry["amountCents"])
			if not sum.is_ok or sum.value > infrastructure_cents:
				return i
			opening = sum.value
	return -1
