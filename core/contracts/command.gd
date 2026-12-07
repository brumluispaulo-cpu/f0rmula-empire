extends RefCounted
## Comando: intenção de alterar estado. Criado apenas via `create`, que valida
## o tipo e copia o payload (o chamador não mantém referência mutável).
## `sequence` é a sequência lógica esperada (>= 1) ou NO_SEQUENCE quando a
## ordem é atribuída pela sessão.

const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")

const NO_SEQUENCE := 0

var type: String = ""
var sequence: int = NO_SEQUENCE
var _payload: Dictionary = {}


static func create(command_type: Variant, payload: Variant = {}, logical_sequence: Variant = NO_SEQUENCE) -> Result:
	var t := StableId.validate(command_type)
	if not t.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_type", "detail": t.context})
	if typeof(payload) != TYPE_DICTIONARY:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "payload_not_dictionary"})
	var plain := PlainData.validate(payload)
	if not plain.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "payload_not_plain", "detail": plain.context})
	if typeof(logical_sequence) != TYPE_INT or logical_sequence < NO_SEQUENCE:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_sequence"})
	var c := new()
	c.type = command_type
	c.sequence = logical_sequence
	c._payload = PlainData.deep_copy(payload)
	return Result.success(c)


## Cópia do payload (alterá-la não altera o comando).
func payload() -> Dictionary:
	return _payload.duplicate(true)


func to_record() -> Dictionary:
	return {"type": type, "sequence": sequence, "payload": payload()}
