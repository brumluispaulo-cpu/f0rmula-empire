extends RefCounted
## REFAC-011 T01 — CareerState dividido: mesma API e, para cada campo de estados
## reais trocado por valores errados, removido ou acrescentado, o mesmo código e
## o mesmo contexto (também com dois defeitos juntos) da cópia congelada (tests/fixtures/core_dev011).

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const Current := preload("res://core/domain/career/career_state.gd")
const Reference := preload("res://tests/fixtures/core_dev011/career_state.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const ALL_GROUPS: Array[String] = ["date", "categoryId", "reputation", "finance", "facilities", "nextEntitySequence"]
const REMOVED := "<removido>"
const EXTRA_KEY := "campo_a_mais"

var _wrong: Array = [null, true, -1, 0, 1, 2, 40, 9223372036854775807, 1.0, NAN, "", "x", "team:1", "facility_instance:1",
		"category:f3000", "team_created", "setup_pending", "#1a2b3c", &"x", [], [1], {}, {"x": 1}, REMOVED]


func test_public_api_is_kept(t) -> void:
	var current: GDScript = Current
	var reference: GDScript = Reference
	var constants := _constants(current)
	var expected := reference.get_script_constant_map()
	for name: String in expected:
		if not expected[name] is GDScript:
			t.is_true(var_to_bytes(constants.get(name)) == var_to_bytes(expected[name]), "constante %s" % name)
	var methods := {}
	for m: Dictionary in current.get_script_method_list():
		methods[m["name"]] = _signature(m)
	for m: Dictionary in reference.get_script_method_list():
		if not (m["name"] as String).begins_with("_") and not (m["name"] as String).begins_with("@"):
			t.eq(methods.get(m["name"]), _signature(m), "função %s" % m["name"])


func test_opening_states(t) -> void:
	var s := M.session(M.full_registry())
	var index: Dictionary = s._index
	var empty := F.state(s)
	F.set_draft(s, F.ready_patch(F.options(s), 1, index["selectableFacilityIds"].slice(0, 2)))
	var draft := F.state(s)
	F.confirm(s)
	var created := F.state(s)
	for state: Dictionary in [empty, draft, created]:
		_compare(t, state, "validate/%s" % state["phase"], func(core: GDScript, v: Variant) -> Result: return core.validate(v, index))
	_compare(t, created, "validate_creation", func(core: GDScript, v: Variant) -> Result: return core.validate_creation(v, index))
	_compare(t, draft, "validate_current/rascunho", func(core: GDScript, v: Variant) -> Result:
		return core.validate_current(v, null, index, ALL_GROUPS))
	_compare(t, created, "validate_current/sem responsável", func(core: GDScript, v: Variant) -> Result:
		return core.validate_current(v, created, index, []))
	t.eq(_outcome(Current.validate_current(draft, created, index, ALL_GROUPS)),
			_outcome(Reference.validate_current(draft, created, index, ALL_GROUPS)), "rascunho com prova")


func test_evolved_state(t) -> void:
	var s := _evolved()
	var index: Dictionary = s._index
	var creation: Dictionary = s._app._state["creation"]
	var state := F.state(s)
	_compare(t, state, "validate_current", func(core: GDScript, v: Variant) -> Result:
		return core.validate_current(v, creation, index, ALL_GROUPS))
	for missing: String in ALL_GROUPS:
		var owners := ALL_GROUPS.filter(func(g: String) -> bool: return g != missing)
		var got: Array = [Current, Reference].map(func(core: GDScript) -> Array:
			return _outcome(core.validate_current(state, creation, index, owners)))
		t.is_true(got[0] == got[1] and got[0][0] == Result.INVALID_STATE, "sem responsável por %s: %s" % [missing, got[0]])
	t.eq(Current.changed_groups(state, creation), Reference.changed_groups(state, creation), "grupos alterados")
	t.eq(_outcome(Current.validate_current(state, null, index, ALL_GROUPS)),
			_outcome(Reference.validate_current(state, null, index, ALL_GROUPS)), "sem prova")


## A conferência incremental não existe na referência: só pode aprovar o que a
## validação integral dela aprova.
func test_incremental_check_never_approves_more(t) -> void:
	var s := _evolved()
	var index: Dictionary = s._index
	var confirmed: Dictionary = s._app._state["career"]
	var creation: Dictionary = s._app._state["creation"]
	t.is_true(Current.proves_current(confirmed.duplicate(), confirmed, creation, index, ALL_GROUPS), "controle: aprova o próprio estado")
	var approved := 0
	var wrong: Array = []
	for path: Array in _paths(confirmed):
		for value: Variant in _wrong_at(path):
			var changed: Variant = _put(confirmed, path, value)
			if not PlainData.seal(changed):
				continue
			if Current.proves_current(changed, confirmed, creation, index, ALL_GROUPS):
				approved += 1
				if not Reference.validate_current(changed, creation, index, ALL_GROUPS).is_ok:
					wrong.append([path, value])
	t.eq(wrong, [], "aprovados indevidamente")
	t.is_true(approved > 0, "há trocas válidas entre as testadas: %d" % approved)


func test_values_and_references(t) -> void:
	var s := _evolved()
	var index: Dictionary = s._index
	var state := F.state(s)
	var ids: Array = index["mandatoryFacilityIds"] + index["selectableFacilityIds"] + index["unavailableFacilityIds"]
	var values: Array = _wrong + ["Equipe Ágil", " Equipe", "a".repeat(200), "#1A2B3C", "#1A2B3C\n", "a_b1", "A", "a\n", "facility_instance:01",
			"facility_instance:%d" % state["nextEntitySequence"], "facility_instance:%d" % (state["nextEntitySequence"] - 1), state["team"]["id"]]
	values += ids.map(func(id: String) -> Array: return [id]) + [index["selectableFacilityIds"], ids, ["x"], [1], [ids[-1], ids[-1]]]
	values += index["investorIds"] + [index["countryIds"][0], index["symbolIds"][0], index["liveryIds"][0]]
	var selectable: Array = index["selectableFacilityIds"].duplicate()
	selectable.reverse()
	values.append(selectable)
	for value: Variant in values:
		for core_call: Callable in Current.DRAFT_KEYS.map(func(k: String) -> Callable:
				return func(core: GDScript) -> Array: return _outcome(core.validate_draft_value(k, value, index))) \
				+ [func(core: GDScript) -> Array: return _outcome(core.validate_draft_value("outra", value, index)),
				func(core: GDScript) -> Array: return _outcome(core.validate_career_id(value)),
				func(core: GDScript) -> Array: return [core.is_ledger_kind(value), core.is_ledger_reference(value, state, index),
						core.entity_number(value, "facility_instance"), core.entity_number(value, "team")]]:
			if core_call.call(Current) != core_call.call(Reference):
				t.is_true(false, "valor %s: %s ≠ %s" % [value, core_call.call(Current), core_call.call(Reference)])
	t.is_true(values.size() > 50, "%d valores" % values.size())


func test_v1_upgrade(t) -> void:
	var s := M.session(M.production())
	F.set_draft(s, F.ready_patch(F.options(s), 1))
	var v1 := F.state(s)
	v1["draft"].erase("researchCenterIds")
	v1.erase("endedAt")  # DEV-017: o campo nasceu na v5
	v1.erase("modality")  # DEV-026A: e este, na v6
	_compare(t, v1, "upgrade_v1_state", func(core: GDScript, v: Variant) -> Result: return core.upgrade_v1_state(v))
	for name: String in ["Nome  com dois espaços", "Aspas \"\"", "a".repeat(24), "a".repeat(200), "e\u0301", "Nome\u200b", "\u2028x", " x"]:
		v1["draft"]["name"] = name
		t.eq(_outcome(Current.upgrade_v1_state(v1)), _outcome(Reference.upgrade_v1_state(v1)), "nome v1 %s" % name.c_escape())


func _evolved() -> RefCounted:
	var s := M.created(M.full_registry())
	M.evolve(s)
	return s


## Compara os dois núcleos em `state` e em toda troca de um campo dele.
func _compare(t, state: Dictionary, label: String, check: Callable) -> void:
	t.eq([check.call(Current, state).is_ok, check.call(Reference, state).is_ok], [true, true], "%s: controle válido" % label)
	var cases := 0
	var reasons := {}  # motivo -> primeira troca que o provoca
	for value: Variant in _wrong:
		t.eq(_outcome(check.call(Current, value)), _outcome(check.call(Reference, value)), "%s: no lugar do estado, %s" % [label, value])
	for path: Array in _paths(state):
		for value: Variant in _wrong_at(path):
			var changed: Dictionary = _put(state, path, value)
			var got: Array = _outcome(check.call(Current, changed))
			var expected: Array = _outcome(check.call(Reference, changed))
			cases += 1
			if not reasons.has(got[1].get("reason", "OK")):
				reasons[got[1].get("reason", "OK")] = [path, value]
			if got != expected:
				t.is_true(false, "%s %s = %s: %s ≠ %s" % [label, path, value, got, expected])
	# Dois defeitos juntos: o primeiro informado depende da ordem das conferências.
	for a: Array in reasons.values():
		for b: Array in reasons.values():
			if a[0].slice(0, b[0].size()) == b[0] or b[0].slice(0, a[0].size()) == a[0]:
				continue  # um caminho contém o outro
			var both: Dictionary = _put(_put(state, a[0], a[1]), b[0], b[1])
			var pair: Array = [Current, Reference].map(func(core: GDScript) -> Array: return _outcome(check.call(core, both)))
			if pair[0] != pair[1]:
				t.is_true(false, "%s, dois defeitos %s e %s: %s ≠ %s" % [label, a, b, pair[0], pair[1]])
	t.is_true(cases > 200 and reasons.size() >= 5, "%s: %d trocas, %d motivos" % [label, cases, reasons.size()])


## Fase de outro tipo fica fora: a cópia congelada ainda dá erro de script, que
## reprova o teste. No núcleo atual está corrigido (PEND-REFAC011-01) e coberto
## por test_refac011_t02.
func _wrong_at(path: Array) -> Array:
	if path != ["phase"]:
		return _wrong
	return _wrong.filter(func(v: Variant) -> bool: return v == null or typeof(v) == TYPE_STRING)


static func _outcome(r: Result) -> Array:
	return [r.code, r.context, var_to_bytes(r.value)]


## Caminhos de todos os campos, mais um campo a mais em cada dicionário.
static func _paths(v: Variant, at: Array = []) -> Array:
	var out: Array = []
	if v is Dictionary:
		out.append(at + [EXTRA_KEY])
	if v is Dictionary or v is Array:
		for k: Variant in (v if v is Dictionary else range(v.size())):
			out.append(at + [k])
			out.append_array(_paths(v[k], at + [k]))
	return out


## Copia só os contêineres do caminho.
static func _put(container: Variant, path: Array, value: Variant) -> Variant:
	var copy: Variant = container.duplicate()
	if path.size() > 1:
		copy[path[0]] = _put(copy[path[0]], path.slice(1), value)
	elif typeof(value) != TYPE_STRING or value != REMOVED:
		copy[path[0]] = value
	elif copy is Array:
		copy.remove_at(path[0])
	else:
		copy.erase(path[0])
	return copy


static func _constants(script: GDScript) -> Dictionary:
	var out := {}
	while script != null:
		out.merge(script.get_script_constant_map())
		script = script.get_base_script()
	return out


static func _signature(m: Dictionary) -> Array:
	return [(m["args"] as Array).map(func(a: Dictionary) -> Array: return [a["name"], a["type"], a["class_name"]]),
			m["return"]["type"], m["flags"], (m["default_args"] as Array).size()]
