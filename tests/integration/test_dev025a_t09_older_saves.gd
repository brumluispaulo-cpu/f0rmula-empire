extends RefCounted
## DEV-025A T09 — carreiras salvas antes das rivais: nascem na 0h do dia seguinte, em
## qualquer data; em 31/12 e com a carreira encerrada, não. Alvos das M14, M19 e M29.

const Composition := preload("res://ui/composition/career_composition.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const Section := preload("res://core/domain/rivals/rivals_section.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_saves.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")


## O app sem as rivais em cada data; o atual abre cada save.
func test_every_date(t) -> void:
	var old := M.created(R.without_rivals())
	C.go_to(old, D.at(1, 1, 1))
	P.hire(old, P.MECHANIC)
	for case: Array in [[D.at(1, 14, 5), D.at(1, 15)], [D.at(1, 31, 20), D.at(2, 1)], [D.at(3, 1), D.at(3, 2)], [D.at(11, 30, 23), D.at(12, 1)],
			[D.at(12, 30, 23), D.at(12, 31)], [D.at(12, 31), null]]:
		C.go_to(old, case[0])
		var opened := M.restore(R.before_rivals(old.capture_snapshot().value), R.registry())
		t.ok(opened, "%s: abre" % case[0])
		var s: RefCounted = opened.value
		var contract: Dictionary = P.people(s)["contracts"][0]
		t.eq([R.section(s)["bornsAt"], R.section(s)["teams"], contract["teamId"]], [case[1], [], F.state(s)["team"]["id"]], "%s: nascimento marcado" % case[0])
		t.eq([R.ask(s, "teams", {"categoryId": R.BRONZE}).value, R.ask(s, "team", {"teamId": R.TEAM}).context.get("reason")], [[], "rivals_not_born"], "antes: lista vazia")
		var due: Variant = P.ask(s, "rivals:next_due").value
		if case[1] == null:
			t.eq([due, D.turn(s).value["stoppedBy"], R.section(s)["teams"]], [null, "season_end", []], "31/12: não nascem (M14)")
			continue
		t.eq(due, {"at": case[1], "phase": "income", "items": [{"key": "rivals", "mandatory": false}]}, "vencimento que não para o turno")
		t.ok(D.turn(s), "o turno anda")
		var teams: Array = R.section(s)["teams"]
		t.eq([teams.size(), R.section(s)["bornAt"], R.section(s)["bornsAt"], R.contracts(P.people(s)).size()], [41, case[1], null, 42], "%s: 41 rivais no dia seguinte" % case[0])
		var left: int = 12 - case[1]["month"]
		t.eq([R.owed(teams[0], "salary_capped").size(), teams[0]["commercial"]["contracts"][0]["schedule"].size() <= left], [left, true], "parcelas até dezembro")
		t.ok(M.restore(s.capture_snapshot().value, R.registry()), "salva e reabre")


func test_ended_career(t) -> void:
	var old := M.created(R.without_rivals())
	C.go_to(old, D.at(1, 1, 1))
	var e: Dictionary = old.capture_snapshot().value
	T.post(e, "marketing", F.state(old)["team"]["id"], -F.state(old)["finance"]["cashCents"])
	old = M.restore(e, R.without_rivals()).value
	C.go_to(old, D.at(12, 31))
	t.is_true(F.state(old)["endedAt"] != null, "encerrada")
	var s: RefCounted = M.restore(R.before_rivals(old.capture_snapshot().value), R.registry()).value
	t.eq(R.section(s), Section.empty(F.CAREER_ID), "sem rivais e sem nascimento marcado")
	t.ok(M.restore(s.capture_snapshot().value, R.registry()), "e o save abre")


## Rascunho: nada até a equipe ser criada, e aí nascem no ato.
func test_drafts_and_real_files(t) -> void:
	for name: String in ["V2_DRAFT", "D22_DRAFT", "D22_BEFORE"]:
		var old := Legacy.envelope(name)
		var lab := Lab.open(M.production())
		lab.plant(1, "a", 1, old)
		var loaded: RefCounted = lab.store.load_slot("slot:1")
		t.ok(loaded, name)
		var s: RefCounted = Composition.open(loaded.value["validated"]).value
		var got: Dictionary = s.capture_snapshot().value
		t.eq([got["payload"]["modules"]["rivals"]["sectionVersion"], got["payload"]["modules"]["people"]["sectionVersion"], Coordinator.was_converted(old, got)],
				[2, 5, true], "%s: convertido" % name)
		if name.ends_with("DRAFT"):
			t.eq(R.section(s), Section.empty(got["payload"]["state"]["careerId"]), "rascunho: seção vazia")
			F.set_draft(s, F.ready_patch(F.options(s), 1))
			t.ok(F.confirm(s), "cria a equipe")
		else:
			t.is_true(P.people(s)["contracts"].size() == 2 and P.people(s)["contracts"].all(func(c: Dictionary) -> bool: return c["teamId"] == F.state(s)["team"]["id"]),
					"os contratos são do jogador")
			t.ok(D.turn(s), "joga")
		t.eq(R.section(s)["teams"].size(), 41, "%s: 41 rivais" % name)
		t.ok(lab.store.write_snapshot("slot:1", s.capture_snapshot().value), "salva")
		t.ok(lab.store.load_slot("slot:1"), "reabre")
		lab.close()
