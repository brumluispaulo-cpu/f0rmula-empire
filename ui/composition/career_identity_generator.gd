extends RefCounted
## Identidade de uma carreira nova (DEV-007 §3): `careerId` opaco e seed
## explícita, a partir de uma fonte de entropia injetada (porta
## `bytes(count) -> PackedByteArray`; em produção, OsEntropySource).
##
## - careerId: "career:" + 16 bytes em hexadecimal minúsculo (32 caracteres),
##   validado como StableId. Se coincidir com a carreira viva, tenta de novo
##   (até MAX_ID_ATTEMPTS) e então falha explicitamente.
## - seed: uniforme em [1, 2147483646] (faixa do pm48271-v1). Amostragem com
##   rejeição: 4 bytes -> inteiro de 32 bits -> 31 bits baixos (uniforme em
##   [0, 2^31-1]); 0 e 2^31-1 são rejeitados, sem viés. Até MAX_SEED_ATTEMPTS.
## - Fonte que devolve tamanho errado: falha `entropy_unavailable`.
## Sem fallback silencioso, sem relógio, sem consumo do RNG da carreira.
## Nada é persistido aqui; unicidade entre slots fica para o DEV-008.

const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")

const ID_PREFIX := "career:"
const ID_BYTES := 16
const SEED_MIN := 1
const SEED_MAX := 2147483646
const MAX_ID_ATTEMPTS := 4
const MAX_SEED_ATTEMPTS := 16


## excluded: careerId (String) ou lista de careerIds que não podem ser
## repetidos — a sessão viva e todos os IDs legíveis dos cinco slots (C03).
static func generate(source: Object, excluded: Variant = null) -> Result:
	var avoid: Array = excluded if typeof(excluded) == TYPE_ARRAY else ([excluded] if excluded != null else [])
	var id := _career_id(source, avoid)
	if not id.is_ok:
		return id
	var seed_value := _seed(source)
	if not seed_value.is_ok:
		return seed_value
	return Result.success({"careerId": id.value, "seed": seed_value.value})


static func _career_id(source: Object, avoid: Array) -> Result:
	for i in MAX_ID_ATTEMPTS:
		var b: PackedByteArray = source.bytes(ID_BYTES)
		if b.size() != ID_BYTES:
			return _fail("entropy_unavailable", "careerId")
		var id := ID_PREFIX + b.hex_encode()
		if not StableId.is_valid(id) or id.length() != ID_PREFIX.length() + ID_BYTES * 2:
			return _fail("invalid_career_id", "careerId")
		if not avoid.has(id):
			return Result.success(id)
	return _fail("career_id_collision", "careerId")


static func _seed(source: Object) -> Result:
	for i in MAX_SEED_ATTEMPTS:
		var b: PackedByteArray = source.bytes(4)
		if b.size() != 4:
			return _fail("entropy_unavailable", "seed")
		var v := b.decode_u32(0) & 0x7FFFFFFF
		if v >= SEED_MIN and v <= SEED_MAX:
			return Result.success(v)
	return _fail("seed_rejection_limit", "seed")


static func _fail(reason: String, field: String) -> Result:
	return Result.failure(Result.INTERNAL_ERROR, {"reason": reason, "field": field})
