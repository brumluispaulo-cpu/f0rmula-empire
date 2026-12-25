extends RefCounted
## PERF-011 T02 — só o que mudou é copiado e validado, e uma alteração fora da
## parte do comando continua sendo detectada: estado confirmado travado,
## validação integral quando a prova falha, rollback completo. Alvo das mutações.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const CareerSnapshot := preload("res://core/domain/career/career_snapshot.gd")
const ReferenceSnapshot := preload("res://tests/fixtures/core_dev011/career_snapshot.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const REPUTATION_CMD := "commercial:set_reputation"


## Transação defeituosa: depois do comando, troca também `path` por `value`.
class Tampering extends "res://core/application/module_transaction.gd":
	var path: Array = []
	var value: Variant = null
	var produced: Dictionary = {}

	func run_command(handler: Callable, confirmed: Dictionary, random: RefCounted, command: Command) -> Result:
		var r := super(handler, confirmed, random, command)
		if r.is_ok and not path.is_empty():
			r.value["state"] = put(r.value["state"], path, value)
			produced = r.value["state"].duplicate(true)
		return r

	## Copia só os contêineres do caminho: o resto segue compartilhado.
	static func put(container: Variant, at: Array, new_value: Variant) -> Variant:
		if at.is_empty():
			return new_value
		var copy: Variant = container.duplicate()
		copy[at[0]] = put(copy[at[0]] if at.size() > 1 else null, at.slice(1), new_value)
		return copy


## `alpha` (seção com lista) e `beta`, ao lado dos responsáveis fictícios, com
## uma carreira já evoluída. `calls` conta as validações de cada seção.
func _session(calls: Dictionary = {}, evolved: bool = true) -> RefCounted:
	var validate := func(data: Dictionary, _view: Dictionary, id: String) -> Result:
		calls[id] = calls.get(id, 0) + 1
		return Result.failure(Result.INVALID_STATE, {"reason": "bad_section"}) if data.has("bad") else Result.success(null)
	var touch := func(ctx: Dictionary, _c) -> Result:
		ctx["section"]["n"] = ctx["random"].next_int(1000).value
		return M.outcome(ctx["section"])
	var keep := func(ctx: Dictionary, _c) -> Result:
		ctx["random"].next_int(5)
		return M.outcome(ctx["section"])
	var modules: Array = []
	for id: String in ["alpha", "beta"]:
		modules.append(M.descriptor(id, {"validateSection": validate.bind(id), "commands": {id + ":touch": touch, id + ":keep": keep},
				"initialSection": func(_view: Dictionary) -> Result:
					return Result.success({"n": 0, "list": [{"a": [1, 2]}, {"a": [3]}]})}))
	var reg := M.registry(modules + M.responsible(), M.owners())
	var s := M.created(reg)
	if evolved:
		M.evolve(s)
	s._app._transaction = Tampering.new(reg, s._index)
	calls.clear()
	return s


## Cada caso altera uma parte que `beta:touch` não toca. O erro tem de ser o da
## validação integral da DEV-011, e nada pode ser confirmado.
func test_change_outside_the_command_is_refused(t) -> void:
	var s := _session()
	var now: Dictionary = s._app._state
	var ledger: Array = now["career"]["finance"]["ledger"]
	var last := ledger.size() - 1
	var entry: Dictionary = ledger[last]
	var extra := entry.merged({"entry": last + 2}, true)
	var cash: int = now["career"]["finance"]["cashCents"]
	var cases := {
		"seção de outro módulo inválida": [["modules", "alpha", "data"], {"bad": true}],
		"seção de outro módulo não gravável": [["modules", "alpha", "data", "x"], &"nome"],
		"versão da seção de outro módulo": [["modules", "alpha", "sectionVersion"], 2],
		"seção de outro módulo ausente": [["modules"], {"beta": now["modules"]["beta"]}],
		"módulo a mais": [["modules", "outro"], {"sectionVersion": 1, "data": {}}],
		"prova da criação alterada": [["creation", "team", "name"], "Outra"],
		"prova da criação ausente": [["creation"], null],
		"equipe alterada": [["career", "team", "name"], "Outra"],
		"rascunho de volta": [["career", "draft"], {}],
		"fase de volta": [["career", "phase"], "setup_pending"],
		"chave a mais no estado-base": [["career", "x"], 1],
		"reputação fora da faixa": [["career", "reputation"], 1001],
		"reputação de outro tipo": [["career", "reputation"], 350.0],
		"categoria desconhecida": [["career", "categoryId"], "category:x"],
		"data inválida": [["career", "day"], 32],
		"data antes do último lançamento": [["career", "month"], 1],
		"sequência de IDs para trás": [["career", "nextEntitySequence"], 1],
		"saldo sem lançamento": [["career", "finance", "cashCents"], cash + 1],
		"capital da abertura": [["career", "finance", "capitalReceivedCents"], 1],
		"lançamento antigo com outro valor": [["career", "finance", "ledger", last, "amountCents"], 5],
		"lançamento antigo com outra referência": [["career", "finance", "ledger", last, "referenceId"], "team:99"],
		"lançamento da abertura alterado": [["career", "finance", "ledger", 0, "kind"], "outro"],
		"lançamentos trocados de ordem": [["career", "finance", "ledger"], ledger.slice(0, last - 1) + [ledger[last], ledger[last - 1]]],
		"lançamento removido": [["career", "finance", "ledger"], ledger.slice(0, last)],
		"razão vazio": [["career", "finance", "ledger"], []],
		"razão de outro tipo": [["career", "finance", "ledger"], {}],
		"lançamento novo sem saldo": [["career", "finance", "ledger"], ledger + [extra]],
		"lançamento novo fora de sequência": [["career", "finance", "ledger"], ledger + [entry]],
		"lançamento novo no futuro": [["career", "finance", "ledger"], ledger + [extra.merged({"season": 9, "amountCents": 0}, true)]],
		"lançamento novo sem referência": [["career", "finance", "ledger"], ledger + [extra.merged({"referenceId": "x:1", "amountCents": 0}, true)]],
		"instalação com nível impossível": [["career", "facilities", 0, "level"], 99],
		"instalação obrigatória removida": [["career", "facilities"], []],
	}
	var renamed: Dictionary = now["modules"].duplicate()
	renamed.erase("alpha")
	cases["seção de outro módulo com outro nome"] = [["modules"], renamed.merged({"outro": now["modules"]["alpha"]})]
	var before := M.fingerprint(s)
	for label: String in cases:
		s._app._transaction.path = cases[label][0]
		s._app._transaction.value = cases[label][1]
		var r: Result = s.execute(F.cmd("beta:touch"))
		var expected: Result = ReferenceSnapshot.validate_composite(s._app._transaction.produced, s._index, s._modules)
		t.is_false(r.is_ok or expected.is_ok, "%s: recusado" % label)
		t.eq([r.code, r.context], [expected.code, expected.context], "%s: mesmo erro da validação integral" % label)
		t.is_true(is_same(s._app._state, now) and var_to_bytes(M.fingerprint(s)) == var_to_bytes(before),
				"%s: estado, seções, sequência e RNG intactos" % label)
	s._app._transaction.path = []
	t.ok(s.execute(F.cmd("beta:touch")), "controle: sem a alteração, o comando é aceito")


## Lançamentos antigos não são relidos, mas dependem da data e da sequência de
## IDs do estado-base: as duas não podem voltar. A obra já foi vendida, então só
## o razão ainda depende delas.
func test_known_ledger_still_bounds_date_and_ids(t) -> void:
	var s := _session({}, false)
	var opening := F.state(s)
	for c in [["calendar:advance", {"date": {"season": 1, "month": 3, "day": 5}}],
			["facilities:build", {"facilityId": "facility:research_power", "costCents": 700}],
			["facilities:sell", {"id": "facility_instance:%d" % opening["nextEntitySequence"]}],
			["calendar:advance", {"date": {"season": 1, "month": 3, "day": 9}}]]:
		t.ok(s.execute(F.cmd(c[0], c[1])), c[0])
	var before := M.fingerprint(s)
	for c in [["day", 4, "date"], ["nextEntitySequence", opening["nextEntitySequence"], "reference"]]:
		s._app._transaction.path = ["career", c[0]]
		s._app._transaction.value = c[1]
		var r: Result = s.execute(F.cmd("beta:touch"))
		var expected: Result = ReferenceSnapshot.validate_composite(s._app._transaction.produced, s._index, s._modules)
		t.is_true(not r.is_ok and str(r.context["reason"]).contains(c[2]) and str(r.context["field"]).contains("ledger"),
				"%s recusado pelo razão: %s" % [c[0], r.context])
		t.eq([r.code, r.context, M.fingerprint(s)], [expected.code, expected.context, before], "%s: erro integral e rollback" % c[0])


## Alteração indevida mas válida: vale a validação integral, como na DEV-011.
func test_valid_change_outside_the_command_is_fully_validated(t) -> void:
	var calls := {}
	var s := _session(calls)
	s._app._transaction.path = ["creation"]
	s._app._transaction.value = s._app._state["creation"].duplicate(true)
	t.ok(s.execute(F.cmd("beta:keep")), "prova igual, em outro objeto")
	t.eq(calls, {"alpha": 1, "beta": 1}, "tudo conferido de novo")


func test_only_touched_parts_are_copied_and_validated(t) -> void:
	var calls := {}
	var s := _session(calls)
	var old: Dictionary = s._app._state
	t.ok(s.execute(F.cmd("beta:keep")), "comando sem alteração")
	var kept: Dictionary = s._app._state
	t.eq(calls, {}, "nada mudou: nenhuma seção conferida")
	t.is_true(["career", "creation", "modules"].all(func(k: String) -> bool: return is_same(kept[k], old[k])), "nada copiado")
	t.ok(s.execute(F.cmd("beta:touch")), "comando que altera a própria seção")
	var touched: Dictionary = s._app._state
	t.eq(calls, {"beta": 1}, "só a seção alterada é conferida")
	t.is_true(is_same(touched["career"], old["career"]) and is_same(touched["modules"]["alpha"], old["modules"]["alpha"])
			and is_same(touched["modules"]["beta"]["data"]["list"], old["modules"]["beta"]["data"]["list"]),
			"o resto é o mesmo objeto, inclusive o campo da seção que não mudou")
	t.eq(old["modules"]["beta"]["data"]["n"], 0, "o estado anterior não foi alterado")
	calls.clear()
	t.ok(s.execute(F.cmd("economy:post", {"referenceId": s._app._state["career"]["team"]["id"], "amountCents": 5})), "lançamento")
	var posted: Dictionary = s._app._state["career"]["finance"]["ledger"][-1]
	t.eq([posted["amountCents"], calls], [5, {"alpha": 1, "beta": 1}], "estado-base mudou: toda seção é conferida contra ele")
	t.is_true(is_same(s._app._state["career"]["finance"]["ledger"][-2], old["career"]["finance"]["ledger"][-1])
			and is_same(s._app._state["modules"], touched["modules"]), "lançamentos e seções existentes não são copiados")


## Rede de segurança: nenhum código consegue escrever no estado confirmado.
func test_confirmed_state_is_locked(t) -> void:
	var s := _session()
	for c in [null, F.cmd("beta:touch"), F.cmd(REPUTATION_CMD, {"reputation": 40}), F.cmd("calendar:advance", {"date": {"season": 5, "month": 1, "day": 1}})]:
		if c != null:
			t.ok(s.execute(c), c.type)
		t.eq(_open_containers(s._app._state, "estado"), [], "tudo travado depois de %s" % ("evoluir" if c == null else c.type))
	var restored: RefCounted = M.restore(s.capture_snapshot().value, s._app._transaction._registry).value
	t.eq(_open_containers(restored._app._state, "estado"), [], "e na sessão restaurada")
	t.eq(_open_containers(M.session(M.production())._app._state, "estado"), [], "e na carreira nova")
	# Falha da prova: o estado confirmado pela validação integral também fica travado.
	s._app._transaction.path = ["creation"]
	s._app._transaction.value = s._app._state["creation"].duplicate(true)
	t.ok(s.execute(F.cmd("beta:touch")), "caminho integral")
	t.eq(_open_containers(s._app._state, "estado"), [], "travado também no caminho integral")


## O que sai da sessão ou entra nos módulos é cópia, e pode ser alterado.
func test_nothing_locked_or_shared_leaves_the_session(t) -> void:
	var kept := {}
	var hold := func(ctx: Dictionary, _c) -> Result:
		kept["career"] = ctx["career"]
		kept["section"] = ctx["section"]
		ctx["section"]["list"] = [{"a": [1]}]
		kept["events"] = [M.event("gamma.done", {"list": [1]})]
		return M.outcome(ctx["section"], kept["events"])
	var on_done := func(_ctx: Dictionary, _e: Dictionary) -> Result:
		kept["section"]["list"][0]["a"].append(2)
		kept["events"][0]["payload"]["list"].append(2)
		kept["career"]["finance"]["ledger"].clear()
		return M.outcome({})
	var view_query := func(view: Dictionary, _q) -> Result:
		view["career"]["finance"]["ledger"].clear()
		return Result.success(view["section"])
	var s := M.created(M.registry([
		M.descriptor("gamma", {"publishes": ["gamma.done"], "commands": {"gamma:go": hold}, "queries": {"gamma:view": view_query}}),
		M.descriptor("delta", {"subscribes": {"gamma.done": on_done}})]))
	var r: Result = s.execute(F.cmd("gamma:go"))
	t.eq(r.value["events"][0]["payload"], {"list": [1]}, "evento guardado pelo módulo não altera o publicado")
	var before := M.fingerprint(s)
	t.eq(before["snapshot"]["payload"]["modules"]["gamma"]["data"], {"list": [{"a": [1]}]}, "seção guardada não altera a confirmada")
	t.ok(s.query(F.qry("gamma:view")), "consulta que altera o estado-base recebido; a seção é travada (PERF-019 T01)")
	r.value["state"]["finance"]["ledger"].clear()
	r.value["events"].clear()
	F.state(s)["facilities"].clear()
	s.capture_snapshot().value["payload"]["modules"].clear()
	s._app.snapshot()["modules"].clear()
	t.eq(M.fingerprint(s), before, "cópias devolvidas são livres e independentes")


func test_seal_and_storable(t) -> void:
	var good := {"a": [1, 2.5, null, true, "x", {"b": []}], "c": {}}
	t.is_true(PlainData.is_storable(good) and not good.is_read_only(), "conferir não trava")
	var copy := good.duplicate(true)
	t.is_true(PlainData.seal(copy), "trava dados graváveis")
	t.eq(_open_containers(copy, "x"), [], "em todos os níveis")
	t.is_false(copy.duplicate(true).is_read_only(), "a cópia nasce livre")
	for bad: Variant in [{"a": &"x"}, {&"a": 1}, {1: 1}, [NAN], {"a": INF}, {"a": [RefCounted.new()]}, [Vector2.ZERO], {"a": Callable()}]:
		var is_bad := [PlainData.is_storable(bad), PlainData.seal(bad), bad.is_read_only()]
		t.eq(is_bad, [false, false, false], "recusado e não travado: %s" % [bad])
	for extra in [0, 1]:
		for leaf: Variant in [1, null, [], {}]:
			for as_array in [false, true]:
				var deep: Variant = leaf
				for i in PlainData.MAX_DEPTH + extra:
					deep = [deep] if as_array else {"k": deep}
				t.eq([PlainData.is_storable(deep), PlainData.validate(deep).is_ok, ReferenceSnapshot.is_storable_section({"k": deep})],
						[extra == 0, extra == 0, false], "profundidade máxima, folha %s" % [leaf])


func _open_containers(v: Variant, path: String) -> Array:
	var out: Array = []
	if v is Dictionary or v is Array:
		if not v.is_read_only():
			out.append(path)
		for k: Variant in (v if v is Dictionary else range(v.size())):
			out.append_array(_open_containers(v[k], "%s.%s" % [path, k]))
	return out
