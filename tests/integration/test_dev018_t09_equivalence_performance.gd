extends RefCounted
## DEV-018 T09 — a mesma sequência aleatória (semente fixa) de obras, vendas e
## cancelamentos na carreira e nas regras puras de uma equipe sintética (§4.8), e
## o desempenho do §4.9: o cenário da DEV-017 com 14 instalações e 14 obras. Meta
## de 1.000 ms headless.

const Result := preload("res://core/contracts/result.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const Rules := preload("res://core/domain/facilities/team_facilities.gd")
const Section := preload("res://core/domain/facilities/facilities_section.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")

const SEEDS: Array[int] = [5, 20261224]
const ACTIONS := 90
const LEDGER := 5000
const OBLIGATIONS := 500
const DUE := 420
const STEPS := 9
const LOANS := 20
const MEASURES := 3
const TARGET_MS := 1000.0


func test_player_and_synthetic_team(t) -> void:
	var seen := {}
	for seed_value in SEEDS:
		var random := RandomNumberGenerator.new()
		random.seed = seed_value
		var s := L.career([L.AERO])
		E.emit(s, [["income_requested", E.charge("sponsor_income", 100000000000, "x")]])
		var state := F.state(s)
		var team := {"facilities": state["facilities"], "categoryId": state["categoryId"], "nextEntityId": 0, "section": L.section(s)}
		var types: Array = L.slice()["types"].keys()
		for i in ACTIONS:
			var kind := random.randi_range(0, 9)
			var type: String = types[random.randi_range(0, types.size() - 1)]
			var pick := random.randi_range(1, 25)
			if kind <= 3:
				team = _advance(s, team, SimInstant.add_hours(D.now(s), pick * 24))
				seen["conclusão"] = seen.get("conclusão", false) or team["section"]["works"].size() < 3
			else:
				# As obrigações da carreira também alocam IDs: o contador entra como dado.
				team["nextEntityId"] = F.state(s)["nextEntitySequence"]
				var got := _act(s, team, kind, type, pick)
				var played: Result = got[0]
				var pure: Result = got[1]
				if L.why(played) != L.why(pure) or (pure.is_ok and _requests(played) != _pure_requests(pure)):
					t.eq([L.why(played), _requests(played) if played.is_ok else []], [L.why(pure), _pure_requests(pure) if pure.is_ok else []], "semente %d, ação %d" % [seed_value, i])
					return
				if pure.is_ok:
					team = L.apply(team, pure)
				seen[pure.context.get("reason") if not pure.is_ok else kind] = true
			if not _same(t, s, team, "semente %d, ação %d" % [seed_value, i]):
				return
	for name: Variant in [4, 6, 8, 9, "facility_owned", "work_in_progress", "activity_in_progress", "below_category_minimum", "conclusão"]:
		t.is_true(seen.has(name), "a sequência passa por: %s" % name)


## [resultado da carreira, resultado puro].
func _act(s: RefCounted, team: Dictionary, kind: int, type: String, pick: int) -> Array:
	var now := D.position(s)
	var id: String = L.of(s, type).get("id", "facility_instance:0")
	match kind:
		4, 5:
			return [L.build(s, type), Rules.order_build(team, L.slice(), now, type)]
		6, 7:
			return [L.upgrade(s, type), Rules.order_upgrade(team, L.slice(), now, id)]
		8:
			return [L.sell(s, type), Rules.sell_level(team, L.slice(), now, id, 0)]
	var works: Array = team["section"]["works"]
	var work: String = "facility_work:0" if works.is_empty() else works[pick % works.size()]["id"]
	return [L.cancel(s, work), Rules.cancel_work(team, L.slice(), work)]


## Avança as duas; as conclusões da carreira dão os IDs que a pura deve usar.
func _advance(s: RefCounted, team: Dictionary, until: Dictionary) -> Dictionary:
	var end := SimInstant.season_end(until["season"]) if until["season"] == 1 else SimInstant.season_end(1)
	if SimInstant.is_before(end, until):
		until = end
	while true:
		var due: Variant = Section.next_due(team["section"])
		if due == null or SimInstant.is_before(until, due["at"]):
			break
		C.go_to(s, due["at"])
		if D.now(s) != due["at"]:
			break
		var known: Array = team["facilities"].map(func(f: Dictionary) -> String: return f["id"])
		var born: Array = F.state(s)["facilities"].filter(func(f: Dictionary) -> bool: return not known.has(f["id"]))
		if not born.is_empty():
			team["nextEntityId"] = Allocator.entity_number(born[0]["id"], Section.INSTANCE)
		team = L.apply(team, Rules.complete_works(team, L.slice(), L.now(due["at"], due["phase"])))
	C.go_to(s, until)
	return team


func _same(t, s: RefCounted, team: Dictionary, label: String) -> bool:
	var brief := func(f: Dictionary) -> Array: return [f["id"], f["facilityId"], f["level"]]
	var got := [F.state(s)["facilities"].map(brief), L.section(s)]
	var expected := [team["facilities"].map(brief), team["section"]]
	if got != expected:
		t.eq(got, expected, label)
		return false
	return true


func _requests(played: Result) -> Array:
	return played.value["events"].filter(func(e: Dictionary) -> bool: return (e["type"] as String).begins_with("facilities.")).map(
			func(e: Dictionary) -> Array: return [(e["type"] as String).trim_prefix("facilities."), e["payload"]])


func _pure_requests(pure: Result) -> Array:
	return pure.value["events"].map(func(e: Dictionary) -> Array: return [e["name"], e["payload"]])


# --- Desempenho -------------------------------------------------------------

## Turno de 9 passos com as 14 obras em andamento.
func test_turn_with_fourteen_works(t) -> void:
	var s := _loaded()
	C.go_to(s, D.at(1, 26))
	_due_soon(s)
	# A melhor de MEASURES, como na DEV-013: o mesmo turno, a partir do mesmo
	# save, sem a oscilação da máquina. Todas são impressas.
	var before: Dictionary = s.capture_snapshot().value
	var best := INF
	for _n in MEASURES:
		var again: RefCounted = M.restore(before, L.registry()).value
		best = minf(best, _measure(t, again, "limit", STEPS))
		t.eq(L.section(again)["works"].size(), 14, "nenhuma concluída no turno medido")
	t.is_true(best <= TARGET_MS, "turno %.0f ms (meta %.0f)" % [best, TARGET_MS])


## Caso extremo, só registrado: as 14 conclusões no mesmo instante, além das 420
## obrigações.
func test_turn_that_completes_them(t) -> void:
	var s := _loaded()
	C.go_to(s, D.at(2, 2))
	_due_soon(s)
	_measure(t, s, "mandatory", STEPS + 1)
	t.eq([L.section(s)["works"].size(), F.state(s)["facilities"].map(func(f: Dictionary) -> int: return f["level"]).min()], [0, 2], "as 14 no nível 2")


func _measure(t, s: RefCounted, stopped_by: String, steps: int) -> float:
	t.eq([F.state(s)["finance"]["ledger"].size() >= LEDGER, E.section(s)["loans"].size(), F.state(s)["facilities"].size(), L.section(s)["works"].size()],
			[true, LOANS, 14, 14], "cenário")
	var begin := Time.get_ticks_usec()
	var turn := D.turn(s)
	var spent := (Time.get_ticks_usec() - begin) / 1000.0
	t.eq([turn.value["stoppedBy"], turn.value["steps"].size()], [stopped_by, steps], "turno medido")
	print("[dev018] razão %d, %d obrigações, %d empréstimos, 14 instalações, 14 obras, %d passos, %s: turno %.0f ms" % [LEDGER, E.section(s)["obligations"].size() + DUE, LOANS, steps, stopped_by, spent])
	return spent


## 16/1: 14 instalações, 14 melhorias até 5/2, razão com 5.000 lançamentos,
## 20 empréstimos.
func _loaded() -> RefCounted:
	var s := L.career(L.RESEARCH)
	C.go_to(s, D.at(1, 1, 1))
	E.emit(s, [["income_requested", E.charge("sponsor_income", 100000000000, "x")]])
	for type: String in ["facility:wind_tunnel", "facility:supercomputer", L.TRAINING]:
		L.build(s, type)
	for i in LOANS:
		K.take(s, K.MIN, 36)
	var past: Array = []
	for i in LEDGER:
		past.append(E.due(1, D.at(1, 2)))
	E.emit(s, [["obligation_requested", E.commitment("historico", past)]])
	C.go_to(s, D.at(1, 16))
	for f: Dictionary in F.state(s)["facilities"]:
		L.upgrade(s, f["facilityId"])
	return s


func _due_soon(s: RefCounted) -> void:
	var ahead: Array = []
	for i in OBLIGATIONS:
		ahead.append(E.due(1, SimInstant.add_hours(D.now(s), 24 + i % STEPS) if i < DUE else D.at(6, 1)))
	E.emit(s, [["obligation_requested", E.commitment("folha", ahead, {"kind": "salary_capped"})]])
