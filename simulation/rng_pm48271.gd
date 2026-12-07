extends "res://core/contracts/ports/random_source_port.gd"
## PRNG determinístico pm48271-v1 (proposta técnica delegada, DEV-002 §6).
## Park–Miller "minimal standard" com multiplicador 48271:
##   next_state = (state * 48271) % 2147483647, com state em [1, 2147483646].
## O produto máximo (< 2^47) cabe em int64: a aritmética é exata e igual em
## qualquer plataforma. Não usa randi/randf/randomize, relógio, FPS nem hash.
## NÃO é criptográfico. Não promete independência estatística entre seeds
## adjacentes; escolha estatística, consumo e segregação de streams serão
## avaliados antes do motor esportivo.

const ALGORITHM := "pm48271-v1"
const STATE_SCHEMA_VERSION := 1
const MULTIPLIER := 48271
const MODULUS := 2147483647
const STATE_MIN := 1
const STATE_MAX := MODULUS - 1                  # 2147483646
## Saída bruta para amostragem: x = state - 1, domínio [0, 2147483645].
const RAW_RANGE := MODULUS - 1                  # 2147483646 valores
const BOUND_MAX := RAW_RANGE                    # maior limite aceito por next_int

var _state: int = STATE_MIN


## Cria o gerador. Seed inválida (não int, <= 0 ou >= MODULUS) é rejeitada,
## nunca substituída silenciosamente.
static func create(initial_seed: Variant) -> Result:
	var check := _check_state_value(initial_seed)
	if not check.is_ok:
		return check
	var rng := new()
	rng._state = initial_seed
	return Result.success(rng)


## Avança uma vez e devolve o novo estado (em [1, 2147483646]).
func next_state() -> int:
	_state = (_state * MULTIPLIER) % MODULUS
	return _state


## Inteiro uniforme em [0, bound), sem viés de módulo (amostragem por rejeição
## sobre x = state - 1). bound inválido falha sem consumir estado.
func next_int(bound: Variant) -> Result:
	if typeof(bound) != TYPE_INT or bound < 1 or bound > BOUND_MAX:
		return Result.failure(Result.INVALID_ARGUMENT,
				{"reason": "invalid_bound", "bound": bound, "min": 1, "max": BOUND_MAX})
	var limit: int = RAW_RANGE - (RAW_RANGE % bound)
	while true:
		var x := next_state() - 1
		if x < limit:
			return Result.success(x % bound)
	return Result.failure(Result.INTERNAL_ERROR, {})  # inalcançável


## Decimal em [0, 1) a partir de um único avanço: (state - 1) / 2147483646.
## Contrato de porta em Result desde o DEV-005 (R03); valor e consumo inalterados.
func next_unit_float() -> Result:
	return Result.success(float(next_state() - 1) / float(RAW_RANGE))


func capture_state() -> Dictionary:
	return {"schemaVersion": STATE_SCHEMA_VERSION, "algorithm": ALGORITHM, "state": _state}


## Valida o snapshot inteiro antes de alterar qualquer coisa.
func restore_state(snapshot: Dictionary) -> Result:
	if snapshot.size() != 3 or not snapshot.has("schemaVersion") \
			or not snapshot.has("algorithm") or not snapshot.has("state"):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_snapshot_shape"})
	if typeof(snapshot["schemaVersion"]) != TYPE_INT or snapshot["schemaVersion"] != STATE_SCHEMA_VERSION:
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "unsupported_schema_version", "schemaVersion": snapshot["schemaVersion"]})
	if typeof(snapshot["algorithm"]) != TYPE_STRING or snapshot["algorithm"] != ALGORITHM:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unsupported_algorithm", "algorithm": snapshot["algorithm"]})
	var check := _check_state_value(snapshot["state"])
	if not check.is_ok:
		return check
	_state = snapshot["state"]
	return Result.success(capture_state())


static func _check_state_value(v: Variant) -> Result:
	if typeof(v) != TYPE_INT:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "state_not_int"})
	if v < STATE_MIN or v > STATE_MAX:
		return Result.failure(Result.INVALID_ARGUMENT,
				{"reason": "state_out_of_range", "value": v, "min": STATE_MIN, "max": STATE_MAX})
	return Result.success(v)
