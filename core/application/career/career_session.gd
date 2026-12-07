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
##   create(reader, random, career_id) -> Result(CareerSession)
##   restore(snapshot, reader, random) -> Result(CareerSession)   instância nova
##   execute(command) / query(query) -> Result
##   capture_snapshot() -> Result(snapshot lógico)   §5
##   last_sequence(), is_blocked(), recovery_info(), catalog_version()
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
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")

var _app: ApplicationSession = null
var _catalog_version: String = ""
var _index: Dictionary = {}  # imutável por convenção; usado para revalidar snapshots


static func create(reader: CatalogReaderPort, random: RandomSourcePort, career_id: Variant) -> Result:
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
	return _assemble(index.value, CareerState.initial_state(career_id, index.value), 0, random)


## Restaura em instância NOVA: valida o snapshot inteiro contra o catálogo
## injetado e só então restaura a fonte aleatória (também nova, de posse
## exclusiva). Falha em qualquer etapa: nenhuma sessão.
static func restore(snapshot: Variant, reader: CatalogReaderPort, random: RandomSourcePort) -> Result:
	if random == null:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "missing_dependency", "field": "random"})
	var index := CareerCatalogLoader.load_index(reader)
	if not index.is_ok:
		return index
	var checked := CareerSnapshot.validate(snapshot, index.value)
	if not checked.is_ok:
		return checked
	var payload: Dictionary = checked.value["payload"]
	var restored: Variant = random.restore_state((payload["rng"] as Dictionary).duplicate(true))
	if not Result.is_wellformed(restored):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "random_port_malformed_result", "field": "random"})
	if not restored.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_rng_snapshot", "field": "snapshot.payload.rng",
				"cause": restored.code})
	if not ExactCompare.equals(random.capture_state(), payload["rng"]):  # R-DEV005-03
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "random_restore_mismatch", "field": "random"})
	return _assemble(index.value, payload["state"], payload["confirmedSequence"], random)


static func _assemble(index: Dictionary, state: Dictionary, sequence: int, random: RandomSourcePort) -> Result:
	var validator := func(s: Dictionary) -> Result: return CareerState.validate(s, index)
	var app := ApplicationSession.create(state, CareerHandlers.build_dispatcher(index), random, sequence, validator)
	if not app.is_ok:
		return app
	var session := new()
	session._app = app.value
	session._catalog_version = index["catalogVersion"]
	session._index = index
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


func execute(command: Command) -> Result:
	return _app.execute(command)


func query(q: Query) -> Result:
	return _app.query(q)


## Snapshot lógico (§5). Sessão bloqueada ou chamada reentrante: INVALID_STATE.
## DEV-005-C02: o snapshot montado é revalidado integralmente (inclusive a
## faixa do RNG) antes de sair; inválido -> INTERNAL_ERROR, nunca um snapshot
## "normal" que depois não restauraria.
func capture_snapshot() -> Result:
	var captured := _app.capture_snapshot()
	if not captured.is_ok:
		return captured
	var snapshot := CareerSnapshot.build(captured.value)
	var checked := CareerSnapshot.validate(snapshot, _index)
	if not checked.is_ok:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "snapshot_invalid",
				"cause": checked.context.get("reason", ""), "field": checked.context.get("field", "")})
	return Result.success(checked.value)


func last_sequence() -> int:
	return _app.last_sequence()


func is_blocked() -> bool:
	return _app.is_blocked()


## Recuperação técnica após falha de rollback (DEV-002-C02); sem auto-save.
func recovery_info() -> Result:
	return _app.recovery_info()


func catalog_version() -> String:
	return _catalog_version
