extends RefCounted
## DEV-011 T01 — descritor de módulo: campos, tipos, namespace, migrações sem
## lacuna, `career` reservado e `allocatesIds` (R1).

const Descriptor := preload("res://core/contracts/module_descriptor.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const Result := preload("res://core/contracts/result.gd")


func _noop(_a = null, _b = null) -> Result:
	return Result.success({})


func _refused(t, overrides: Dictionary, reason: String, label: String, code: String = Result.INVALID_ARGUMENT) -> void:
	var r := Descriptor.validate(M.descriptor("alpha", overrides))
	t.eq([r.code, r.context.get("reason")], [code, reason], label)


func test_minimal_and_defaults(t) -> void:
	var raw := M.descriptor("alpha")
	raw.erase("initialSection")
	var r := Descriptor.validate(raw)
	t.ok(r, "descritor mínimo")
	t.eq(r.value["allocatesIds"], false, "allocatesIds ausente = false (R1)")
	t.is_true((r.value["initialSection"] as Callable).is_null(), "initialSection ausente = vazio")
	t.is_true((r.value["validateRestored"] as Callable).is_null(), "validateRestored ausente = vazio")
	t.is_false(raw.has("allocatesIds"), "entrada não é alterada")
	raw["publishes"].append("alpha.tarde")
	t.eq(r.value["publishes"], [], "a cópia validada não segue a entrada")
	t.eq(Descriptor.validate(M.descriptor("alpha", {"allocatesIds": true})).value["allocatesIds"], true, "allocatesIds true")


func test_shape_and_identity(t) -> void:
	for bad: Variant in [null, [], "alpha", 1]:
		t.fails(Descriptor.validate(bad), Result.INVALID_ARGUMENT, "não é dicionário: %s" % [bad])
	for k in Descriptor.REQUIRED_KEYS:
		var d := M.descriptor("alpha")
		d.erase(k)
		t.eq(Descriptor.validate(d).context.get("reason"), "missing_field", "sem %s" % k)
	_refused(t, {"extra": 1}, "unexpected_field", "chave desconhecida")
	for id: Variant in ["", "Alpha", "alpha-1", "alpha:x", "alpha.x", "_alpha", "alpha\n", "é", 1, null, "a".repeat(129)]:
		_refused(t, {"moduleId": id}, "invalid_module_id", "moduleId inválido: %s" % str(id).left(12).c_escape())
	_refused(t, {"moduleId": "career"}, "reserved_module_id", "career é reservado")
	for v: Variant in [1, "true", null]:
		_refused(t, {"allocatesIds": v}, "wrong_type", "allocatesIds tem de ser bool: %s" % [v])


func test_section_and_migrations(t) -> void:
	for v: Variant in [0, -1, 1.0, "1", null]:
		_refused(t, {"sectionVersion": v}, "invalid_section_version", "sectionVersion %s" % [v])
	_refused(t, {"sectionVersion": 3, "sectionMigrations": {1: _noop}}, "migration_gap", "falta o passo 2")
	_refused(t, {"sectionVersion": 3, "sectionMigrations": {2: _noop}}, "migration_gap", "falta o passo 1")
	_refused(t, {"sectionVersion": 1, "sectionMigrations": {1: _noop}}, "unexpected_migration", "passo além da versão")
	_refused(t, {"sectionVersion": 2, "sectionMigrations": {1: "x"}}, "invalid_callable", "passo não chamável")
	_refused(t, {"sectionMigrations": []}, "wrong_type", "migrações não são dicionário")
	_refused(t, {"validateSection": Callable()}, "invalid_callable", "validateSection vazio")
	_refused(t, {"initialSection": 1}, "invalid_callable", "initialSection de outro tipo")
	_refused(t, {"validateRestored": 1}, "invalid_callable", "validateRestored de outro tipo")
	t.ok(Descriptor.validate(M.descriptor("alpha", {"sectionVersion": 3, "sectionMigrations": {1: _noop, 2: _noop}})),
			"cadeia completa")


func test_types_and_events(t) -> void:
	for key in ["commands", "queries"]:
		for type: Variant in ["beta:do", "alpha", "alpha:", "alpha:x:y", "do", "career:set_draft", 1]:
			_refused(t, {key: {type: _noop}}, "type_outside_namespace", "%s fora do namespace: %s" % [key, type])
		_refused(t, {key: {"alpha:do": null}}, "invalid_callable", "%s sem Callable" % key)
		_refused(t, {key: []}, "wrong_type", "%s não é dicionário" % key)
	for type: Variant in ["beta.done", "alpha.", "alpha:done", "alpha.a.b", "alpha.Done", 1, null]:
		_refused(t, {"publishes": [type]}, "type_outside_namespace", "publicação inválida: %s" % [type])
	_refused(t, {"publishes": ["alpha.a", "alpha.a"]}, "duplicate_event_type", "evento repetido", Result.CONFLICT)
	_refused(t, {"subscribes": {"beta": _noop}}, "invalid_event_type", "assinatura malformada")
	_refused(t, {"subscribes": {"alpha.a": _noop}}, "own_event_subscription", "assinatura do próprio evento")
	_refused(t, {"subscribes": {"beta.a": 1}}, "invalid_callable", "assinatura sem Callable")
	_refused(t, {"dependsOn": ["beta", "beta"]}, "duplicate_dependency", "dependência repetida")
	_refused(t, {"dependsOn": ["Beta"]}, "invalid_module_id", "dependência malformada")
	_refused(t, {"dependsOn": "beta"}, "wrong_type", "dependsOn não é lista")
