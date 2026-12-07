extends RefCounted
## DEV-002-C05 — integridade de Command/Query nas fronteiras da sessão:
## campos protegidos após a criação e revalidação de objetos criados sem `create`.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const Fx := preload("res://tests/fixtures/technical_fixture.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")


func _new_session() -> Array:
	var rng = Rng.create(1).value
	var s = ApplicationSession.create(Fx.initial_state(), Fx.build_dispatcher(), rng).value
	return [s, rng]


func _fingerprint(s, rng) -> Dictionary:
	return {"state": s.snapshot(), "seq": s.last_sequence(), "rng": rng.capture_state()}


func test_command_fields_cannot_be_changed_after_creation(t) -> void:
	var c: Command = Command.create(Fx.CMD_INCREMENT, {"amount": 1}, 1).value
	c.type = Fx.CMD_ROLL
	c.sequence = 99
	t.eq(c.type, Fx.CMD_INCREMENT, "tipo preservado")
	t.eq(c.sequence, 1, "sequência preservada")
	t.is_true(c.is_tampered(), "tentativa de alteração registrada")
	var pair := _new_session()
	var before := _fingerprint(pair[0], pair[1])
	t.fails(pair[0].execute(c), Result.INVALID_ARGUMENT, "comando adulterado recusado na fronteira")
	t.eq(_fingerprint(pair[0], pair[1]), before, "sessão inalterada")


func test_mutating_to_registered_type_is_also_rejected(t) -> void:
	var c: Command = Command.create("fixture.unregistered").value
	c.type = Fx.CMD_INCREMENT  # tentaria virar um comando registrado
	var pair := _new_session()
	var before := _fingerprint(pair[0], pair[1])
	t.fails(pair[0].execute(c), Result.INVALID_ARGUMENT, "não executa o tipo trocado")
	t.eq(_fingerprint(pair[0], pair[1]), before, "sessão inalterada")


func test_private_payload_tampering_is_revalidated(t) -> void:
	var c: Command = Command.create(Fx.CMD_INCREMENT, {"amount": 1}).value
	c._payload = {"amount": 1, "obj": RefCounted.new()}  # acesso direto ao campo interno
	var pair := _new_session()
	var before := _fingerprint(pair[0], pair[1])
	t.fails(pair[0].execute(c), Result.INVALID_ARGUMENT, "payload não-simples recusado na fronteira")
	t.eq(_fingerprint(pair[0], pair[1]), before, "sessão inalterada")


func test_raw_objects_without_create_are_rejected(t) -> void:
	var pair := _new_session()
	var before := _fingerprint(pair[0], pair[1])
	t.fails(pair[0].execute(Command.new()), Result.INVALID_ARGUMENT, "Command.new() recusado")
	t.fails(pair[0].query(Query.new()), Result.INVALID_ARGUMENT, "Query.new() recusada")
	t.fails(pair[0].execute(null), Result.INVALID_ARGUMENT, "comando nulo")
	t.fails(pair[0].query(null), Result.INVALID_ARGUMENT, "consulta nula")
	t.eq(_fingerprint(pair[0], pair[1]), before, "sessão inalterada")


func test_query_fields_protected_and_revalidated(t) -> void:
	var q: Query = Query.create(Fx.QRY_COUNTER).value
	q.type = Fx.QRY_TRY_MUTATE
	t.eq(q.type, Fx.QRY_COUNTER, "tipo da consulta preservado")
	t.is_true(q.is_tampered(), "tentativa registrada")
	var pair := _new_session()
	t.fails(pair[0].query(q), Result.INVALID_ARGUMENT, "consulta adulterada recusada")
	var q2: Query = Query.create(Fx.QRY_COUNTER).value
	q2._params = {"x": NAN}
	t.fails(pair[0].query(q2), Result.INVALID_ARGUMENT, "params não-simples recusados")


func test_validate_functions(t) -> void:
	t.ok(Command.validate(Command.create("a.b", {"k": 1}, 3).value), "comando íntegro")
	t.fails(Command.validate(null), Result.INVALID_ARGUMENT, "nulo")
	t.ok(Query.validate(Query.create("a.b").value), "consulta íntegra")
	t.fails(Query.validate(null), Result.INVALID_ARGUMENT, "nula")
