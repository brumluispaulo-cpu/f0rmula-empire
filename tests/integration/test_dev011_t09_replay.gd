extends RefCounted
## DEV-011 T09 — replay (A06): 200 comandos sintéticos de módulos com RNG;
## estado, eventos e bytes iguais em duas execuções e após salvar e carregar
## no meio.

const Result := preload("res://core/contracts/result.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")

const COMMANDS := 200


func _registry() -> RefCounted:
	var roll := func(ctx: Dictionary, c) -> Result:
		var n: int = ctx["random"].next_int(1000).value
		var section: Dictionary = ctx["section"]
		section["sum"] = section.get("sum", 0) + n
		return M.outcome(section, [M.event("dice.rolled", {"n": n, "k": c.payload()["k"]})])
	var react := func(ctx: Dictionary, e: Dictionary) -> Result:
		var section: Dictionary = ctx["section"]
		if e["payload"]["n"] % 3 == 0:
			section["bonus"] = section.get("bonus", 0) + ctx["random"].next_int(10).value
			return M.outcome(section, [M.event("luck.granted")])
		if e["payload"]["n"] % 7 == 0:
			return Result.failure(Result.INVALID_STATE, {"reason": "unlucky"})
		return M.outcome(section)
	return M.registry([M.descriptor("luck", {"publishes": ["luck.granted"], "subscribes": {"dice.rolled": react}}),
			M.descriptor("dice", {"publishes": ["dice.rolled"], "commands": {"dice:roll": roll}})] + M.responsible(), M.owners())


func _command(i: int, start: Dictionary) -> RefCounted:
	match i % 5:
		0:
			return F.cmd("calendar:advance", {"date": {"season": 1 + i, "month": 1 + i % 12, "day": 1 + i % 28}})
		1:
			return F.cmd("economy:post", {"referenceId": start["team"]["id"], "amountCents": (i * 37) % 11 - 5})
		2:
			return F.cmd("commercial:set_reputation", {"reputation": (i % 130) * 10})  # parte recusada
	return F.cmd("dice:roll", {"k": i})


func _run(s: RefCounted, from: int, to: int) -> Array:
	var start := F.state(s)
	var out: Array = []
	for i in range(from, to):
		var r: Result = s.execute(_command(i, start))
		out.append([r.code, r.value["events"] if r.is_ok else r.context.get("reason")])
	return out


func test_replay_with_save_in_the_middle(t) -> void:
	var a := M.created(_registry(), 4242)
	var b := M.created(_registry(), 4242)
	var c := M.created(_registry(), 4242)
	var log_a := _run(a, 0, COMMANDS)
	t.eq(_run(b, 0, COMMANDS), log_a, "mesmos resultados e eventos em duas execuções")
	var half := _run(c, 0, COMMANDS / 2)
	var bytes: PackedByteArray = Codec.encode(c.capture_snapshot().value).value
	var resumed := M.restore(Codec.decode(bytes).value, _registry())
	t.ok(resumed, "carregar no meio")
	t.eq(half + _run(resumed.value, COMMANDS / 2, COMMANDS), log_a, "mesmos eventos após salvar e carregar")
	var final_a: PackedByteArray = Codec.encode(a.capture_snapshot().value).value
	t.eq(Codec.encode(b.capture_snapshot().value).value, final_a, "mesmos bytes")
	t.eq(Codec.encode(resumed.value.capture_snapshot().value).value, final_a, "mesmos bytes após carregar no meio")
	var codes := log_a.map(func(x: Array) -> String: return x[0])
	t.is_true(codes.count("OK") > 100 and codes.count(Result.INVALID_STATE) > 5 and codes.count(Result.INVALID_ARGUMENT) > 0,
			"a sequência mistura aceitos e recusados: %d aceitos" % codes.count("OK"))
	var d := M.created(_registry(), 4243)
	_run(d, 0, COMMANDS)
	t.is_false(Codec.encode(d.capture_snapshot().value).value == final_a, "controle: outra semente dá outro resultado")
