extends RefCounted
## O dinheiro das transferências contra o histórico das pessoas (DEV-025B §4.13). Puro;
## usado ao abrir e ao salvar. Multa zero não gera lançamento.

const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const Section := preload("res://core/domain/people/people_section.gd")


## Cada multa do razão do jogador é de uma transferência, com a mesma data, valor e
## contrato, e cada transferência dele com multa está no razão (C9). Na recebida, o
## contrato é o que acabou; na paga, o novo. Motivo da recusa, ou "".
static func player_problem(section: Dictionary, team_id: String, ledger: Array) -> String:
	var expected := {}
	for move: Dictionary in moves(section):
		for side: Array in [[move["fromTeamId"], LedgerKinds.TRANSFER_INCOME, move["contractId"], move["feeCents"]],
				[move["toTeamId"], LedgerKinds.TRANSFER_FEE, move["newContractId"], -move["feeCents"]]]:
			if side[0] == team_id and side[3] != 0:
				expected[_key(side[1], side[2], move["at"], side[3])] = true
	for entry: Dictionary in ledger:
		if entry["kind"] in [LedgerKinds.TRANSFER_INCOME, LedgerKinds.TRANSFER_FEE] \
				and not expected.erase(_key(entry["kind"], entry["referenceId"], entry, entry["amountCents"])):
			return "transfer_ledger_unfounded"
	return "" if expected.is_empty() else "transfer_without_ledger"


## {teamId: {temporada: {incomeCents, feeCents}}} do histórico, só de quem teve alguma.
static func by_team(section: Dictionary) -> Dictionary:
	var out := {}
	for move: Dictionary in moves(section):
		for side: Array in [[move["fromTeamId"], "incomeCents"], [move["toTeamId"], "feeCents"]]:
			var season: Dictionary = out.get_or_add(side[0], {}).get_or_add(move["at"]["season"], {"incomeCents": 0, "feeCents": 0})
			season[side[1]] += move["feeCents"]
	return out


## [{at, fromTeamId, toTeamId, contractId: o que acabou, newContractId, feeCents}].
static func moves(section: Dictionary) -> Array:
	var out: Array = []
	for p: Dictionary in section["persons"]:
		var history: Array = p["history"]
		for i in range(1, history.size() - 1):
			if history[i]["kind"] == Section.TRANSFERRED:
				var data: Dictionary = history[i]["data"]
				out.append({"at": history[i]["at"], "fromTeamId": data["teamId"], "toTeamId": data["toTeamId"], "contractId": data["contractId"],
						"newContractId": history[i + 1]["data"]["contractId"], "feeCents": data["feeCents"]})
	return out


static func _key(kind: String, contract_id: String, date: Dictionary, cents: int) -> String:
	return "%s|%s|%d|%d" % [kind, contract_id, SimDate.days_from_origin(date), cents]
