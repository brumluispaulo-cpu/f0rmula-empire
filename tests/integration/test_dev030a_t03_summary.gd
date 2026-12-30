extends RefCounted
## DEV-030A T03 — resumo do último avanço: cada bloco, vazio, vários turnos, falha no
## meio e a conta do caixa fechada (§4.4).

const Result := preload("res://core/contracts/result.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Setup := preload("res://ui/composition/localization_setup.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const Fac := preload("res://tests/fixtures/modules/facilities_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/time/advance_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


## Entradas mais saídas = variação do caixa, em cada avanço e na soma deles.
func _closes(t, runs: Array, first_cash: int, last_cash: int, label: String) -> void:
	var total := 0
	for r: Dictionary in runs:
		var cash: Dictionary = r["summary"]["cash"]
		var parts := 0
		for line: Dictionary in cash["income"] + cash["expense"]:
			parts += line["amountCents"]
		if not (cash["incomeCents"] + cash["expenseCents"] == cash["changeCents"] and parts == cash["changeCents"]
				and cash["afterCents"] - cash["beforeCents"] == cash["changeCents"]):
			t.is_true(false, "%s, até %s: não fecha" % [label, r["to"]])
		total += cash["changeCents"]
	t.eq(total, last_cash - first_cash, "%s: soma dos avanços" % label)
	t.is_true(runs.any(func(r: Dictionary) -> bool: return not r["summary"]["cash"]["expense"].is_empty())
			and runs.any(func(r: Dictionary) -> bool: return not r["summary"]["cash"]["income"].is_empty()), "%s: há entradas e saídas" % label)


func test_a_year_closes(t) -> void:
	var s := P.career()
	L.go(s, D.at(1, 1, 1))
	L.sign_all(s)
	P.hire(s, P.MECHANIC, 2)
	var before: int = E.balance(s)["cashCents"]
	_closes(t, L.year(s), before, E.balance(s)["cashCents"], "ano")


func test_a_broke_year_closes(t) -> void:
	var s := L.broke()
	var before: int = E.balance(s)["cashCents"]
	var runs := L.year(s)
	_closes(t, runs, before, E.balance(s)["cashCents"], "sem caixa")
	var stops := runs.filter(func(r: Dictionary) -> bool: return not r["summary"]["mandatory"].is_empty())
	t.eq(stops.map(func(r: Dictionary) -> Array: return r["summary"]["mandatory"]), [["overdue"], ["crisis"], ["insolvency"]], "o que parou cada um")
	t.eq(stops.map(func(r: Dictionary) -> int: return r["summary"]["overdue"].size()), [1, 0, 0], "a conta só é nova uma vez")
	t.eq(stops[0]["summary"]["overdue"][0].merged({"id": ""}, true), {"id": "", "kind": "salary_other", "amountCents": L.UNPAYABLE, "dueAt": D.at(3, 1)}, "qual conta")


## Resumo do mês inteiro, não do último turno: os 31 dias de lançamentos entram.
func test_many_turns_in_one_summary(t) -> void:
	var s := P.career()
	L.go(s, D.at(1, 1, 1))
	L.sign_all(s)
	L.owe(s, "a", 1000, D.at(1, 3))
	L.owe(s, "b", 20, D.at(1, 25))
	var before: int = F.state(s)["finance"]["ledger"].size()
	var r := L.run(s)
	t.eq(r["to"], D.at(1, 31, 23), "um mês, vários turnos")
	t.eq(r["summary"]["cash"]["expense"], [{"kind": "salary_other", "amountCents": -1020}], "somado por tipo")
	t.eq(F.state(s)["finance"]["ledger"].size() - before, 2, "dois lançamentos")


func test_nothing_new(t) -> void:
	var s := P.career()
	L.go(s, D.at(1, 5))
	var r := L.run(s, "turn")
	t.eq(r["summary"], {"cash": {"beforeCents": r["summary"]["cash"]["beforeCents"], "afterCents": r["summary"]["cash"]["beforeCents"], "changeCents": 0,
			"incomeCents": 0, "expenseCents": 0, "income": [], "expense": []}, "overdue": [], "answers": [], "offers": 0, "works": [], "mandatory": []}, "nada")


func test_answers_accepted_and_refused(t) -> void:
	var s := P.career()
	L.go(s, D.at(1, 3))
	var old := P.propose(s, P.MECHANIC)
	L.go(s, D.at(1, 5))
	var good := P.propose(s, P.ADMINISTRATIVE)
	var bad: Dictionary = P.available(s, P.MECHANIC, 1)[0]
	P.offer(s, bad["personId"], 1)
	var driver := P.propose_driver(s, P.TITULAR)
	var answers: Array = L.run(s)["summary"]["answers"]
	t.is_false(answers.any(func(a: Dictionary) -> bool: return a["personId"] == old["personId"]), "a de antes não volta")
	var by_id := {}
	for a: Dictionary in answers:
		by_id[a["personId"]] = a
	t.eq(by_id.size(), 3, "três respostas")
	t.eq(by_id[good["personId"]], {"personId": good["personId"], "name": good["name"], "functionId": P.ADMINISTRATIVE, "role": "", "accepted": true, "reason": null}, "aceita")
	t.eq([by_id[bad["personId"]]["accepted"], by_id[bad["personId"]]["reason"], by_id[bad["personId"]]["name"]], [false, "below_asking", bad["name"]], "recusada, com motivo e nome")
	t.eq([by_id[driver["personId"]]["functionId"], by_id[driver["personId"]]["role"]], ["", "titular"], "piloto não tem função")


func test_new_offers(t) -> void:
	var s := P.career()
	L.go(s, D.at(1, 31, 23))
	var r := L.run(s)
	t.eq(r["summary"]["offers"], P.ask(s, "commercial:offers").value["slots"].map(func(x: Dictionary) -> int: return x["offers"].size()).reduce(
			func(a: int, b: int) -> int: return a + b), "todas as de fevereiro; as de janeiro venceram")
	t.is_true(r["summary"]["offers"] > 0, "há ofertas")
	t.eq(L.run(s)["summary"]["offers"], 0, "não são novas outra vez")


func test_finished_works(t) -> void:
	var s := P.career()
	t.ok(Fac.build(s, Fac.TRAINING), "construção")
	t.ok(Fac.upgrade(s, "facility:garage"), "melhoria")
	var due := {}
	for w: Dictionary in Fac.ask(s, "works").value:
		due[w["completesAt"]] = due.get(w["completesAt"], []) + [{"facilityId": w["facilityId"], "level": w["targetLevel"]}]
	var seen: Array = []
	for r: Dictionary in L.year(s):
		var works: Array = r["summary"]["works"]
		if not works.is_empty():
			t.eq([works, r["to"], r["summary"]["mandatory"]], [due.get(r["to"]), r["to"], ["work"]], "a obra para no dia dela")
			seen.append_array(works)
	t.eq(seen.size(), 2, "cada uma aparece uma vez, no avanço em que terminou")


## Falha num passo: o resumo traz o que aconteceu até ali.
func test_failure_in_the_middle(t) -> void:
	var refuse := func(ctx: Dictionary, keys: Array, _e) -> Result:
		return Result.failure(Result.INVALID_STATE, {"reason": "x"}) if keys == ["bad"] else M.outcome(ctx["section"])
	var s := P.career([], [D.owner("alpha", [D.item(D.at(1, 9), "notice", "bad")], refuse)])
	L.go(s, D.at(1, 1, 1))
	L.sign_all(s)
	L.owe(s, "a", 1000, D.at(1, 3))
	L.owe(s, "b", 20, D.at(1, 8))
	var r := L.run(s)
	t.eq([r["stoppedBy"], r["summary"]["cash"]["changeCents"]], ["error", -1020], "os dois pagamentos, um deles no turno que falhou")


## Todo tipo do razão tem texto nos dois idiomas.
func test_everything_has_a_text(t) -> void:
	for language: String in ["pt_BR", "en"]:
		var modules: Dictionary = Setup.tables()[language]["MODULES"]
		for kind: String in LedgerKinds.KINDS:
			t.is_true(modules.has("economy.ledger." + kind), "%s: %s" % [language, kind])
