extends RefCounted
## DEV-014 T08 e T10 — sequências aleatórias (semente fixa) de pedidos e turnos.
## T08: a cada passo, caixa = soma do razão, caixa nunca negativo e as contas do
## módulo iguais às refeitas aqui, sem as funções dele. T10: a mesma sequência
## aplicada pelas regras puras a uma equipe sintética dá os mesmos deltas.

const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const TeamEconomy := preload("res://core/domain/economy/team_economy.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const SEEDS: Array[int] = [1, 7, 20261224]
const ACTIONS := 60
const PHASE_OF := {"salary_capped": "payroll", "salary_other": "payroll", "facility_maintenance": "maintenance", "development": "monthly_decision"}


## Lista de ações: ["turn", horas] ou [sufixo, payload]. As datas são horas a
## partir do instante em que a ação roda, resolvidas por `_at`.
func _script(seed_value: int) -> Array:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var out: Array = []
	for i in ACTIONS:
		var amount := random.randi_range(1, 400)
		var key := "k%d" % random.randi_range(0, 9)
		match random.randi_range(0, 7):
			0, 1:
				out.append(["turn", random.randi_range(1, 72)])
			2:
				out.append(["income_requested", E.charge("sponsor_income", amount, key)])
			3:
				out.append(["charge_requested", E.charge(["development", "marketing"][amount % 2], amount, key, {"ifAffordable": amount % 3 == 0})])
			4:
				out.append(["obligation_cancelled", {"key": key}])
			_:
				var kind: String = PHASE_OF.keys()[random.randi_range(0, 3)]
				var installments: Array = []
				for n in random.randi_range(1, 4):
					installments.append(E.due(random.randi_range(1, 200), {"hours": random.randi_range(1, 200)}, PHASE_OF[kind], amount % 5 == 0))
				out.append([["obligation_requested", "obligation_replaced"][amount % 2], E.commitment(key, installments,
						{"kind": kind, "voluntary": kind == "development" or amount % 3 == 0, "ifAffordable": amount % 4 == 0})])
	return out


func _at(action: Array, now: Dictionary) -> Array:
	var out := action.duplicate(true)
	if typeof(out[1]) == TYPE_DICTIONARY:
		for i: Dictionary in out[1].get("installments", []):
			i["dueAt"] = SimInstant.add_hours(now, i["dueAt"]["hours"])
	return out


func test_conservation(t) -> void:
	var refused := 0
	var overdue := 0
	for seed_value in SEEDS:
		var s := E.career([E.client("staff")], 500)
		for raw: Array in _script(seed_value):
			var action := _at(raw, D.now(s))
			if action[0] == "turn":
				var turn := D.turn(s, action[1])
				if not turn.is_ok:
					t.ok(turn, "semente %d: o turno nunca falha" % seed_value)
			elif not E.emit(s, [action]).is_ok:
				refused += 1
			var problem := _broken(s)
			if not problem.is_empty():
				t.eq(problem, "", "semente %d depois de %s" % [seed_value, action])
			overdue = maxi(overdue, E.open(s, "overdue").size())
		t.eq([_broken(s), s.is_blocked()], ["", false], "semente %d" % seed_value)
	t.is_true(refused > 5 and overdue > 3, "a sequência passa por recusas (%d) e vencidas (%d)" % [refused, overdue])


## "" se tudo confere; senão, o que divergiu.
func _broken(s: RefCounted) -> String:
	var state := F.state(s)
	var cash: int = state["finance"]["cashCents"]
	if cash != E.ledger_sum(s) or cash < 0:
		return "caixa"
	var open := 0
	var reserved := 0
	var late := false
	var now := D.now(s)
	for o: Dictionary in E.section(s)["obligations"]:
		open += o["amountCents"] if o["dueAt"]["season"] == 1 else 0
		reserved += o["amountCents"] if o["kind"] in ["development", "salary_capped"] else 0
		late = late or o["status"] == "overdue"
		if (o["status"] == "pending") != (not SimInstant.is_before(o["dueAt"], now)) and not SimInstant.equals(o["dueAt"], now):
			return "situação"
	var spent := 0
	for entry: Dictionary in state["finance"]["ledger"]:
		spent -= entry["amountCents"] if entry["kind"] in ["development", "salary_capped"] else 0
	if E.balance(s)["freeCashCents"] != cash - open:
		return "caixa livre"
	var cap := E.cap(s)
	if [cap["spentCents"], cap["reservedCents"], cap["marginCents"]] != [spent, reserved, cap["capCents"] - spent - reserved]:
		return "teto"
	return "" if (E.section(s)["overdueSince"] != null) == late else "início do atraso"


func test_player_and_synthetic_team(t) -> void:
	for seed_value in SEEDS:
		var s := E.career([E.client("staff")], 500)
		var state := F.state(s)
		var team := {"cashCents": 500, "ledger": [], "categoryId": state["categoryId"], "nextEntityId": state["nextEntitySequence"],
				"section": Obligations.empty_section()}
		var known: int = state["finance"]["ledger"].size()
		for raw: Array in _script(seed_value):
			var now := D.position(s)
			var action := _at(raw, now["instant"])
			var same: bool
			if action[0] == "turn":
				var to: Dictionary = D.turn(s, action[1]).value["to"]
				_run_until(team, to)
				same = true
			else:
				same = E.emit(s, [action]).is_ok == _apply(team, _request(team, now, action))
			var after := F.state(s)
			var entries: Array = after["finance"]["ledger"].slice(known).map(_essence)
			if not same or entries != team["ledger"].map(_essence) or after["finance"]["cashCents"] != team["cashCents"] \
					or E.section(s) != team["section"] or after["nextEntitySequence"] != team["nextEntityId"]:
				t.is_true(false, "semente %d: divergiu depois de %s" % [seed_value, action])
				return
		t.is_true(team["ledger"].size() > 10, "semente %d: %d lançamentos iguais" % [seed_value, team["ledger"].size()])


func _essence(entry: Dictionary) -> Array:
	return [entry["kind"], entry["amountCents"], entry["referenceId"]]


func _request(team: Dictionary, now: Dictionary, action: Array) -> RefCounted:
	match action[0]:
		"charge_requested":
			return TeamEconomy.charge(team, E.slice(), now, "staff", action[1])
		"income_requested":
			return TeamEconomy.receive(team, E.slice(), now, action[1])
		"obligation_cancelled":
			return TeamEconomy.cancel(team, "staff", action[1])
	return TeamEconomy.commit(team, E.slice(), now, "staff", action[1], action[0] == "obligation_replaced")


## O que a entrega da IA fará com o efeito: livros próprios, sem a sessão.
func _apply(team: Dictionary, done: RefCounted) -> bool:
	if not done.is_ok:
		return false
	for p: Dictionary in done.value["postings"]:
		team["ledger"].append(p.merged({"season": 1}))
		team["cashCents"] += p["amountCents"]
	team["section"] = done.value["section"]
	team["nextEntityId"] += done.value["newIds"].size()
	return true


func _run_until(team: Dictionary, limit: Dictionary) -> void:
	while true:
		var due: Variant = Obligations.next_due(team["section"])
		if due == null or SimInstant.is_before(limit, due["at"]):
			return
		_apply(team, TeamEconomy.process_due(team, E.slice(), {"instant": due["at"], "phase": due["phase"]}))
