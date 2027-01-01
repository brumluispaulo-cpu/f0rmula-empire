extends RefCounted
## Multas de rescisão em aberto contra o histórico das pessoas (DEV-021C §4.6), e a
## folha de quem já saiu, por rescisão ou transferência: o
## `economy` as guarda, e só o `people` sabe da rescisão. Pura; usada ao abrir e
## ao salvar. Uma multa apagada do arquivo é indistinguível de uma já paga.

const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Section := preload("res://core/domain/people/people_section.gd")

const REQUESTER := "people"


## `obligations` é a resposta de `economy:obligations`. Motivo da recusa, ou "".
static func restored_problem(section: Dictionary, obligations: Array) -> String:
	var ended := _endings(section)
	for o: Dictionary in obligations:
		if o["requester"] != REQUESTER:
			continue
		var entry: Dictionary = ended.get(o["key"], {})
		if o["kind"] == LedgerKinds.CONTRACT_TERMINATION:
			if entry.is_empty() or entry["kind"] != Section.TERMINATED or entry["data"]["penaltyCents"] != o["amountCents"] \
					or not SimInstant.equals(o["dueAt"], Obligations.next_first_day(entry["at"])):
				return "termination_debt_unfounded"
		elif not entry.is_empty() and o["status"] == Obligations.PENDING:
			return "terminated_payroll_pending"  # o vencido, sim, continua devido (C4)
	return ""


## {ID do contrato: registro da rescisão ou da transferência que o encerrou}.
static func _endings(section: Dictionary) -> Dictionary:
	var out := {}
	for p: Dictionary in section["persons"]:
		for entry: Dictionary in p["history"]:
			if entry["kind"] != Section.HIRED:
				out[entry["data"]["contractId"]] = entry
	return out
