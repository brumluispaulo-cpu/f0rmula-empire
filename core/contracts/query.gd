extends RefCounted
## Consulta: leitura sem efeitos colaterais. Não altera estado, sequência nem RNG.

const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")

var type: String = ""
var _params: Dictionary = {}


static func create(query_type: Variant, params: Variant = {}) -> Result:
	var t := StableId.validate(query_type)
	if not t.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_type", "detail": t.context})
	if typeof(params) != TYPE_DICTIONARY:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "params_not_dictionary"})
	var plain := PlainData.validate(params)
	if not plain.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "params_not_plain", "detail": plain.context})
	var q := new()
	q.type = query_type
	q._params = PlainData.deep_copy(params)
	return Result.success(q)


func params() -> Dictionary:
	return _params.duplicate(true)
