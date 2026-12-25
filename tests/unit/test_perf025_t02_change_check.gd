extends RefCounted
## PERF-025 T02 — a conferência do que mudou dá sempre o resultado da conferência
## inteira. Oráculo: a própria validação do `economy` sem o estado aprovado.

const Result := preload("res://core/contracts/result.gd")
const EconomyModule := preload("res://modules/economy/economy_module.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const Loans := preload("res://core/domain/economy/loans.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")

const CASES := 1500


## Uma carreira com obrigações, um empréstimo, uma parcela já paga e uma vencida.
func _approved(t) -> Dictionary:
	var s := K.opened(5000000)
	t.ok(K.take(s, K.MIN, 12), "empréstimo")
	for i in 4:
		t.ok(E.emit(s, [["obligation_requested", E.commitment("folha:%d" % i, range(2, 9).map(func(m: int) -> Dictionary:
				return E.due(1000 + i, D.at(m, 1))))]]), "compromisso")
	t.ok(K.owe(s, "sem_caixa", 1000000000000, D.at(2, 20)), "uma que não se paga")
	C.go_to(s, D.at(3, 1, 5))
	t.eq(E.open(s, Obligations.OVERDUE), ["sem_caixa#0"], "vencida")
	var snap: Dictionary = s.capture_snapshot().value["payload"]
	return {"section": snap["modules"]["economy"]["data"], "career": snap["state"]}


func _verdict(d: Dictionary, section: Dictionary, career: Dictionary, approved: Variant) -> Array:
	var r: Result = d["validateSection"].call(section, {"career": career, "approved": approved})
	return [r.is_ok, r.code, r.context]


## Uma mudança sorteada, legítima ou não, sobre partes compartilhadas com `before`.
func _change(rng: RandomNumberGenerator, section: Dictionary, career: Dictionary) -> String:
	var obligations: Array = section["obligations"].duplicate()
	var ledger: Array = career["finance"]["ledger"].duplicate()
	var at := rng.randi_range(0, obligations.size() - 1)
	var kind: String = ["remove", "remove_many", "remove_loan", "edit", "copy", "add", "swap", "duplicate", "date", "date_back", "season",
			"ledger_ok", "ledger_bad", "ledger_loan", "ledger_edit", "ledger_cut", "loans_edit", "loans_drop", "milestone", "overdue",
			"counter", "category", "shape", "not_dictionary"][rng.randi_range(0, 23)]
	match kind:
		"remove":
			obligations.remove_at(at)
		"remove_many":
			obligations = obligations.filter(func(_o: Dictionary) -> bool: return rng.randf() < 0.5)
		"remove_loan":
			obligations = obligations.filter(func(o: Dictionary) -> bool: return o["kind"] != Loans.INSTALLMENT)
		"edit":
			var field: String = ["amountCents", "status", "key", "kind", "phase", "requester", "installment", "id"][rng.randi_range(0, 7)]
			obligations[at] = obligations[at].merged({field: obligations[(at + 1) % obligations.size()][field] if rng.randf() < 0.5 else -1}, true)
		"copy":
			obligations[at] = obligations[at].duplicate(true)
		"add":
			obligations.append(obligations[at].merged({"id": "obligation:%d" % (career["nextEntitySequence"] + rng.randi_range(-1, 0)), "key": "nova"}, true))
		"swap":
			obligations.append(obligations.pop_at(at))
		"duplicate":
			obligations.append(obligations[at])
		"date":
			career.merge({"month": rng.randi_range(career["month"], 12), "day": rng.randi_range(1, 28)}, true)
		"date_back":
			career.merge({"month": 1, "day": 1}, true)
		"season":
			career["season"] += 1
		"ledger_ok", "ledger_bad", "ledger_loan":
			var added: String = {"ledger_ok": "salary_other", "ledger_bad": "nope", "ledger_loan": Loans.INSTALLMENT}[kind]
			ledger.append(ledger[-1].merged({"kind": added, "amountCents": -5 if rng.randf() < 0.7 else 5}, true))
		"ledger_edit":
			ledger[-1] = ledger[-1].merged({"kind": "nope"}, true)
		"ledger_cut":
			ledger.pop_back()
		"loans_edit":
			section["loans"] = [section["loans"][0].merged({"principalCents": 7}, true)]
		"loans_drop":
			section["loans"] = []
		"milestone":
			section["nextMilestoneAt"] = [null, D.at(12, 1), 3][rng.randi_range(0, 2)]
		"overdue":
			section["overdueSince"] = [null, D.at(2, 1), D.at(12, 1)][rng.randi_range(0, 2)]
		"counter":
			career["nextEntitySequence"] = [1, career["nextEntitySequence"] + 3][rng.randi_range(0, 1)]
		"category":
			career["categoryId"] = "category:f1"
		"shape":
			section["extra"] = 1
		"not_dictionary":
			obligations[at] = 5
	section["obligations"] = obligations
	career["finance"] = career["finance"].merged({"ledger": ledger}, true)
	return kind


func test_random_changes(t) -> void:
	var approved := _approved(t)
	PlainData.seal(approved)
	var d: Dictionary = EconomyModule.descriptor(E.slice(), [])
	t.is_true(_verdict(d, approved["section"], approved["career"], null)[0], "ponto de partida válido")
	t.is_true(approved["section"]["loans"].size() == 1 and approved["section"]["obligations"].size() > 10, "com empréstimo e obrigações")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2025
	var accepted := {}
	var refused := {}
	for i in CASES:
		var section: Dictionary = approved["section"].duplicate()
		var career: Dictionary = approved["career"].duplicate()
		var label := ""
		for n in rng.randi_range(1, 2):
			if not section["obligations"].is_empty() and section["loans"].size() == 1 and not section["obligations"].has(5):
				label += _change(rng, section, career) + " "
		var full := _verdict(d, section, career, null)
		var quick := _verdict(d, section, career, approved)
		if var_to_bytes(full) != var_to_bytes(quick):
			t.is_true(false, "%s: inteira %s, só o que mudou %s" % [label, full, quick])
			return
		(accepted if full[0] else refused)[label] = full[2].get("reason")
	t.is_true(accepted.size() >= 5 and refused.size() >= 40, "aceitou %d e recusou %d combinações" % [accepted.size(), refused.size()])


## Empréstimo de dezembro: na temporada seguinte, a conferência inteira passa a
## exigir as parcelas dela, mesmo sem nada ter mudado na seção.
func test_season_turn_checks_the_loans_again(t) -> void:
	var s := K.opened(5000000)
	C.go_to(s, D.at(12, 5))
	t.ok(K.take(s, K.MIN, 12), "empréstimo")
	var snap: Dictionary = s.capture_snapshot().value["payload"]
	var approved := {"section": snap["modules"]["economy"]["data"].merged({"noticeAt": null}, true), "career": snap["state"]}
	PlainData.seal(approved)
	var d: Dictionary = EconomyModule.descriptor(E.slice(), [])
	t.is_true(_verdict(d, approved["section"], approved["career"], approved)[0], "aprovado")
	var later: Dictionary = approved["career"].merged({"season": 2, "month": 1, "day": 1}, true)
	var full := _verdict(d, approved["section"], later, null)
	t.eq(full[2].get("reason"), "loan_obligation_mismatch", "a inteira recusa")
	t.eq(_verdict(d, approved["section"], later, approved), full, "e a do que mudou também")
	var earlier: Dictionary = approved["career"].merged({"day": 1}, true)
	full = _verdict(d, approved["section"], earlier, null)
	t.eq(full[2].get("reason"), "loan_date_invalid", "nem a data pode voltar para antes do empréstimo")
	t.eq(_verdict(d, approved["section"], earlier, approved), full, "nas duas")


func test_removed_since(t) -> void:
	var a := [{"i": 1}, {"i": 2}, {"i": 3}, {"i": 4}]
	t.eq(Obligations.removed_since(a, a), [], "a mesma lista")
	t.eq(Obligations.removed_since([a[1], a[3]], a), [a[0], a[2]], "saíram dois")
	t.eq(Obligations.removed_since([], a), a, "saíram todos")
	t.eq(Obligations.removed_since([a[1], a[0]], a), null, "trocou de ordem")
	t.eq(Obligations.removed_since([a[0], a[0]], a), null, "repetiu")
	t.eq(Obligations.removed_since([a[0].duplicate()], a), null, "igual não é o mesmo objeto")
	t.eq(Obligations.removed_since(a + [{}], a), null, "entrou um")


func test_sorted_matches_the_comparator(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for case_ in 120:
		var season_max: int = 3 if case_ % 4 != 0 else 1 << 20  # acima de 4.095, a chave inteira não vale
		var number_max: int = 1 << (8 if case_ % 3 != 0 else 40)
		var list: Array = []
		for i in rng.randi_range(0, 60):
			list.append({"id": "obligation:%d" % rng.randi_range(1, number_max) if number_max < 1000 else "obligation:%d" % (number_max - i),
					"dueAt": {"season": rng.randi_range(1, season_max), "month": rng.randi_range(1, 12), "day": rng.randi_range(1, 28),
					"hour": rng.randi_range(0, 23)}, "phase": SimInstant.PHASES[rng.randi_range(0, SimInstant.PHASES.size() - 1)]})
		if case_ % 5 == 0 and not list.is_empty():
			list.append(list[0].merged({"copy": true}))  # mesmo número e vencimento
		var expected := list.duplicate()
		expected.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var order := SimInstant.compare_positions({"instant": a["dueAt"], "phase": a["phase"]}, {"instant": b["dueAt"], "phase": b["phase"]})
			return order < 0 or (order == 0 and Obligations.number(a) < Obligations.number(b)))
		var got := Obligations.sorted(list)
		if not range(list.size()).all(func(i: int) -> bool: return got[i] == expected[i]) or got.size() != list.size():
			t.is_true(false, "caso %d: ordem diferente" % case_)
			return
	t.is_true(true, "120 listas na mesma ordem")
