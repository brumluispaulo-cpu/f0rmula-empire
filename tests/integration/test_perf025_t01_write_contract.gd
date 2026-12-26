extends RefCounted
## PERF-025 T01 — contrato de escrita na seção: comando e assinante trocam campos
## do primeiro nível e não escrevem dentro deles; o validador só lê. O que não
## mudou é o mesmo objeto; o que é novo é conferido, copiado e travado.

const Result := preload("res://core/contracts/result.gd")
const SectionMerge := preload("res://core/application/section_merge.gd")
const CareerSnapshot := preload("res://core/domain/career/career_snapshot.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const ErrorCapture := preload("res://tests/support/error_capture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const LOCKED := [{"unchecked": NAN}]  # um `const` já nasce travado, sem ninguém o ter conferido


func _write(section: Dictionary, how: String) -> void:
	match how:
		"field":
			section["n"] = 7
		"replace":
			section["list"] = section["list"] + [{"a": 3}]
		"nested":
			section["list"][0]["a"] = 99
		"index":
			section["list"][0] = {}
		"append":
			(section["list"] as Array).append({"a": 3})
		"const":
			section["list"] = LOCKED


## `views`: o que o validador de `store` recebeu, em ordem.
func _session(views: Array = []) -> RefCounted:
	var by_event := func(ctx: Dictionary, e: Dictionary) -> Result:
		_write(ctx["section"], e["payload"]["how"])
		return M.outcome(ctx["section"])
	var section := func(_v: Dictionary) -> Result: return Result.success({"n": 0, "list": [{"a": 2}, {"a": 1}]})
	return M.created(M.registry([
		M.descriptor("store", {"initialSection": section, "publishes": ["store.asked"],
			"validateSection": func(data: Dictionary, view: Dictionary) -> Result:
				views.append([data, view["approved"]])
				return Result.success(null),
			"commands": {
				"store:write": func(ctx: Dictionary, c) -> Result:
					_write(ctx["section"], c.payload()["how"])
					return M.outcome(ctx["section"]),
				"store:tell": func(ctx: Dictionary, c) -> Result:
					return M.outcome(ctx["section"], [M.event("store.asked", c.payload())])}}),
		M.descriptor("listener", {"initialSection": section, "dependsOn": ["store"], "subscribes": {"store.asked": by_event}}),
	]))


func _captured(job: Callable) -> Array:
	var scope: int = ErrorCapture.active.begin_scope()
	var r: Result = job.call()
	return [r, not ErrorCapture.active.end_scope(scope).is_empty()]


func test_handlers_replace_fields(t) -> void:
	for case_: Array in [["store:write", "store"], ["store:tell", "listener"]]:
		var s := _session()
		var confirmed: Dictionary = s._app._state["modules"][case_[1]]["data"]
		var bytes := var_to_bytes(confirmed)
		for how: String in ["field", "replace"]:
			t.ok(s.execute(F.cmd(case_[0], {"how": how})), "%s: %s" % [case_[1], how])
		var now: Dictionary = s._app._state["modules"][case_[1]]["data"]
		t.eq(now, {"n": 7, "list": [{"a": 2}, {"a": 1}, {"a": 3}]}, "as trocas valem")
		t.is_true(is_same(now["list"][0], confirmed["list"][0]) and now["list"].is_read_only() and now["list"][2].is_read_only(),
				"item mantido é o mesmo objeto; o novo fica travado")
		t.is_true(var_to_bytes(confirmed) == bytes, "o estado anterior não mudou")


func test_writing_inside_a_field_is_a_detected_error(t) -> void:
	for case_: Array in [["store:write", "store"], ["store:tell", "listener"]]:
		var s := _session()
		var before: Dictionary = s._app._state["modules"][case_[1]]["data"]
		for how: String in ["nested", "index", "append"]:
			var got := _captured(func() -> Result: return s.execute(F.cmd(case_[0], {"how": how})))
			t.is_true(got[1], "%s, %s: erro do motor" % [case_[1], how])
			t.is_true(is_same(s._app._state["modules"][case_[1]]["data"], before), "a escrita não chega à seção")


## No binário de editor e debug, a atribuição interrompe a função em que está: no
## próprio manipulador, o comando falha. Em release não foi provado (PEND-PERF025-09).
func test_assignment_in_the_handler_fails_the_command(t) -> void:
	var s := M.created(M.registry([M.descriptor("store", {
		"initialSection": func(_v: Dictionary) -> Result: return Result.success({"list": [{"a": 2}]}),
		"commands": {"store:write": func(ctx: Dictionary, _c) -> Result:
			ctx["section"]["list"][0]["a"] = 99
			return M.outcome(ctx["section"])}})]))
	var before := var_to_bytes(M.fingerprint(s))
	var got := _captured(func() -> Result: return s.execute(F.cmd("store:write")))
	t.eq([got[0].code, got[1]], [Result.INTERNAL_ERROR, true], "recusado, com erro do motor")
	t.is_true(var_to_bytes(M.fingerprint(s)) == before, "nada mudou")


func test_locked_by_the_module_is_not_trusted(t) -> void:
	var s := _session()
	var before := var_to_bytes(M.fingerprint(s))
	t.is_false(s.execute(F.cmd("store:write", {"how": "const"})).is_ok, "lista travada com NaN não passa sem conferência")
	t.is_true(var_to_bytes(M.fingerprint(s)) == before, "nada mudou")


func test_validator_reads_the_locked_section(t) -> void:
	var views: Array = []
	var s := _session(views)
	var confirmed: Dictionary = s._app._state["modules"]["store"]["data"]
	t.is_true(views.all(func(v: Array) -> bool: return v[1] == null and v[0].is_read_only()), "na criação nada estava aprovado, e a seção já vem travada")
	views.clear()
	t.ok(s.execute(F.cmd("store:write", {"how": "replace"})), "comando")
	t.eq(views.size(), 1, "uma validação")
	t.is_true(views[0][0].is_read_only() and views[0][0]["list"][2].is_read_only(), "seção travada em todos os níveis")
	t.is_true(is_same(views[0][0], s._app._state["modules"]["store"]["data"]), "a própria, sem cópia")
	t.is_true(is_same(views[0][1]["section"], confirmed) and views[0][1]["career"].is_read_only(), "e o último estado aprovado")
	views.clear()
	var snapshot: Dictionary = s.capture_snapshot().value
	t.is_true(not views.is_empty() and views.all(func(v: Array) -> bool: return v[1] == null and v[0].is_read_only()),
			"a captura confere tudo, sem estado aprovado")
	snapshot["payload"]["modules"]["store"]["data"]["list"][0]["a"] = 5
	t.eq(s._app._state["modules"]["store"]["data"]["list"][0]["a"], 2, "e o snapshot sai livre, separado da sessão")


## Oráculo: a conferência e a cópia inteiras da PERF-011.
func _reference(section: Dictionary) -> Variant:
	if not CareerSnapshot.is_storable_section(section):
		return null
	return section.duplicate(true)


func test_merge_matches_the_full_check(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var kept := 0
	var refused := 0
	for case_ in 1500:
		var known := {"n": 1, "f": 0.0, "list": range(rng.randi_range(0, 8)).map(func(i: int) -> Dictionary: return {"i": i, "deep": [{"x": i}]}),
				"map": {"a": [1, 2], "b": {"c": 1}}}
		PlainData.seal(known)
		var section := known.duplicate()
		for n in rng.randi_range(0, 3):
			_disturb(rng, section)
		var expected: Variant = _reference(section)
		var got: Variant = SectionMerge.merge(section, known)
		if var_to_bytes(expected) != var_to_bytes(got):
			t.is_true(false, "caso %d: esperado %s, obtido %s" % [case_, expected, got])
			return
		if got == null:
			refused += 1
			continue
		if not _all_locked(got):
			t.is_true(false, "caso %d: ficou parte sem travar em %s" % [case_, got])
			return
		kept += int(is_same(got, known))
	t.is_true(kept > 100 and refused > 100, "%d sem mudança, %d recusadas" % [kept, refused])


func _all_locked(v: Variant) -> bool:
	if v is Dictionary:
		return v.is_read_only() and v.values().all(_all_locked)
	return not v is Array or (v.is_read_only() and v.all(_all_locked))


func _disturb(rng: RandomNumberGenerator, section: Dictionary) -> void:
	var list: Array = section["list"].duplicate() if section.get("list") is Array else []
	match rng.randi_range(0, 14):
		0:
			section["n"] = [1, 2, 1.0, NAN, &"x", null, self][rng.randi_range(0, 6)]
		1:
			section["f"] = [-0.0, 0.0, 0, INF][rng.randi_range(0, 3)]
		2, 3:
			if not list.is_empty():
				list.remove_at(rng.randi_range(0, list.size() - 1))
			section["list"] = list
		4:
			list.insert(rng.randi_range(0, list.size()), {"novo": [1.5, "é"]})
			section["list"] = list
		5:
			list.reverse()
			section["list"] = list
		6:
			section["list"] = list + list
		7:
			section["list"] = list + [[NAN], [Vector2()], [{1: 2}], [{&"k": 1}], LOCKED[0], [Callable()]].slice(rng.randi_range(0, 5)).slice(0, 1)
		8:
			section.erase(["n", "map", "f"][rng.randi_range(0, 2)])
		9:
			section["map"] = {"b": {"c": 1}, "a": [1, 2]}
		10:
			section["map"] = {"a": [1, 2], "b": section["map"]["b"]} if section.get("map") is Dictionary and section["map"].has("b") else 3
		11:
			var deep: Variant = 1
			for i in [PlainData.MAX_DEPTH - 2, PlainData.MAX_DEPTH - 1, PlainData.MAX_DEPTH, PlainData.MAX_DEPTH + 1][rng.randi_range(0, 3)]:
				deep = [deep]
			section["deep"] = deep
		12:
			section[5 if rng.randf() < 0.5 else &"nome"] = 1
		13:
			section["list"] = LOCKED
		14:
			section["map"] = section.get("list")  # objeto conferido, em outro lugar
