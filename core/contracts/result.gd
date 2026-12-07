extends RefCounted
## Resultado uniforme de comandos, consultas, portas e utilitários.
## Imutável por convenção: produzido pelos construtores estáticos e não alterado depois.
## `code` é estável e técnico (não é texto de interface). `message_key` é uma chave
## para tradução futura (DEV-009); vazia quando não houver mensagem ao jogador.

const OK := "OK"
const INVALID_ARGUMENT := "INVALID_ARGUMENT"
const NOT_FOUND := "NOT_FOUND"
const INVALID_STATE := "INVALID_STATE"
const CONFLICT := "CONFLICT"
const NOT_IMPLEMENTED := "NOT_IMPLEMENTED"
const INTERNAL_ERROR := "INTERNAL_ERROR"
const OVERFLOW := "OVERFLOW"

const SELF := preload("res://core/contracts/result.gd")

const ALL_CODES: Array[String] = [
	OK, INVALID_ARGUMENT, NOT_FOUND, INVALID_STATE, CONFLICT,
	NOT_IMPLEMENTED, INTERNAL_ERROR, OVERFLOW,
]

var is_ok: bool = false
var code: String = INTERNAL_ERROR
var value: Variant = null
var context: Dictionary = {}
var message_key: String = ""


static func success(result_value: Variant = null) -> RefCounted:
	var r := new()
	r.is_ok = true
	r.code = OK
	r.value = result_value
	return r


## Código OK ou desconhecido não gera falha "mascarada": devolve INTERNAL_ERROR
## com `reason: invalid_result_code` e o código pedido em `requested_code`, sem
## depender de assert (que some em builds de release) — DEV-005 / R03.
static func failure(error_code: String, error_context: Dictionary = {}, key: String = "") -> RefCounted:
	var r := new()
	r.is_ok = false
	if error_code == OK or not ALL_CODES.has(error_code):
		r.code = INTERNAL_ERROR
		r.context = {"reason": "invalid_result_code", "requested_code": error_code}
		return r
	r.code = error_code
	r.context = error_context.duplicate(true)
	r.message_key = key
	return r


## true se `v` é um Result bem-formado: deste script, código conhecido,
## `is_ok` coerente com o código e contexto/mensagem dos tipos esperados.
## Usado nas fronteiras que recebem Result de manipuladores e portas (R03).
static func is_wellformed(v: Variant) -> bool:
	if typeof(v) != TYPE_OBJECT or v == null or not is_instance_valid(v) or v.get_script() != SELF:
		return false
	if typeof(v.is_ok) != TYPE_BOOL or typeof(v.code) != TYPE_STRING or typeof(v.context) != TYPE_DICTIONARY \
			or typeof(v.message_key) != TYPE_STRING:
		return false
	if not ALL_CODES.has(v.code):
		return false
	return v.is_ok == (v.code == OK)


func _to_string() -> String:
	if is_ok:
		return "Result(OK, %s)" % [value]
	return "Result(%s, %s)" % [code, context]
