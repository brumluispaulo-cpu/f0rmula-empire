extends RefCounted
## Composição de produção da sessão de carreira (DEV-005 §2–3).
##
## Único ponto que conhece os adaptadores concretos: o leitor de catálogo do
## DEV-004 (persistence/) e o RNG pm48271-v1 (simulation/). RefCounted, não é
## cena nem autoload e não é chamado no boot nem por telas nesta entrega
## (DEV-007 fará a navegação). Cada chamada cria RNG próprio, de posse exclusiva
## da sessão devolvida. O leitor é aberto uma vez e compartilhado (DEV-019+020):
## não muda depois de aberto e só devolve cópias.
##
## - Seed: inteiro explícito na faixa do contrato pm48271-v1 [1, 2147483646].
##   Nada de seed por relógio ou default silencioso; como gerar a seed do
##   jogador será decidido no DEV-006.
## - careerId: StableId "career:<...>" fornecido pelo chamador técnico; a
##   unicidade global entre carreiras será garantida no DEV-008 (slots).
## - Módulos (DEV-011): o registro sai de production_modules.gd e é injetado na
##   sessão. `registry` só é informado por testes.

const Result := preload("res://core/contracts/result.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const CatalogFileReader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")
const CareerSnapshot := preload("res://core/domain/career/career_snapshot.gd")
const ModuleRegistry := preload("res://core/application/module_registry.gd")
const ProductionModules := preload("res://ui/composition/production_modules.gd")


static var _catalog: Result = null


static func create_new(career_id: Variant, rng_seed: Variant, registry: ModuleRegistry = null) -> Result:
	var rng := Rng.create(rng_seed)
	if not rng.is_ok:
		return Result.failure(rng.code, {"reason": "invalid_seed", "field": "seed",
				"cause": rng.context.get("reason", "")})
	var reader := _open_catalog()
	if not reader.is_ok:
		return reader
	var modules := _registry(registry, reader.value)
	if not modules.is_ok:
		return modules
	return CareerSession.create(reader.value, rng.value, career_id, modules.value)


## Restauração em instância nova, com RNG próprio. O cabeçalho (versão,
## forma e RNG) é conferido ANTES de criar o RNG (DEV-011 §5.8): um save de
## versão futura tem de sair como incompatível, nunca como corrompido. O RNG
## nasce no estado do snapshot (que também é uma seed válida do contrato) e a
## sessão revalida o snapshot inteiro antes de existir.
##
## É o validador dos slots: falha que não vem do save (registro de módulos,
## catálogo do aplicativo) sai como INTERNAL_ERROR, para nunca classificar uma
## cópia íntegra como corrompida.
static func restore(snapshot: Variant, registry: ModuleRegistry = null) -> Result:
	return _restore(snapshot, _open_app.bind(registry))


## `restore` para os slots (PERF-025): os módulos são do aplicativo e não mudam
## enquanto ele roda, então são montados uma vez, no primeiro uso, sobre o catálogo
## de `_open_catalog`. Uma falha não é guardada.
static func slot_validator(registry: ModuleRegistry = null) -> Callable:
	var opened := {}
	var open_once := func() -> Result:
		if opened.is_empty():
			var app := _open_app(registry)
			if not app.is_ok:
				return app
			opened.merge(app.value)
		return Result.success(opened)
	return func(snapshot: Variant) -> Result: return _restore(snapshot, open_once)


static func _restore(snapshot: Variant, open_app: Callable) -> Result:
	var header := CareerSnapshot.check_header(snapshot)
	if not header.is_ok:
		return header
	var rng := Rng.create(snapshot["payload"]["rng"]["state"])
	if not rng.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_rng_snapshot", "field": "snapshot.payload.rng.state"})
	var app: Result = open_app.call()
	return app if not app.is_ok else CareerSession.restore(snapshot, app.value["reader"], rng.value, app.value["modules"])


## {reader, modules} do aplicativo.
static func _open_app(registry: ModuleRegistry) -> Result:
	var reader := _open_catalog()
	if not reader.is_ok:
		return _app_fault("catalog_unavailable", reader)
	var modules := _registry(registry, reader.value)
	if not modules.is_ok:
		return _app_fault("module_registry_invalid", modules)
	return Result.success({"reader": reader.value, "modules": modules.value})


## Só o sucesso é guardado: uma falha volta a ser tentada na próxima chamada.
static func _open_catalog() -> Result:
	if _catalog != null:
		return _catalog
	var opened := CatalogFileReader.open_default()
	if opened.is_ok:
		_catalog = opened
	return opened


## O catálogo é aberto antes: o registro de produção usa um recorte dele (DEV-014).
static func _registry(injected: ModuleRegistry, reader: CatalogFileReader) -> Result:
	if injected != null:
		return Result.success(injected)
	var descriptors := ProductionModules.descriptors(reader)
	return ModuleRegistry.build(descriptors.value) if descriptors.is_ok else descriptors


static func _app_fault(reason: String, cause: Result) -> Result:
	return Result.failure(Result.INTERNAL_ERROR, {"reason": reason, "cause": cause.context.get("reason", cause.code)})
