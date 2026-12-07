extends RefCounted
## Composição de produção da sessão de carreira (DEV-005 §2–3).
##
## Único ponto que conhece os adaptadores concretos: o leitor de catálogo do
## DEV-004 (persistence/) e o RNG pm48271-v1 (simulation/). RefCounted, não é
## cena nem autoload e não é chamado no boot nem por telas nesta entrega
## (DEV-007 fará a navegação). Cada chamada cria leitor e RNG próprios, de
## posse exclusiva da sessão devolvida.
##
## - Seed: inteiro explícito na faixa do contrato pm48271-v1 [1, 2147483646].
##   Nada de seed por relógio ou default silencioso; como gerar a seed do
##   jogador será decidido no DEV-006.
## - careerId: StableId "career:<...>" fornecido pelo chamador técnico; a
##   unicidade global entre carreiras será garantida no DEV-008 (slots).

const Result := preload("res://core/contracts/result.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const CatalogFileReader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")


static func create_new(career_id: Variant, rng_seed: Variant) -> Result:
	var rng := Rng.create(rng_seed)
	if not rng.is_ok:
		return Result.failure(rng.code, {"reason": "invalid_seed", "field": "seed",
				"cause": rng.context.get("reason", "")})
	var reader := CatalogFileReader.open_default()
	if not reader.is_ok:
		return reader
	return CareerSession.create(reader.value, rng.value, career_id)


## Restauração em instância nova: leitor e RNG próprios. O RNG nasce já no
## estado do snapshot (que também é uma seed válida do contrato) e a sessão
## revalida o snapshot inteiro, inclusive o RNG, antes de existir.
static func restore(snapshot: Variant) -> Result:
	var rng_state: Variant = _rng_state_of(snapshot)
	var rng := Rng.create(rng_state)
	if not rng.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_rng_snapshot", "field": "snapshot.payload.rng.state"})
	var reader := CatalogFileReader.open_default()
	if not reader.is_ok:
		return reader
	return CareerSession.restore(snapshot, reader.value, rng.value)


static func _rng_state_of(snapshot: Variant) -> Variant:
	if typeof(snapshot) != TYPE_DICTIONARY:
		return null
	var payload: Variant = (snapshot as Dictionary).get("payload")
	if typeof(payload) != TYPE_DICTIONARY:
		return null
	var rng: Variant = (payload as Dictionary).get("rng")
	if typeof(rng) != TYPE_DICTIONARY:
		return null
	return (rng as Dictionary).get("state")
