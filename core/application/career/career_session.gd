extends RefCounted
## Fachada da sessão de carreira (DEV-005 §2–5).
##
## Proprietário único do estado confirmado: a ApplicationSession interna. A
## fachada só delega e não guarda segunda cópia. Catálogo (porta) e fonte
## aleatória são injetados pela composição; aqui nada é instanciado de
## persistence/ ou simulation/. Sem singleton nem estado global: duas sessões
## coexistem sem compartilhar nada mutável.
##
## API pública (nunca devolve a fonte RNG, o dispatcher nem o estado interno):
##   create(reader, random, career_id, registry) -> Result(CareerSession)
##   restore(snapshot, reader, random, registry) -> Result(CareerSession)   instância nova
##   execute(command) / query(query) -> Result
##   capture_snapshot() -> Result(snapshot lógico)   §5
##   last_sequence(), is_blocked(), recovery_info(), catalog_version()
## DEV-011: `registry` (ModuleRegistry) é opcional nos dois construtores; sem
## ele a sessão não tem módulos. O estado interno é {career, creation, modules};
## o DTO público continua sendo o estado-base.
## Falha em create/restore: nenhum objeto de sessão parcial é devolvido.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const CatalogReaderPort := preload("res://core/contracts/ports/catalog_reader_port.gd")
const RandomSourcePort := preload("res://core/contracts/ports/random_source_port.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const CareerHandlers := preload("res://core/application/career/career_handlers.gd")
const CareerCatalogLoader := preload("res://core/application/career/career_catalog_loader.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const CareerSnapshot := preload("res://core/domain/career/career_snapshot.gd")
const ValidatedSnapshot := preload("res://core/domain/career/validated_snapshot.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const ModuleRegistry := preload("res://core/application/module_registry.gd")
const ModuleTransaction := preload("res://core/application/module_transaction.gd")

## Eventos que só os módulos podem ver: trazem valor interno ou potencial de piloto
## ou de jovem (DEV-021+022 §4.1), ou são pedido de treino (DEV-023+024 §4.4). Lista fechada; saem da resposta de `execute`.
## E a troca entre o mercado e as rivais, com termos e valores delas (DEV-025B §4.6).
const INTERNAL_EVENTS: Array[String] = ["market.people_generated", "academy.training_requested", "rivals.people_generated",
		"market.people_replenished", "rivals.month_decided", "rivals.offers_requested", "market.answers_due", "rivals.offer_context",
		"market.person_moved", "people.move_applied"]
## Consultas que só os módulos podem fazer, por `ask` (DEV-025A §4.9). Lista fechada;
## `query` responde como a um tipo que não existe.
const INTERNAL_QUERIES: Array[String] = ["people:team_rosters", "people:bidding", "people:contracted"]

var _app: ApplicationSession = null
var _catalog_version: String = ""
var _index: Dictionary = {}  # imutável por convenção; usado para revalidar snapshots
var _modules: Dictionary = {}  # ModuleRegistry.restore_context(), idem
var _cross_check := Callable()  # ModuleTransaction.first_restore_problem


static func create(reader: CatalogReaderPort, random: RandomSourcePort, career_id: Variant,
		registry: ModuleRegistry = null) -> Result:
	if random == null:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "missing_dependency", "field": "random"})
	var id_check := CareerState.validate_career_id(career_id)
	if not id_check.is_ok:
		return id_check
	var random_check := _check_random_port(random)
	if not random_check.is_ok:
		return random_check
	var index := CareerCatalogLoader.load_index(reader)
	if not index.is_ok:
		return index
	var modules := _or_empty(registry)
	var career := CareerState.initial_state(career_id, index.value)
	var sections := _new_sections(career, modules)
	if not sections.is_ok:
		return sections
	return _assemble(index.value, {"career": career, "creation": null, "modules": sections.value}, 0, random, modules)


## Seções de uma carreira nova. Módulo sem `initialSection` começa com a seção
## vazia: todo módulo registrado precisa ter a sua gravada desde o começo, ou o
## próprio save sairia incompatível (`module_section_missing`).
static func _new_sections(career: Dictionary, registry: ModuleRegistry) -> Result:
	var out := {}
	for d: Dictionary in registry.restore_context()["descriptors"]:
		var data := Result.success({})
		if not (d["initialSection"] as Callable).is_null():
			data = CareerSnapshot.initial_section(d, career)
		if not data.is_ok:
			return data
		out[d["moduleId"]] = {"sectionVersion": d["sectionVersion"], "data": data.value}
	return Result.success(out)


## Valida um snapshot por inteiro, sem montar sessão (DEV-026A §4.1): é o validador
## dos slots. Sucesso: ValidatedSnapshot. `random`: fonte nova, só para conferir que
## ela aceita o estado gravado.
static func validate(snapshot: Variant, reader: CatalogReaderPort, random: RandomSourcePort, registry: ModuleRegistry = null) -> Result:
	var ready := _open_index(reader, random)
	return ready if not ready.is_ok else _validated(snapshot, ready.value, random, _or_empty(registry))


## Sessão sobre um snapshot que `validate` aprovou para este catálogo e estes
## módulos: nada é validado de novo.
static func open(validated: ValidatedSnapshot, reader: CatalogReaderPort, random: RandomSourcePort, registry: ModuleRegistry = null) -> Result:
	if validated == null:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "missing_dependency", "field": "snapshot"})
	var ready := _open_index(reader, random)
	if not ready.is_ok:
		return ready
	var modules := _or_empty(registry)
	if not validated.fits(ready.value["catalogVersion"], modules.restore_context()["descriptors"]):
		return Result.failure(Result.INVALID_STATE, {"reason": "snapshot_of_other_app", "field": "snapshot"})
	var restored := _restore_random(validated, random)
	return restored if not restored.is_ok else _resume(validated, ready.value, random, modules)


## Restaura em instância NOVA: valida o snapshot inteiro contra o catálogo
## injetado e só então restaura a fonte aleatória (também nova, de posse
## exclusiva). Falha em qualquer etapa: nenhuma sessão.
static func restore(snapshot: Variant, reader: CatalogReaderPort, random: RandomSourcePort,
		registry: ModuleRegistry = null) -> Result:
	var ready := _open_index(reader, random)
	if not ready.is_ok:
		return ready
	var modules := _or_empty(registry)
	var checked := _validated(snapshot, ready.value, random, modules)
	return checked if not checked.is_ok else _resume(checked.value, ready.value, random, modules)


static func _or_empty(registry: ModuleRegistry) -> ModuleRegistry:
	return registry if registry != null else ModuleRegistry.empty()


static func _open_index(reader: CatalogReaderPort, random: RandomSourcePort) -> Result:
	if random == null:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "missing_dependency", "field": "random"})
	if reader == null:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "missing_dependency", "field": "reader"})
	var index := CareerCatalogLoader.load_index(reader)
	if not index.is_ok:
		# Defeito do catálogo do aplicativo, não do save (DEV-011 A4).
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "catalog_unavailable", "field": index.context.get("field", "reader"),
				"cause": index.context.get("reason", index.code)})
	return index


static func _validated(snapshot: Variant, index: Dictionary, random: RandomSourcePort, modules: ModuleRegistry) -> Result:
	var transaction := ModuleTransaction.new(modules, index)  # a Callable não a mantém viva
	var checked := CareerSnapshot.validated(snapshot, index, modules.restore_context(), transaction.first_restore_problem)
	if not checked.is_ok:
		return checked
	var restored := _restore_random(checked.value, random)
	return checked if restored.is_ok else restored


static func _restore_random(validated: ValidatedSnapshot, random: RandomSourcePort) -> Result:
	var rng: Dictionary = validated.envelope()["payload"]["rng"]
	var restored: Variant = random.restore_state(rng.duplicate(true))
	if not Result.is_wellformed(restored):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "random_port_malformed_result", "field": "random"})
	if not restored.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_rng_snapshot", "field": "snapshot.payload.rng",
				"cause": restored.code})
	if not ExactCompare.equals(random.capture_state(), rng):  # R-DEV005-03
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "random_restore_mismatch", "field": "random"})
	return Result.success(null)


static func _assemble(index: Dictionary, composite: Dictionary, sequence: int, random: RandomSourcePort,
		registry: ModuleRegistry) -> Result:
	return _with_app(index, registry, func(dispatcher: RefCounted, validator: Callable, transaction: ModuleTransaction) -> Result:
		return ApplicationSession.create(composite, dispatcher, random, sequence, validator, transaction))


static func _resume(validated: ValidatedSnapshot, index: Dictionary, random: RandomSourcePort, registry: ModuleRegistry) -> Result:
	return _with_app(index, registry, func(dispatcher: RefCounted, validator: Callable, transaction: ModuleTransaction) -> Result:
		return ApplicationSession.resume(validated, dispatcher, random, validator, transaction))


static func _with_app(index: Dictionary, registry: ModuleRegistry, start: Callable) -> Result:
	var context := registry.restore_context()
	var validator := func(s: Dictionary) -> Result: return CareerSnapshot.validate_composite(s, index, context)
	var dispatcher := CareerHandlers.build_dispatcher(index)
	var registered := registry.register_into(dispatcher, INTERNAL_QUERIES)
	if not registered.is_ok:
		return registered
	var transaction := ModuleTransaction.new(registry, index)
	var app: Result = start.call(dispatcher, validator, transaction)
	if not app.is_ok:
		return app
	var session := new()
	session._app = app.value
	session._catalog_version = index["catalogVersion"]
	session._index = index
	session._modules = context
	session._cross_check = transaction.first_restore_problem
	return Result.success(session)


## A fonte precisa capturar um estado no formato do snapshot de RNG da
## carreira; a porta base ({}), por exemplo, é recusada.
static func _check_random_port(random: RandomSourcePort) -> Result:
	var captured: Variant = random.capture_state()
	if typeof(captured) != TYPE_DICTIONARY or not PlainData.validate(captured).is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "random_port_invalid", "field": "random"})
	var rng_check := CareerSnapshot.check_rng(captured)
	if not rng_check.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "random_port_invalid", "field": "random",
				"cause": rng_check.context.get("reason", "")})
	return Result.success(null)


## Sucesso: {sequence, state, events}, sem os INTERNAL_EVENTS.
func execute(command: Command) -> Result:
	var done := _app.execute(command)
	if not done.is_ok:
		return done
	return Result.success(done.value.merged({"events": done.value["events"].filter(
			func(e: Dictionary) -> bool: return not INTERNAL_EVENTS.has(e["type"]))}, true))


func query(q: Query) -> Result:
	return _app.query(q)


## Snapshot lógico (§5). Sessão bloqueada ou chamada reentrante: INVALID_STATE.
## DEV-005-C02: o snapshot montado é revalidado integralmente (inclusive a
## faixa do RNG) antes de sair; inválido -> INTERNAL_ERROR, nunca um snapshot
## "normal" que depois não restauraria.
##
## `value` é uma cópia que o chamador pode alterar; para gravar, capture_validated.
func capture_snapshot() -> Result:
	return _capture(func(s: Dictionary) -> Result: return CareerSnapshot.validate(s, _index, _modules))


## O mesmo snapshot como ValidatedSnapshot, com a conferência entre seções: a única
## validação de domínio de um salvamento (DEV-026A §4.2). Recusado aqui, não se grava.
func capture_validated() -> Result:
	return _capture(func(s: Dictionary) -> Result: return CareerSnapshot.validated(s, _index, _modules, _cross_check))


func _capture(check: Callable) -> Result:
	var captured := _app.capture_locked()
	if not captured.is_ok:
		return captured
	var composite: Dictionary = captured.value["state"]
	var checked: Result = check.call({"schemaVersion": CareerSnapshot.SCHEMA_VERSION, "payload": {"state": composite["career"],
			"creation": composite["creation"], "modules": composite["modules"],
			"confirmedSequence": captured.value["confirmedSequence"], "rng": captured.value["rng"]}})
	if not checked.is_ok:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "snapshot_invalid",
				"cause": checked.context.get("reason", ""), "field": checked.context.get("field", "")})
	return checked


func last_sequence() -> int:
	return _app.last_sequence()


func is_blocked() -> bool:
	return _app.is_blocked()


## Recuperação técnica após falha de rollback (DEV-002-C02); sem auto-save.
## Mesmos nomes do payload do snapshot: `state` é o estado-base.
func recovery_info() -> Result:
	var info := _app.recovery_info()
	if not info.is_ok:
		return info
	var composite: Dictionary = info.value["state"]
	return Result.success({"state": composite["career"], "creation": composite["creation"], "modules": composite["modules"],
			"confirmedSequence": info.value["confirmedSequence"], "expectedRandomState": info.value["expectedRandomState"]})


func catalog_version() -> String:
	return _catalog_version
