extends RefCounted
## T03 — comando válido/inválido e consulta sem efeitos.
## T04 — isolamento de DTOs e snapshots (inclusive estruturas aninhadas).
## Inclui prova dos contratos de porta com fakes de teste.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const CatalogReaderPort := preload("res://core/contracts/ports/catalog_reader_port.gd")
const SnapshotStorePort := preload("res://core/contracts/ports/snapshot_store_port.gd")
const Fx := preload("res://tests/fixtures/technical_fixture.gd")
const FakeSnapshotStore := preload("res://tests/fixtures/fake_snapshot_store.gd")
const FakeCatalogReader := preload("res://tests/fixtures/fake_catalog_reader.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")


func _session(t, rng_seed: int = 1):
	var r: Result = Fx.new_session(rng_seed)
	t.ok(r, "sessão criada")
	return r.value


func _cmd(type: String, payload: Dictionary = {}, seq: int = Command.NO_SEQUENCE) -> Command:
	return Command.create(type, payload, seq).value


func _fingerprint(s, rng) -> Dictionary:
	return {"state": s.snapshot(), "seq": s.last_sequence(), "rng": rng.capture_state()}


func test_valid_command_changes_state_exactly_once(t) -> void:
	var rng = Rng.create(1).value
	var s = ApplicationSession.create(Fx.initial_state(), Fx.build_dispatcher(), rng).value
	var r: Result = s.execute(_cmd(Fx.CMD_INCREMENT, {"amount": 5}))
	t.ok(r, "comando válido")
	t.eq(r.value["sequence"], 1, "sequência 1")
	t.eq(s.snapshot()["counter"], 5, "contador +5 uma vez")
	t.eq(s.snapshot()["log"], ["inc:5"], "um registro")
	t.eq(s.last_sequence(), 1, "sequência avançou uma vez")
	t.eq(rng.capture_state()["state"], 1, "comando sem RNG não consome RNG")
	var r2: Result = s.execute(_cmd(Fx.CMD_ROLL, {"sides": 6}))
	t.ok(r2, "comando com RNG")
	t.eq(rng.capture_state()["state"], 48271, "RNG avançou exatamente uma vez")


func test_invalid_commands_do_not_change_anything(t) -> void:
	var rng = Rng.create(1).value
	var s = ApplicationSession.create(Fx.initial_state(), Fx.build_dispatcher(), rng).value
	s.execute(_cmd(Fx.CMD_INCREMENT, {"amount": 2}))
	var before := _fingerprint(s, rng)
	t.fails(s.execute(_cmd(Fx.CMD_INCREMENT, {"amount": 0})), Result.INVALID_ARGUMENT, "amount 0")
	t.fails(s.execute(_cmd(Fx.CMD_INCREMENT, {"amount": 1.0})), Result.INVALID_ARGUMENT, "amount float")
	t.fails(s.execute(_cmd(Fx.CMD_INCREMENT, {})), Result.INVALID_ARGUMENT, "amount ausente")
	t.fails(s.execute(_cmd(Fx.CMD_ROLL, {"sides": 0})), Result.INVALID_ARGUMENT, "lado inválido")
	t.fails(s.execute(_cmd(Fx.CMD_ROLL_THEN_FAIL)), Result.INVALID_STATE, "falha após consumir RNG")
	t.fails(s.execute(_cmd("fixture.unknown")), Result.NOT_IMPLEMENTED, "tipo desconhecido")
	t.fails(s.execute(_cmd(Fx.CMD_INCREMENT, {"amount": 1}, 5)), Result.CONFLICT, "sequência fora de ordem")
	t.fails(s.execute(null), Result.INVALID_ARGUMENT, "comando nulo")
	t.eq(_fingerprint(s, rng), before, "estado, sequência e RNG idênticos após rejeições")
	t.ok(s.execute(_cmd(Fx.CMD_INCREMENT, {"amount": 1}, 2)), "sequência explícita correta aceita")


func test_command_creation_validation(t) -> void:
	t.fails(Command.create("", {}), Result.INVALID_ARGUMENT, "tipo vazio")
	t.fails(Command.create("bad type", {}), Result.INVALID_ARGUMENT, "tipo inválido")
	t.fails(Command.create("x.y", []), Result.INVALID_ARGUMENT, "payload não-dicionário")
	t.fails(Command.create("x.y", {"n": INF}), Result.INVALID_ARGUMENT, "payload com Inf")
	t.fails(Command.create("x.y", {"o": RefCounted.new()}), Result.INVALID_ARGUMENT, "payload com objeto")
	t.fails(Command.create("x.y", {}, -1), Result.INVALID_ARGUMENT, "sequência negativa")
	t.fails(Query.create("x y"), Result.INVALID_ARGUMENT, "consulta inválida")


func test_query_has_no_side_effects(t) -> void:
	var rng = Rng.create(3).value
	var s = ApplicationSession.create(Fx.initial_state(), Fx.build_dispatcher(), rng).value
	s.execute(_cmd(Fx.CMD_INCREMENT, {"amount": 7}))
	var before := _fingerprint(s, rng)
	for i in 3:
		t.ok_value(s.query(Query.create(Fx.QRY_COUNTER).value), {"counter": 7, "log": ["inc:7"]}, "consulta %d" % i)
	var evil: Result = s.query(Query.create(Fx.QRY_TRY_MUTATE).value)
	t.ok(evil, "consulta que tenta mutar devolve resultado")
	t.eq(_fingerprint(s, rng), before, "consultas não alteram estado, sequência nem RNG")
	t.fails(s.query(Query.create("fixture.none").value), Result.NOT_IMPLEMENTED, "consulta desconhecida")


func test_dto_isolation_nested(t) -> void:
	var s = _session(t)
	s.execute(_cmd(Fx.CMD_INCREMENT, {"amount": 1}))
	var dto: Dictionary = s.query(Query.create(Fx.QRY_ENTITY).value).value
	dto["display_name"] = "HACK"
	(dto["tags"] as Array).append("hack")
	var counter_dto: Dictionary = s.query(Query.create(Fx.QRY_COUNTER).value).value
	(counter_dto["log"] as Array).clear()
	var snap: Dictionary = s.snapshot()
	snap["entity"]["tags"].append("hack2")
	snap["counter"] = 999
	var fresh: Dictionary = s.snapshot()
	t.eq(fresh["entity"]["display_name"], "Alpha", "nome interno intacto")
	t.eq(fresh["entity"]["tags"], ["a"], "array aninhado intacto")
	t.eq(fresh["log"], ["inc:1"], "log intacto")
	t.eq(fresh["counter"], 1, "contador intacto")


func test_command_payload_isolation(t) -> void:
	var payload := {"amount": 3, "nested": {"list": [1]}}
	var c: Command = Command.create(Fx.CMD_INCREMENT, payload).value
	payload["amount"] = 900
	payload["nested"]["list"].append(2)
	t.eq(c.payload(), {"amount": 3, "nested": {"list": [1]}}, "comando copiou o payload")
	var p := c.payload()
	p["amount"] = 1
	t.eq(c.payload()["amount"], 3, "payload() devolve cópia")


func test_initial_state_isolation_and_validation(t) -> void:
	var init := Fx.initial_state()
	var rng = Rng.create(1).value
	var s = ApplicationSession.create(init, Fx.build_dispatcher(), rng).value
	init["entity"]["tags"].append("x")
	t.eq(s.snapshot()["entity"]["tags"], ["a"], "estado inicial copiado")
	t.fails(ApplicationSession.create({"n": NAN}, Fx.build_dispatcher(), rng), Result.INVALID_ARGUMENT, "estado com NaN")
	t.fails(ApplicationSession.create([], Fx.build_dispatcher(), rng), Result.INVALID_ARGUMENT, "estado não-dicionário")
	t.fails(ApplicationSession.create({}, null, rng), Result.INVALID_ARGUMENT, "dependência ausente")


func test_dispatcher_registration(t) -> void:
	var d := CommandDispatcher.new()
	var h := func(ctx, _c): return Result.success(ctx["state"])
	t.ok(d.register_command("a.b", h), "registro")
	t.fails(d.register_command("a.b", h), Result.CONFLICT, "registro duplicado")
	t.fails(d.register_command("a b", h), Result.INVALID_ARGUMENT, "tipo inválido")
	t.fails(d.register_query("q.x", Callable()), Result.INVALID_ARGUMENT, "handler inválido")


func test_ports_base_are_not_implemented(t) -> void:
	t.fails(CatalogReaderPort.new().read_catalog("cat"), Result.NOT_IMPLEMENTED, "porta de catálogo base")
	t.fails(SnapshotStorePort.new().read_snapshot("slot"), Result.NOT_IMPLEMENTED, "porta de snapshot base")
	t.fails(SnapshotStorePort.new().write_snapshot("slot", {}), Result.NOT_IMPLEMENTED, "porta de snapshot base (escrita)")


func test_snapshot_port_contract_with_fake(t) -> void:
	var store := FakeSnapshotStore.new()
	var env := {"schemaVersion": 1, "payload": {"counter": 4, "log": ["x"]}}
	t.ok(store.write_snapshot("slot-1", env), "grava")
	env["payload"]["log"].append("mutado")
	var read: Result = store.read_snapshot("slot-1")
	t.ok_value(read, {"schemaVersion": 1, "payload": {"counter": 4, "log": ["x"]}}, "porta guardou cópia")
	read.value["payload"]["counter"] = 0
	t.eq(store.read_snapshot("slot-1").value["payload"]["counter"], 4, "leitura devolve cópia")
	t.fails(store.read_snapshot("slot-2"), Result.NOT_FOUND, "slot vazio")
	t.fails(store.write_snapshot("bad slot", env), Result.INVALID_ARGUMENT, "slot inválido")
	t.fails(store.write_snapshot("slot-1", {"schemaVersion": 9, "payload": {}}), Result.NOT_IMPLEMENTED, "versão desconhecida")
	t.eq(store.read_snapshot("slot-1").value["payload"]["counter"], 4, "falha de escrita preserva o anterior")


func test_catalog_port_contract_with_fake(t) -> void:
	var reader := FakeCatalogReader.new()
	reader.seed_catalog("fixture-catalog", {"schemaVersion": 1, "payload": {"items": [{"id": "fixture:i1"}]}})
	reader.seed_catalog("broken", {"schemaVersion": 0, "payload": {}})
	var r: Result = reader.read_catalog("fixture-catalog")
	t.ok(r, "leitura")
	r.value["payload"]["items"].clear()
	t.eq(reader.read_catalog("fixture-catalog").value["payload"]["items"].size(), 1, "cópia do chamador")
	t.fails(reader.read_catalog("missing"), Result.NOT_FOUND, "inexistente")
	t.fails(reader.read_catalog("broken"), Result.INVALID_ARGUMENT, "versão inválida")
	t.fails(reader.read_catalog(""), Result.INVALID_ARGUMENT, "ID inválido")
