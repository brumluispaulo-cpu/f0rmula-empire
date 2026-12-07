extends RefCounted
## Comando: intenção de alterar estado. Criado apenas via `create`, que valida
## o tipo e copia o payload (o chamador não mantém referência mutável).
## `sequence` é a sequência lógica esperada (>= 1) ou NO_SEQUENCE quando a
## ordem é atribuída pela sessão.
##
## Integridade (DEV-002-C05): `type` e `sequence` são somente leitura depois da
## criação; uma tentativa de escrita é ignorada e marca o comando como adulterado.
## Como o GDScript não tem campos privados, a sessão revalida todo comando com
## `validate` na fronteira (inclusive objetos criados com `new()` sem `create`).

const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const SELF := preload("res://core/contracts/command.gd")

const NO_SEQUENCE := 0

var type: String:
	get:
		return _type
	set(_value):
		_tampered = true

var sequence: int:
	get:
		return _sequence
	set(_value):
		_tampered = true

var _type: String = ""
var _sequence: int = NO_SEQUENCE
var _payload: Dictionary = {}
var _tampered: bool = false


static func create(command_type: Variant, payload: Variant = {}, logical_sequence: Variant = NO_SEQUENCE) -> Result:
	var check := _check_fields(command_type, payload, logical_sequence)
	if not check.is_ok:
		return check
	var c := new()
	c._type = command_type
	c._sequence = logical_sequence
	c._payload = PlainData.deep_copy(payload)
	return Result.success(c)


## Revalida um comando recebido em uma fronteira. Recusa nulo, comando adulterado
## e campos inválidos (inclusive de objetos criados sem `create`).
static func validate(command: Variant) -> Result:
	if typeof(command) != TYPE_OBJECT or command == null or command.get_script() != SELF:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "not_a_command"})
	if command._tampered:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "tampered_command"})
	var check := _check_fields(command._type, command._payload, command._sequence)
	if not check.is_ok:
		return check
	return Result.success(command)


## Cópia do payload (alterá-la não altera o comando).
func payload() -> Dictionary:
	return _payload.duplicate(true)


func is_tampered() -> bool:
	return _tampered


func to_record() -> Dictionary:
	return {"type": _type, "sequence": _sequence, "payload": payload()}


static func _check_fields(command_type: Variant, payload: Variant, logical_sequence: Variant) -> Result:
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
	return Result.success(null)
