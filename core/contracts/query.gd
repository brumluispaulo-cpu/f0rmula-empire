extends RefCounted
## Consulta: leitura sem efeitos colaterais. Não altera estado, sequência nem RNG.
## Integridade (DEV-002-C05): `type` é somente leitura após a criação; escrita é
## ignorada e marca a consulta como adulterada. A sessão revalida com `validate`.

const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const SELF := preload("res://core/contracts/query.gd")

var type: String:
	get:
		return _type
	set(_value):
		_tampered = true

var _type: String = ""
var _params: Dictionary = {}
var _tampered: bool = false


static func create(query_type: Variant, params: Variant = {}) -> Result:
	var check := _check_fields(query_type, params)
	if not check.is_ok:
		return check
	var q := new()
	q._type = query_type
	q._params = PlainData.deep_copy(params)
	return Result.success(q)


## Revalida uma consulta recebida em uma fronteira (nula, adulterada, criada sem
## `create` ou com campos inválidos é recusada).
static func validate(query: Variant) -> Result:
	if typeof(query) != TYPE_OBJECT or query == null or query.get_script() != SELF:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "not_a_query"})
	if query._tampered:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "tampered_query"})
	var check := _check_fields(query._type, query._params)
	if not check.is_ok:
		return check
	return Result.success(query)


func params() -> Dictionary:
	return _params.duplicate(true)


func is_tampered() -> bool:
	return _tampered


static func _check_fields(query_type: Variant, params: Variant) -> Result:
	var t := StableId.validate(query_type)
	if not t.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_type", "detail": t.context})
	if typeof(params) != TYPE_DICTIONARY:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "params_not_dictionary"})
	var plain := PlainData.validate(params)
	if not plain.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "params_not_plain", "detail": plain.context})
	return Result.success(null)
