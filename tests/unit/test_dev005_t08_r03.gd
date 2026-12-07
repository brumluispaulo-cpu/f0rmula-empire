extends RefCounted
## DEV-005 T08 — R03: Result inválido sem depender de assert, porta RNG base
## com erro explícito, RNG golden/float preservados e Result malformado de
## manipulador/porta tratado nas fronteiras.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const RandomSourcePort := preload("res://core/contracts/ports/random_source_port.gd")
const CatalogReaderPort := preload("res://core/contracts/ports/catalog_reader_port.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const FaultyRandomSource := preload("res://tests/fixtures/faulty_random_source.gd")


func _bogus(is_ok: bool, code: String) -> Result:
	var r := Result.new()
	r.is_ok = is_ok
	r.code = code
	return r


func test_invalid_result_code_is_explicit_internal_error(t) -> void:
	for bad in [Result.OK, "BOGUS", "", "ok"]:
		var r := Result.failure(bad, {"secret": "x"})
		t.is_false(r.is_ok, "failure(%s) não é sucesso" % bad)
		t.eq(r.code, Result.INTERNAL_ERROR, "failure(%s) vira INTERNAL_ERROR" % bad)
		t.eq(r.context, {"reason": "invalid_result_code", "requested_code": bad}, "contexto estável, sem dados arbitrários")
	t.eq(Result.failure(Result.CONFLICT, {"a": 1}).code, Result.CONFLICT, "códigos válidos inalterados")


func test_is_wellformed(t) -> void:
	t.is_true(Result.is_wellformed(Result.success(1)), "sucesso")
	t.is_true(Result.is_wellformed(Result.failure(Result.NOT_FOUND)), "falha")
	t.is_false(Result.is_wellformed(_bogus(true, Result.INVALID_STATE)), "is_ok true com código de erro")
	t.is_false(Result.is_wellformed(_bogus(false, Result.OK)), "is_ok false com OK")
	t.is_false(Result.is_wellformed(_bogus(false, "X")), "código desconhecido")
	for v in [null, 5, "OK", {"is_ok": true}, RefCounted.new()]:
		t.is_false(Result.is_wellformed(v), "não-Result: %s" % var_to_str(v))


func test_base_ports_return_explicit_errors(t) -> void:
	var r: Variant = RandomSourcePort.new().next_unit_float()
	t.is_true(Result.is_wellformed(r), "porta base devolve Result")
	t.fails(r, Result.NOT_IMPLEMENTED, "porta base: erro explícito, nunca 0.0 falso")
	t.eq(r.value, null, "sem número fictício")
	t.eq(CatalogReaderPort.new().catalog_version(), "", "versão vazia explícita na porta base de catálogo")


func test_rng_golden_and_float_preserved(t) -> void:
	var rng: Rng = Rng.create(1).value
	var f := rng.next_unit_float()
	t.ok_value(f, 48270.0 / 2147483646.0, "mesmo valor do contrato anterior")
	t.eq(rng.capture_state()["state"], 48271, "um avanço por chamada (consumo inalterado)")
	var a: Rng = Rng.create(42).value
	var b: Rng = Rng.create(42).value
	for i in 50:
		t.eq(a.next_unit_float().value, float(b.next_state() - 1) / float(Rng.RAW_RANGE), "fórmula preservada %d" % i)


func _session_with(handler: Callable, query_handler: Callable = Callable()) -> Array:
	var d := CommandDispatcher.new()
	d.register_command("t08:cmd", handler)
	if not query_handler.is_null():
		d.register_query("t08:qry", query_handler)
	var rng: Rng = Rng.create(10).value
	return [ApplicationSession.create({"n": 0}, d, rng).value, rng]


func test_malformed_handler_results(t) -> void:
	var cases := [
		[func(ctx, _c): ctx["random"].next_int(6); return _bogus(true, Result.INVALID_STATE), "Result incoerente"],
		[func(ctx, _c): ctx["random"].next_int(6); return RefCounted.new(), "objeto que não é Result"],
		[func(ctx, _c): ctx["random"].next_int(6); return 5, "int"],
		[func(ctx, _c): ctx["random"].next_int(6); return {"n": 1}, "Dictionary cru"],
	]
	for c in cases:
		var pair := _session_with(c[0])
		var s: ApplicationSession = pair[0]
		var r := s.execute(Command.create("t08:cmd").value)
		t.fails(r, Result.INTERNAL_ERROR, "comando: %s" % c[1])
		t.eq(r.context.get("reason"), "handler_malformed_result", "motivo: %s" % c[1])
		t.eq(pair[1].capture_state()["state"], 10, "RNG restaurado: %s" % c[1])
		t.eq(s.snapshot(), {"n": 0}, "estado intacto: %s" % c[1])
		t.eq(s.last_sequence(), 0, "sequência intacta: %s" % c[1])
	var q := _session_with(func(ctx, _c): return Result.success(ctx["state"]), func(_s, _q): return _bogus(true, "NOPE"))
	var qr: Result = q[0].query(Query.create("t08:qry").value)
	t.fails(qr, Result.INTERNAL_ERROR, "consulta com Result malformado")
	t.eq(qr.context.get("reason"), "handler_malformed_result", "motivo da consulta")


func test_malformed_port_results(t) -> void:
	var fake := FaultyRandomSource.new()
	var d := CommandDispatcher.new()
	d.register_command("t08:fail", func(_ctx, _c): return Result.failure(Result.INVALID_STATE, {}))
	var s: ApplicationSession = ApplicationSession.create({}, d, fake).value
	var bad_restore := MalformedRestoreSource.new()
	var s2: ApplicationSession = ApplicationSession.create({}, d, bad_restore).value
	t.fails(s.execute(Command.create("t08:fail").value), Result.INVALID_STATE, "controle: rollback normal")
	var r := s2.execute(Command.create("t08:fail").value)
	t.fails(r, Result.INTERNAL_ERROR, "restore_state malformado bloqueia como C02")
	t.eq(r.context.get("restore_result"), "malformed", "resultado de restauração classificado como malformado")
	t.is_true(s2.is_blocked(), "sessão bloqueada")


func test_no_assert_as_guard_in_runtime(t) -> void:
	var hits: Array[String] = []
	for root in ["res://core", "res://simulation", "res://persistence", "res://ui", "res://modules"]:
		_scan(root, hits)
	t.eq(hits, [] as Array[String], "nenhum assert( como guarda no código de runtime")


func _scan(dir_path: String, hits: Array[String]) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			var p := dir_path.path_join(f)
			for line in FileAccess.get_file_as_string(p).split("\n"):
				if line.strip_edges().begins_with("assert(") or line.contains("\tassert("):
					hits.append(p)
	for sub in d.get_directories():
		_scan(dir_path.path_join(sub), hits)


class MalformedRestoreSource:
	extends "res://tests/fixtures/faulty_random_source.gd"

	func restore_state(_snapshot: Dictionary) -> Result:
		var r := Result.new()
		r.is_ok = true
		r.code = Result.CONFLICT
		return r
