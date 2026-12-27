extends RefCounted
## DEV-011 T02 — registro: duplicatas, dependência ausente, ciclo, ordem não
## topológica, assinatura sem publicador, associação de campos e imutabilidade.

const Registry := preload("res://core/application/module_registry.gd")
const Dispatcher := preload("res://core/application/command_dispatcher.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const Production := preload("res://ui/composition/production_modules.gd")
const Result := preload("res://core/contracts/result.gd")


func _noop(_a = null, _b = null) -> Result:
	return Result.success({})


func _refused(t, descriptors: Array, code: String, reason: String, label: String) -> void:
	var r := Registry.build(descriptors)
	t.eq([r.code, r.context.get("reason"), r.value], [code, reason, null], label)


func test_conflicts(t) -> void:
	_refused(t, [M.descriptor("alpha"), M.descriptor("alpha")], Result.CONFLICT, "duplicate_module_id", "moduleId repetido")
	for type in H.COMMAND_TYPES:
		_refused(t, [M.descriptor("alpha", {"commands": {type: _noop}})], Result.CONFLICT, "already_registered", type)
	for type in H.QUERY_TYPES:
		_refused(t, [M.descriptor("alpha", {"queries": {type: _noop}})], Result.CONFLICT, "already_registered", type)
	_refused(t, [M.descriptor("alpha", {"publishes": [H.EVT_TEAM_CREATED]})], Result.CONFLICT, "already_registered", "evento da carreira")
	_refused(t, [M.descriptor("alpha"), M.descriptor("beta", {"sectionVersion": 0})], Result.INVALID_ARGUMENT,
			"invalid_section_version", "um descritor inválido derruba o registro todo")


func test_core_types_match_dispatcher(t) -> void:
	var d := H.build_dispatcher({})
	for type in H.COMMAND_TYPES:
		t.ok(d.command_handler(type), "comando listado existe: %s" % type)
	for type in H.QUERY_TYPES:
		t.ok(d.query_handler(type), "consulta listada existe: %s" % type)
	t.eq([d._command_handlers.size(), d._query_handlers.size()], [H.COMMAND_TYPES.size(), H.QUERY_TYPES.size()],
			"nenhum tipo da carreira fora das listas de conflito")


func test_dependencies(t) -> void:
	var a := M.descriptor("alpha", {"dependsOn": ["beta"]})
	var b := M.descriptor("beta")
	_refused(t, [a], Result.NOT_FOUND, "unknown_dependency", "dependência ausente")
	_refused(t, [a, b], Result.INVALID_ARGUMENT, "order_not_topological", "dependência depois do dependente")
	t.eq(Registry.build([b, a]).value.ids(), ["beta", "alpha"], "ordem topológica aceita e preservada")
	_refused(t, [a, M.descriptor("beta", {"dependsOn": ["alpha"]})], Result.INVALID_ARGUMENT, "dependency_cycle", "ciclo de dois")
	_refused(t, [M.descriptor("alpha", {"dependsOn": ["alpha"]})], Result.INVALID_ARGUMENT, "dependency_cycle", "ciclo de um")
	_refused(t, [M.descriptor("x"), a, M.descriptor("beta", {"dependsOn": ["gamma"]}),
			M.descriptor("gamma", {"dependsOn": ["alpha"]})], Result.INVALID_ARGUMENT, "dependency_cycle", "ciclo de três")


func test_subscriptions(t) -> void:
	_refused(t, [M.descriptor("alpha", {"subscribes": {"beta.done": _noop}}), M.descriptor("beta")], Result.NOT_FOUND,
			"event_without_publisher", "ninguém publica")
	_refused(t, [M.descriptor("alpha", {"subscribes": {"career.other": _noop}})], Result.NOT_FOUND,
			"event_without_publisher", "evento inexistente da carreira")
	var r := Registry.build([M.descriptor("gamma", {"subscribes": {"beta.done": _noop}}),
			M.descriptor("alpha", {"subscribes": {"beta.done": _noop, H.EVT_TEAM_CREATED: _noop}}),
			M.descriptor("beta", {"publishes": ["beta.done"]})])
	t.ok(r, "assinar evento de módulo posterior é permitido")
	t.eq(r.value.subscribers("beta.done"), ["gamma", "alpha"], "assinantes na ordem da lista, não alfabética")
	t.eq(r.value.subscribers(H.EVT_TEAM_CREATED), ["alpha"], "evento da carreira")


func test_base_owners(t) -> void:
	t.eq(Registry.empty().base_owner(CareerState.CATEGORY), "", "na produção a categoria não tem responsável (R2)")
	t.eq(CareerState.BASE_OWNERS, {"date": "calendar", "categoryId": "", "reputation": "commercial", "finance": "economy",
			"facilities": "facilities", "careerEnd": "economy"}, "associação de produção")
	t.eq(M.registry([], M.owners()).base_owner(CareerState.CATEGORY), M.SEASON, "associação injetada")
	t.eq(Registry.build([], {"saldo": "economy"}).context.get("reason"), "unknown_base_group", "grupo desconhecido")
	t.eq(Registry.build([], {"date": "Calendar"}).context.get("reason"), "invalid_module_id", "responsável malformado")


func test_immutable_and_independent(t) -> void:
	var raw := M.descriptor("alpha", {"commands": {"alpha:do": _noop}})
	var list := [raw]
	var reg = Registry.build(list).value
	raw["commands"]["alpha:late"] = _noop
	list.append(M.descriptor("beta"))
	reg.descriptor("alpha")["dependsOn"].append("beta")
	reg.restore_context()["descriptors"].clear()
	reg.ids().append("beta")
	reg.subscribers("x").append("beta")
	t.eq([reg.ids(), reg.descriptor("alpha")["dependsOn"], reg.restore_context()["descriptors"].size()], [["alpha"], [], 1],
			"mudanças de fora não entram no registro")
	var d := Dispatcher.new()
	t.ok(reg.register_into(d), "registra no dispatcher da sessão")
	t.ok(d.command_handler("alpha:do"), "comando do módulo")
	t.fails(d.command_handler("alpha:late"), Result.NOT_IMPLEMENTED, "sem registro tardio")
	t.fails(reg.register_into(d), Result.CONFLICT, "registrar duas vezes no mesmo dispatcher")
	for method: Dictionary in reg.get_method_list():
		t.is_false(method["name"] in ["add", "register", "set_descriptor"], "sem API de alteração: %s" % method["name"])


## A lista cresce uma linha por entrega: `calendar` (DEV-013), `economy` (DEV-014) e `commercial` (DEV-015).
func test_production_list(t) -> void:
	t.eq(Production.descriptors(F.reader()).value.map(func(d: Dictionary) -> String: return d["moduleId"]), ["commercial", "economy", "facilities", "people", "market", "academy", "rivals", "calendar"], "lista de produção")
	t.eq(DirAccess.get_directories_at("res://modules"), PackedStringArray(["academy", "calendar", "commercial", "economy", "facilities", "market", "people", "rivals"]), "pastas de módulos de produção")
	t.eq(F.session().capture_snapshot().value["payload"]["modules"], {}, "sessão sem registro grava modules = {}")
