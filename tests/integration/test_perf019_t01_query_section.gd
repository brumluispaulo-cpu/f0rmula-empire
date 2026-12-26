extends RefCounted
## PERF-019 T01 — a consulta recebe a seção do módulo por referência, travada:
## escrever nela é erro detectado e não altera nada; quem devolve a seção
## (comando, assinante) troca o que altera (PERF-025), e a resposta da consulta sai
## livre.

const Result := preload("res://core/contracts/result.gd")
const ErrorCapture := preload("res://tests/support/error_capture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

## Escrita -> a atribuição interrompe a consulta; o método da lista ou do
## dicionário é ignorado pelo motor, com erro, e a consulta segue.
const ASSIGNMENTS := {
	"campo": "set_field",
	"campo novo": "set_new_field",
	"dentro de um item": "set_nested",
	"posição da lista": "set_index",
}
const METHODS := {
	"append": "append",
	"clear da lista": "clear_list",
	"sort_custom": "sort",
	"erase": "erase",
	"merge": "merge",
	"clear do item": "clear_item",
}


static func set_field(section: Dictionary) -> Result:
	section["n"] = 99
	return Result.success("seguiu")


static func set_new_field(section: Dictionary) -> Result:
	section["other"] = 1
	return Result.success("seguiu")


static func set_nested(section: Dictionary) -> Result:
	section["list"][0]["a"] = 99
	return Result.success("seguiu")


static func set_index(section: Dictionary) -> Result:
	section["list"][0] = {}
	return Result.success("seguiu")


static func append(section: Dictionary) -> Result:
	(section["list"] as Array).append({"a": 3})
	return Result.success("seguiu")


static func clear_list(section: Dictionary) -> Result:
	(section["list"] as Array).clear()
	return Result.success("seguiu")


static func sort(section: Dictionary) -> Result:
	(section["list"] as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["a"] < b["a"])
	return Result.success("seguiu")


static func erase(section: Dictionary) -> Result:
	section.erase("n")
	return Result.success("seguiu")


static func merge(section: Dictionary) -> Result:
	section.merge({"n": 99}, true)
	return Result.success("seguiu")


static func clear_item(section: Dictionary) -> Result:
	(section["list"][0] as Dictionary).clear()
	return Result.success("seguiu")


## `store` guarda uma lista e responde consultas; `reader` pergunta a ele. `kept`
## recebe cada seção que uma consulta de `store` viu e `locked`, se ela estava
## travada em todos os níveis naquele momento.
func _registry(kept: Array = [], locked: Array = []) -> RefCounted:
	var write := func(view: Dictionary, q) -> Result: return Callable(get_script(), q.params()["how"]).call(view["section"])
	var section := func(view: Dictionary, _q) -> Result:
		var data: Dictionary = view["section"]
		kept.append(data)
		locked.append([data, data["list"], data["list"][-1]].all(func(c: Variant) -> bool: return c.is_read_only()))
		return Result.success(view["section"])
	var bump := func(ctx: Dictionary) -> Dictionary:
		ctx["section"]["n"] += 1
		var list: Array = ctx["section"]["list"].duplicate()  # PERF-025: troca a lista e o item, em vez de escrever neles
		list[0] = list[0].merged({"a": list[0]["a"] + 1}, true)
		ctx["section"]["list"] = list + [{"a": 0}]
		return ctx["section"]
	var store := M.descriptor("store", {
		"initialSection": func(_v: Dictionary) -> Result: return Result.success({"n": 0, "list": [{"a": 2}, {"a": 1}]}),
		"validateSection": func(data: Dictionary, _v: Dictionary) -> Result:
			return Result.success(null) if data["n"] < 4 else Result.failure(Result.INVALID_STATE, {"reason": "too_many"}),
		"queries": {"store:section": section, "store:write": write},
		"publishes": ["store.bumped"],
		"commands": {"store:bump": func(ctx: Dictionary, _c) -> Result: return M.outcome(bump.call(ctx), [M.event("store.bumped")])},
	})
	var reader := M.descriptor("reader", {
		"dependsOn": ["store"],
		"initialSection": func(_v: Dictionary) -> Result: return Result.success({"seen": null}),
		"queries": {"reader:write": func(view: Dictionary, q) -> Result: return view["ask"].call("store:write", q.params()),
				"reader:section": func(view: Dictionary, _q) -> Result:
					var got: Result = view["ask"].call("store:section", {})
					got.value["n"] = -1  # a resposta é livre
					(got.value["list"] as Array).clear()
					return view["ask"].call("store:section", {})},
		"subscribes": {"store.bumped": func(ctx: Dictionary, _e) -> Result:
			ctx["section"]["seen"] = ctx["ask"].call("store:section", {}).value
			return M.outcome(ctx["section"])},
	})
	return M.registry([store, reader])


## Executa `job` e devolve [resultado, houve erro do motor].
func _captured(job: Callable) -> Array:
	var scope: int = ErrorCapture.active.begin_scope()
	var r: Result = job.call()
	return [r, not ErrorCapture.active.end_scope(scope).is_empty()]


func test_writing_in_a_query_is_a_detected_error(t) -> void:
	var s := M.created(_registry())
	var state: Dictionary = s._app._state
	var before := var_to_bytes(M.fingerprint(s))
	for type: String in ["store:write", "reader:write"]:  # pública e entre módulos
		for label: String in ASSIGNMENTS:
			var got := _captured(func() -> Result: return s.query(F.qry(type, {"how": ASSIGNMENTS[label]})))
			t.eq([got[0].code, got[0].context.get("reason"), got[1]], [Result.INTERNAL_ERROR, "handler_returned_null", true],
					"%s, %s: a consulta falha" % [type, label])
		for label: String in METHODS:
			var got := _captured(func() -> Result: return s.query(F.qry(type, {"how": METHODS[label]})))
			t.eq([got[0].value, got[1]], ["seguiu", true], "%s, %s: erro do motor" % [type, label])
		t.is_true(is_same(s._app._state, state) and var_to_bytes(M.fingerprint(s)) == before, "%s: nada mudou" % type)
	t.ok(s.execute(F.cmd("store:bump")), "a sessão continua aceitando comandos")


func test_section_is_shared_and_locked(t) -> void:
	var kept: Array = []
	var locked: Array = []
	var s := M.created(_registry(kept, locked))
	kept.clear()
	locked.clear()
	s.query(F.qry("store:section"))
	s.query(F.qry("reader:section"))
	var confirmed: Dictionary = s._app._state["modules"]["store"]["data"]
	t.eq(kept.size(), 3, "consulta pública e duas entre módulos")
	t.is_true(kept.all(func(section: Dictionary) -> bool: return is_same(section, confirmed)), "a própria seção confirmada, sem cópia")
	# No meio do comando a consulta vê a seção já alterada, também travada.
	kept.clear()
	t.ok(s.execute(F.cmd("store:bump")), "comando")
	t.eq([kept.size(), kept[0]["n"], kept[0]["list"]], [1, 1, [{"a": 3}, {"a": 1}, {"a": 0}]], "a seção deste comando")
	t.eq(locked, [true, true, true, true], "travada já na hora da consulta, também no meio do comando")
	t.is_true(is_same(kept[0], s._app._state["modules"]["store"]["data"]), "a mesma que foi confirmada")
	t.eq(confirmed["n"], 0, "a anterior não mudou")


func test_answers_stay_free(t) -> void:
	var s := M.created(_registry())
	for n in [1, 2, 3]:
		t.ok(s.execute(F.cmd("store:bump")), "o comando troca o que altera, %d" % n)
	var expected := {"n": 3, "list": [{"a": 5}, {"a": 1}, {"a": 0}, {"a": 0}, {"a": 0}]}
	var answer: Dictionary = s.query(F.qry("store:section")).value
	t.eq(answer, expected, "resposta")
	answer["n"] = 0
	(answer["list"] as Array)[0]["a"] = 0
	answer["list"].clear()
	t.ok_value(s.query(F.qry("reader:section")), expected, "a resposta estragada não chega à seção")
	var seen: Dictionary = s.capture_snapshot().value["payload"]["modules"]["reader"]["data"]["seen"]
	t.eq(seen, expected, "o assinante guardou a resposta")
	var before := var_to_bytes(M.fingerprint(s))
	t.fails(s.execute(F.cmd("store:bump")), Result.INVALID_STATE, "recusado depois da consulta no meio do comando")
	t.is_true(var_to_bytes(M.fingerprint(s)) == before, "nada confirmado")
