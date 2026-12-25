extends RefCounted
## DEV-015 T10 — o mesmo roteiro aplicado pelas regras puras a uma equipe
## sintética, com o mesmo estado do sorteio, dá as mesmas ofertas, contratos,
## recebimentos e IDs que a carreira do jogador (A14).

const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Section := preload("res://core/domain/commercial/commercial_section.gd")
const TeamCommercial := preload("res://core/domain/commercial/team_commercial.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const SEEDS: Array[int] = [1, 7, 20261224]
const ACTIONS := 60


func test_player_and_synthetic_team(t) -> void:
	for seed_value in SEEDS:
		_compare(t, seed_value)


func _compare(t, seed_value: int) -> void:
	var s := M.session(C.registry(), seed_value)
	F.set_draft(s, F.ready_patch(F.options(s), 1))
	var draw: RefCounted = F.rng(1)
	draw.restore_state(s.capture_snapshot().value["payload"]["rng"])
	F.confirm(s)
	var career := F.state(s)
	var opening: int = career["finance"]["ledger"].size()
	var team := C.team({"teamId": career["team"]["id"], "nextEntityId": career["nextEntitySequence"] - C.section(s)["offers"].size(), "ledger": []})
	var slice := C.slice()
	_apply(team, TeamCommercial.open(team, slice, C.now(1), draw))
	var script := RandomNumberGenerator.new()
	script.seed = seed_value
	var signed := 0
	var refused := 0
	for i in ACTIONS:
		var now := D.position(s)
		var offers: Array = C.section(s)["offers"]
		var kind := script.randi_range(0, 5)
		var label := "semente %d, ação %d" % [seed_value, i]
		if kind <= 1:
			# Um ID vivo ou o de uma oferta que pode já não existir.
			var id: String = offers[script.randi_range(0, offers.size() - 1)]["id"] if not offers.is_empty() and kind == 0 \
					else "sponsor_offer:%d" % script.randi_range(1, 40)
			var done := C.accept(s, id)
			t.eq(_apply(team, TeamCommercial.accept(team, slice, now, id)), done.is_ok, "%s: mesma resposta ao aceite" % label)
			signed += 1 if done.is_ok else 0
			refused += 0 if done.is_ok else 1
		elif kind == 2 and not offers.is_empty():
			var id: String = offers[-1]["id"]
			t.eq(_apply(team, TeamCommercial.decline(team, id)), C.decline(s, id).is_ok, "%s: recusa" % label)
		else:
			var limit := SimInstant.add_hours(now["instant"], script.randi_range(24, 240))
			if limit["season"] > 1:
				limit = D.at(12, 31, 23)
			C.run_to(s, limit)
			_run_until(team, slice, limit, draw)
		var after := F.state(s)
		var got := [C.section(s), after["nextEntitySequence"], after["finance"]["ledger"].slice(opening).map(_essence)]
		if got != [team["section"], team["nextEntityId"], team["ledger"]]:
			t.eq(got, [team["section"], team["nextEntityId"], team["ledger"]], label)
			return
	t.eq(s.capture_snapshot().value["payload"]["rng"], draw.capture_state(), "semente %d: mesmos sorteios" % seed_value)
	t.is_true(signed >= 2 and refused >= 1 and team["ledger"].size() > 10,
			"semente %d: %d contratos, %d recusas, %d recebimentos iguais" % [seed_value, signed, refused, team["ledger"].size()])


func _essence(entry: Dictionary) -> Array:
	return [entry["kind"], entry["amountCents"], entry["referenceId"]]


func _apply(team: Dictionary, done: RefCounted) -> bool:
	if not done.is_ok:
		return false
	team["section"] = done.value["section"]
	team["nextEntityId"] += done.value["newIds"].size()
	for e: Dictionary in done.value["events"]:
		if e["name"] == TeamCommercial.INCOME_REQUESTED:
			team["ledger"].append(_essence(e["payload"]))
	return true


func _run_until(team: Dictionary, slice: Dictionary, limit: Dictionary, draw: RefCounted) -> void:
	while true:
		var due: Variant = Section.next_due(team["section"])
		if due == null or SimInstant.is_before(limit, due["at"]):
			return
		_apply(team, TeamCommercial.process_due(team, slice, {"instant": due["at"], "phase": due["phase"]}, draw))
