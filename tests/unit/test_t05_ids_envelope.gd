extends RefCounted
## T05 — IDs estáveis e envelope schemaVersion.

const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const SchemaEnvelope := preload("res://core/contracts/schema_envelope.gd")
const TechnicalFixture := preload("res://tests/fixtures/technical_fixture.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")


func test_valid_ids(t) -> void:
	for id in ["a", "Z9", "fixture:alpha", "ns:sub:item-01", "cat.v2_x", "A".repeat(128)]:
		t.ok(StableId.validate(id), "ID válido: %s" % id)


func test_invalid_ids_rejected(t) -> void:
	var bad: Array = ["", " ", " a", "a ", "a b", ":a", "a:", "a::b", "-a", "_a", "á", "a/b",
		"A".repeat(129), 12, null, 1.5, StringName("x")]
	for id in bad:
		t.fails(StableId.validate(id), Result.INVALID_ARGUMENT, "ID inválido rejeitado: %s" % var_to_str(id))


func test_id_comparison_is_exact_and_case_sensitive(t) -> void:
	t.is_true(StableId.equals("fixture:alpha", "fixture:alpha"), "iguais")
	t.is_false(StableId.equals("fixture:alpha", "Fixture:alpha"), "caixa diferente")
	t.is_false(StableId.equals("fixture:alpha", "fixture:alpha "), "espaço diferente")
	t.eq(StableId.namespace_of("ns:sub:item"), "ns:sub", "namespace")
	t.eq(StableId.namespace_of("item"), "", "sem namespace")


func test_identity_survives_display_name_change(t) -> void:
	var s = TechnicalFixture.new_session(1).value
	var before: Result = s.query(Query.create(TechnicalFixture.QRY_ENTITY).value)
	var r: Result = s.execute(Command.create(TechnicalFixture.CMD_RENAME, {"display_name": "Alfa Renomeada"}).value)
	t.ok(r, "renomear")
	var after: Result = s.query(Query.create(TechnicalFixture.QRY_ENTITY).value)
	t.eq(after.value["id"], before.value["id"], "ID mantido após mudança de nome")
	t.eq(after.value["display_name"], "Alfa Renomeada", "nome exibido mudou")
	t.is_true(StableId.equals(after.value["id"], "fixture:alpha"), "ID original")


func test_envelope_valid(t) -> void:
	var env := {"schemaVersion": 1, "payload": {"k": [1, 2]}}
	var r := SchemaEnvelope.validate(env, [1] as Array[int])
	t.ok_value(r, env, "envelope válido devolvido como cópia igual")
	r.value["payload"]["k"].append(3)
	t.eq(env["payload"]["k"], [1, 2], "cópia não compartilha referência")
	t.ok(SchemaEnvelope.make(2, {}), "make versão 2")


func test_envelope_invalid_versions(t) -> void:
	var sup: Array[int] = [1]
	t.fails(SchemaEnvelope.validate({"schemaVersion": 0, "payload": {}}, sup), Result.INVALID_ARGUMENT, "versão zero")
	t.fails(SchemaEnvelope.validate({"schemaVersion": -1, "payload": {}}, sup), Result.INVALID_ARGUMENT, "versão negativa")
	t.fails(SchemaEnvelope.validate({"schemaVersion": 1.0, "payload": {}}, sup), Result.INVALID_ARGUMENT, "versão float")
	t.fails(SchemaEnvelope.validate({"schemaVersion": "1", "payload": {}}, sup), Result.INVALID_ARGUMENT, "versão texto")
	t.fails(SchemaEnvelope.validate({"schemaVersion": 2, "payload": {}}, sup), Result.NOT_IMPLEMENTED, "versão desconhecida")
	t.fails(SchemaEnvelope.validate({"payload": {}}, sup), Result.INVALID_ARGUMENT, "sem versão")
	t.fails(SchemaEnvelope.validate({"schemaVersion": 1}, sup), Result.INVALID_ARGUMENT, "sem payload")
	t.fails(SchemaEnvelope.validate({"schemaVersion": 1, "payload": [], }, sup), Result.INVALID_ARGUMENT, "payload não-dicionário")
	t.fails(SchemaEnvelope.validate({"schemaVersion": 1, "payload": {}, "x": 1}, sup), Result.INVALID_ARGUMENT, "campo extra")
	t.fails(SchemaEnvelope.validate({"schemaVersion": 1, "payload": {"f": NAN}}, sup), Result.INVALID_ARGUMENT, "NaN no payload")
	t.fails(SchemaEnvelope.validate([], sup), Result.INVALID_ARGUMENT, "não-dicionário")


func test_rejected_envelope_is_not_modified(t) -> void:
	var env := {"schemaVersion": 7, "payload": {"keep": "me"}}
	var copy := env.duplicate(true)
	SchemaEnvelope.validate(env, [1] as Array[int])
	t.eq(env, copy, "envelope rejeitado permanece intacto (sem perda de dados)")
