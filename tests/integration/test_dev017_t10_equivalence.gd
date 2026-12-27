extends RefCounted
## DEV-017 T10 — a mesma sequência aleatória (semente fixa) de empréstimos,
## quitações, gastos, receitas e meses, na carreira e nas regras puras de uma
## equipe sintética: mesmos lançamentos, seção, IDs e fim de carreira (A15).

const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const TeamCredit := preload("res://core/domain/economy/team_credit.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const SEEDS: Array[int] = [3, 11, 20261225]
const ACTIONS := 70
const BASE := 20000000  # limite de 6 milhões de centavos
const START_CASH := 300000


func _script(seed_value: int) -> Array:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var out: Array = []
	for i in ACTIONS:
		var amount := random.randi_range(1, 700000)
		if i == 15 and seed_value == SEEDS[-1]:  # impagável: esta termina em insolvência
			out.append(["obligation_requested", E.commitment("fim", [E.due(900000000, {"hours": 5})])])
		match random.randi_range(0, 8):
			0, 1, 2:
				out.append(["turn", random.randi_range(1, 8)])
			3:
				out.append(["take", K.MIN + amount - 1000, [12, 24, 36][amount % 3]])
			4:
				out.append(["repay", amount])
			5:
				out.append(["income_requested", E.charge("sponsor_income", amount, "k%d" % i)])
			6:
				out.append(["charge_requested", E.charge(["development", "marketing", "facility_purchase"][amount % 3], amount, "k%d" % i, {"ifAffordable": amount % 2 == 0})])
			_:
				out.append(["obligation_requested", E.commitment("k%d" % i, [E.due(amount, {"hours": random.randi_range(1, 900)})])])
	return out


func test_player_and_synthetic_team(t) -> void:
	var seen := {}
	for seed_value in SEEDS:
		var commercial := M.descriptor("commercial", {"queries": {"commercial:guaranteed_revenue": func(_v: Dictionary, _q) -> RefCounted:
			return K.Result.success({"season": 1, "amountCents": BASE})}})
		var s := E.career([E.client("staff"), commercial], START_CASH)
		var state := F.state(s)
		var known: int = state["finance"]["ledger"].size()
		# O razão da abertura entra só pelo tamanho: o número do lançamento é a baixa da parcela.
		var team := K.team({"cashCents": START_CASH, "ledger": state["finance"]["ledger"], "nextEntityId": state["nextEntitySequence"]})
		var ended := false
		for action: Array in _script(seed_value):
			var now := D.position(s)
			var r: RefCounted
			if action[0] == "turn":
				for i: int in action[1]:
					var turn := D.turn(s)
					if not turn.is_ok:
						break
					var got := _run_until(team, turn.value["to"])
					team = got[0]
					ended = ended or got[1]
			else:
				var pure := _pure(team, now, action)
				r = _play(s, action, team)
				var agreed: bool = r.is_ok == pure.is_ok and (r.is_ok or r.context.get("reason") == pure.context.get("reason"))
				if not ended and not agreed:
					t.eq(K.why(r), K.why(pure), "semente %d, %s" % [seed_value, action])
					return
				if pure.is_ok and not ended:
					team = K.apply(team, pure)
				seen[r.context.get("reason") if not r.is_ok else action[0]] = true
			var after := F.state(s)
			if after["finance"]["ledger"].slice(known).map(_essence) != team["ledger"].slice(known).map(_essence) or after["finance"]["cashCents"] != team["cashCents"] \
					or E.section(s) != team["section"] or after["nextEntitySequence"] != team["nextEntityId"] or (after["endedAt"] != null) != ended:
				t.is_true(false, "semente %d: divergiu depois de %s" % [seed_value, action])
				return
		t.is_true(E.section(s)["loans"].size() > 0, "semente %d: %d lançamentos e %d empréstimos iguais, encerrada: %s" % [seed_value,
				team["ledger"].size() - known, E.section(s)["loans"].size(), ended])
		seen["encerrada" if ended else "em curso"] = true
	for name: String in ["take", "repay", "debt_limit_exceeded", "insufficient_free_cash", "encerrada"]:
		t.is_true(seen.has(name), "a sequência passa por: %s" % name)


func _essence(entry: Dictionary) -> Array:
	return [entry["kind"], entry["amountCents"], entry["referenceId"], entry["entry"]]


## Empréstimo sorteado entre os que existem, ou um inexistente.
func _loan(team: Dictionary, pick: int) -> String:
	var loans: Array = team["section"]["loans"]
	return "loan:9999" if loans.is_empty() else loans[pick % loans.size()]["id"]


func _play(s: RefCounted, action: Array, team: Dictionary) -> RefCounted:
	match action[0]:
		"take":
			return K.take(s, action[1], action[2])
		"repay":
			return K.repay(s, _loan(team, action[1]))
	return E.emit(s, [_at(action, D.now(s))])


func _pure(team: Dictionary, now: Dictionary, raw: Array) -> RefCounted:
	var action := _at(raw, now["instant"])
	match action[0]:
		"take":
			return TeamCredit.take(team, E.slice(), now, BASE, action[1], action[2])
		"repay":
			return TeamCredit.repay(team, E.slice(), now, _loan(team, action[1]))
		"charge_requested":
			return TeamEconomy.charge(team, E.slice(), now, "staff", action[1])
		"income_requested":
			return TeamEconomy.receive(team, E.slice(), now, action[1])
	return TeamEconomy.commit(team, E.slice(), now, "staff", action[1], false)


func _at(action: Array, now: Dictionary) -> Array:
	var out := action.duplicate(true)
	if typeof(out[1]) == TYPE_DICTIONARY:
		for i: Dictionary in out[1].get("installments", []):
			i["dueAt"] = SimInstant.add_hours(now, i["dueAt"]["hours"])
	return out


## [equipe, a carreira terminou].
func _run_until(team: Dictionary, limit: Dictionary) -> Array:
	for _step in 1000:  # muito além de uma temporada: um marco repetido não trava o teste
		var due: Variant = Obligations.next_due(team["section"])
		if due == null or SimInstant.is_before(limit, due["at"]):
			break
		var done := TeamEconomy.process_due(team, E.slice(), {"instant": due["at"], "phase": due["phase"]})
		team = K.apply(team, done)
		if done.value["endsCareer"]:
			return [team, true]
	return [team, false]
