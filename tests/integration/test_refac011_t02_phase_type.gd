extends RefCounted
## PEND-REFAC011-01 — `phase` de tipo que não é texto é recusada com motivo, em
## toda versão de save, na prova e pelo slot. Antes, a comparação com a
## constante era erro de script e a restauração devolvia null.

const Result := preload("res://core/contracts/result.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const Saves := preload("res://tests/fixtures/modules/legacy_saves.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_snapshots.gd")

const NOT_TEXT: Array = [1, 0, 1.0, true, [], ["team_created"], {}, {"x": 1}]


func test_restore_refuses(t) -> void:
	var draft: Dictionary = M.session(M.production()).capture_snapshot().value
	var created: Dictionary = M.created(M.production()).capture_snapshot().value
	var without_modules: Dictionary = F.created_session().capture_snapshot().value
	var wrong_type := [Result.INVALID_STATE, "wrong_type", "state.phase"]
	var cases := [
		["v4 rascunho", draft, "state", wrong_type],
		["v4 equipe", created, "state", wrong_type],
		["v3 rascunho", Legacy.as_v3(draft), "state", wrong_type],
		["v3 equipe", Legacy.as_v3(created), "state", wrong_type],
		["v4 prova", created, "creation", [Result.INVALID_STATE, "creation_invalid", "creation"]],
		["v2 rascunho", Legacy.as_v2(draft), "state", wrong_type],
		["v2 equipe", Legacy.as_v2(without_modules), "state", wrong_type],
		["v1", Legacy.as_v1(draft), "state", [Result.INVALID_STATE, "unsupported_phase", "state.phase"]],
		["1.0.0 v2 equipe", Saves.envelope("V2_TEAM"), "state", [Result.NOT_IMPLEMENTED, "catalog_rebind_mismatch", "state.phase"]],
	]
	for c: Array in cases:
		t.ok(M.restore(c[1], M.production()), "%s: controle" % c[0])
		for value: Variant in NOT_TEXT:
			var bad := _with_phase(c[1], c[2], value)
			var kept := var_to_bytes(bad)
			var r: Variant = M.restore(bad, M.production())
			t.eq(_outcome(r), c[3], "%s, phase = %s" % [c[0], value])
			t.is_true(var_to_bytes(bad) == kept, "%s, phase = %s: snapshot intacto" % [c[0], value])


## A cópia defeituosa é a mais recente: a leitura usa a anterior, sem apagar nada.
func test_slot_recovers_from_other_copy(t) -> void:
	var created: Dictionary = M.created(M.production()).capture_snapshot().value
	for part: String in ["state", "creation"]:
		for value: Variant in [1, true, [], {}]:
			var label := "%s.phase = %s" % [part, value]
			var bad := _with_phase(created, part, value)
			var lab = Lab.open()
			var got: Dictionary = lab.probe(created, bad)
			t.eq([got["state"], got["older"]], ["recoverable", true], label + ": recuperável pela outra cópia")
			lab.close()


func test_current_state_checks(t) -> void:
	var s := M.created(M.full_registry())
	var index: Dictionary = s._index
	var confirmed: Dictionary = s._app._state["career"]
	var creation: Dictionary = s._app._state["creation"]
	t.is_true(CareerState.proves_current(confirmed, confirmed, creation, index, []), "controle")
	for value: Variant in NOT_TEXT:
		var bad := confirmed.duplicate()
		bad["phase"] = value
		t.eq(CareerState.proves_current(bad, confirmed, creation, index, []), false, "incremental, phase = %s" % [value])
		t.eq(_outcome(CareerState.validate_current(bad, null, index, [])), [Result.INVALID_STATE, "wrong_type", "state.phase"],
				"integral sem prova, phase = %s" % [value])


static func _with_phase(snapshot: Dictionary, part: String, value: Variant) -> Dictionary:
	var out := snapshot.duplicate(true)
	out["payload"][part]["phase"] = value
	return out


static func _outcome(r: Variant) -> Array:
	return [null] if r == null else [r.code, r.context.get("reason"), r.context.get("field")]
